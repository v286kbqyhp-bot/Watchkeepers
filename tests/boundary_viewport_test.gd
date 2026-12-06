extends SceneTree
## 真实图形渲染：窗口连续缩放后，幕面、光晕和外围花均完整可见。
const DEFAULT_SCENE := "res://battle/battle_scene.tscn"
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var capture := SubViewport.new()
	capture.size = Vector2i(1280, 720)
	capture.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(capture)
	var scene_path := OS.get_environment("BOUNDARY_PREVIEW_SCENE")
	if scene_path.is_empty():
		scene_path = DEFAULT_SCENE
	var preview = load(scene_path).instantiate()
	capture.add_child(preview)
	await process_frame
	preview.view.get_child(0).state.deploying = false
	var world: Node2D = preview.view.get_child(0).ground
	world._process(world.BOUNDARY_RISE_SECONDS)
	world.set_process(false)
	var points: Array[Vector2] = []
	for name in ["LaserBoundaryRear", "LaserBoundaryFront"]:
		for polygon in world.get_node(name).get_children():
			polygon.material.set_shader_parameter("preview_time", 0.5)
			for point in polygon.polygon:
				points.append(polygon.transform * point)
	for flower in world.get_node("ExteriorFlowers").get_children():
		var rect: Rect2 = flower.get_rect()
		for point in [rect.position, rect.end, Vector2(rect.end.x, rect.position.y), Vector2(rect.position.x, rect.end.y)]:
			points.append(flower.transform * point)
	var folder := OS.get_environment("BOUNDARY_CAPTURE_DIR")
	if folder.is_empty():
		folder = "user://boundary-viewport-review"
	DirAccess.make_dir_recursive_absolute(folder)
	for dimensions in [Vector2i(1280,720), Vector2i(1440,900), Vector2i(1680,720),
		Vector2i(1366,768), Vector2i(960,540), Vector2i(1920,1080),
		Vector2i(2739,1541), Vector2i(1152,648), Vector2i(1194,671), Vector2i(1195,672),
		Vector2i(400,240), Vector2i(1280,720)]:
		capture.size = dimensions
		await process_frame
		await process_frame
		var factor: Vector2 = preview.display.size / Vector2(preview.view.size)
		if factor.x != floorf(factor.x) or factor.x != factor.y:
			failures += 1
		if dimensions == Vector2i(1280,720) and factor.x != 2.0:
			failures += 1
		var board_size: Vector2 = preview.Board.BOUNDS.size * preview.view.canvas_transform.get_scale() * factor
		var relative_size := minf(dimensions.x / 1280.0, dimensions.y / 720.0)
		if relative_size >= 0.5 and not board_size.is_equal_approx(Vector2(768,576) * relative_size):
			push_error("Board coverage changed across pixel scales at %s: %s" % [dimensions, board_size])
			failures += 1
		var clipped := 0
		for point in points:
			var screen_point: Vector2 = preview.display.position + (preview.view.canvas_transform * point) * factor
			if not Rect2(Vector2.ZERO, Vector2(dimensions)).has_point(screen_point):
				clipped += 1
		failures += clipped
		RenderingServer.force_draw(false)
		var screenshot := capture.get_texture().get_image()
		if screenshot.save_png(folder + "/scene-%dx%d.png" % [dimensions.x, dimensions.y]) != OK:
			failures += 1
		print("viewport=", dimensions, " scale=", factor, " board=", board_size, " clipped_vertices=", clipped)
	print("Boundary viewport failures=", failures)
	quit(1 if failures else 0)
