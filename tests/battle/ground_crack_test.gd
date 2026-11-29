extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	root.size = Vector2i(1280,720)
	var scene = load("res://battle/terrain_scene.tscn").instantiate()
	root.add_child(scene)
	await create_timer(0.5).timeout
	var world = scene.view.get_child(0)
	var before: Dictionary = world.state.cells.duplicate(true)
	assert(not world.play_ground_crack(Vector2i(-1,0)))
	assert(not world.play_ground_crack(Vector2i(2,2)))
	assert(world.play_ground_crack(Vector2i(1,1)))
	var effect = world.ground_crack
	effect.manual = true
	var path = ProjectSettings.globalize_path("res://../docs/art/battle/ground-crack-c")
	DirAccess.make_dir_recursive_absolute(path)
	for i in range(49):
		effect.set_time(i*0.08)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(path+"/frame-%02d.png" % i)
	assert(not effect.visible and not effect.playing)
	assert(world.state.cells == before)
	print("Ground crack: complete cycle, original state unchanged, invalid cells rejected")
	quit()
