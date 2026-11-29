extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	root.size = Vector2i(1280,720)
	var scene = load("res://battle/terrain_scene.tscn").instantiate()
	root.add_child(scene)
	await create_timer(0.6).timeout
	var world = scene.view.get_child(0)
	assert(world.rocks.size() == 2)
	assert(world.world_objects.y_sort_enabled)
	var output := ProjectSettings.globalize_path("res://../docs/art/battle/upright-rock-candidate")
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(output+"/in-scene.png")
	assert(world.state.set_cell(Vector2i(2,0),{"obstacle":""}))
	await process_frame
	await process_frame
	assert(world.rocks.size() == 1)
	assert(world.state.get_cell(Vector2i(2,0)).get("surface","plain") == "plain")
	assert(world.state.set_cell(Vector2i(2,0),{"obstacle":"rock"}))
	await process_frame
	await process_frame
	assert(world.rocks.size() == 2)
	print("Rock scene: two independent views, add/remove restores ground, shared Y sort")
	quit()
