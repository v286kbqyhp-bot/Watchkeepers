extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	root.size = Vector2i(1280,720)
	var scene = load("res://battle/terrain_scene.tscn").instantiate()
	root.add_child(scene)
	await create_timer(0.5).timeout
	var world = scene.view.get_child(0)
	assert(world.pits.visible)
	var path := ProjectSettings.globalize_path("res://../docs/art/battle/parallax-pit")
	DirAccess.make_dir_recursive_absolute(path)
	for i in range(20):
		world.pits.set_time(i*0.2)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(path+"/frame-%02d.png"%i)
	assert(world.state.set_cell(Vector2i(2,6),{"surface":"plain"}))
	await process_frame
	await process_frame
	assert(not world.pits.visible)
	assert(world.state.set_cell(Vector2i(2,6),{"surface":"pit"}))
	await process_frame
	await process_frame
	assert(world.pits.visible)
	print("Pit scene passed: map driven layer and plain restoration")
	quit()
