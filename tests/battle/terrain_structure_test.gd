extends SceneTree
var failures := 0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
func run() -> void:
	root.size = Vector2i(1280,720)
	for path in ["res://../tests/battle/water/preview.tscn", "res://../tests/battle/sand/preview.tscn", "res://../tests/battle/grass/preview.tscn", "res://../tests/battle/burning/preview.tscn", "res://battle/terrain_scene.tscn"]:
		var packed = load(path)
		check(packed is PackedScene, "Cannot load: "+path)
		if not packed is PackedScene:
			continue
		var scene = packed.instantiate()
		root.add_child(scene)
		await process_frame
		await process_frame
		check(scene.view.get_child_count() == 1, "Exactly one world: "+path)
		var world = scene.view.get_child(0)
		check(world.has_node("ContinuousGround"), "Ground missing: "+path)
		check(world.water_material != null, "Water material missing: "+path)
		for dimensions in [Vector2i(1,1),Vector2i(640,360),Vector2i(1280,720)]:
			scene.size = Vector2(dimensions)
			scene._fit()
			check(scene.view.size.x >= 2 and scene.view.size.y >= 2, "Invalid viewport size")
		if "burning/" in path or "terrain_scene" in path:
			world.igniting = false
			world.set_burn_progress(1.)
			world.sync_burn_visuals()
			check(world.flame_layer.visible, "Burn layer missing")
			world.set_burn_progress(0.)
			check(world.grass_manager._pool[0].material == world.original_material, "Original grass not restored")
			world.set_burn_progress(1.)
		if path == "res://battle/terrain_scene.tscn" and DisplayServer.get_name() != "headless":
			await process_frame
			await RenderingServer.frame_post_draw
			var output = ProjectSettings.globalize_path("res://../docs/art/battle/architecture-review")
			DirAccess.make_dir_recursive_absolute(output)
			root.get_texture().get_image().save_png(output+"/terrain-scene.png")
		scene.queue_free()
		await process_frame
	print("Terrain structure failures=",failures)
	quit(failures)
