extends SceneTree
## 使用正式设施场景的原光照，保存给 Pixelorama 裁图的无界面原图。

const CAMP := preload("res://camp/camp_scene.tscn")

var output := OS.get_environment("CAMP_MENU_CAPTURE_DIR")


func _initialize() -> void:
	_capture.call_deferred()


func _capture() -> void:
	if output.is_empty():
		printerr("Set CAMP_MENU_CAPTURE_DIR to an output directory.")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(output)
	root.size = Vector2i(1280, 720)
	var camp := CAMP.instantiate()
	root.add_child(camp)
	camp.ui_stage.hide()
	await _render()
	var prep: Image = root.get_texture().get_image()
	camp.open_forge()
	await _render()
	var forge: Image = camp.active_subscene.forge_bg.stage.get_texture().get_image()
	camp.open_shop()
	await _render()
	var shop: Image = camp.active_subscene.bg_review.stage.get_texture().get_image()
	var error := OK
	for sample in [["forge", forge], ["shop", shop], ["prep", prep]]:
		var image: Image = sample[1]
		var saved := image.save_png(output.path_join(sample[0] + ".png"))
		print(sample[0], " ", image.get_size(), " export ", saved)
		if saved != OK:
			error = saved
	quit(error)


func _render() -> void:
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
