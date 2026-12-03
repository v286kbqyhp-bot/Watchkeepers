extends SceneTree
const Level = preload("res://levels/level_data.gd")
const Board = preload("res://battle/board/board_state.gd")
var failures := 0
var scene
var ui
var world
var folder := "res://../docs/art/battle/enemy-intent-visibility"
func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
	if not ok: failures += 1; push_error(label)
func capture(name: String) -> Image:
	ui.update_status_icons()
	ui._refresh_collector_health_rows(Vector2.ZERO,true)
	ui._update_end_turn_button()
	ui.queue_redraw()
	world.attack_intent.queue_redraw()
	await process_frame
	RenderingServer.force_draw(false)
	var result: Image = root.get_texture().get_image()
	if not name.is_empty(): result.save_png(folder.path_join(name+".png"))
	return result
func run() -> void:
	root.size = Vector2i(1280,720)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var level := Level.new()
	level.units.assign([{"template":"elf","cell":Vector2i(3,3)}, {"template":"elf","cell":Vector2i(1,4)},
		{"template":"goblin_raider","cell":Vector2i(3,4),"movement_power":0},
		{"template":"goblin_raider","cell":Vector2i(4,3),"movement_power":0},
		{"template":"goblin_raider","cell":Vector2i(4,4),"movement_power":0}])
	level.cells = {Vector2i(3,3):{"surface":"water"},Vector2i(3,2):{"surface":"water"},Vector2i(2,3):{"surface":"water"},Vector2i(5,4):{"collector":true},Vector2i(2,4):{"obstacle":"rock"}}
	scene = load("res://battle/battle_scene.tscn").instantiate()
	scene.level = level
	root.add_child(scene)
	for i in range(4): await process_frame
	ui = scene.get_node("AttackInteraction")
	world = scene.view.get_child(0)
	ui.set_process(false)
	ui.goblin_phase.set_process(false)
	world.attack_intent.set_process(false)
	await ui.goblin_phase.plan()
	var previews: Array = ui.enemy_attack_previews()
	check(previews.size() == 3,"Every committed attacker has its own arrow, including shared target")
	check(world.attack_intent.runtime_cells.size() == 2,"Target floor cells are deduplicated but attackers are not")
	ui.unit_hover_mouse_inside = false
	check(ui.enemy_attack_previews().size() == 3 and not ui.selected,"Intent remains without hover or selection")
	for dimensions in [Vector2i(1280,720),Vector2i(800,600)]:
		root.size = dimensions
		for i in range(4): await process_frame
		ui.goblin_phase.phase = "ready"
		var without := await capture("")
		ui.goblin_phase.phase = "telegraph"
		world.attack_intent.pulse_time = 0.0
		var with_arrows := await capture("arrows-%d" % dimensions.x)
		for preview in ui.enemy_attack_previews():
			var curve: PackedVector2Array = preview.curve
			var mid: Vector2 = ui._curve(curve[0],curve[1],curve[2],.5)
			var area := Rect2i(Vector2i(mid)-Vector2i(22,22),Vector2i(44,44)).intersection(Rect2i(Vector2i.ZERO,dimensions))
			var red_pixels := 0
			for y in range(area.position.y,area.end.y):
				for x in range(area.position.x,area.end.x):
					var before := without.get_pixel(x,y)
					var after := with_arrows.get_pixel(x,y)
					if after.r > .75 and after.g < .35 and after.r-before.r > .12: red_pixels += 1
			check(red_pixels > 30,"Visible GPU arrow body for each attacker at %d" % dimensions.x)
		world.attack_intent.pulse_time = .9
		await capture("pulse-high-%d" % dimensions.x)
	# 原目标走开，预告仍攻击原格；敌人被推动后按同一方向平移。
	var enemy: Node2D = ui.roster.unit_at(Vector2i(3,4))
	ui.actor.position = Board.to_world(Vector2(1,2))
	enemy.set_facing_dir(Vector2i.RIGHT)
	var intent: Dictionary = ui.goblin_phase.intentions[enemy]
	check(intent.direction == Vector2i.UP,"Locked north direction ignores reaction facing")
	var match_preview: Dictionary = {}
	for preview in ui.enemy_attack_previews():
		if preview.unit == enemy: match_preview = preview
	check(match_preview.aim == Vector2i(3,3),"Does not track moved player")
	enemy.position = Board.to_world(Vector2(4,5))
	ui.goblin_phase.refresh_intents()
	for preview in ui.enemy_attack_previews():
		if preview.unit == enemy: match_preview = preview
	check(match_preview.origin == Vector2i(4,5) and match_preview.aim == Vector2i(4,4),"Arrow translates with pushed attacker")
	world.state.set_cell(Vector2i(4,5),{"surface":"sand","sand_dust":true})
	ui.goblin_phase.refresh_intents()
	check(ui.enemy_attack_previews().size() == 2,"Cancelled intent immediately loses arrow")
	var other: Node2D = ui.roster.unit_at(Vector2i(4,3))
	ui.roster.records[other].health = 0
	check(ui.enemy_attack_previews().size() == 1,"Dead attacker has no stale arrow")
	ui.goblin_phase.phase = "resolving"
	check(ui.enemy_attack_previews().is_empty(),"Preview does not linger during resolution")
	print("Enemy intent visibility failures=",failures)
	quit(1 if failures else 0)
