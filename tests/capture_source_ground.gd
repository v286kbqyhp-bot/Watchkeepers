extends SceneTree
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1280,720)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var scene = load("res://../tests/battle/archive/source_ground_trial/preview.tscn").instantiate()
	viewport.add_child(scene)
	var folder := ProjectSettings.globalize_path("res://../docs/art/battle/source-ground-trial/soft-seams-v2")
	DirAccess.make_dir_recursive_absolute(folder)
	for pure in [false,true]:
		scene._set_mode(scene.ViewMode.PURE if pure else scene.ViewMode.COMBAT)
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var err := viewport.get_texture().get_image().save_png(folder+("/pure.png" if pure else "/combat.png"))
		if err != OK:
			quit(1)
			return
	print("Source ground: combat and pure captures saved")
	quit()
