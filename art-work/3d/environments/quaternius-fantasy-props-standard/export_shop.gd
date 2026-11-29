extends SceneTree
## Source-mesh conversion: unlit pigment, camera-space normals, and geometric depth.
const SOURCE := "res://../../../../art-library/sources/3d/environments/quaternius-fantasy-props-standard"
const DEST := "res://../../../2d/environments/shop-background-v1"
var output: String
var viewport: SubViewport
var world: Node3D
var camera: Camera3D
var shader: Shader
var errors: Array[String] = []
var inventory: Array = []
var pass_count := 3

func prepare_model(_model: Node3D, _id: String) -> void:
	pass

func configure_export_material(_material: ShaderMaterial, _id: String) -> void:
	pass

func _initialize() -> void:
	run.call_deferred()

func specs() -> Array:
	return [
		["Shelf_Arch", 176, 224], ["Shelf_Simple", 180, 62], ["Shelf_Small_Bottles", 180, 112],
		["Bottle_1", 18, 42], ["SmallBottle", 16, 28], ["SmallBottles_1", 42, 30],
		["Potion_1", 23, 27], ["Potion_2", 20, 38], ["Potion_4", 26, 34],
		["Pot_1", 34, 34], ["Pot_1_Lid", 30, 17], ["Vase_2", 38, 34], ["Vase_4", 32, 38],
		["Scroll_1", 36, 22], ["Scroll_2", 42, 28],
		["Bag", 36, 48], ["Pouch_Large", 42, 36], ["Cauldron", 44, 46], ["Chalice", 18, 34],
		["CandleStick_Triple", 44, 46], ["Candle_1", 13, 20], ["Candle_2", 13, 32],
		["Rope_2", 34, 16], ["Rope_3", 36, 16], ["Chandelier", 112, 120]
	]

func source_path(id: String) -> String:
	for folder in ["selected-glTF", "candidates-glTF"]:
		var path := ProjectSettings.globalize_path(SOURCE + "/" + folder + "/" + id + ".gltf")
		if FileAccess.file_exists(path): return path
	return ""

func meshes(node: Node) -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	if node is MeshInstance3D: result.append(node)
	for child in node.get_children(): result.append_array(meshes(child))
	return result

func material_mean(mesh: Mesh, surface: int, texture: Texture2D) -> float:
	if texture == null: return 1.0
	var image := texture.get_image()
	var uv: PackedVector2Array = mesh.surface_get_arrays(surface)[Mesh.ARRAY_TEX_UV]
	var values: Array[float] = []
	for i in range(0, uv.size(), maxi(1, uv.size() / 180)):
		var p := Vector2i(posmod(floori(uv[i].x * image.get_width()), image.get_width()), posmod(floori(uv[i].y * image.get_height()), image.get_height()))
		var c := image.get_pixelv(p)
		values.append(c.r * 0.2126 + c.g * 0.7152 + c.b * 0.0722)
	values.sort()
	return values[values.size() / 2] if not values.is_empty() else 0.5

func flatten_vertex_values(instance: MeshInstance3D) -> void:
	# Only the derived conversion mesh is changed; positions and indices are retained.
	var derived := ArrayMesh.new()
	for s in instance.mesh.get_surface_count():
		var arrays := instance.mesh.surface_get_arrays(s)
		var colors := PackedColorArray()
		if arrays[Mesh.ARRAY_COLOR] != null: colors = arrays[Mesh.ARRAY_COLOR]
		if not colors.is_empty():
			var groups := {}
			for c in colors:
				var display := c.linear_to_srgb()
				var key := "%d_%d" % [roundi(display.h * 24.0), roundi(display.s * 4.0)]
				var item: Vector2 = groups.get(key, Vector2.ZERO)
				groups[key] = item + Vector2(display.v, 1.0)
			for i in colors.size():
				var display := colors[i].linear_to_srgb()
				var key := "%d_%d" % [roundi(display.h * 24.0), roundi(display.s * 4.0)]
				var item: Vector2 = groups[key]
				colors[i] = Color.from_hsv(display.h, display.s, item.x / item.y).srgb_to_linear()
			arrays[Mesh.ARRAY_COLOR] = colors
		derived.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		derived.surface_set_material(s, instance.mesh.surface_get_material(s))
	instance.mesh = derived

