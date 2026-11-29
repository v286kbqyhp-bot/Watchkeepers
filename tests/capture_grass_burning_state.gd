extends SceneTree
func _initialize() -> void:
	call_deferred("capture")
func capture() -> void:
	root.size = Vector2i(1280,720)
	var scene = load("res://../tests/battle/burning/preview.tscn").instantiate()
	root.add_child(scene)
	await create_timer(1.).timeout
	var world = scene.view.get_child(0)
	world.paused = true
	world.igniting = false
	var path := ProjectSettings.globalize_path("res://../docs/art/battle/grass-burning-state")
	DirAccess.make_dir_recursive_absolute(path)
	for i in range(60):
		world.set_burn_progress(clampf((i-8.)/30.,0.,1.))
		world.burn_clock = i*.1
		world.sync_burn_visuals()
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(path+"/frame-%02d.png" % i)
	assert(world.burn_progress == 1. and world.flame_layer.visible)
	world.set_burn_progress(0.)
	assert(not world.flame_layer.visible)
	assert(world.grass_manager._pool[0].material == world.original_material)
	print("Burn state: 0 restores original, 1 stays burning; no expiry or grass removal")
	quit()
