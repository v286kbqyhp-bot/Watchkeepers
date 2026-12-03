class_name ForgeWorkshopStage
extends Control
## 锻造界面左侧像素化 3D 铁匠铺实景舞台（火炉建筑 + 铁砧 + 烧红刀刃 + 旋转砂轮 + 锤击火花动效）。
## 仅使用 game/forge/art/models/ 内已确认许可的现成 3D 模型与像素篝火序列帧，经低分辨率 SubViewport 最近邻放大呈现。

const ANVIL_SCENE := preload("res://forge/art/models/bruno_anvil_grinder.glb")
const BLACKSMITH_SCENE := preload("res://forge/art/models/building_blacksmith_red.gltf")
const CAMPFIRE_TEX := preload("res://camp/art/props/campfire_sheet.png")
const RUNE_GLOW_SHADER := preload("res://shop/rune_alpha_glow.gdshader")

## 像素视口原生分辨率（宽×高，越小像素颗粒感越明显）。
@export var pixel_size := Vector2i(172, 236)

var viewport: SubViewport
var display_rect: TextureRect
var fire_sprite: Sprite2D
var spark_layer: Control

var anvil_group: Node3D
var grinder_wheel: Node3D
var blade_mesh: MeshInstance3D
var hammer_node: Node3D
var blade_mat: StandardMaterial3D
var hearth_light: OmniLight3D
var anvil_light: OmniLight3D

var _hammer_rest_basis: Basis
var _elapsed := 0.0
var _strike_timer := 0.0
var _strike_duration := 0.92
var _shake_time := 0.0
var _sparks: Array[Dictionary] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = false


func _ready() -> void:
	_build_viewport()
	_build_overlays()
	resized.connect(_sync_layout)
	_sync_layout()


func _build_viewport() -> void:
	viewport = SubViewport.new()
	viewport.name = "WorkshopPixelViewport"
	viewport.size = pixel_size
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_DISABLED
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)

	var world := Node3D.new()
	world.name = "WorkshopWorld3D"
	viewport.add_child(world)

	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#5a4448")
	e.ambient_light_energy = 0.72
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.environment = e
	world.add_child(env)

	# 冷色顶侧环境轮廓光 + 暖色炉火主光（延续商店/营地的冷暖对比照明）
	var rim_dir := DirectionalLight3D.new()
	rim_dir.rotation_degrees = Vector3(-46.0, 138.0, 0.0)
	rim_dir.light_color = Color("#8aa4d6")
	rim_dir.light_energy = 0.68
	world.add_child(rim_dir)

	var key_dir := DirectionalLight3D.new()
	key_dir.rotation_degrees = Vector3(-38.0, -32.0, 0.0)
	key_dir.light_color = Color("#ffbe7b")
	key_dir.light_energy = 1.15
	world.add_child(key_dir)

	hearth_light = OmniLight3D.new()
	hearth_light.position = Vector3(-0.35, 0.62, 0.25)
	hearth_light.light_color = Color("#ff7626")
	hearth_light.light_energy = 2.4
	hearth_light.omni_range = 3.8
	world.add_child(hearth_light)

	anvil_light = OmniLight3D.new()
	anvil_light.position = Vector3(0.18, 0.12, 1.15)
	anvil_light.light_color = Color("#ff9340")
	anvil_light.light_energy = 1.45
	anvil_light.omni_range = 2.8
	world.add_child(anvil_light)

	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.68
	world.add_child(cam)
	cam.position = Vector3(0.38, 1.42, 2.85)
	cam.look_at(Vector3(0.06, 0.08, -0.15))

	# 后景上方：KayKit 铁匠铺石炉建筑
	if BLACKSMITH_SCENE != null:
		var smith := BLACKSMITH_SCENE.instantiate() as Node3D
		smith.name = "BlacksmithFurnace"
		smith.position = Vector3(-0.14, 0.18, -0.76)
		smith.scale = Vector3.ONE * 1.42
		smith.rotation_degrees = Vector3(0.0, 22.0, 0.0)
		world.add_child(smith)

	# 前景下方：Bruno Simon 铁砧 + 锤子 + 烧红刀刃 + 旋转砂轮
	if ANVIL_SCENE != null:
		var bundle := ANVIL_SCENE.instantiate() as Node3D
		bundle.name = "AnvilBundle"
		world.add_child(bundle)

		anvil_group = bundle.get_node_or_null("refAnvilPhysicalDynamic") as Node3D
		if anvil_group != null:
			anvil_group.position = Vector3(0.02, -0.68, 0.68)
			anvil_group.scale = Vector3.ONE * 0.56
			anvil_group.rotation_degrees = Vector3(0.0, -22.0, 0.0)

			blade_mesh = anvil_group.get_node_or_null("refBlade") as MeshInstance3D
			if blade_mesh != null:
				blade_mat = StandardMaterial3D.new()
				blade_mat.albedo_color = Color("#ff9648")
				blade_mat.metallic = 0.35
				blade_mat.roughness = 0.42
				blade_mat.emission_enabled = true
				blade_mat.emission = Color("#ff4d00")
				blade_mat.emission_energy_multiplier = 2.3
				blade_mesh.material_override = blade_mat

			hammer_node = anvil_group.get_node_or_null("refHammer") as Node3D
			if hammer_node != null:
				_hammer_rest_basis = hammer_node.transform.basis

		var grinder_group := bundle.get_node_or_null("grinderPhysicalDynamic") as Node3D
		if grinder_group != null:
			grinder_group.position = Vector3(0.76, -0.22, -0.18)
			grinder_group.scale = Vector3.ONE * 0.36
			grinder_group.rotation_degrees = Vector3(0.0, -38.0, 0.0)
			grinder_wheel = grinder_group.get_node_or_null("refGrinder") as Node3D

	# 像素视口显示层
	display_rect = TextureRect.new()
	display_rect.name = "WorkshopPixelDisplay"
	display_rect.texture = viewport.get_texture()
	display_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	display_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	display_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	display_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var outline_mat := ShaderMaterial.new()
	outline_mat.shader = RUNE_GLOW_SHADER
	outline_mat.set_shader_parameter("glow_color", Color(1.0, 0.52, 0.18, 0.38))
	display_rect.material = outline_mat
	add_child(display_rect)


