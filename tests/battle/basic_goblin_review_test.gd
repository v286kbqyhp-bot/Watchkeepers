extends SceneTree
const Level = preload("res://levels/level_data.gd")
const Board = preload("res://battle/board/board_state.gd")
var scene
var ui
var world
var failures := 0
var folder := "res://../docs/art/battle/basic-goblin"
func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
	if not ok: failures += 1; push_error(label)
func setup(entries: Array[Dictionary], cells: Dictionary = {}, editor := false) -> void:
	if is_instance_valid(scene): scene.queue_free(); await process_frame
	var level := Level.new()
	level.units.assign(entries); level.cells = cells
	scene = load("res://level_editor/level_editor.tscn" if editor else "res://battle/battle_scene.tscn").instantiate()
	scene.level = level; root.add_child(scene)
	for i in range(4): await process_frame
	ui = scene.get_node("AttackInteraction"); world = scene.view.get_child(0)
	ui.set_process(false); ui.goblin_phase.set_process(false)
	for unit in ui.roster.records: unit.set_process(false)
func click(point: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT; event.pressed = true; event.position = point
	ui._input(event)
func unit_point(unit: Node2D) -> Vector2:
	for y in range(-45,-10):
		for x in range(-12,13):
			var p: Vector2 = unit.position+Vector2(x+0.5,y+0.5)
			if ui.roster.pick(p) == unit: return ui._screen_point(p)
	return ui._screen_point(unit.position)
func shot(name: String) -> void:
	ui.update_status_icons()
	await process_frame
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png(folder.path_join(name+".png"))
func drain(capture := false) -> void:
	var steps := 0
	while (ui.goblin_phase.busy or ui.combat.busy) and steps < 600:
		for unit in ui.roster.records.keys(): unit._process(0.05)
		await process_frame
		ui.goblin_phase.refresh_intents()
		if capture and steps in [0,4,9,14,19,24]: await shot("walk-%02d" % steps)
		steps += 1
	check(not ui.goblin_phase.busy and not ui.combat.busy,"Visible phase completes")
func run() -> void:
	root.size = Vector2i(1280,720)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var walls := {}
	for x in range(8):
		walls[Vector2i(x,0)] = {"obstacle":"rock"}
		walls[Vector2i(x,2)] = {"obstacle":"rock"}
	await setup([{"template":"elf","cell":Vector2i(1,1)},{"template":"goblin_raider","cell":Vector2i(2,1)}],walls)
	var original_actor: Node2D = ui.actor
	var enemy: Node2D = ui.enemy
	var original_position: Vector2 = enemy.position
	click(unit_point(enemy))
	check(ui.observed_enemy == enemy and ui.enemy_move_overlay.visible and not ui.selected,"Empty selection click shows enemy range without player control")
	check(Vector2i(0,1) in ui.enemy_move_overlay.cells,"Enemy range passes through player's tile")
	check(Vector2i(1,1) not in ui.enemy_move_overlay.cells,"Enemy cannot end move on occupied player tile")
	check(Vector2i(5,1) in ui.enemy_move_overlay.cells and Vector2i(6,1) not in ui.enemy_move_overlay.cells,"Range uses three-step movement budget")
	await shot("enemy-range")
	click(ui._screen_point(Board.to_world(Vector2(5,1))))
	check(enemy.position == original_position and ui.actor == original_actor and not ui.selected,"Clicking enemy range never moves it or changes controllable actor")
	ui.show_enemy_movement_range(enemy)
	click(unit_point(ui.actor))
	check(ui.selected and not ui.enemy_move_overlay.visible,"Selecting player closes read-only monster range")
	check(Vector2i(3,1) not in ui.reachable,"Monster blocks player's movement corridor")
	await setup([{"template":"elf","cell":Vector2i(1,5)},{"template":"goblin_raider","cell":Vector2i(3,3)}])
	click(unit_point(ui.enemy))
	await shot("enemy-range-open")
	await setup([{"template":"elf","cell":Vector2i(6,5)},{"template":"goblin_raider","cell":Vector2i(1,3)}],{Vector2i(5,3):{"collector":true}},true)
	check(scene.enemy_plan_button != null and scene.enemy_resolve_button.disabled,"GM exposes two-phase basic enemy test")
	enemy = ui.enemy
	check(enemy.clips.has("walk"),"Existing goblin walk source is integrated")
	scene.enemy_plan_button.pressed.emit()
	check(ui.goblin_phase.busy and enemy.anim_state == "walk" and enemy._active_clip_name() == "walk","Planning plays actual walk atlas")
	await drain(true)
	check(ui.goblin_phase.phase == "telegraph" and Board.from_world(enemy.position) == Vector2i(4,3),"Basic enemy walks up to collector")
	check(not scene.enemy_resolve_button.disabled and world.state.terrain_health(Vector2i(5,3)) == 1,"Waits for explicit attack resolution")
	ui._refresh_collector_health_rows(Vector2(12,12),true)
	check(ui.collector_health_rows[Vector2i(5,3)].visible,"Collector health appears under real enemy attack preview")
	await shot("collector-telegraph")
	scene.enemy_resolve_button.pressed.emit()
	check(enemy.clip_name == "sword" and world.state.terrain_health(Vector2i(5,3)) == 1,"Basic attack uses existing sword windup before damage")
	await drain()
	for i in range(3): await process_frame
	check(world.state.terrain_health(Vector2i(5,3)) == 0 and world.collectors[Vector2i(5,3)].visual_state == "destroyed","One HP collector switches to existing wreck visual on hit")
	check(Board.from_world(enemy.position) == Vector2i(4,3),"Basic attack does not move attacker")
	await shot("collector-destroyed")
	for direction in [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]:
		var origin := Vector2i(3,4)
		enemy.position = Board.to_world(Vector2(origin+direction))
		var path: Array[Vector2i] = [origin,origin+direction]
		enemy.walk_along_cells(path)
		enemy._process(0.2)
		check(enemy.sprite.texture.resource_path.contains("goblin_walk"),"Four directions use actual walk atlas")
		await shot("walk-direction-%d-%d" % [direction.x,direction.y])
		enemy._process(2.0)
		check(enemy.anim_state == "idle" and enemy._active_clip_name() != "walk","Walking returns to stand pose")
	await setup([{"template":"elf","cell":Vector2i(2,5),"weapon":"weapon_bow","attack_power":1}],{Vector2i(2,3):{"collector":true}})
	var collector: Node2D = world.collectors[Vector2i(2,3)]
	collector.set_process(false)
	var point := Vector2.ZERO
	var rect: Rect2 = collector.sprite.get_rect()
	for y in range(int(rect.position.y),int(rect.end.y)):
		for x in range(int(rect.position.x),int(rect.end.x)):
			var p := Vector2(x+.5,y+.5)
			if collector.sprite.is_pixel_opaque(p): point = ui._screen_point(collector.sprite.to_global(p)); break
		if point != Vector2.ZERO: break
	ui.selected = true; ui.begin_attack()
	check(ui._attack_cell_at(point) == Vector2i(2,3) and Board.from_world(ui._world_point(point)) != Vector2i(2,3),"Collector upper body targets its actual tile")
	click(point)
	check(ui.combat.pending.get("aim") == Vector2i(2,3),"Actual building-body click commits correct target")
	ui.actor._process(3.61)
	check(world.state.terrain_health(Vector2i(2,3)) == 0,"Player hit destroys one HP collector")
	ui.actor._process(2.0)
	await drain()
	for i in range(3): await process_frame
	check(collector.visual_state == "destroyed","Player and enemy attacks share terrain damage presentation")
	await shot("player-hit-collector")
	print("Basic goblin review failures=%d" % failures)
	quit(1 if failures else 0)
