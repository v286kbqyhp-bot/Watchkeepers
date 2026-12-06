extends SceneTree
## 真实输入执行移动、攻击、撤回，跨角色核对结算以及被移除的实例。
const Level = preload("res://levels/level_data.gd")
const Board = preload("res://battle/board/board_state.gd")
const Rules = preload("res://battle/ai/goblin_rules.gd")
const ORIGIN := Vector2i(2, 2)
const APPROACH := Vector2i(2, 3)
const ENEMY := Vector2i(3, 3)
const ROCK := Vector2i(4, 3)
const ALLY := Vector2i(5, 5)
var ui
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func click(point: Vector2) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.global_position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		root.push_input(event, true)
		await process_frame

func undo() -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_Z
		event.pressed = pressed
		root.push_input(event, true)
	await process_frame

func finish_attack() -> void:
	for i in 900:
		if not ui.combat.busy: break
		await process_frame
	await process_frame
	check(not ui.combat.busy, "Attack animation finishes")

func run() -> void:
	Engine.time_scale = 4
	root.size = Vector2i(1280, 720)
	var level := Level.new()
	level.units.assign([{"template":"elf", "cell":ORIGIN, "weapon":"weapon_sword"},
		{"template":"druid", "cell":ALLY}, {"template":"goblin_raider", "cell":ENEMY, "health":1}])
	var battle := preload("res://battle/battle_scene.tscn").instantiate()
	battle.level = level
	root.add_child(battle)
	for i in 8: await process_frame
	ui = battle.get_node("AttackInteraction")
	var roster = ui.roster
	var phase = ui.goblin_phase
	var board = battle.view.get_child(0).state
	var hero: Node2D = roster.unit_at(ORIGIN)
	var ally: Node2D = roster.unit_at(ALLY)
	roster.records[hero]["party_id"] = "ranger_2"
	var enemy: Node2D = roster.unit_at(ENEMY)
	var enemy_id: int = roster.records[enemy].id
	var ally_id: int = roster.records[ally].id
	phase.round_index = 1
	phase.phase = "telegraph"
	phase.intentions[enemy] = {"direction":Vector2i.LEFT, "distance":1,
		"attack":Rules.profile(roster.records[enemy]), "cancelled":false}
	board.set_cell(ENEMY, {"surface":"sand"})
	board.set_cell(ROCK, {"obstacle":"rock"})
	roster.edit(ally, "health", 1)
	await click(ui._screen_point(hero.position))
	await click(ui._screen_point(Board.to_world(APPROACH)))
	check(roster.unit_at(APPROACH) == hero and ui.turn_history.steps.size() == 1, "Board click records the first move")
	while hero.anim_state == "walk": await process_frame
	var facing: Vector2i = hero.facing_dir
	var enemy_facing: Vector2i = enemy.facing_dir
	ui.begin_attack()
	await click(ui._screen_point(Board.to_world(ENEMY)))
	await finish_attack()
	check(ui.selected and ui.actor == hero and not is_instance_valid(enemy) and not ui.undo_move_button.disabled, "A lethal attack keeps the hero selected, frees the dead goblin and enables undo")
	check(ui.combat.goblin_kills == {"ranger_2": 1}, "One lethal attack credits its wearer, including actual collision casualties")
	check(board.terrain_health(ROCK) == 1 and board.get_cell(ENEMY).get("sand_dust", false), "The same committed hit cracks the rock and raises dust")
	await click(ui._screen_point(ally.position))
	var prior_hp: int = roster.records[ally].health
	ui.begin_heal()
	check(roster.records[ally].health > prior_hp and ui.turn_history.steps.size() == 3, "Another player's heal follows the attack")
	ui.deselect_actor()
	await undo()
	check(not ui.selected and roster.records[ally].health == prior_hp and ui.combat.can_attack(ally) and roster.unit_at(ENEMY) == null, "First Z only undoes healing and refunds that action")
	await click(ui._screen_point(ally.position))
	await click(ui.undo_move_button.get_global_rect().get_center())
	check(ui.selected and ui.actor == ally, "Undo another character's attack while keeping the current selection")
	check(ui.combat.goblin_kills.is_empty(), "Undo removes the kill so the same goblin cannot earn double crest XP")
	enemy = roster.unit_at(ENEMY)
	check(is_instance_valid(enemy) and roster.records[enemy].id == enemy_id and roster.records[enemy].health == 1, "Undo via the button restores the removed unit with its original ID and health")
	check(board.terrain_health(ROCK) == 2 and not board.get_cell(ENEMY).get("sand_dust", false), "Undo restores rock durability and clears only the attack's dust")
	check(is_instance_valid(enemy) and enemy.facing_dir == enemy_facing and phase.attack_order() == [enemy], "Original facing and announced attack order return")
	check(hero.facing_dir == facing and ui.combat.can_attack(hero) and roster.records[hero].moves_left == 0 and roster.unit_at(APPROACH) == hero, "Undoing the attack preserves the earlier move")
	ui.deselect_actor()
	await undo()
	check(roster.unit_at(ORIGIN) == hero and roster.records[hero].moves_left == 1 and ui.turn_history.steps.is_empty(), "Third Z restores the first player's movement with nobody selected")
	await undo()
	check(roster.records[hero].moves_left == 1 and ui.undo_move_button.disabled, "Empty undo cannot grant another action")

	var collector := ORIGIN + Vector2i.UP
	board.set_cell(collector, {"collector":true})
	board.set_cell(Vector2i(7,7), {"collector":true})
	phase.initial_collectors.assign([collector, Vector2i(7,7)])
	var full_yield: Dictionary = ui.harvest_projection()
	check(ui.combat.start(hero, collector), "Attack a working collector")
	await finish_attack()
	check(board.terrain_health(collector) == 0 and ui.turn_hud.budget.gauge.lost > 0, "A destroyed collector lowers the forecast")
	await undo()
	check(board.terrain_health(collector) == 1 and ui.harvest_projection() == full_yield and ui.turn_hud.budget.gauge.lost == 0, "Undo restores the working collector and its projected income")

	# 法杖直接点燃草地，四邻可同时推动玩家坠落和移动敌人。
	var aim := ORIGIN + Vector2i.RIGHT * 2
	board.set_cell(ROCK, {"surface":"plain"})
	board.set_cell(aim, {"surface":"grass"})
	board.set_cell(aim + Vector2i.DOWN * 2, {"surface":"chasm"})
	ally.position = Board.to_world(aim + Vector2i.DOWN)
	ally.snap_to_cell()
	enemy.position = Board.to_world(aim + Vector2i.RIGHT)
	enemy.snap_to_cell()
	ui.roster.activate(hero)
	ui.set_weapon("weapon_staff")
	check(ui.combat.start(hero, aim), "Commit the staff attack")
	await finish_attack()
	check(not is_instance_valid(ally) and not ui.combat.fallen_party.is_empty() and board.get_cell(aim).burning, "The staff ignites grass and the pushed ally falls into the chasm")
	check(roster.unit_at(aim + Vector2i.RIGHT * 2) == enemy, "The second pushed unit reaches its destination")
	await undo()
	ally = roster.unit_by_id(ally_id)
	check(is_instance_valid(ally) and roster.unit_at(aim + Vector2i.DOWN) == ally and ui.combat.fallen_party.is_empty(), "Undo restores the fallen ally and clears the expedition casualty")
	check(roster.unit_at(aim + Vector2i.RIGHT) == enemy and not board.get_cell(aim).burning and ui.combat.can_attack(hero), "Both displacements, fire and action charge revert")
	check(ui.combat.start(hero, aim), "The same action can be played again")
	await finish_attack()
	await phase.end_turn()
	await undo()
	check(phase.round_index == 2 and ui.turn_history.steps.is_empty() and not ui.combat.fallen_party.is_empty(), "Committed enemy resolution closes the previous turn's history")
	print("Player action undo failures=", failures)
	battle.free()
	quit(1 if failures else 0)
