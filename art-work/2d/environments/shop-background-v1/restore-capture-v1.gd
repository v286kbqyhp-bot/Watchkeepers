extends SceneTree
const OUT := "res://../docs/art/shop/background-review-v1"
var output: String
var review: Node2D
var errors: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func wait_frames() -> void:
	for _i in 6: await process_frame
	await RenderingServer.frame_post_draw

func frame(name_: String) -> Image:
	await wait_frames()
	var image: Image = review.stage.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	image.save_png(output + "/" + name_)
	return image

func compare(a: Image, b: Image) -> int:
	var count := 0
	for y in a.get_height():
		for x in a.get_width():
			if a.get_pixel(x, y) != b.get_pixel(x, y): count += 1
	return count

func count_3d(node: Node) -> int:
	var count := 1 if node is MeshInstance3D else 0
	for child in node.get_children(): count += count_3d(child)
	return count

func run() -> void:
	output = ProjectSettings.globalize_path(OUT)
	DirAccess.make_dir_recursive_absolute(output + "/motion")
	review = Node2D.new()
	review.set_script(load("res://../art-work/2d/environments/shop-background-v1/restore-runtime-v1.gd"))
	root.add_child(review)
	review.animate = false
	errors.append_array(review.assembly_errors)
	review.set_time(0.0)
	review.set_diagnostic(1)
	var unlit := await frame("unlit-native.png")
	var mismatch := compare(unlit, review.unlit_expected)
	if mismatch != 0: errors.append("Native pigment mismatch: " + str(mismatch))
	review.set_diagnostic(2)
	await frame("normal-native.png")
	review.set_diagnostic(0)
	review.set_time(0.0)
	var start := await frame("shop-native.png")
	var screen := root.get_texture().get_image()
	screen.save_png(output + "/shop-1280.png")
	var expected := start.duplicate()
	expected.resize(1280, 720, Image.INTERPOLATE_NEAREST)
	var grid := compare(screen, expected)
	if grid != 0: errors.append("Integer nearest grid mismatch: " + str(grid))
	var changes := []
	var last := start
	for i in 24:
		review.set_time(float(i) / 12.0)
		var current := await frame("motion/frame-%03d.png" % i)
		changes.append(compare(last, current))
		last = current
	var mesh_count := count_3d(review)
	if mesh_count != 0: errors.append("Runtime contains 3D meshes")
	if review.fire_nodes.size() != 8: errors.append("Expected 8 wick-aligned flame effects")
	if changes.max() < 15: errors.append("Candle animation did not change enough pixels")
	var report := {"date": "2026-11-29", "godot": Engine.get_version_info().string, "failures": errors, "native_size": [640, 360], "display_size": [1280, 720], "pigment_composition_mismatch_pixels": mismatch, "nearest_integer_grid_mismatch_pixels": grid, "runtime_mesh_instance_3d_count": mesh_count, "background_layer_count": review.layout.layers.size(), "background_stock_count": 82, "empty_foreground_box_count": 8, "flame_count": review.fire_nodes.size(), "flame_positions": review.layout.flames, "motion_frames": 24, "motion_changed_pixels": changes, "frame_rate": 12, "visual_approval": "pending_author_review", "main_game_scene_changed": false}
	FileAccess.open(output + "/validation.json", FileAccess.WRITE).store_string(JSON.stringify(report, "  ") + "\n")
	print("SHOP_BACKGROUND_REVIEW failures=", errors.size(), " pigment=", mismatch, " grid=", grid, " 3D_meshes=", mesh_count, " flames=", review.fire_nodes.size())
	quit(0 if errors.is_empty() else 1)
