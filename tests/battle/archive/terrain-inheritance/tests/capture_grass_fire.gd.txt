extends SceneTree
func _initialize() -> void:
	call_deferred("capture")
func capture() -> void:
	root.size = Vector2i(1280,720)
	var scene = load("res://../tests/battle/grass/preview.tscn").instantiate()
	root.add_child(scene)
	await create_timer(1.).timeout
	var world = scene.view.get_child(0)
	if not world.has_node("FireEffects"):
		print("SKIP: author suspended fire; current grass preview has no fire layer")
		quit()
		return
	world.paused = true
	world.auto_walk = false
	world.foot_cell = Vector2(6.8,3.5)
	world.step_grass(1./60.)
	var original_material = world.clumps[0].node.material
	var path := ProjectSettings.globalize_path("res://../docs/art/battle/grass-fire")
	DirAccess.make_dir_recursive_absolute(path)
	world.fire_effects.set_active(false)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path+"/off.png")
	world.fire_effects.set_active(true)
	assert(world.clumps[0].node.material == original_material,"Fire overlay must not replace grass material")
	for frame in range(40):
		world.elapsed = 3.+frame*.1
		world.fire_effects.update_effect(world.elapsed)
		world.step_grass(.016)
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(path+"/frame-%02d.png" % frame)
	print("Independent fire layer captured; grass material preserved, flames=",world.fire_effects.flames.size())
	quit()
