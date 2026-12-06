extends SceneTree
## 从作者 GLB 读取原材质与动作。地图采用战场投影，开箱保留原动作的预备、开盖与回弹。
const Board := preload("res://battle/board/board_state.gd")
const Palette := preload("res://camp/camp_palette.gd")
const SOURCE := "res://../art-library/sources/3d/environments/artel3d-treasure-chest/coffre_tresor_anim.glb"
const OUTPUT := "res://battle/art/treasure/"
const FRAME := 80
const SUPERSAMPLE := 2
const COLUMNS := 6
const MASK_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D packed_material : filter_linear_mipmap;
uniform bool is_body;
varying vec3 pos;
varying vec3 to_camera;
void vertex() {
	pos = VERTEX;
	to_camera = normalize((inverse(MODELVIEW_MATRIX) * vec4(0., 0., 1., 0.)).xyz);
}
void fragment() {
	// 将当前可见表面的视线投到原模型箱口的内沿。箱盖和前壁参加同一次深度测试。
	float depth = 1.34 - pos.y;
	vec2 mouth = pos.xz + to_camera.xz * depth / max(to_camera.y, 0.001);
	vec2 edge = abs((mouth - vec2(0., -0.025)) / vec2(1.18, 0.84));
	float inside = 1.0 - smoothstep(0.94, 1.0, max(edge.x, edge.y));
	float core = (is_body && depth > 0.0 && to_camera.y > 0.0) ? inside : 0.0;
	// 亮度取决于真正的内壁和箱底到光源的距离，照亮的纹理随开盖显露。
	float distance_to_light = length((pos - vec3(0., 0.40, 0.05)) * vec3(0.78, 0.93, 0.85));
	float radiance = mix(0.54, 1.0, 1.0 - smoothstep(0.30, 1.64, distance_to_light));
	ALBEDO = vec3(core * radiance, texture(packed_material, UV).b, 0.);
}
"""

func _initialize() -> void:
	bake.call_deferred()

func bake() -> void:
	var gltf := GLTFDocument.new()
	var data := GLTFState.new()
	if gltf.append_from_file(ProjectSettings.globalize_path(SOURCE), data) != OK:
		quit(1)
		return
	var view := SubViewport.new()
	view.transparent_bg = true
	view.own_world_3d = true
	view.size = Vector2i(48, 48) * SUPERSAMPLE
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var model := gltf.generate_scene(data)
	view.add_child(model)
	var mask_shader := Shader.new()
	mask_shader.code = MASK_SHADER
	var masks := {}
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var mask := ShaderMaterial.new()
		mask.shader = mask_shader
		mask.set_shader_parameter("is_body", part.name == &"Corps")
		mask.set_shader_parameter("packed_material", data.get_images()[2])
		masks[part] = mask
	var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	player.play(&"Coffre_Ouverture")
	player.pause()
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.90, 0.95, 1.0)
	env.ambient_light_energy = 0.66
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.92, 0.92, 0.92)
	sky_material.sky_horizon_color = Color(0.85, 0.88, 0.92)
	sky_material.ground_horizon_color = Color(0.74, 0.76, 0.78)
	sky_material.ground_bottom_color = Color(0.62, 0.62, 0.62)
	env.sky = Sky.new()
	env.sky.sky_material = sky_material
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	world.environment = env
	view.add_child(world)
	# 前上方主光照出金扣和箱内木板，右侧补光保住提手与侧板之间的明暗差。
	add_light(view, Vector3(-3, 5, 6), Color(1.0, 0.995, 0.985), 1.30)
	add_light(view, Vector3(5, 2, 3), Color(0.88, 0.94, 1.0), 0.58)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	view.add_child(camera)
	var output := ProjectSettings.globalize_path(OUTPUT)
	DirAccess.make_dir_recursive_absolute(output)
	var focus := Vector3.UP * 1.0
	camera.size = 5.1
	camera.position = focus + Vector3(5, sqrt(50.0) * tan(asin(Board.SLOPE)), 5)
	camera.look_at(focus)
	player.seek(1.0 / 24.0, true)
	var closed_pair := await render_frame(view, masks)
	var closed: Image = closed_pair[0]
	print("Chest footprint anchor ", (camera.unproject_position(Vector3.ZERO) / SUPERSAMPLE).round(), " pixels ", closed.get_used_rect())
	if closed.get_used_rect().size.x < 16 or closed.save_png(output.path_join("closed.png")) != OK:
		quit(1)
		return
	view.size = Vector2i(FRAME, FRAME) * SUPERSAMPLE
	camera.size = 5.3
	focus = Vector3(0, 1.65, -0.35)
	camera.position = focus + Vector3(4, 4.6, 8)
	camera.look_at(focus)
	var atlas := Image.create_empty(FRAME * COLUMNS, FRAME * COLUMNS, false, Image.FORMAT_RGBA8)
	var cavity := Image.create_empty(FRAME * COLUMNS, FRAME * COLUMNS, false, Image.FORMAT_L8)
	for i in COLUMNS * COLUMNS:
		var source_frame := 1 if i == 0 else 15 + 2 * i
		player.seek(source_frame / 24.0, true)
		var pair := await render_frame(view, masks)
		var sample: Image = pair[0]
		var bounds := sample.get_used_rect()
		if bounds.size.x < 32 or not Rect2i(1, 1, FRAME - 2, FRAME - 2).encloses(bounds):
			push_error("箱体画面越界，源帧 %d：%s" % [source_frame, bounds])
			quit(1)
			return
		var origin := Vector2i(i % COLUMNS, i / COLUMNS) * FRAME
		atlas.blit_rect(sample, Rect2i(0, 0, FRAME, FRAME), origin)
		cavity.blit_rect(pair[1], Rect2i(0, 0, FRAME, FRAME), origin)
	var error := atlas.save_png(output.path_join("opening.png"))
	if error == OK: error = cavity.save_png(output.path_join("interior.png"))
	quit(0 if error == OK else 1)

func add_light(view: SubViewport, from: Vector3, tint: Color, energy: float) -> void:
	var light := DirectionalLight3D.new()
	light.light_color = tint
	light.light_energy = energy
	view.add_child(light)
	light.look_at_from_position(from, Vector3.ZERO)

func render_frame(view: SubViewport, masks: Dictionary) -> Array[Image]:
	await RenderingServer.frame_post_draw
	var render := view.get_texture().get_image()
	for part: MeshInstance3D in masks: part.material_override = masks[part]
	await RenderingServer.frame_post_draw
	var surface := view.get_texture().get_image()
	for part: MeshInstance3D in masks: part.material_override = null
	var size := render.get_size() / SUPERSAMPLE
	var sprite := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	var cavity := Image.create_empty(size.x, size.y, false, Image.FORMAT_L8)
	for y in size.y:
		for x in size.x:
			var rgb := Vector3.ZERO
			var coverage := 0.0
			var peak := 0.0
			var metal := 0.0
			var core := 0.0
			for dy in SUPERSAMPLE:
				for dx in SUPERSAMPLE:
					var c := render.get_pixel(x * SUPERSAMPLE + dx, y * SUPERSAMPLE + dy)
					var mask := surface.get_pixel(x * SUPERSAMPLE + dx, y * SUPERSAMPLE + dy)
					rgb += Vector3(c.r, c.g, c.b) * c.a
					metal += mask.g * c.a
					core += mask.r * c.a
					coverage += c.a
					peak = maxf(peak, c.a)
			if coverage / (SUPERSAMPLE * SUPERSAMPLE) < 0.34 and peak < 0.86: continue
			rgb /= coverage
			var luma := rgb.dot(Vector3(0.299, 0.587, 0.114))
			# 原件金属图决定金边，使用项目金币的铜、金及高光三色，保留锁眼和铆钉的明暗。
			var gold := gold_tone(luma)
			rgb = rgb.lerp(Vector3(gold.r, gold.g, gold.b), smoothstep(0.20, 0.87, metal / coverage))
			# 战斗角色同款 2× 覆盖采样和 1/14 像素色阶。
			rgb = (rgb.clampf(0, 1) * 14.0).round() / 14.0
			sprite.set_pixel(x, y, Color(rgb.x, rgb.y, rgb.z))
			cavity.set_pixel(x, y, Color.WHITE * (roundf(core / coverage * 16.0) / 16.0))
	return [sprite, cavity]

func gold_tone(light: float) -> Color:
	const COPPER := Color("#cf752b")
	const GOLD := Color("#f0b541")
	const SHINE := Color("#ffee83")
	if light < 0.32: return Palette.HERO_BASE.lerp(COPPER, smoothstep(0.04, 0.32, light))
	if light < 0.54: return COPPER.lerp(GOLD, smoothstep(0.32, 0.54, light))
	return GOLD.lerp(SHINE, smoothstep(0.54, 0.81, light))
