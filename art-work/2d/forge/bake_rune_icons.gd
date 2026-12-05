extends SceneTree
## 使用商店货格的模型、材质与双灯取帧。刻印位于模型的 XZ 平面。
## godot --path game --script ../art-work/2d/forge/bake_rune_icons.gd

const SHOP := preload("res://shop/shop_scene.tscn")
const OUTPUT := "res://forge/art/runes/"
const SIZE := 48
const GLYPH_PIXELS := 24  # 原刻印的每格恰好占 3 × 3 个像素。

func _initialize() -> void:
	bake.call_deferred()

func bake() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("符石取帧需要图形渲染。")
		quit(1)
		return
	var shop := SHOP.instantiate()
	root.add_child(shop)
	await process_frame
	shop.set_process(false)
	var output_dir := ProjectSettings.globalize_path(OUTPUT)
	DirAccess.make_dir_recursive_absolute(output_dir)
	var check_only := "--check" in OS.get_cmdline_user_args()
	for offer: Dictionary in shop.RUNE_POOL:
		shop.offers[0] = offer
		shop._populate_slot_visual(0, false)
		var rune: Node3D = shop.slot_rune_nodes[0]
		shop.slot_rune_lift[0] = 0.0
		shop.slot_rune_hovered[0] = false
		shop._process(0.0)
		rune.set_process(false)
		rune.stone.position = Vector3.ZERO
		rune.stone.rotation = Vector3.ZERO
		rune.update_materials()
		var viewport: SubViewport = shop.slot_rune_viewports[0]
		var camera := viewport.get_camera_3d()
		camera.look_at_from_position(Vector3.UP * camera.position.length(), Vector3.ZERO, Vector3.FORWARD)
		var glyph_width: float = RenderingServer.shader_get_parameter_default(rune.stone_material.shader.get_rid(), &"glyph_width")
		camera.size = glyph_width * SIZE / GLYPH_PIXELS
		viewport.size = Vector2i(SIZE,SIZE)
		await process_frame
		await RenderingServer.frame_post_draw
		var icon := viewport.get_texture().get_image()
		if icon == null or icon.is_empty() or icon.get_used_rect().get_area() == 0:
			push_error("未取得符石正面 %s" % offer.id)
			quit(1)
			return
		var path := output_dir.path_join(String(offer.id) + ".png")
		if check_only:
			var saved := Image.load_from_file(path)
			if saved == null or saved.get_data() != icon.get_data():
				push_error("%s 与当前商店正面取帧不一致" % offer.id)
				quit(1)
				return
		else:
			var err := icon.save_png(path)
			if err != OK:
				push_error("保存符石失败 %s（%s）" % [path, error_string(err)])
				quit(1)
				return
	print("Forge frontal stones: ", shop.RUNE_POOL.size(), " / ", SIZE, " px")
	quit(0)
