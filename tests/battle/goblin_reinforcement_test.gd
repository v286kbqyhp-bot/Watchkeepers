extends SceneTree
## 从编辑器的正式试玩副本验证增援预告、出土、封堵伤害及四回合边界。
const EditorScene = preload("res://level_editor/level_editor.tscn")
const Level = preload("res://levels/level_data.gd")
const Board = preload("res://battle/board/board_state.gd")
const ENEMY_TYPES := ["goblin_raider", "goblin_archer", "dragon"]

var editor
var battle
var ui
var phase
var waves
var world
var draft: Resource
var failures := 0
var completed := 0

func _initialize() -> void:
	run.call_deferred()

func check(value: bool, label: String) -> void:
	if not value:
		failures += 1
		push_error(label)

func settle() -> void:
	for i in 5:
		await process_frame

func click_at(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	root.push_input(motion, true)
	await process_frame
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.global_position = point
		event.pressed = down
		root.push_input(event, true)
		await settle()

func click_round_button() -> void:
	await settle()
	await click_at(ui.end_turn_button.get_global_rect().get_center())
	while phase.busy or phase.advancing or ui.combat.busy or editor._battle_is_animating(ui):
		await process_frame

func make_editor(manual_count: int, airborne_player := false) -> void:
	if is_instance_valid(editor):
		editor.queue_free()
		await process_frame
	var level := Level.new()
	level.cells = {Vector2i(4,1):{"collector":true}, Vector2i(4,5):{"collector":true}, Vector2i(6,3):{"collector":true},
		Vector2i(0,0):{"collector":true}, Vector2i(1,0):{"obstacle":"rock"}, Vector2i(0,1):{"obstacle":"rock"}}
	level.units.assign([{"template":"elf","cell":Vector2i(2,3),"movement_power":14,
		"health":12,"max_health":12,"unit_type":"空中" if airborne_player else "陆地"}])
	var manual_cells := [Vector2i(7,7), Vector2i(7,1), Vector2i(0,7)]
	for i in manual_count:
		level.units.append({"template":"goblin_raider","cell":manual_cells[i],"movement_power":0,"attack_power":0})
	editor = EditorScene.instantiate()
	editor.level = level
	root.add_child(editor)
	await settle()
	if airborne_player:
		var sky: String = editor.playtest_kit.add_crest("crest_sky")
		check(editor.playtest_kit.equip("ranger_2", "crest", sky) == OK, "Airborne test equips the sky crest in its preview inventory")
	draft = editor.capture_level()

func start_preview() -> void:
	editor.playtest()
	await settle()
	while root.is_input_disabled(): await process_frame
	battle = editor.playtest_scene
	ui = battle.get_node("AttackInteraction")
	phase = ui.goblin_phase
	world = battle.view.get_child(0)
	phase.rng.seed = 421
	waves = phase.get("reinforcements")
	check(ui.is_deploying() and phase.round_index == 0, "Preview starts with a fresh deployment")

func finish_deployment() -> void:
	check(ui.deployment.place(Vector2i(2,3)), "Deploy onto a normal interior player-side cell")
	await click_round_button()
	waves = phase.get("reinforcements")
	check(phase.round_index == 1 and phase.phase == "telegraph", "Deployment enters the first player phase")

func enemy_roster() -> Dictionary:
	var result := {}
	for unit in ui.roster.records:
		var data: Dictionary = ui.roster.records[unit]
		if data.kind == "goblin":
			result[data.id] = unit
	return result

func friendly_health() -> int:
	var total := 0
	for unit in ui.roster.records:
		var data: Dictionary = ui.roster.records[unit]
		if data.kind == "player":
			total += int(data.health)
	for cell in world.state.flag_cells("collector"):
		total += int(world.state.terrain_health(cell))
	return total

func check_draft(label: String) -> void:
	var current: Resource = editor.capture_level()
	check(current.cells == draft.cells and current.units == draft.units, label)

func births_since(before: Dictionary) -> Dictionary:
	var births := {}
	var now := enemy_roster()
	for id in now:
		if not before.has(id):
			var data: Dictionary = ui.roster.records[now[id]]
			births[data.spawn_cell] = data.template
	return births

func check_population_limit() -> void:
	check(enemy_roster().size() + waves.pending.size() <= 6, "Living enemies and underground reservations share the six-enemy limit")

func ordinary_emergence_and_final_round() -> void:
	await make_editor(1)
	await start_preview()
	var initial := enemy_roster()
	check(initial.size() == 1 and ui.roster.unit_at(Vector2i(7,7)) != null, "Hand-placed enemy is kept without auto-filling the opening")
	await finish_deployment()
	if waves == null:
		check(false, "Editor playtest enables the reinforcement controller")
		return
	check(waves == world.get_node_or_null("GoblinReinforcements") and waves.is_visible_in_tree() and waves.z_index == -1,
		"A visible ground overlay in the running BattleWorld presents the queued holes")
	var holes: Dictionary = waves.pending.duplicate()
	check(holes.size() == 3, "A lone hand-placed enemy triggers the original low-population bonus on turn one")
	check_population_limit()
	for cell in holes:
		check(ENEMY_TYPES.has(holes[cell]) and ui.roster.unit_at(cell) == null, "Queued hole identifies a supported enemy and remains empty")
	check(enemy_roster() == initial, "No reinforcements emerge before the player can respond")
	var hover := InputEventMouseMotion.new()
	hover.position = ui.turn_hud.order_panel.get_global_rect().get_center()
	hover.global_position = hover.position
	root.push_input(hover, true)
	await settle()
	check(ui.turn_hud.order_hovered and ui.turn_hud._emergence_row.is_visible_in_tree() and ui.turn_hud._site_count.text == "%d处" % holes.size() and ui.turn_hud._emergence_range.text == str(phase.attack_order().size()+1),
		"The attack-order sheet lists the actual scheduled emergence sites")
	hover.position = Vector2.ZERO
	hover.global_position = hover.position
	root.push_input(hover, true)
	var health := friendly_health()
	await click_round_button()
	check(phase.round_index == 2 and phase.phase == "telegraph", "First enemy resolution advances to the second player phase")
	check(births_since(initial) == holes, "Every unblocked hole creates the announced template at its original position")
	check(enemy_roster().size() == 4 and waves.pending.size() == 2, "Four living enemies leave only two free reservations in the three-slot second wave")
	check_population_limit()
	check(friendly_health() == health, "New units inflict no damage in the turn that announced them")
	var new_intents := 0
	var newborns_that_moved := 0
	var planned_ids: Array = phase.last_plans.map(func(plan): return plan.unit_id)
	var roster := enemy_roster()
	for id in roster:
		if not initial.has(id):
			check(id in planned_ids, "Each newborn participates in the following move and intent phase")
			var unit: Node2D = roster[id]
			if Board.from_world(unit.position) != ui.roster.records[unit].spawn_cell:
				newborns_that_moved += 1
			if phase.intentions.has(unit):
				new_intents += 1
			check(Board.from_world(unit.position) != ui.roster.records[unit].spawn_cell or phase.intentions.has(unit),
				"Every newborn with room to act takes a step or announces a shot before player control")
	check(newborns_that_moved > 0, "At least one newborn actually walks from its announced hole")
	check(new_intents > 0, "At least one newborn has a live attack for the player to answer")
	var next_birth_id: int = ui.roster.next_id
	var health_at_next_birth: Array[int] = []
	var observe_birth := func():
		if health_at_next_birth.is_empty() and ui.roster.next_id > next_birth_id:
			health_at_next_birth.append(friendly_health())
	ui.unit_state_changed.connect(observe_birth)
	await click_round_button()
	ui.unit_state_changed.disconnect(observe_birth)
	check(phase.round_index == 3 and friendly_health() < health, "A newborn can deal damage when its previewed attack resolves next turn")
	check(health_at_next_birth == [friendly_health()], "The previous volley finishes before the next batch emerges")
	check_population_limit()
	await click_round_button()
	check(phase.round_index == 4 and phase.phase == "telegraph" and waves.pending.is_empty(),
		"Fourth player phase has no further emergence markers")
	var next_id: int = ui.roster.next_id
	var before_final_volley := friendly_health()
	await click_round_button()
	check(phase.phase == "round_complete" and phase.round_index == 4 and waves.pending.is_empty() and ui.roster.next_id == next_id,
		"Last attack resolves without a fifth round or an extra spawn")
	check(friendly_health() < before_final_volley and phase.intentions.is_empty(), "The fourth end-turn button still deals final attack damage")
	await phase.end_turn()
	check(phase.round_index == 4 and ui.roster.next_id == next_id, "Repeated advance cannot resurrect a finished wave")
	check_draft("Playing four rounds leaves the paused editor snapshot untouched")
	var old_instance: int = battle.get_instance_id()
	editor.stop_playtest()
	await settle()
	check(not is_instance_valid(editor.playtest_scene), "Return discards the reinforcement run")
	check_draft("Returning preserves original tiles, health, units and their coordinates")
	await start_preview()
	check(battle.get_instance_id() != old_instance and enemy_roster().size() == 1, "Replay begins with exactly the hand-placed roster again")
	await finish_deployment()
	check(waves.pending.size() == 3 and phase.round_index == 1, "Replay starts a fresh low-population first wave")
	completed += 1

func airborne_blockers() -> void:
	await make_editor(3, true)
	await start_preview()
	await finish_deployment()
	var holes: Dictionary = waves.pending.duplicate()
	if holes.size() != 2:
		check(false, "Need two independently announced holes for the two blockers")
		return
	var cells := holes.keys()
	cells.sort()
	var player_hole: Vector2i = cells[0]
	var monster_hole: Vector2i = cells[1]
	var hero: Node2D = ui.actor
	await click_at(ui._screen_point(hero.position))
	check(ui.selected and ui.reachable.has(player_hole), "Player retains a legal move after seeing the hole")
	await click_at(ui._screen_point(Board.to_world(Vector2(player_hole))))
	while hero.anim_state == "walk":
		await process_frame
	check(ui.roster.unit_at(player_hole) == hero and ui.moves_left == 0 and ui.roster.records[hero].unit_type == "空中",
		"An airborne player spends a real move to cover a live hole")
	# 固定第二个测试占位，保持原始两孔与模板队列。伤害、复试和死亡均交给正式回合。
	var dragon: Node2D = ui.roster.place("dragon", monster_hole)
	if dragon == null:
		check(false, "Enemy blocker can occupy the second legal hole")
		return
	ui.roster.edit(dragon, "movement_power", 0)
	ui.roster.edit(dragon, "attack_power", 0)
	ui.roster.edit(dragon, "health", 2)
	var dragon_id: int = ui.roster.records[dragon].id
	var before := enemy_roster()
	var hp: int = ui.roster.records[hero].health
	await click_round_button()
	check(ui.roster.records[hero].health == hp - 1 and ui.roster.records[dragon].health == 1,
		"Player and enemy flyers each lose one real HP when they block emergence")
	check(births_since(before).is_empty(), "Two blocked holes create no enemies on the first attempt")
	check_population_limit()
	for cell in cells:
		check(waves.pending.get(cell) == holes[cell], "Blocked cell and underground enemy type persist into the next turn")
	await click_round_button()
	check(ui.roster.records[hero].health == hp - 2 and not enemy_roster().has(dragon_id),
		"Blocking the same holes again deals a second hit and removes the one-HP enemy")
	check(not births_since(before).has(monster_hole), "The attempt that kills its blocker does not also produce the underground enemy")
	check(waves.pending.get(monster_hole) == holes[monster_hole], "The lethal block retains its original underground reservation")
	check(waves.pending.get(player_hole) == holes[player_hole], "Surviving blocker keeps the original warning through round three")
	check_population_limit()
	var round_three := enemy_roster()
	await click_round_button()
	check(births_since(round_three).get(monster_hole) == holes[monster_hole], "The freed hole produces its original enemy on the following attempt")
	check(ui.roster.records[hero].health == hp - 3, "The occupied hole still deals its last scheduled block damage")
	check(phase.round_index == 4 and waves.pending.is_empty(), "Any still-blocked underground warnings are removed before the last player phase")
	completed += 1

func empty_opening() -> void:
	await make_editor(0)
	check(editor.interaction.roster.records.is_empty() and editor.capture_level().enabled_party().size() == 1, "Empty-enemy draft keeps player only in deployment list")
	await start_preview()
	var opening := enemy_roster()
	check(opening.size() == 3, "A blank enemy roster gets three opening enemies during preview deployment")
	for unit in opening.values():
		check(ui.roster.records[unit].template in ENEMY_TYPES, "Opening uses the current three active enemy templates")
	await finish_deployment()
	check(waves.pending.size() == 2 and enemy_roster().size() == 3, "A normal three-enemy opening previews two new holes on turn one")
	for unit in opening.values():
		check(Board.from_world(unit.position) != ui.roster.records[unit].spawn_cell or phase.intentions.has(unit),
			"Each auto-populated enemy acts when deployment ends")
	check_population_limit()
	editor.stop_playtest()
	await settle()
	check_draft("Auto-populated opening is not saved back into the level")
	completed += 1

func spawn_terrain_and_retries() -> void:
	await make_editor(1)
	await start_preview()
	for x in range(8):
		for y in range(8):
			world.state.set_cell(Vector2i(x,y), {"surface":"water"})
	var sand := Vector2i(5,2)
	var plain := Vector2i(5,3)
	var grass := Vector2i(6,4)
	world.state.set_cell(sand, {"surface":"sand","sand_dust":true})
	world.state.set_cell(plain, {"surface":"plain"})
	world.state.set_cell(grass, {"surface":"grass"})
	for cell in [Vector2i(7,0), Vector2i(7,1), Vector2i(6,0)]:
		world.state.set_cell(cell, {"surface":"plain"})
	await finish_deployment()
	check(waves.pending.size() == 3 and waves.pending.has(sand) and waves.pending.has(plain) and waves.pending.has(grass),
		"Adjacent legal cells and dusty sand are accepted, turn zero uses zone grass before another column")
	check(world.state.get_cell(grass).surface == "plain", "The chosen grass tile is cleared only in the playtest copy")
	world.state.set_cell(sand, {"surface":"water"})
	world.state.set_cell(plain, {"surface":"pit"})
	world.state.set_cell(sand, {"surface":"plain"})
	check(waves.pending.size() == 1 and waves.pending.has(grass), "Water and pit permanently cancel a queued hole even after the surface is restored")
	var template: String = waves.pending[grass]
	world.state.set_cell(grass, {"obstacle":"rock"})
	await waves.emerge()
	check(world.state.terrain_health(grass) == 1 and waves.pending.get(grass) == template, "A new rock takes one damage and holds the original reservation")
	await waves.emerge()
	check(world.state.terrain_kind(grass).is_empty() and waves.pending.has(grass) and ui.roster.unit_at(grass) == null, "Breaking the obstruction spends this emergence attempt")
	await waves.emerge()
	check(waves.pending.is_empty() and ui.roster.records[ui.roster.unit_at(grass)].template == template, "The original underground enemy emerges once the rock is gone")
	world.state.set_cell(sand, {"surface":"grass"})
	waves.plan(2)
	var sites: Array = waves.pending.keys()
	check(sites.size() == 3 and Vector2i(7,0) in sites and Vector2i(7,1) in sites and sites.back() == Vector2i(6,0),
		"After turn zero, leave grass intact and exhaust the rightmost viable column before the next")
	for cell in sites:
		world.state.set_cell(cell, {"surface":"water"})
	waves.plan(2)
	check(waves.pending.is_empty(), "A full board with no legal site finishes without an invalid reservation")
	check_draft("Terrain fallback and blocked emergence never alter the editor snapshot")
	completed += 1

func run() -> void:
	root.size = Vector2i(1280, 720)
	Engine.time_scale = 18
	create_timer(120.0, true, false, true).timeout.connect(func():
		push_error("Timed out in reinforcement integration test")
		quit(1)
	)
	await ordinary_emergence_and_final_round()
	if waves != null:
		await airborne_blockers()
		await empty_opening()
		await spawn_terrain_and_retries()
	check(completed == 4, "All playtest scenarios must reach their completion checks")
	print("Goblin reinforcement failures=", failures)
	quit(1 if failures else 0)
