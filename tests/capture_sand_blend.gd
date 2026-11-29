extends SceneTree
func _initialize() -> void:
	call_deferred("capture")
func capture() -> void:
	root.size = Vector2i(1280,720)
	var scene = load("res://../tests/battle/sand/preview.tscn").instantiate()
	root.add_child(scene)
	await create_timer(1.0).timeout
	var world = scene.view.get_child(0)
	world.paused = true
	world.elapsed = 3.0
	var path := ProjectSettings.globalize_path("res://../docs/art/battle/sand-blend-trial")
	DirAccess.make_dir_recursive_absolute(path)
	for mode in ["sand","before","corners","shore-joins"]:
		world.water_material.set_shader_parameter("sand_enabled",mode != "before")
		world.set_sand_layout(3 if mode == "shore-joins" else (2 if mode == "corners" else 1))
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(path+"/"+mode+".png")
	print("Sand blend captured: ",path)
	quit()
