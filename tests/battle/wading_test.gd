extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	root.size = Vector2i(1280,720)
	var scene = load("res://battle/terrain_scene.tscn").instantiate()
	scene.show_attack_interaction = false
	root.add_child(scene)
	await create_timer(0.4).timeout
	var world = scene.view.get_child(0)
	var actor = load("res://battle/presentation/attack_placeholder.gd").new()
	world.world_objects.add_child(actor)
	actor.position = world.Board.to_world(Vector2(2,4))
	var contact = world.attach_water_contact(actor)
	assert(world.attach_water_contact(actor) == contact)
	var folder := ProjectSettings.globalize_path("res://../docs/art/battle/unit-wading")
	DirAccess.make_dir_recursive_absolute(folder)
	for i in range(64):
		if i == 10:
			actor.position = world.Board.to_world(Vector2(2,3))
		if i == 24:
			assert(contact.immersion == 1.0)
		if i == 36:
			actor.position = world.Board.to_world(Vector2(3,3))
		if i == 49:
			actor.position = world.Board.to_world(Vector2(2,4))
			world.trigger_sand_dust(Vector2i(2,4))
		await create_timer(0.08).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(folder+"/frame-%02d.png"%i)
	assert(contact.immersion == 0.0)
	assert(world.state.get_cell(Vector2i(2,3)).surface == "water")
	print("Wading passed: enter, water-to-water, leave restores, idempotent attach, unchanged water")
	quit()
