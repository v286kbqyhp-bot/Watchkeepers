extends SceneTree
## 真实 GPU 回归：原素材逐层保真、三种标记独立、沙纹有可见法线响应。
const Scene = preload("res://battle/battle_scene.tscn")
const Board = preload("res://battle/board/board_state.gd")
var failures := 0
func _initialize() -> void: run.call_deferred()
func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)
func capture(scene: Control) -> Image:
	for i in range(4): await process_frame
	RenderingServer.force_draw(false)
	return scene.view.get_texture().get_image()
func run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Sand texture test requires GPU rendering, do not use --headless")
		quit(1)
		return
	root.size = Vector2i(1280,720)
	var scene = Scene.instantiate()
	root.add_child(scene)
	var world = scene.view.get_child(0)
	var regex := RegEx.new()
	regex.compile("uniform\\s+sampler")
	var shader_code: String = world.ground_material.shader.code + FileAccess.get_file_as_string("res://battle/terrain/water/water_surface.gdshaderinc")
	check(regex.search_all(shader_code).size() <= 7,"Keep custom samplers below Compatibility reserved slots")
	var details: Texture2DArray = world.ground_material.get_shader_parameter("sand_details")
	check(details.get_layers() == 2,"Normal and height remain distinct array layers")
	for index in range(2):
		var path: String = "res://battle/art/terrain/sand/sand_" + ("normal" if index == 0 else "height") + ".jpg"
		var original: Image = load(path).get_image()
		original.convert(Image.FORMAT_RGB8)
		var actual: Image = details.get_layer_data(index)
		check(actual.get_data() == original.get_data(),"Array preserves source pixels and all mip levels")
	var visible := await capture(scene)
	var folder := ProjectSettings.globalize_path("res://../docs/art/battle/sand-texture-fix")
	DirAccess.make_dir_recursive_absolute(folder)
	root.get_texture().get_image().save_png(folder+"/after.png")
	# 法线置平的负对照：旧 bug 恰好读取引擎的默认平面法线。
	var neutral_normal := Image.create(details.get_width(),details.get_height(),false,Image.FORMAT_RGB8)
	neutral_normal.fill(Color(.5,.5,1.))
	neutral_normal.generate_mipmaps()
	var neutral := Texture2DArray.new()
	var layers: Array[Image] = [neutral_normal,details.get_layer_data(1)]
	check(neutral.create_from_images(layers) == OK,"Create flat-normal control")
	world.ground_material.set_shader_parameter("sand_details",neutral)
	var flat := await capture(scene)
	var difference := 0.0
	var count := 0
	for y in range(visible.get_height()):
		for x in range(visible.get_width()):
			var point: Vector2 = scene.view.canvas_transform.affine_inverse() * Vector2(x+.5,y+.5)
			var cell: Vector2i = Board.from_world(point)
			if cell not in [Vector2i(2,5),Vector2i(3,6),Vector2i(4,6)]: continue
			if point.distance_to(Board.to_world(cell)) > 7.: continue
			difference += absf(visible.get_pixel(x,y).get_luminance()-flat.get_pixel(x,y).get_luminance())
			count += 1
	var response := difference / maxf(count,1)
	print("Sand normal response=",response," samples=",count)
	check(count > 100 and response > .015,"GPU sand ripples must respond visibly to the actual normal texture")
	world.ground_material.set_shader_parameter("sand_details",details)
	world.state.set_cell(Vector2i(0,0),{"surface":"sand"})
	world.state.set_cell(Vector2i(1,0),{"surface":"stone","stone_coverage":.6})
	world.state.set_cell(Vector2i(2,0),{"surface":"pit","pit_ground":"grass"})
	await capture(scene)
	var regions: Image = world.ground_material.get_shader_parameter("terrain_regions").get_image()
	check(regions.get_pixel(2,2) == Color(1,0,0,1),"Sand owns only R")
	check(is_equal_approx(regions.get_pixel(3,2).g,.6) and regions.get_pixel(3,2).r == 0.,"Stone coverage owns G")
	check(regions.get_pixel(4,2) == Color(0,0,1,1),"Grass pit owns only B")
	world.state.set_cell(Vector2i(0,0),{"surface":"plain"})
	world.state.set_cell(Vector2i(1,0),{"surface":"plain"})
	world.state.set_cell(Vector2i(2,0),{"surface":"plain"})
	await capture(scene)
	regions = world.ground_material.get_shader_parameter("terrain_regions").get_image()
	for x in range(2,5): check(regions.get_pixel(x,2) == Color.BLACK,"Removing terrain clears every packed channel")
	print("Sand texture failures=",failures)
	quit(1 if failures else 0)