func _build_overlays() -> void:
	spark_layer = Control.new()
	spark_layer.name = "PixelSparkOverlay"
	spark_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	spark_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spark_layer.draw.connect(_draw_sparks)
	add_child(spark_layer)

	# 预置几粒常驻炉口上升火星，让静态截图与待机画面同样充满铁匠铺生机
	for i in 9:
		_sparks.append({
			"kind": "ember",
			"pos": Vector2(118.0 + float(i * 19 % 78), 112.0 + float(i * 29 % 140)),
			"vel": Vector2(sin(float(i) * 1.7) * 9.0, -18.0 - float(i % 4) * 7.0),
			"life": 0.4 + float(i) * 0.22,
			"max_life": 2.4,
			"size": 3.0 if i % 3 == 0 else 2.0,
		})


func _sync_layout() -> void:
	if display_rect != null:
		display_rect.position = Vector2.ZERO
		display_rect.size = size


## 触发确认强化 / 制作时的打铁砸砧三连击动效与飞溅像素火星。
func play_forge_strike() -> void:
	_strike_timer = _strike_duration
	_shake_time = 0.42
	_emit_anvil_burst(18)


func _emit_anvil_burst(count: int) -> void:
	var origin := Vector2(size.x * 0.56, size.y * 0.69)
	for i in count:
		var ang := -PI * 0.15 - randf() * PI * 0.72
		var spd := 75.0 + randf() * 145.0
		_sparks.append({
			"kind": "spark",
			"pos": origin + Vector2(randf_range(-8.0, 8.0), randf_range(-4.0, 4.0)),
			"vel": Vector2(cos(ang), sin(ang)) * spd,
			"life": 0.0,
			"max_life": 0.38 + randf() * 0.34,
			"size": 4.0 if i % 3 == 0 else 3.0,
		})


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	_elapsed += dt

	# 1. 炉火闪烁与像素火苗切帧
	var flicker := 1.0 + 0.16 * sin(_elapsed * 7.4) + 0.09 * sin(_elapsed * 15.1)
	if hearth_light != null:
		hearth_light.light_energy = 2.35 * flicker
	if fire_sprite != null:
		fire_sprite.frame = int(floor(_elapsed * 8.0)) % 4

	# 2. 后景砂轮缓慢匀速旋转
	if grinder_wheel != null:
		grinder_wheel.rotate_object_local(Vector3.RIGHT, dt * 1.6)

	# 3. 锤击铁砧动画（采用 Bruno Simon 原工程敲击曲线）与刀刃炽热发光
	var heat_boost := 0.0
	if _strike_timer > 0.0:
		var prev_t := _strike_timer
		_strike_timer = maxf(0.0, _strike_timer - dt)
		var progress := 1.0 - (_strike_timer / _strike_duration)
		# 三次清脆敲击相位
		var phase := progress * PI * 3.0
		var swing := pow(1.0 - absf(sin(phase)), 5.0) - 1.0
		if hammer_node != null:
			hammer_node.transform.basis = _hammer_rest_basis * Basis(Vector3.RIGHT, swing * 0.68)
		heat_boost = pow(maxf(0.0, cos(phase - PI * 0.5)), 4.0) * 3.8
		# 每次锤头落点再补一簇小火星
		if int(floor(prev_t * 9.0)) != int(floor(_strike_timer * 9.0)) and _strike_timer > 0.12:
			_emit_anvil_burst(7)
	else:
		if hammer_node != null:
			var idle_bob := sin(_elapsed * 2.1) * 0.05
			hammer_node.transform.basis = _hammer_rest_basis * Basis(Vector3.RIGHT, idle_bob)

	if blade_mat != null:
		blade_mat.emission_energy_multiplier = 2.1 + 0.45 * sin(_elapsed * 3.2) + heat_boost
		blade_mat.albedo_color = Color("#ff9244").lerp(Color("#fff5c0"), clampf(heat_boost * 0.25, 0.0, 1.0))
	if anvil_light != null:
		anvil_light.light_energy = 1.40 * flicker + heat_boost * 0.85

	# 4. 铁砧受击微震动
	if display_rect != null:
		if _shake_time > 0.0:
			_shake_time = maxf(0.0, _shake_time - dt)
			var amp := (_shake_time / 0.42) * 3.5
			display_rect.position = Vector2(roundf(sin(_elapsed * 62.0) * amp), roundf(cos(_elapsed * 48.0) * amp))
		else:
			display_rect.position = Vector2.ZERO

	# 5. 更新像素火星与上升炉火余烬
	if randf() < dt * 5.5:
		_sparks.append({
			"kind": "ember",
			"pos": Vector2(size.x * randf_range(0.24, 0.56), size.y * randf_range(0.42, 0.72)),
			"vel": Vector2(randf_range(-12.0, 12.0), randf_range(-28.0, -16.0)),
			"life": 0.0,
			"max_life": randf_range(1.6, 2.6),
			"size": 3.0 if randf() < 0.35 else 2.0,
		})

	for i in range(_sparks.size() - 1, -1, -1):
		var sp: Dictionary = _sparks[i]
		sp.life = float(sp.life) + dt
		if float(sp.life) >= float(sp.max_life):
			_sparks.remove_at(i)
			continue
		var v: Vector2 = sp.vel
		if String(sp.kind) == "spark":
			v.y += 320.0 * dt
		else:
			v.x += sin(_elapsed * 3.0 + float(i)) * 14.0 * dt
		sp.vel = v
		sp.pos = (sp.pos as Vector2) + v * dt

	if spark_layer != null:
		spark_layer.queue_redraw()


func _draw_sparks() -> void:
	for sp in _sparks:
		var ratio := clampf(float(sp.life) / maxf(0.01, float(sp.max_life)), 0.0, 1.0)
		var sz := float(sp.size)
		var col: Color
		if String(sp.kind) == "spark":
			col = Color("#fff8cc").lerp(Color("#ff5a14"), ratio)
			col.a = 1.0 - ratio * 0.75
		else:
			col = Color("#ffbe5c").lerp(Color("#b83414"), ratio)
			col.a = sin(ratio * PI) * 0.85
		var p := (sp.pos as Vector2).round()
		spark_layer.draw_rect(Rect2(p, Vector2(sz, sz)), col, true)
