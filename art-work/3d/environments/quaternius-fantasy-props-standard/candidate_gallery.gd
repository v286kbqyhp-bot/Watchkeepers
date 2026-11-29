extends SceneTree

# Inspection renders of existing CC0 models. No game scene or asset is changed.
var source_dir := ProjectSettings.globalize_path("res://../../../../art-library/sources/3d/environments/quaternius-fantasy-props-standard/candidates-glTF")
var output_dir := ProjectSettings.globalize_path("res://../../../../docs/art/shop/props-lighting-candidates-20261129")
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	DirAccess.make_dir_recursive_absolute(output_dir)
	root.size = Vector2i(1200, 1290)
	await make_sheet(["Bag", "Pouch_Large", "Cauldron", "Chalice", "CandleStick_Triple", "Candle_1", "Candle_2", "Rope_2", "Rope_3"], 3, "shelf-props.png")
	root.size = Vector2i(1200, 520)
	await make_sheet(["Chandelier", "Lantern_Wall"], 2, "quaternius-lights.png")
	var result := {"source": "Quaternius Fantasy Props MegaKit Standard, CC0", "type": "existing source-model inspection, no game composition", "lighting": "live neutral fill and one directional light, no shadow or AO pass", "failures": failures, "author_selected": false}
	var f := FileAccess.open(output_dir + "/gallery-check.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(result, "  ") + "\n")
	print("Candidate gallery failures=", failures.size())
	quit(0 if failures.is_empty() else 1)

func make_sheet(names: Array, columns: int, filename: String) -> void:
	var sheet := Control.new()
	root.add_child(sheet)
	var background := ColorRect.new()
	background.color = Color("25272c")
	background.size = root.size
	sheet.add_child(background)
	var cell := Vector2(float(root.size.x) / columns, float(root.size.y) / ceili(float(names.size()) / columns))
	for index in names.size():
		var id: String = names[index]
		var frame := SubViewportContainer.new()
		frame.position = Vector2(index % columns, index / columns) * cell
		frame.size = cell - Vector2(12, 36)
		sheet.add_child(frame)
		var view := SubViewport.new()
		view.size = Vector2i(frame.size)
		view.own_world_3d = true
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		view.msaa_3d = Viewport.MSAA_4X
		frame.add_child(view)
		var world := Node3D.new()
		view.add_child(world)
		var environment := WorldEnvironment.new()
		var env := Environment.new()
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color("25272c")
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color.WHITE
		env.ambient_light_energy = 0.65
		environment.environment = env
		world.add_child(environment)
		var light := DirectionalLight3D.new()
		light.light_energy = 0.7
		light.shadow_enabled = false
		light.rotation_degrees = Vector3(-35, -35, 0)
		world.add_child(light)
		var document := GLTFDocument.new()
		var state := GLTFState.new()
		var code := document.append_from_file(source_dir + "/" + id + ".gltf", state)
		if code != OK:
			failures.append(id + ": import error " + str(code))
			continue
		var model := document.generate_scene(state)
		world.add_child(model)
		var bounds := AABB()
		var found := false
		var stack: Array[Node] = [model]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			if n is MeshInstance3D:
				var a: AABB = n.global_transform * n.get_aabb()
				bounds = bounds.merge(a) if found else a
				found = true
			for child in n.get_children():
				stack.append(child)
		if not found:
			failures.append(id + ": no mesh")
			continue
		var camera := Camera3D.new()
		world.add_child(camera)
		var center := bounds.get_center()
		var radius := maxf(bounds.size.length() * 0.5, 0.05)
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = radius * 2.35
		camera.position = center + Vector3(1.8, 1.0, 3.0).normalized() * radius * 4.0
		camera.look_at(center)
		camera.near = radius * 0.01
		camera.far = radius * 10.0
		camera.current = true
		var label := Label.new()
		label.text = id
		label.position = frame.position + Vector2(0, frame.size.y)
		label.size = Vector2(cell.x - 12, 32)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 20)
		sheet.add_child(label)
	for _i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var code := root.get_texture().get_image().save_png(output_dir + "/" + filename)
	if code != OK:
		failures.append(filename + ": capture error " + str(code))
	root.remove_child(sheet)
	sheet.queue_free()
	await process_frame
