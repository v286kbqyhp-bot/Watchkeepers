extends "res://export_shop.gd"
## Author-directed adaptation of original meshes; no replacement geometry is generated.

func _init() -> void:
	pass_count = 4

func source_path(id: String) -> String:
	return super.source_path("Shelf_Arch" if id == "WideShelf" else ("Stall_Empty" if id == "Ceiling" else id))

func configure_export_material(material: ShaderMaterial, id: String) -> void:
	material.set_shader_parameter("repeat_horizontal", false)
	if id == "Ceiling": material.set_shader_parameter("use_vertex_pigment", true)

func prepare_model(model: Node3D, id: String) -> void:
	if id not in ["WideShelf", "Ceiling"]: return
	for instance in meshes(model):
		var original := instance.mesh
		var derived := ArrayMesh.new()
		for s in original.get_surface_count():
			var mat: StandardMaterial3D = original.surface_get_material(s)
			if id == "Ceiling" and not mat.resource_name.contains("Banner"): continue
			var arrays := original.surface_get_arrays(s)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			if id == "Ceiling":
				var kept := PackedInt32Array()
				for i in range(0, indices.size(), 3):
					var a := indices[i]; var b := indices[i + 1]; var c := indices[i + 2]
					if minf(points[a].y, minf(points[b].y, points[c].y)) > 2.15:
						kept.append_array(PackedInt32Array([a, b, c]))
				if kept.is_empty(): continue
				arrays[Mesh.ARRAY_INDEX] = kept
			for i in points.size():
				var stretch := 5.08 if id == "WideShelf" else 5.6
				if id == "WideShelf":
					# Stretch only the middle span; the original two edge posts keep their thickness.
					if absf(points[i].x) < 0.52: normals[i].x /= stretch
					points[i].x += clampf(points[i].x, -0.52, 0.52) * (stretch - 1.0)
				else:
					points[i].x *= stretch
					normals[i].x /= stretch
				normals[i] = normals[i].normalized()
			arrays[Mesh.ARRAY_VERTEX] = points
			arrays[Mesh.ARRAY_NORMAL] = normals
			arrays[Mesh.ARRAY_TEX_UV] = uv
			if id == "Ceiling":
				# Remove unreferenced banner vertices as well as their triangles.
				# ArrayMesh otherwise includes them in the camera framing bounds.
				var remap := {}
				var used := PackedInt32Array()
				var compact_indices := PackedInt32Array()
				for index in arrays[Mesh.ARRAY_INDEX]:
					if not remap.has(index):
						remap[index] = used.size()
						used.append(index)
					compact_indices.append(remap[index])
				for channel in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
					if arrays[channel] == null: continue
					var raw = arrays[channel]
					if raw.is_empty(): continue
					var compact = raw.duplicate()
					compact.resize(0)
					var stride := 4 if channel == Mesh.ARRAY_TANGENT else 1
					for index in used:
						for component in stride: compact.append(raw[index * stride + component])
					arrays[channel] = compact
				arrays[Mesh.ARRAY_INDEX] = compact_indices
			derived.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			derived.surface_set_material(derived.get_surface_count() - 1, mat)
		var aabb := AABB()
		var first := true
		for s in derived.get_surface_count():
			var a := derived.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for index in ix:
				if first: aabb = AABB(v[index], Vector3.ZERO); first = false
				else: aabb = aabb.expand(v[index])
		derived.custom_aabb = aabb
		instance.mesh = derived

func setup_camera(bounds: AABB, id: String) -> void:
	super.setup_camera(bounds, id)
	if id != "Ceiling": return
	var direction := Vector3(0.0, -0.48, 1.0).normalized()
	var radius := bounds.size.length()
	camera.position = bounds.get_center() + direction * radius * 3.0
	camera.look_at(bounds.get_center())
	var low := Vector2(INF, INF); var high := Vector2(-INF, -INF)
	for i in 8:
		var point := bounds.get_endpoint(i) - bounds.get_center()
		var p := Vector2(point.dot(camera.basis.x), point.dot(camera.basis.y))
		low = low.min(p); high = high.max(p)
	camera.size = maxf(high.y - low.y, (high.x - low.x) / (float(viewport.size.x) / viewport.size.y)) * 1.04

func run() -> void:
	output = ProjectSettings.globalize_path("res://../../../2d/environments/shop-background-v2")
	DirAccess.make_dir_recursive_absolute(output + "/sprites")
	root.size = Vector2i(320, 200)
	viewport = SubViewport.new()
	viewport.transparent_bg = true; viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_DISABLED
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	world = Node3D.new(); viewport.add_child(world)
	var environment := WorldEnvironment.new(); var env := Environment.new()
	env.background_mode = Environment.BG_COLOR; env.background_color = Color.TRANSPARENT
	env.ambient_light_energy = 0.0; env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	environment.environment = env; world.add_child(environment)
	camera = Camera3D.new(); world.add_child(camera); camera.current = true
	shader = Shader.new(); shader.code = FileAccess.get_file_as_string("res://export_surface_v2.gdshader")
	await export_one(["WideShelf", 584, 208])
	await export_one(["Ceiling", 680, 58])
	for spec in specs(): await export_one(spec)
	FileAccess.open(output + "/structure-manifest.json", FileAccess.WRITE).store_string(JSON.stringify({"assets": inventory, "failures": errors, "source_models": ["Shelf_Arch", "Stall_Empty"], "changes": ["one widened shelf with only two original outer posts", "reused existing stall canopy triangles for ceiling"], "new_triangles_created": false, "lighting_baked": false}, "  ") + "\n")
	print("STRUCTURE_V2 failures=", errors.size())
	quit(0 if errors.is_empty() else 1)
