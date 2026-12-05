extends SceneTree
## 原生像素检查：单格的两面崖壁、连片后的共边、原地洞以及地表复原。
const Board = preload("res://battle/board/board_state.gd")
const World = preload("res://battle/battle_world.gd")
const CENTER := Vector2i(3, 3)
const PIT := Vector2i(2, 6)
var failures := 0
var view: SubViewport
var world: Node2D

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func capture() -> Image:
	await process_frame
	await process_frame
	RenderingServer.force_draw(false)
	return view.get_texture().get_image()

func face_sample(frame: Image, cell: Vector2i, offset: int, depth: int) -> Color:
	var top := Board.to_world(cell) - Vector2.DOWN * Board.HALF_TILE.y
	var y := floori(top.y + absf(float(offset) + 0.5) * Board.SLOPE) + depth
	return frame.get_pixel(int(top.x) + offset, y)

func run() -> void:
	view = SubViewport.new()
	view.size = Vector2i(640, 400)
	view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	world = World.new()
	world.state = Board.new()
	world.state.deploying = false
	world.state.set_cell(PIT, {"surface": "pit"})
	view.add_child(world)
	world.set_process(false)
	world.ground.set_process(false)
	world.ground.set_boundary_active(false)
	var before := await capture()
	check(not world.chasm.visible and world.pits.visible, "完整地表上只有原地洞")

	world.state.set_cell(CENTER, {"surface": "chasm"})
	var single := await capture()
	var warm := face_sample(single, CENTER, 5, 4)
	var cool := face_sample(single, CENTER, -6, 4)
	var depth := face_sample(single, CENTER, 5, 20)
	check(warm.r8 > warm.b8 + 10 and cool.b8 > cool.r8, "单格断层两侧有不同的受光色")
	check(warm.r8 > depth.r8 + 18 and depth.r8 > 25, "崖壁向下逐层变暗且保留岩色")
	var rim_colors := {}
	for x in range(3, 20):
		rim_colors[face_sample(single, CENTER, x, 4).to_rgba32()] = true
	check(rim_colors.size() >= 5, "同一深度横跨岩壁能读到贴图细节")

	for y in range(2, 6):
		for x in range(2, 6):
			world.state.set_cell(Vector2i(x, y), {"surface": "chasm"})
	var merged := await capture()
	var dark := face_sample(merged, CENTER, 5, 4)
	check(warm.r8 > dark.r8 + 30 and dark.b8 > dark.r8, "地块连通后内部的原侧壁消失")
	var dimmest := 255
	var brightest := 0
	for y in range(194, 215):
		for x in range(313, 328):
			var pixel := merged.get_pixel(x, y)
			dimmest = mini(dimmest, pixel.b8)
			brightest = maxi(brightest, pixel.b8)
	check(dimmest > 14 and brightest < 74 and brightest - dimmest >= 4,
		"深处仍有纹理和暗部层次：%d–%d" % [dimmest, brightest])
	var old_rect := Rect2i(Vector2i(Board.to_world(PIT)) - Vector2i(12, 9), Vector2i(24, 18))
	check(before.get_region(old_rect).get_data() == merged.get_region(old_rect).get_data(), "相邻旧地洞逐像素一致")
	var intact := Rect2i(Vector2i(Board.to_world(Vector2i(6, 3))) - Vector2i(8, 5), Vector2i(16, 10))
	check(before.get_region(intact).get_data() == merged.get_region(intact).get_data(), "断层轮廓之外仍显示原地表")

	for cell in world.state.surface_cells("chasm"):
		world.state.set_cell(cell, {"surface": "plain"})
	world.state.set_cell(Vector2i.ZERO, {"surface": "chasm"})
	var edge := await capture()
	var rim := face_sample(edge, Vector2i.ZERO, 5, 4)
	check(rim.r8 > rim.b8 + 10, "棋盘边界塌陷时仍有后方侧壁")
	world.state.set_cell(Vector2i.ZERO, {"surface": "plain"})
	var restored := await capture()
	var rect := Rect2i(Vector2i(Board.to_world(CENTER)) - Vector2i(30, 24), Vector2i(60, 48))
	check(not world.chasm.visible and restored.get_region(rect).get_data() == before.get_region(rect).get_data(), "撤销塌陷后地表复原")
	print("Chasm native pixels warm=", warm.to_html(false), " cool=", cool.to_html(false),
		" lower=", depth.to_html(false), " interior blue=", dimmest, "–", brightest, " rim colors=", rim_colors.size())
	print("First island chasm visual failures=", failures)
	quit(1 if failures else 0)
