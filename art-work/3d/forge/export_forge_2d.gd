extends SceneTree
## 将铁匠铺场景建筑、道具与四把 3D 武器烘焙为 2D 无光照像素固有色（*.png）与相机空间法线图（*_normal.png），
## 供 game/forge/ 下的 2D 像素法线光照管线（surface.gdshader + PointLight2D 炉火）实时着色，消除 3D 塑料感假光。

const OUT_DIR := "res://forge/art/sprites"
const QUAT_DIR := "/Users/a488/Documents/ChatGPT/16days/art-library/sources/3d/environments/quaternius-fantasy-props-standard"
const FIREPIT_PATH := "/Users/a488/Documents/ChatGPT/16days/art-library/sources/3d/environments/polyhaven-stone-fire-pit/stone_fire_pit_1k.gltf"
const SCRATCH_VILLAGE := "/Users/a488/.gemini/antigravity/brain/dff76379-e2f8-4bf6-ad94-0b04b46b74b3/scratch/forge_bake_src/village"
const SCRATCH_QUAT := "/Users/a488/.gemini/antigravity/brain/dff76379-e2f8-4bf6-ad94-0b04b46b74b3/scratch/forge_bake_src/quaternius"

const EXPORT_SHADER_CODE := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D pigment_texture : filter_nearest;
uniform sampler2D detail_normal : hint_normal, filter_linear;
uniform bool has_pigment = true;
uniform bool has_normal = true;
uniform bool use_vertex_pigment = false;
uniform vec3 pigment_factor = vec3(1.0);
uniform float material_luma = 0.5;
uniform float preserve_contrast = 0.15;
uniform int export_pass = 0;

vec3 linear_to_display(vec3 value) {
	return mix(value * 12.92, 1.055 * pow(max(value, vec3(0.0)), vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), value));
}

