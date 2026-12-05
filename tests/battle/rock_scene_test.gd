extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	root.size = Vector2i(1280,720)
	var scene = load("res://battle/battle_scene.tscn").instantiate()
	root.add_child(scene)
	await create_timer(0.6).timeout
	var world = scene.view.get_child(0)
	var expected: int = 2 + world.state.surface_cells("stone").size()
	assert(world.rocks.size() == expected)
	assert(world.world_objects.y_sort_enabled)
	var output := ProjectSettings.globalize_path("res://../docs/art/battle/stylized-station-rock")
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(output+"/in-scene.png")
	assert(world.state.set_cell(Vector2i(2,0),{"obstacle":""}))
	await process_frame
	await process_frame
	assert(world.rocks.size() == expected - 1)
	assert(world.state.get_cell(Vector2i(2,0)).get("surface","plain") == "plain")
	assert(world.state.set_cell(Vector2i(2,0),{"obstacle":"rock"}))
	await process_frame
	await process_frame
	assert(world.rocks.size() == expected)
	print("Rock scene: legacy and explicit rocks visible, add/remove restores ground, shared Y sort")
	quit()
