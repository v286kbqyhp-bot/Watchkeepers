extends SceneTree
## 复用正式商店的晶石、镜头和灯光，取同一朝向的一帧，保留透明边缘。
## godot --path game --script ../art-work/2d/forge/bake_rune_icons.gd

const SHOP := preload("res://shop/shop_scene.tscn")
const OUTPUT := "res://forge/art/runes/"

func _initialize() -> void:
	bake.call_deferred()

func bake() -> void:
	var shop := SHOP.instantiate()
	root.add_child(shop)
	await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	for offer: Dictionary in shop.RUNE_POOL:
		shop.offers[0] = offer
		shop._populate_slot_visual(0, false)
		var rune: Node3D = shop.slot_rune_nodes[0]
		rune.set_process(false)
		rune.stone.position.y = 0
		rune.stone.rotation.y = 0
		var viewport: SubViewport = shop.slot_rune_viewports[0]
		await process_frame
		await RenderingServer.frame_post_draw
		var icon := viewport.get_texture().get_image()
		if icon == null or icon.is_empty() or icon.get_used_rect().get_area() == 0:
			push_error("未取得符文图像 %s" % offer.id)
			quit(1)
			return
		var err := icon.save_png(OUTPUT + String(offer.id) + ".png")
		if err != OK:
			quit(err)
			return
	quit()
