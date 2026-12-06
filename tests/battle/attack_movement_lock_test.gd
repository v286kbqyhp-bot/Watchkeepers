extends SceneTree
const Level = preload("res://levels/level_data.gd")
const Board = preload("res://battle/board/board_state.gd")
var failures := 0
var ui
func _initialize() -> void: run.call_deferred()
func check(value: bool, label: String) -> void:
	if not value:
		failures += 1
		push_error(label)
func click(cell: Vector2i, button := MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	event.position = ui._screen_point(Board.to_world(Vector2(cell)))
	ui._input(event)
func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event, true)
func run() -> void:
	root.size = Vector2i(1280,720)
	var level := Level.new()
	level.units.assign([
		{"template":"elf","cell":Vector2i(2,2)},
		{"template":"elf","cell":Vector2i(4,4)},
		{"template":"goblin_raider","cell":Vector2i(3,2)}])
	var scene = load("res://battle/battle_scene.tscn").instantiate()
	scene.level = level
	root.add_child(scene)
	for i in range(4): await process_frame
	ui = scene.get_node("AttackInteraction")
	ui.set_process(false)
	ui.selected = true
	var first: Node2D = ui.actor
	var second: Node2D = ui.roster.unit_at(Vector2i(4,4))
	ui.begin_attack()
	key(KEY_ESCAPE)
	check(ui.turn_hud.settings_overlay.visible and ui.targeting, "Escape opens settings over aiming")
	key(KEY_ESCAPE)
	check(not ui.turn_hud.settings_overlay.visible and ui.targeting and ui.moves_left == 1, "Returning from settings preserves aim and movement")
	click(Vector2i(2,3),MOUSE_BUTTON_RIGHT)
	check(ui.moves_left == 1 and not ui._movement_locked_after_attack(),"Right-click cancel preserves movement")
	ui.begin_attack()
	click(Vector2i(6,2))
	check(ui.moves_left == 1 and not ui._movement_locked_after_attack() and ui.combat.can_attack(first),"Invalid targeting and cancellations preserve the move and attack")
	for weapon in ui.WeaponTargeting.IDS:
		ui.reset_actions()
		ui.selected = true
		ui.set_weapon(weapon)
		ui.begin_attack()
		click(Vector2i(4,2) if weapon == "weapon_staff" else Vector2i(3,2))
		check(ui.moves_left == 0 and ui.reachable.is_empty(),"Confirmed %s consumes remaining movement" % weapon)
		check(not ui.move_overlay.visible and not ui.move_ghost.visible,"Attack immediately removes movement visuals")
		var before: Vector2 = ui.actor.position
		click(Vector2i(2,3))
		check(ui.actor.position == before,"Post-attack board click cannot move actor")
		ui.selected = true
		ui.begin_attack()
		ui.cancel_attack()
		check(ui.moves_left == 0 and ui.reachable.is_empty(),"Reopening and canceling aim cannot unlock movement")
		while ui.combat.busy: await process_frame
		check(ui.combat.attack_block_reason(first) == &"spent" and not ui.combat.start(first, Vector2i(3,2)), "Completing a %s attack cannot refund its turn" % weapon)
	# 攻击尚未播完时，Z 不可跳过它去撤回此前移动。
	ui.reset_actions()
	ui.selected = true
	ui.set_weapon("weapon_sword")
	click(Vector2i(2,3))
	check(ui.source_cell == Vector2i(2,3) and ui.action_history.size() == 1,"Normal movement records undo before attack")
	while ui.actor.anim_state == "walk": await process_frame
	ui.begin_attack()
	click(Vector2i(2,4)) # 有效空格攻击同样消耗行动，避开(4,4)角色上半身覆盖的(3,3)。
	key(KEY_Z)
	check(ui.source_cell == Vector2i(2,3) and ui.moves_left == 0 and ui.action_history.is_empty(),"Undo cannot skip an attack in progress to restore earlier movement")
	while ui.combat.busy: await process_frame
	# 每个角色独立，切换、重选、改武器或调试预算不能解除攻击锁。
	ui.roster.activate(second)
	check(ui.moves_left == 1 and not ui.reachable.is_empty(),"Other character keeps its movement")
	ui.roster.activate(first)
	check(ui.moves_left == 0 and ui.reachable.is_empty(),"Returning to attacker retains lock")
	ui.selected = true
	ui.set_weapon("weapon_bow")
	ui.roster.edit(first,"moves_left",3)
	check(ui.moves_left == 0 and ui.reachable.is_empty(),"Changing weapon or movement count cannot bypass attack lock")
	ui.deselect_actor()
	click(ui.source_cell)
	check(ui.selected and ui.actor == first and ui.action_notice.visible and ui.moves_left == 0 and ui.reachable.is_empty(),"Clicking the spent attacker selects it without restoring movement")
	var terrain = ui.host.view.get_child(0).state
	terrain.set_cell(ui.source_cell, {"surface":"pit"})
	click(ui.source_cell)
	check(ui.selected and ui.unit_tooltip.acted_label.is_visible_in_tree() and ui.action_notice.text == "本回合已行动" and not ui.targeting, "A spent player in a pit still has a readable dossier and a locked attack")
	terrain.set_cell(ui.source_cell, {"surface":"plain"})
	var saved: Array[Dictionary] = ui.roster.serialize_entries()
	check(not saved[0].has("movement_locked_after_attack") and not saved[0].has("last_attack_round"),"Runtime action locks are not serialized into authored level")
	check(not ui.combat.can_attack(first) and ui.combat.can_attack(second),"Switching weapons, trying undo and reselecting do not refund an attack")
	ui.reset_actions()
	check(ui.moves_left == 1 and not ui.reachable.is_empty(),"Explicit GM action reset unlocks movement")
	check(ui.combat.can_attack(first),"Explicit GM action reset restores the attack")
	ui.selected = true
	click(Vector2i(2,3))
	key(KEY_Z)
	check(ui.source_cell == Vector2i(2,2) and ui.moves_left == 1,"Undo still works before an attack")
	print("Attack movement lock failures=",failures)
	quit(1 if failures else 0)
