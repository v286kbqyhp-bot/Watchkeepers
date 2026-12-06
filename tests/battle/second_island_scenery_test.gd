extends SceneTree
## Graphics required. SECOND_SCENERY_CAPTURE_DIR and SECOND_SCENERY_FILM_DIR are optional.
const Board = preload("res://battle/board/board_state.gd")
const Camp = preload("res://camp/camp_scene.tscn")
const Editor = preload("res://level_editor/level_editor.tscn")
const Second = preload("res://levels/first_island/02.tres")
const Layer := ^"Ground/LevelBackdrop"
const River := ^"Ground/LevelBackdrop/ExteriorRiver"
var out := OS.get_environment("SECOND_SCENERY_CAPTURE_DIR")
var film := OS.get_environment("SECOND_SCENERY_FILM_DIR")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func frames(count: int) -> void:
	for i in count: await process_frame

func snapshot(view: Viewport) -> Image:
	RenderingServer.force_draw(false)
	return view.get_texture().get_image()

func capture(folder: String, filename: String) -> void:
	if not folder.is_empty():
		check(snapshot(root).save_png(folder.path_join(filename + ".png")) == OK, "存图 " + filename)

func verify_river(battle: Control) -> void:
	var view: SubViewport = battle.view
	var world = view.get_child(0)
	var river: Sprite2D = world.get_node(River)
	var field := river.texture.get_image()
	for flower: Sprite2D in world.ground.get_node("ExteriorFlowers").get_children():
		var root_pixel := Vector2i(river.to_local(flower.global_position) + river.texture.get_size() * .5)
		check(field.get_pixelv(root_pixel).r < .5, "战场原有花丛扎根在河岸")
	var mat: ShaderMaterial = river.material
	var initial: float = mat.get_shader_parameter("clock")
	await frames(18)
	var now: float = mat.get_shader_parameter("clock")
	check(now > initial, "战斗帧推进盘外流水")
	# All three draws happen in one simulation frame. Only the exterior water varies.
	var normal := snapshot(view)
	river.hide()
	var dry := snapshot(view)
	river.show()
	mat.set_shader_parameter("clock", now + 1.)
	var later := snapshot(view)
	mat.set_shader_parameter("clock", now)
	var to_world := view.canvas_transform.affine_inverse()
	var board_pixels := 0
	var board_changes := 0
	var upper_left := 0
	var lower_right := 0
	var moving := 0
	for y in normal.get_height():
		for x in normal.get_width():
			var p := to_world * Vector2(x + .5, y + .5)
			var shaded := normal.get_pixel(x, y)
			var changed := shaded != dry.get_pixel(x, y)
			if Board.inside(Board.from_world(p)):
				board_pixels += 1
				if changed or shaded != later.get_pixel(x, y): board_changes += 1
			elif changed and shaded.b > shaded.r + .06:
				if p.x < Board.CENTER.x and p.y < Board.CENTER.y: upper_left += 1
				if p.x > Board.CENTER.x and p.y > Board.CENTER.y: lower_right += 1
				if shaded != later.get_pixel(x, y): moving += 1
	check(board_pixels >= 55000 and board_changes == 0, "开关盘外河与推进水流后，棋盘像素完全一致")
	check(upper_left > 140 and lower_right > 350 and moving > 350, "左上和右下均有实际水面像素，河纹随时间流动")
	print("River GPU: board=", board_pixels, " board changes=", board_changes,
			" upper-left=", upper_left, " lower-right=", lower_right, " moving=", moving)

func run() -> void:
	for folder: String in [out, film]:
		if not folder.is_empty(): DirAccess.make_dir_recursive_absolute(folder)
	root.size = Vector2i(1280, 720)
	var camp := Camp.instantiate()
	root.add_child(camp)
	camp.campaign.index = 1
	check(camp.attempt_depart() == OK, "营地出征第二关")
	await frames(72)
	var battle: Control = camp.active_subscene
	var world = battle.view.get_child(0)
	check(world.state.cells == Second.create_board().cells and world.water_cells.is_empty(), "第二关使用作者原有旱地和障碍")
	check(world.get_node(Layer).texture == Second.backdrop and world.has_node(River), "正式战场载入本关林地与盘外河")
	var ui = battle.get_node("AttackInteraction")
	ui.goblin_phase.rng.seed = 5032
	check(ui.deployment.units.size() == 1 and ui.deployment.reserves.size() == 2, "艾琳开场，两位队友待增援")
	check(ui.deployment.place(Vector2i(3, 2)), "艾琳可以部署到 D3")
	await ui.deployment.finish()
	await frames(40)
	check(ui.goblin_phase.phase == "telegraph", "开放第一个玩家回合")
	capture(out, "second-mission")
	await verify_river(battle)
	if not film.is_empty():
		for frame in 36:
			capture(film, "%03d" % frame)
			await frames(5)
	root.size = Vector2i(800, 500)
	await frames(20)
	capture(out, "second-mission-800")
	for y in Board.SIDE:
		for x in Board.SIDE:
			var p: Vector2 = ui._screen_point(Board.to_world(Vector2(x, y)))
			check(Rect2(Vector2.ZERO, battle.size).has_point(p) and Board.from_world(ui._world_point(p)) == Vector2i(x, y), "小窗格心点选")
	battle.restart_level()
	await frames(35)
	check(battle.view.get_child(0).has_node(River) and battle.get_node("AttackInteraction").is_deploying(), "重置后继续使用本关河岸")
	camp.free()
	await frames(4)

	root.size = Vector2i(1280, 720)
	var editor := Editor.instantiate()
	root.add_child(editor)
	check(editor.load_level_file(Second.resource_path), "编辑器打开第二关")
	var draft = editor.view.get_child(0)
	check(draft.has_node(River), "打开关卡时显示盘外河")
	var painted := Vector2i(0, 1)
	draft.state.set_cell(painted, {"surface": "water"})
	editor.playtest()
	await frames(72)
	var play: Control = editor.playtest_scene
	var live = play.view.get_child(0)
	check(live.water_cells == [painted] and live.has_node(River), "试玩时只有作者画的格子属于战斗水面")
	var at := Vector2i(play.view.canvas_transform * Board.to_world(painted))
	var wet := snapshot(play.view).get_pixelv(at)
	check(wet.b > wet.r + .05 and wet.g > wet.r, "编辑器绘入的水格仍渲染原水色")
	live.get_node(River).hide()
	check(snapshot(play.view).get_pixelv(at) == wet, "盘外河独立于草稿的新水格")
	editor.stop_playtest()
	await frames(60)
	check(draft.state.surface_cells("water") == [painted] and Second.create_board().surface_cells("water").is_empty(), "返回保留草稿并隔离正式关卡")
	check(editor.load_level_file("res://levels/first_island/01.tres") and not editor.view.get_child(0).has_node(River), "第一关保留本关旱地布景")
	editor.free()
	await frames(5)
	print("Second mission scenery failures=", failures)
	quit(1 if failures else 0)
