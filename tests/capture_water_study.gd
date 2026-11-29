extends SceneTree
func _initialize() -> void:
	call_deferred("capture")
func capture() -> void:
	root.size = Vector2i(1280,720)
	var scene = load("res://../tests/battle/water/preview.tscn").instantiate()
	root.add_child(scene)
	await create_timer(1.0).timeout
	var world = scene.view.get_child(0)
	assert(not world.has_node("WaterSurface"),"Water must use the existing ground geometry")
	assert(world.get_node("ContinuousGround").material.shader.resource_path.ends_with("ground_water.gdshader"))
	world.paused = true
	world.elapsed = 3.0
	var path := ProjectSettings.globalize_path("res://../docs/art/battle/water-study")
	DirAccess.make_dir_recursive_absolute(path)
	for mode in ["water","land","joins","motion"]:
		world.set_water_enabled(mode != "land")
		world.set_layout(2 if mode == "joins" else 1)
		world.elapsed = 7.0 if mode == "motion" else 3.0
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(path+"/"+mode+".png")
	print("Water study captured: ",path)
	world.set_layout(1)
	for i in range(24):
		world.elapsed = 3.0+i*.25
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(path+"/frame-%02d.png" % i)
	quit()
