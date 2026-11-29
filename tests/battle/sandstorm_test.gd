extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	root.size = Vector2i(1280,720)
	var scene = load("res://battle/terrain_scene.tscn").instantiate()
	scene.show_attack_interaction = false
	root.add_child(scene)
	await create_timer(0.5).timeout
	var world = scene.view.get_child(0)
	var marker := Polygon2D.new()
	marker.polygon = PackedVector2Array([Vector2(-7,-19),Vector2(7,-19),Vector2(7,0),Vector2(-7,0)])
	marker.color = Color(0.2,0.65,1.0)
	marker.position = world.Board.to_world(Vector2(2,4))
	world.world_objects.add_child(marker)
	var folder := ProjectSettings.globalize_path("res://../docs/art/battle/sandstorm-rekiex-patches")
	DirAccess.make_dir_recursive_absolute(folder)
	assert(not world.trigger_sand_dust(Vector2i(-1,0)))
	assert(not world.trigger_sand_dust(Vector2i(0,0)))
	for i in range(72):
		if i == 8:
			assert(world.trigger_sand_dust(Vector2i(2,4)))
		if i == 24:
			world.trigger_sand_dust(Vector2i(2,5))
			world.trigger_sand_dust(Vector2i(3,5))
		if i == 52:
			marker.position = world.Board.to_world(Vector2(1,4))
		await create_timer(0.08).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(folder+"/frame-%02d.png"%i)
	world.sandstorm.advance(600.0)
	world.trigger_sand_dust(Vector2i(2,4))
	await process_frame
	assert(world.sandstorm.ages.size() == 3)
	assert(world.sandstorm.ages[Vector2i(2,4)] == world.sandstorm.RISE_SECONDS)
	assert(world.state.get_cell(Vector2i(2,4)).sand_dust)
	assert(world.sandstorm.z_index > world.world_objects.z_index)
	world.state.set_cell(Vector2i(2,4),{"surface":"plain"})
	await process_frame
	await process_frame
	assert(not world.sandstorm.ages.has(Vector2i(2,4)))
	print("Sandstorm passed: trigger validation, persistence 600s, no restart, layer order, terrain replacement")
	quit()
