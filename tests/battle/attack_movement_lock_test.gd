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
	ui._input(event)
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
	check(ui.moves_left == 1 and not ui.reachable.is_empty(),"Escape from aim preserves movement")
	ui.begin_attack()
	click(Vector2i(2,3),MOUSE_BUTTON_RIGHT)
	check(ui.moves_left == 1 and not ui._movement_locked_after_attack(),"Right-click cancel preserves movement")
	ui.begin_attack()
	click(Vector2i(6,2))
	check(ui.moves_left == 1 and not ui._movement_locked_after_attack(),"Invalid target does not consume movement")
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
	# 先移动再攻击后，Z 不可回到攻击前的位置或恢复移动次数。
	ui.reset_actions()
	ui.selected = true
	ui.set_weapon("weapon_sword")
	click(Vector2i(2,3))
	check(ui.source_cell == Vector2i(2,3) and ui.action_history.size() == 1,"Normal movement records undo before attack")
	while ui.actor.anim_state == "walk": await process_frame
	ui.begin_attack()
	click(Vector2i(2,4)) # 有效空格攻击同样消耗行动，避开(4,4)角色上半身覆盖的(3,3)。
	key(KEY_Z)
	check(ui.source_cell == Vector2i(2,3) and ui.moves_left == 0 and ui.action_history.is_empty(),"Attack prevents undo of earlier movement")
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
	check(ui.selected and ui.moves_left == 0 and ui.reachable.is_empty(),"Reselecting attacker does not restore movement")
	var saved: Array[Dictionary] = ui.roster.serialize_entries()
	check(not saved[0].has("movement_locked_after_attack"),"Runtime action lock is not serialized into authored level")
	ui.reset_actions()
	check(ui.moves_left == 1 and not ui.reachable.is_empty(),"Explicit GM action reset unlocks movement")
	ui.selected = true
	click(Vector2i(2,3))
	key(KEY_Z)
	check(ui.source_cell == Vector2i(2,2) and ui.moves_left == 1,"Undo still works before an attack")
	print("Attack movement lock failures=",failures)
	quit(1 if failures else 0)