void fragment() {
	vec3 sampled = has_pigment ? texture(pigment_texture, UV).rgb : vec3(1.0);
	float luma = max(dot(sampled, vec3(0.2126, 0.7152, 0.0722)), 0.002);
	vec3 flat_pig = sampled / luma * material_luma * clamp(luma / max(material_luma, 0.002), 0.88, 1.12);
	vec3 rich_pig = pow(max(sampled, vec3(0.0)), vec3(0.86)) * 1.08;
	vec3 pigment = mix(flat_pig, rich_pig, preserve_contrast);
	if (use_vertex_pigment) pigment *= linear_to_display(COLOR.rgb);
	pigment *= pigment_factor;
	vec3 surface = normalize(NORMAL);
	if (has_normal) {
		vec3 detail = texture(detail_normal, UV).rgb * 2.0 - 1.0;
		surface = normalize(TANGENT * detail.x + BINORMAL * detail.y + NORMAL * detail.z);
	}
	if (surface.z < 0.0) surface *= -1.0;
	vec3 result = clamp(pigment, vec3(0.0), vec3(1.0));
	if (export_pass == 1) result = surface * 0.5 + 0.5;
	ALBEDO = OUTPUT_IS_SRGB ? result : pow(result, vec3(2.2));
}
"""

var viewport: SubViewport
var world: Node3D
var camera: Camera3D
var shader: Shader
var errors: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _specs() -> Array[Dictionary]:
	return [
		# 铁匠铺石墙、拱形炉膛、烟囱与炭火石坑
		{"id": "Wall_Brick", "src": SCRATCH_VILLAGE + "/Wall_UnevenBrick_Straight.gltf", "size": Vector2i(192, 192), "cam_dir": Vector3(0.0, 0.04, 1.0), "rot": Vector3.ZERO, "pad": 1.02},
		{"id": "Wall_HearthArch", "src": SCRATCH_VILLAGE + "/Wall_UnevenBrick_Door_Round.gltf", "size": Vector2i(196, 208), "cam_dir": Vector3(0.08, 0.06, 1.0), "rot": Vector3(0.0, 6.0, 0.0), "pad": 1.04},
		{"id": "Prop_Chimney", "src": SCRATCH_VILLAGE + "/Prop_Chimney.gltf", "size": Vector2i(116, 176), "cam_dir": Vector3(0.10, 0.06, 1.0), "rot": Vector3(0.0, 8.0, 0.0), "pad": 1.05},
		{"id": "FirePit_Stones", "src": FIREPIT_PATH, "size": Vector2i(116, 68), "cam_dir": Vector3(0.0, 0.42, 1.0), "rot": Vector3.ZERO, "pad": 1.06},

		# 铁砧、砂轮、淬火水桶、武器架、酒桶、铁链、硬币堆、壁灯、挂架、铁匠锤
		{"id": "Anvil_Log", "src": QUAT_DIR + "/selected-glTF/Anvil_Log.gltf", "size": Vector2i(104, 96), "cam_dir": Vector3(0.18, 0.28, 1.0), "rot": Vector3(0.0, -24.0, 0.0), "pad": 1.08},
		{"id": "Whetstone", "src": SCRATCH_QUAT + "/Whetstone.gltf", "size": Vector2i(76, 76), "cam_dir": Vector3(-0.18, 0.24, 1.0), "rot": Vector3(0.0, 24.0, 0.0), "pad": 1.08},
		{"id": "Bucket_Metal", "src": QUAT_DIR + "/camp-candidates-glTF/Bucket_Metal.gltf", "size": Vector2i(40, 46), "cam_dir": Vector3(0.14, 0.28, 1.0), "rot": Vector3(0.0, -18.0, 0.0), "pad": 1.10},
		{"id": "WeaponStand", "src": QUAT_DIR + "/camp-candidates-glTF/WeaponStand.gltf", "size": Vector2i(86, 98), "cam_dir": Vector3(-0.10, 0.14, 1.0), "rot": Vector3(0.0, 10.0, 0.0), "pad": 1.08},
		{"id": "Barrel", "src": QUAT_DIR + "/camp-candidates-glTF/Barrel.gltf", "size": Vector2i(52, 62), "cam_dir": Vector3(-0.14, 0.20, 1.0), "rot": Vector3(0.0, 15.0, 0.0), "pad": 1.08},
		{"id": "Workbench", "src": QUAT_DIR + "/camp-candidates-glTF/Workbench.gltf", "size": Vector2i(148, 92), "cam_dir": Vector3(0.06, 0.26, 1.0), "rot": Vector3.ZERO, "pad": 1.06},
		{"id": "Chain_Coil", "src": SCRATCH_QUAT + "/Chain_Coil.gltf", "size": Vector2i(48, 30), "cam_dir": Vector3(0.0, 0.56, 1.0), "rot": Vector3(0.0, 20.0, 0.0), "pad": 1.10},
		{"id": "Coin_Pile", "src": SCRATCH_QUAT + "/Coin_Pile.gltf", "size": Vector2i(42, 32), "cam_dir": Vector3(0.0, 0.44, 1.0), "rot": Vector3(0.0, -16.0, 0.0), "pad": 1.12},
		{"id": "Lantern_Wall", "src": QUAT_DIR + "/camp-candidates-glTF/Lantern_Wall.gltf", "size": Vector2i(36, 56), "cam_dir": Vector3(-0.14, 0.10, 1.0), "rot": Vector3(0.0, -18.0, 0.0), "pad": 1.10},
		{"id": "Peg_Rack", "src": SCRATCH_QUAT + "/Peg_Rack.gltf", "size": Vector2i(62, 28), "cam_dir": Vector3(0.0, 0.08, 1.0), "rot": Vector3.ZERO, "pad": 1.10},
		{"id": "Axe_Bronze", "src": SCRATCH_QUAT + "/Axe_Bronze.gltf", "size": Vector2i(54, 54), "cam_dir": Vector3(0.0, 0.06, 1.0), "rot": Vector3(0.0, 0.0, -34.0), "pad": 1.10},
		{"id": "Scroll_1", "src": QUAT_DIR + "/selected-glTF/Scroll_1.gltf", "size": Vector2i(46, 30), "cam_dir": Vector3(0.0, 0.50, 1.0), "rot": Vector3(0.0, 14.0, 0.0), "pad": 1.10},
		{"id": "Forge_Hammer", "res": "res://forge/art/models/bruno_anvil_grinder.glb", "node_filter": "refHammer", "size": Vector2i(56, 48), "cam_dir": Vector3(0.0, 0.14, 1.0), "outer_rot": Vector3(0.0, -90.0, 20.0), "inner_rot": Vector3.ZERO, "pad": 1.14},
		{"id": "Hot_Blade", "res": "res://forge/art/models/bruno_anvil_grinder.glb", "node_filter": "refBlade", "size": Vector2i(48, 22), "cam_dir": Vector3(0.0, 0.32, 1.0), "outer_rot": Vector3(0.0, -24.0, 0.0), "inner_rot": Vector3.ZERO, "pad": 1.14},

		# 四把主角武器（统一斜向陈列在工作台上，宽面朝向镜头，高像素清晰度 + 完整法线贴图）
		{"id": "Weapon_sword", "res": "res://forge/art/models/weapon_sword.glb", "size": Vector2i(224, 118), "cam_dir": Vector3(0.0, 0.04, 1.0), "inner_rot": Vector3(90.0, 0.0, 0.0), "outer_rot": Vector3(0.0, 0.0, 21.0), "pad": 1.08},
		{"id": "Weapon_bow", "res": "res://forge/art/models/weapon_bow.glb", "size": Vector2i(216, 128), "cam_dir": Vector3(0.0, 0.04, 1.0), "inner_rot": Vector3(90.0, 0.0, 0.0), "outer_rot": Vector3(0.0, 0.0, 22.0), "pad": 1.08},
		{"id": "Weapon_staff", "res": "res://forge/art/models/weapon_staff.glb", "size": Vector2i(224, 124), "cam_dir": Vector3(0.0, 0.04, 1.0), "inner_rot": Vector3.ZERO, "outer_rot": Vector3(0.0, 18.0, -68.0), "pad": 1.08},
		{"id": "Weapon_hammer", "res": "res://forge/art/models/weapon_hammer.glb", "size": Vector2i(216, 128), "cam_dir": Vector3(0.0, 0.04, 1.0), "inner_rot": Vector3.ZERO, "outer_rot": Vector3(0.0, 14.0, -67.0), "pad": 1.08},
	]


func _collect_meshes(node: Node) -> Array[MeshInstance3D]:
	var res: Array[MeshInstance3D] = []
	if node is MeshInstance3D and node.visible and node.mesh != null:
		res.append(node)
	for ch in node.get_children():
		res.append_array(_collect_meshes(ch))
	return res


func _keep_only_named_branch(root_node: Node, target_name: String) -> void:
	var target := root_node.find_child(target_name, true, false)
	if target == null:
		return
	var keep := {}
	var cur: Node = target
	while cur != null:
		keep[cur] = true
		cur = cur.get_parent()
	_mark_descendants(target, keep)
	_hide_unkept(root_node, keep)


func _mark_descendants(n: Node, keep: Dictionary) -> void:
	keep[n] = true
	for c in n.get_children():
		_mark_descendants(c, keep)


func _hide_unkept(n: Node, keep: Dictionary) -> void:
	if n is Node3D and not keep.has(n):
		(n as Node3D).visible = false
		return
	for c in n.get_children():
		_hide_unkept(c, keep)


func _material_mean(mesh: Mesh, surface: int, texture: Texture2D, fallback_col: Color) -> float:
	if texture == null:
		return clampf(fallback_col.r * 0.2126 + fallback_col.g * 0.7152 + fallback_col.b * 0.0722, 0.14, 0.88)
	var image := texture.get_image()
	if image == null or image.is_empty():
		return 0.5
	if image.is_compressed():
		image.decompress()
	var arrays := mesh.surface_get_arrays(surface)
	if arrays[Mesh.ARRAY_TEX_UV] == null:
		return 0.5
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	if uv.is_empty():
		return 0.5
	var values: Array[float] = []
	var step_n := maxi(1, uv.size() / 200)
	for i in range(0, uv.size(), step_n):
		var px := posmod(floori(uv[i].x * image.get_width()), image.get_width())
		var py := posmod(floori(uv[i].y * image.get_height()), image.get_height())
		var c := image.get_pixel(px, py)
		values.append(c.r * 0.2126 + c.g * 0.7152 + c.b * 0.0722)
	values.sort()
	return clampf(values[values.size() / 2], 0.08, 0.90)


func _bounds_of(root_node: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for m in _collect_meshes(root_node):
		var b: AABB = m.global_transform * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


func _setup_camera(bounds: AABB, cam_dir: Vector3, pad: float) -> void:
	var dir := cam_dir.normalized()
	var radius := maxf(0.1, bounds.size.length())
	camera.position = bounds.get_center() + dir * radius * 3.2
	camera.look_at(bounds.get_center(), Vector3.UP)
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for i in 8:
		var pt := bounds.get_endpoint(i) - bounds.get_center()
		var proj := Vector2(pt.dot(camera.basis.x), pt.dot(camera.basis.y))
		low = low.min(proj)
		high = high.max(proj)
	var aspect := float(viewport.size.x) / float(viewport.size.y)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.size = maxf(high.y - low.y, (high.x - low.x) / aspect) * pad
	camera.near = 0.001
	camera.far = radius * 12.0


func _snapshot() -> Image:
	for _i in 2:
		await process_frame
		RenderingServer.force_draw(false)
	var img := viewport.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	return img


func _load_model(spec: Dictionary) -> Node3D:
	if spec.has("res"):
		var ps := load(String(spec.res)) as PackedScene
		if ps == null:
			return null
		return ps.instantiate() as Node3D
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	var p := String(spec.src)
	if doc.append_from_file(p, st) != OK:
		return null
	return doc.generate_scene(st) as Node3D


func _export_one(spec: Dictionary) -> void:
	var id := String(spec.id)
	viewport.size = spec.size as Vector2i

	var raw_model := _load_model(spec)
	if raw_model == null:
		errors.append(id + ": failed to load model")
		return

	var holder := Node3D.new()
	world.add_child(holder)

	var outer := Node3D.new()
	outer.rotation_degrees = spec.get("outer_rot", spec.get("rot", Vector3.ZERO))
	holder.add_child(outer)

	var inner := Node3D.new()
	inner.rotation_degrees = spec.get("inner_rot", Vector3.ZERO)
	outer.add_child(inner)
	inner.add_child(raw_model)

	if spec.has("node_filter"):
		_keep_only_named_branch(raw_model, String(spec.node_filter))
		raw_model.transform = Transform3D.IDENTITY
		for m in _collect_meshes(raw_model):
			var p: Node = m
			while p != null and p != raw_model:
				if p is Node3D and p.name == String(spec.node_filter):
					(p as Node3D).position = Vector3.ZERO
					(p as Node3D).rotation = Vector3.ZERO
				p = p.get_parent()

	await process_frame
	var bounds := _bounds_of(holder)
	if bounds.size.length() <= 0.0001:
		errors.append(id + ": empty bounds")
		holder.queue_free()
		return

	_setup_camera(bounds, spec.cam_dir as Vector3, float(spec.get("pad", 1.08)))

	var nearest := INF
	var farthest := -INF
	for i in 8:
		var cp := camera.to_local(bounds.get_endpoint(i))
		nearest = minf(nearest, -cp.z)
		farthest = maxf(farthest, -cp.z)

	var mats: Array[ShaderMaterial] = []
	for inst in _collect_meshes(holder):
		for s in inst.mesh.get_surface_count():
			var orig := inst.mesh.surface_get_material(s)
			if orig == null:
				orig = inst.get_active_material(s)
			var std := orig as StandardMaterial3D
			var mat := ShaderMaterial.new()
			mat.shader = shader
			var has_tex := (std != null and std.albedo_texture != null)
			var has_nrm := (std != null and std.normal_texture != null)
			var base_col := std.albedo_color if std != null else Color(0.68, 0.65, 0.62)
			var emit_col := std.emission if (std != null and std.emission_enabled) else Color.BLACK
			if not has_tex and emit_col.get_luminance() > base_col.get_luminance():
				base_col = base_col.lerp(emit_col, 0.65)
			mat.set_shader_parameter("has_pigment", has_tex)
			if has_tex:
				mat.set_shader_parameter("pigment_texture", std.albedo_texture)
			mat.set_shader_parameter("has_normal", has_nrm)
			if has_nrm:
				mat.set_shader_parameter("detail_normal", std.normal_texture)
			var use_vtx := (std != null and (std.vertex_color_use_as_albedo or std.resource_name.contains("Vertex")))
			mat.set_shader_parameter("use_vertex_pigment", use_vtx)
			var factor := Vector3(base_col.r, base_col.g, base_col.b) if has_tex else Vector3(base_col.r, base_col.g, base_col.b)
			var is_hero_weapon := id.begins_with("Weapon_")
			mat.set_shader_parameter("preserve_contrast", 0.88 if is_hero_weapon else 0.16)
			if not has_tex and not use_vtx:
				# 纯色材质：直接保留原固有色色相与明度
				mat.set_shader_parameter("material_luma", 1.0)
				mat.set_shader_parameter("preserve_contrast", 0.0)
				mat.set_shader_parameter("pigment_factor", factor)
			else:
				mat.set_shader_parameter("material_luma", _material_mean(inst.mesh, s, std.albedo_texture if std != null else null, base_col))
				mat.set_shader_parameter("pigment_factor", factor)
			mat.set_shader_parameter("closest_depth", nearest)
			mat.set_shader_parameter("farthest_depth", farthest)
			if id == "Forge_Hammer":
				# Bruno 锻锤：木柄暖褐、锤头锻铁深灰
				if inst.name.to_lower().contains("handle") or s == 1:
					mat.set_shader_parameter("material_luma", 1.0)
					mat.set_shader_parameter("pigment_factor", Vector3(0.56, 0.36, 0.22))
				else:
					mat.set_shader_parameter("material_luma", 1.0)
					mat.set_shader_parameter("pigment_factor", Vector3(0.46, 0.45, 0.50))
			inst.set_surface_override_material(s, mat)
			mats.append(mat)

	var images: Array[Image] = []
	for pass_id in [0, 1]:
		for m in mats:
			m.set_shader_parameter("export_pass", pass_id)
		images.append(await _snapshot())

	var pig := images[0]
	var nrm := images[1]
	var used := pig.get_used_rect()
	if used.size == Vector2i.ZERO:
		errors.append(id + ": empty rendered rect")
		holder.queue_free()
		return

	# 保留 2px 透明安全边距，确保 1px 选择性像素轮廓（outline_strength）在四周绝不被裁断
	var pad_px := 2
	var out_sz := used.size + Vector2i(pad_px * 2, pad_px * 2)
	var out_pig := Image.create(out_sz.x, out_sz.y, false, Image.FORMAT_RGBA8)
	var out_nrm := Image.create(out_sz.x, out_sz.y, false, Image.FORMAT_RGBA8)
	out_nrm.fill(Color(0.5, 0.5, 1.0, 0.0))

	for y in used.size.y:
		for x in used.size.x:
			var sx := used.position.x + x
			var sy := used.position.y + y
			var pc := pig.get_pixel(sx, sy)
			var nc := nrm.get_pixel(sx, sy)
			if pc.a > 0.45:
				pc.a = 1.0
				var nv := (Vector3(nc.r, nc.g, nc.b) * 2.0 - Vector3.ONE).normalized()
				if nv.z < 0.05:
					nv.z = 0.05
					nv = nv.normalized()
				var enc := nv * 0.5 + Vector3(0.5, 0.5, 0.5)
				out_pig.set_pixel(x + pad_px, y + pad_px, pc)
				out_nrm.set_pixel(x + pad_px, y + pad_px, Color(enc.x, enc.y, enc.z, 1.0))

	var abs_dir := ProjectSettings.globalize_path(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(abs_dir)
	out_pig.save_png(abs_dir + "/" + id + ".png")
	out_nrm.save_png(abs_dir + "/" + id + "_normal.png")
	print("Baked %s -> %dx%d" % [id, out_sz.x, out_sz.y])
	holder.queue_free()
	await process_frame


func _run() -> void:
	shader = Shader.new()
	shader.code = EXPORT_SHADER_CODE
	viewport = SubViewport.new()
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_DISABLED
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	viewport.world_3d = World3D.new()
	viewport.world_3d.environment = env
	root.add_child(viewport)

	world = Node3D.new()
	viewport.add_child(world)
	camera = Camera3D.new()
	world.add_child(camera)

	for spec in _specs():
		await _export_one(spec)

	if not errors.is_empty():
		for e in errors:
			printerr("EXPORT ERROR: ", e)
		quit(1)
		return
	print("All forge 2D pixel pigment + normal sprites exported cleanly.")
	quit(0)
