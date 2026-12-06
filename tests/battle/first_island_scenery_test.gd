extends SceneTree
## Run with graphics. Optional FIRST_SCENERY_CAPTURE_DIR saves the real game windows.
const Camp = preload("res://camp/camp_scene.tscn")
const Editor = preload("res://level_editor/level_editor.tscn")
const Board = preload("res://battle/board/board_state.gd")
const First = preload("res://levels/first_island/01.tres")
const GroundShader = preload("res://battle/terrain/sand/ground_sand.gdshader")
const Backdrop = preload("res://battle/art/scenery/first_island_01.png")
const PLACEMENT := Vector2i(1, 2)
const LAYER := ^"Ground/LevelBackdrop"
var out := OS.get_environment("FIRST_SCENERY_CAPTURE_DIR")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func frames(count: int) -> void:
	for i in count: await process_frame

func capture(name_: String) -> void:
	if out.is_empty(): return
	RenderingServer.force_draw(false)
	check(root.get_texture().get_image().save_png(out.path_join(name_ + ".png")) == OK, "保存 " + name_)

func click(point: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	root.push_input(motion, true)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.global_position = point
		event.button_index = button
		event.pressed = down
		root.push_input(event, true)
		await frames(5)

func verify_draw(battle: Control, compare: bool) -> void:
	var world = battle.view.get_child(0)
	var backdrop: Sprite2D = world.get_node(LAYER)
	check(backdrop.texture == Backdrop and backdrop.position == Board.CENTER, "第一关加载本关布景并对齐格心")
	check(world.ground.get_node("ContinuousGround").material.shader == GroundShader, "沿用原地表与水面着色器")
	var saved := First.create_board()
	check(world.state.cells == saved.cells and world.state.chests == saved.chests, "实战格子、阻挡与宝箱等同于关卡源数据")
	var ui := battle.get_node("AttackInteraction")
	for y in Board.SIDE:
		for x in Board.SIDE:
			var cell := Vector2i(x, y)
			var screen: Vector2 = ui._screen_point(Board.to_world(Vector2(cell)))
			check(Rect2(Vector2.ZERO, battle.size).has_point(screen) and Board.from_world(ui._world_point(screen)) == cell, "点选 " + str(cell))
	if not compare: return
	Engine.time_scale = .000001
	backdrop.hide()
	await frames(4)
	capture("before")
	var before: Image = battle.view.get_texture().get_image()
	backdrop.show()
	await frames(4)
	capture("first-mission")
	var after: Image = battle.view.get_texture().get_image()
	var in_shadow := 0
	var lit_ground := 0
	var dressed := 0
	for y in range(1, after.get_height() - 1, 3):
		for x in range(1, after.get_width() - 1, 3):
			var pixel := Vector2i(x, y)
			var original := before.get_pixelv(pixel)
			var painted := after.get_pixelv(pixel)
			var luma_before := original.get_luminance()
			var luma_after := painted.get_luminance()
			if Board.inside(Board.from_world(battle.view.canvas_transform.affine_inverse() * Vector2(pixel))):
				if luma_before > .24 and luma_after > .12 and luma_after < luma_before - .08: in_shadow += 1
				if luma_after > .30 and luma_after > luma_before + .012: lit_ground += 1
			elif absf(luma_after - luma_before) > .12:
				dressed += 1
	check(in_shadow > 100 and lit_ground > 400 and dressed > 600, "实拍可见林影、受光地表和外围物件")
	print("GPU samples: shaded=", in_shadow, " lit=", lit_ground, " exterior=", dressed)
	Engine.time_scale = 1

func run() -> void:
	if not out.is_empty(): DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1280, 720)
	var camp := Camp.instantiate()
	root.add_child(camp)
	await frames(5)
	check(camp.attempt_depart() == OK, "营地出征")
	await frames(72)
	var battle: Control = camp.active_subscene
	var ui := battle.get_node("AttackInteraction")
	ui.goblin_phase.rng.seed = 1601
	capture("deployment")
	check(ui.deployment.place(PLACEMENT), "艾琳部署到 B3")
	await ui.deployment.finish()
	await frames(40)
	check(ui.goblin_phase.round_index == 1 and not ui.is_deploying(), "进入首个玩家回合")
	await verify_draw(battle, true)
	root.size = Vector2i(800, 500)
	await frames(24)
	await verify_draw(battle, false)
	capture("first-mission-800")
	await click(ui._screen_point(Board.to_world(Vector2(PLACEMENT)) + Vector2.DOWN))
	await frames(20)
	check(ui.selected and ui.actor == ui.roster.unit_at(PLACEMENT), "小窗口实际点中艾琳")
	await click(ui.attack_button.get_global_rect().get_center())
	check(ui.targeting, "原圆钮仍可进入瞄准")
	await click(ui.attack_button.get_global_rect().get_center(), MOUSE_BUTTON_RIGHT)
	check(not ui.targeting, "右键取消瞄准")
	battle.restart_level()
	await frames(18)
	check(battle.view.get_child(0).has_node(LAYER) and battle.get_node("AttackInteraction").is_deploying(), "重置重新加载单份布景")
	camp.free()
	await frames(4)

	root.size = Vector2i(1280, 720)
	var editor := Editor.instantiate()
	root.add_child(editor)
	await frames(10)
	var draft = editor.view.get_child(0)
	check(draft.has_node(LAYER), "编辑器显示本关布景")
	capture("editor")
	# An author can still paint water using the real board. Work on the editor's copy.
	var cell := Vector2i(0, 3)
	draft.state.set_cell(cell, {"surface": "water"})
	await frames(5)
	editor.playtest()
	await frames(72)
	var play: Control = editor.playtest_scene
	var live = play.view.get_child(0)
	check(live.has_node(LAYER) and cell in live.state.surface_cells("water") and live.ground_material.get_shader_parameter("water_enabled"), "编辑器试玩保留新绘水格、原水面和本关布景")
	RenderingServer.force_draw(false)
	var at := Vector2i(play.view.canvas_transform * Board.to_world(Vector2(cell)))
	var water: Color = play.view.get_texture().get_image().get_pixelv(at)
	check(water.b > water.r + .06 and water.g > water.r, "新绘水格实际渲染为水")
	editor.stop_playtest()
	await frames(55)
	check(cell in draft.state.surface_cells("water") and cell not in First.create_board().surface_cells("water"), "试玩返回保留草稿，源关卡独立")
	check(editor.load_level_file("res://levels/first_island/02.tres"), "切换第二关")
	var next_backdrop: Sprite2D = editor.view.get_child(0).get_node_or_null(LAYER)
	check(next_backdrop != null and next_backdrop.texture == editor.level.backdrop and next_backdrop.texture != Backdrop, "切关替换成第二关自己的布景")
	editor.free()
	await frames(6)
	print("First mission scenery failures=", failures)
	quit(1 if failures else 0)