func bounds_of(model: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for m in meshes(model):
		var b: AABB = m.global_transform * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box

func setup_camera(bounds: AABB, id: String) -> void:
	var direction := Vector3(0.0, 0.10, 1.0).normalized()
	if id == "Chandelier": direction = Vector3(0.0, 0.35, 1.0).normalized()
	if id.begins_with("Scroll"): direction = Vector3(0.0, 0.50, 1.0).normalized()
	var radius := maxf(0.1, bounds.size.length())
	camera.position = bounds.get_center() + direction * radius * 3.0
	camera.look_at(bounds.get_center())
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for i in 8:
		var point := bounds.get_endpoint(i) - bounds.get_center()
		var projected := Vector2(point.dot(camera.basis.x), point.dot(camera.basis.y))
		low = low.min(projected); high = high.max(projected)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.size = maxf((high.y - low.y), (high.x - low.x) / (float(viewport.size.x) / viewport.size.y)) * 1.08
	camera.near = 0.001
	camera.far = radius * 10.0

func snapshot() -> Image:
	for _i in 3: await process_frame
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	return image

func candle_tips(model: Node3D) -> Array:
	var vertices: Array[Vector3] = []
	var highest := -INF
	for mesh in meshes(model):
		for s in mesh.mesh.get_surface_count():
			var mat: Material = mesh.mesh.surface_get_material(s)
			if mat == null or not mat.resource_name.contains("Props"): continue
			var points: PackedVector3Array = mesh.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			for p in points:
				var point: Vector3 = mesh.global_transform * p
				highest = maxf(highest, point.y)
				vertices.append(point)
	var buckets := {}
	for p in vertices:
		if p.y < -1.10: continue
		var key := posmod(roundi(atan2(p.z, p.x) / TAU * 8.0), 8)
		if not buckets.has(key) or p.y > (buckets[key] as Vector3).y: buckets[key] = p
	var result := []
	for key in buckets:
		var p: Vector3 = buckets[key]
		var screen := camera.unproject_position(p)
		result.append([screen.x, screen.y])
	return result

func export_one(spec: Array) -> void:
	var id: String = spec[0]
	viewport.size = Vector2i(spec[1], spec[2])
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var path := source_path(id)
	if doc.append_from_file(path, state) != OK:
		errors.append(id + ": import failed"); return
	var model := doc.generate_scene(state)
	world.add_child(model)
	prepare_model(model, id)
	var bounds := bounds_of(model)
	setup_camera(bounds, id)
	var tips := candle_tips(model) if id == "Chandelier" else []
	var nearest := INF
	var farthest := -INF
	for i in 8:
		var p := camera.to_local(bounds.get_endpoint(i))
		nearest = minf(nearest, -p.z); farthest = maxf(farthest, -p.z)
	var export_materials: Array[ShaderMaterial] = []
	for instance in meshes(model):
		flatten_vertex_values(instance)
		for s in instance.mesh.get_surface_count():
			var original: StandardMaterial3D = instance.mesh.surface_get_material(s)
			var material := ShaderMaterial.new()
			material.shader = shader
			material.set_shader_parameter("has_pigment", original.albedo_texture != null)
			material.set_shader_parameter("pigment_texture", original.albedo_texture)
			material.set_shader_parameter("detail_normal", original.normal_texture)
			material.set_shader_parameter("has_normal", original.normal_texture != null)
			material.set_shader_parameter("use_vertex_pigment", original.resource_name.contains("Vertex"))
			material.set_shader_parameter("material_luma", material_mean(instance.mesh, s, original.albedo_texture))
			material.set_shader_parameter("closest_depth", nearest)
			material.set_shader_parameter("farthest_depth", farthest)
			configure_export_material(material, id)
			instance.set_surface_override_material(s, material)
			export_materials.append(material)
	var images: Array[Image] = []
	for pass_id in pass_count:
		for mat in export_materials: mat.set_shader_parameter("export_pass", pass_id)
		images.append(await snapshot())
	var crop := images[0].get_used_rect()
	if crop.size == Vector2i.ZERO:
		errors.append(id + ": empty export"); model.queue_free(); return
	var alpha_mismatch := 0
	var normals_invalid := 0
	for y in viewport.size.y:
		for x in viewport.size.x:
			var alpha := images[0].get_pixel(x, y).a
			for i in [1, 2]:
				var c := images[i].get_pixel(x, y)
				if absf(c.a - alpha) > 0.01: alpha_mismatch += 1
				c.a = alpha
				images[i].set_pixel(x, y, c)
			if alpha > 0.5:
				var c := images[1].get_pixel(x, y)
				var n := Vector3(c.r, c.g, c.b) * 2.0 - Vector3.ONE
				# Renormalize the quantized renderer data before storing it as a normal texture.
				n = n.normalized()
				images[1].set_pixel(x, y, Color(roundf((n.x * 0.5 + 0.5) * 255.0) / 255.0, roundf((n.y * 0.5 + 0.5) * 255.0) / 255.0, roundf((n.z * 0.5 + 0.5) * 255.0) / 255.0, alpha))
				var stored := images[1].get_pixel(x, y)
				var checked := Vector3(stored.r, stored.g, stored.b) * 2.0 - Vector3.ONE
				if absf(checked.length() - 1.0) > 0.012: normals_invalid += 1
	var suffixes := ["", "_normal", "_depth", "_support"]
	for i in pass_count:
		var image := images[i].get_region(crop)
		image.save_png(output + "/sprites/" + id + suffixes[i] + ".png")
	for i in tips.size():
		tips[i][0] -= crop.position.x; tips[i][1] -= crop.position.y
	inventory.append({"id": id, "size": [crop.size.x, crop.size.y], "source": path.get_file(), "source_folder": path.get_base_dir().get_file(), "camera_direction": str((camera.position - bounds.get_center()).normalized()), "world_bounds": str(bounds), "crop": [crop.position.x, crop.position.y, crop.size.x, crop.size.y], "normal_alpha_mismatches": alpha_mismatch, "normal_invalid_pixels": normals_invalid, "candle_tips": tips})
	if alpha_mismatch != 0: errors.append(id + ": pass silhouette mismatch")
	if normals_invalid > 0: errors.append(id + ": normal encoding invalid")
	print("EXPORTED ", id, " ", crop.size, " normal_invalid=", normals_invalid)
	world.remove_child(model)
	model.queue_free()
	await process_frame

func run() -> void:
	output = ProjectSettings.globalize_path(DEST)
	DirAccess.make_dir_recursive_absolute(output + "/sprites")
	root.size = Vector2i(320, 200)
	viewport = SubViewport.new()
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_DISABLED
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	world = Node3D.new(); viewport.add_child(world)
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.TRANSPARENT
	env.ambient_light_energy = 0.0
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	environment.environment = env; world.add_child(environment)
	camera = Camera3D.new(); world.add_child(camera); camera.current = true
	shader = Shader.new()
	shader.code = FileAccess.get_file_as_string("res://export_surface.gdshader")
	var only := OS.get_environment("SHOP_EXPORT_ONLY")
	if not only.is_empty() and FileAccess.file_exists(output + "/export-manifest.json"):
		for entry in JSON.parse_string(FileAccess.get_file_as_string(output + "/export-manifest.json")).assets:
			if entry.id != only: inventory.append(entry)
	for spec in specs():
		if only.is_empty() or spec[0] == only: await export_one(spec)
	var file := FileAccess.open(output + "/export-manifest.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({"date": "2026-11-29", "godot": Engine.get_version_info().string, "source": "Quaternius CC0 Standard", "passes": ["unlit pigment with fixed tonal range compressed", "camera-space surface normal including original tangent normal detail", "geometric depth, no illumination"], "lighting_baked": false, "geometry_changed": false, "vertex_value_groups_flattened": true, "assets": inventory, "failures": errors, "visual_approval": false}, "  ") + "\n")
	print("SHOP_EXPORT failures=", errors.size())
	quit(0 if errors.is_empty() else 1)
