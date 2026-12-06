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

# 比较同一块棋盘从底色到实心纸带的 RGB 差值。红格、单位与水面取同一帧。
func ribbon_strength(frame: Image, clear: Image, solid: Image, center: Vector2) -> float:
	var area := Rect2i(Vector2i(center) - Vector2i(6,6),Vector2i(13,13)).intersection(Rect2i(Vector2i.ZERO,frame.get_size()))
	var strength := 0.0
	var reference := 0.0
	for y in range(area.position.y,area.end.y):
		for x in range(area.position.x,area.end.x):
			var base := clear.get_pixel(x,y)
			var full := solid.get_pixel(x,y)
			var difference := absf(full.r-base.r) + absf(full.g-base.g) + absf(full.b-base.b)
			if difference < .15: continue
			var pixel := frame.get_pixel(x,y)
			strength += absf(pixel.r-base.r) + absf(pixel.g-base.g) + absf(pixel.b-base.b)
			reference += difference
	return strength / reference if reference > 1.0 else -1.0

func check_ribbon_motion(dimensions: Vector2i) -> void:
	world.attack_intent.pulse_time = 0.0
	world.attack_intent.queue_redraw()
	RenderingServer.force_draw(false)
	var live_world: Texture2D = scene.display.texture
	scene.display.texture = ImageTexture.create_from_image(scene.view.get_texture().get_image())
	var previews: Array = ui.enemy_attack_previews()
	ui.goblin_phase.phase = "ready"
	var clear := await capture("")
	var draw_solid := func():
		for preview in previews: ui._draw_curve_ribbon(preview.curve, Vector3(0,1,1))
	ui.draw.connect(draw_solid)
	var solid := await capture("")
	ui.draw.disconnect(draw_solid)
	ui.goblin_phase.phase = "telegraph"
	ui.enemy_ribbon_clock = 0.8
	var guide := await capture("ribbon-guide-%d" % dimensions.x)
	ui.enemy_ribbon_clock = ui.RIBBON_GROW_START
	ui._process(.225)
	check(is_equal_approx(ui._locked_ribbon_span(ui.enemy_ribbon_clock).y,.5) and not ui.selected and not ui.over_enemy, "The enemy arrow reaches its midpoint in 225 ms without selection or hover")
	var growing := await capture("ribbon-growing-%d" % dimensions.x)
	ui._process(.225)
	check(is_equal_approx(ui._locked_ribbon_span(ui.enemy_ribbon_clock).y,1.0), "The enemy arrow reaches its target in 450 ms")
	var full := await capture("arrows-%d" % dimensions.x)
	ui._process(.95) # 1.30 + .95 跨过 1.60 秒的周期，落在整体淡出中段 .65。
	var fading := await capture("")
	for preview in previews:
		var curve: PackedVector2Array = preview.curve
		var mid: Vector2 = ui._curve(curve[0],curve[1],curve[2],.5)
		var quiet := ribbon_strength(guide,clear,solid,mid)
		var peak := ribbon_strength(full,clear,solid,mid)
		var fade := ribbon_strength(fading,clear,solid,mid)
		check(quiet > .05 and quiet < .50 and peak > quiet + .15 and peak < .96, "Each ribbon stays readable and translucent at %s (%.2f/%.2f)" % [dimensions,quiet,peak])
		check(fade > quiet + .05 and fade < peak - .04, "The full arrow fades gradually, including its highlight")
		if preview.origin == Vector2i(4,4): # 射手指向远处采集器，另外两个近战敌人共用目标。
			var lane_center: Vector2 = ui._screen_point(Board.to_world(Vector2(5,4)) + Vector2(0,-9))
			check(preview.aim == Vector2i(6,4) and ribbon_strength(full,clear,solid,lane_center) > .3, "The rendered bow shaft crosses the intervening tile along the firing lane")
			var near_tail: Vector2 = ui._curve(curve[0],curve[1],curve[2],.16)
			var near_tip: Vector2 = ui._curve(curve[0],curve[1],curve[2],.86)
			check(ribbon_strength(growing,clear,solid,near_tail) > ribbon_strength(guide,clear,solid,near_tail) + .2, "Bright ribbon grows from its fixed tail")
			check(absf(ribbon_strength(growing,clear,solid,near_tip) - ribbon_strength(guide,clear,solid,near_tip)) < .04, "The far end shows only its guide before the bright tip arrives")
	scene.display.texture = live_world
	world.attack_intent.pulse_time = .9
	await capture("pulse-high-%d" % dimensions.x)

func run() -> void:
	# 像素采样使用实际窗口坐标，避免项目 1280 逻辑画布在小窗口中额外缩放。
	root.content_scale_size = Vector2i.ZERO
	root.size = Vector2i(1280,720)
	if OS.has_environment("ENEMY_INTENT_CAPTURE_DIR"): folder = OS.get_environment("ENEMY_INTENT_CAPTURE_DIR")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var level := Level.new()
	level.units.assign([{"template":"elf","cell":Vector2i(3,3)}, {"template":"elf","cell":Vector2i(1,4)},
		{"template":"goblin_raider","cell":Vector2i(3,4),"movement_power":0},
		{"template":"goblin_raider","cell":Vector2i(4,3),"movement_power":0},
		{"template":"goblin_archer","cell":Vector2i(4,4),"movement_power":0}])
	level.cells = {Vector2i(3,3):{"surface":"water"},Vector2i(3,2):{"surface":"water"},Vector2i(2,3):{"surface":"water"},Vector2i(6,4):{"collector":true},Vector2i(2,4):{"obstacle":"rock"}}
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
	check(is_equal_approx(ui.enemy_ribbon_clock,ui.RIBBON_GROW_START), "A newly announced round starts at the beginning of the sweep")
	var previews: Array = ui.enemy_attack_previews()
	check(previews.size() == 3,"Every committed attacker has its own arrow, including shared target")
	check(world.attack_intent.runtime_cells.size() == 2,"Target floor cells are deduplicated but attackers are not")
	ui.unit_hover_mouse_inside = false
	check(ui.enemy_attack_previews().size() == 3 and not ui.selected,"Intent remains without hover or selection")
	for dimensions in [Vector2i(1280,720),Vector2i(800,600)]:
		root.size = dimensions
		for i in range(4): await process_frame
		await check_ribbon_motion(dimensions)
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
	ui.goblin_phase.phase = "round_complete"
	await ui.goblin_phase.start_next_round()
	check(ui.goblin_phase.round_index == 2 and is_equal_approx(ui.enemy_ribbon_clock,ui.RIBBON_GROW_START), "The next real planning phase restarts the visible sweep")
	print("Enemy intent visibility failures=",failures)
	quit(1 if failures else 0)
