extends SceneTree

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	root.size = Vector2i(1500, 680)
	var scene = load("res://runes/catalog_preview.tscn").instantiate()
	root.add_child(scene)
	await create_timer(1.0).timeout
	assert(scene.runes.size() == 5)
	var identifiers: Array[String] = []
	var glyphs: Array[Vector2i] = []
	for rune in scene.runes:
		assert(not identifiers.has(rune.rune_id))
		assert(not glyphs.has(rune.glyph_cell))
		identifiers.append(rune.rune_id)
		glyphs.append(rune.glyph_cell)
		rune.set_process(false)
	var folder := ProjectSettings.globalize_path("res://../docs/art/runes/catalog")
	DirAccess.make_dir_recursive_absolute(folder)
	for frame in [0, 1]:
		for rune in scene.runes:
			rune.elapsed = frame * 2.0
			rune._process(0.0)
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(folder + "/catalog-%d.png" % frame) == OK)
	print("Rune catalog: 5 unique IDs, 5 distinct glyphs, 2 motion frames captured")
	quit()
