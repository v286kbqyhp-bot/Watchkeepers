extends SceneTree

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	root.size = Vector2i(960, 720)
	var scene = load("res://runes/glow_study/preview.tscn").instantiate()
	root.add_child(scene)
	await create_timer(1.0).timeout
	scene.set_process(false)
	scene.stone.position.y = 0.0
	scene.stone.rotation.y = 0.0
	var folder := ProjectSettings.globalize_path("res://../docs/art/runes/glow-study")
	DirAccess.make_dir_recursive_absolute(folder)
	var colors := {"amethyst": Color(0.63, 0.25, 1.0), "aquamarine": Color(0.12, 0.77, 0.95)}
	for variant in colors:
		scene.glow_color = colors[variant]
		scene.update_materials()
		for angle in [0, 25]:
			scene.stone.rotation_degrees.y = angle
			await process_frame
			await process_frame
			await RenderingServer.frame_post_draw
			var result := root.get_texture().get_image().save_png(folder + "/%s-%d.png" % [variant, angle])
			assert(result == OK)
	print("Rune glow preview captured at two angles")
	quit()
