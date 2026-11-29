extends SceneTree
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(640,360)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var scene = load("res://../tests/battle/archive/ground_study/ground_study.tscn").instantiate()
	view.add_child(scene)
	var folder := ProjectSettings.globalize_path("res://../docs/art/battle/ground-study")
	DirAccess.make_dir_recursive_absolute(folder)
	for n in [1,2,3,4,5]:
		scene.set_layer(n)
		await process_frame
		await RenderingServer.frame_post_draw
		var image := view.get_texture().get_image()
		image.resize(1280,720,Image.INTERPOLATE_NEAREST)
		var result := image.save_png(folder+"/layer-%d.png" % n)
		if result != OK:
			push_error("Capture failed")
			quit(1)
			return
	print("Ground study: 5 layers rendered and saved")
	quit()
