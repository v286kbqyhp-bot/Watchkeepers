class_name ForgeWeaponPedestal
extends Control
## 像素化 3D 武器陈列台组件（直接渲染长剑、长弓、根晶法杖、战锤原 3D 模型）。
## 支持常规成品展示与未制作「蓝图虚影」展示，支持锻造完成时的金光回弹动效。

const RUNE_GLOW_SHADER := preload("res://shop/rune_alpha_glow.gdshader")

const WEAPON_MODELS := {
	"weapon_sword": {
		"scene": preload("res://forge/art/models/weapon_sword.glb"),
		"offset": Vector3(0.0, -0.018, 0.0),
		"inner_rot": Vector3(90.0, 0.0, 0.0),
		"outer_rot": Vector3(0.0, 0.0, 64.0),
		"scale": 1.18,
	},
	"weapon_bow": {
		"scene": preload("res://forge/art/models/weapon_bow.glb"),
		"offset": Vector3(0.02, -0.013, 0.0),
		"inner_rot": Vector3(90.0, 0.0, 0.0),
		"outer_rot": Vector3(0.0, 0.0, 64.0),
		"scale": 0.60,
	},
	"weapon_staff": {
		"scene": preload("res://forge/art/models/weapon_staff.glb"),
		"offset": Vector3(0.02, -1.054, 0.0),
		"inner_rot": Vector3.ZERO,
		"outer_rot": Vector3(0.0, 18.0, -22.0),
		"scale": 0.52,
	},
	"weapon_hammer": {
		"scene": preload("res://forge/art/models/weapon_hammer.glb"),
		"offset": Vector3(-0.025, 0.02, 0.0),
		"inner_rot": Vector3.ZERO,
		"outer_rot": Vector3(0.0, 14.0, -22.0),
		"scale": 1.26,
	},
}

@export var pixel_size := Vector2i(136, 172)

var viewport: SubViewport
var pivot_3d: Node3D
var model_holder: Node3D
var display_rect: TextureRect
var glow_mat: ShaderMaterial
var shadow_poly: Polygon2D

var current_weapon_id := ""
var blueprint_mode := false
var _elapsed := 0.0
var _pop_scale := 1.0
var _pop_vel := 0.0
var _flash_energy := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_build_pedestal()
	resized.connect(_sync_layout)
	_sync_layout()
	if current_weapon_id != "":
		set_weapon(current_weapon_id, blueprint_mode, false)


func _build_pedestal() -> void:
	# 底部椭圆投影（贴合商店陈列品的悬浮体积感）
	shadow_poly = Polygon2D.new()
	var pts := PackedVector2Array()
	for k in 20:
		var a := TAU * float(k) / 20.0
		pts.append(Vector2(cos(a) * 44.0, sin(a) * 11.0))
	shadow_poly.polygon = pts
	shadow_poly.color = Color(0.03, 0.01, 0.02, 0.56)
	add_child(shadow_poly)

	viewport = SubViewport.new()
	viewport.name = "WeaponPixelViewport"
	viewport.size = pixel_size
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_DISABLED
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)

	var world := Node3D.new()
	viewport.add_child(world)

	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#7d6b72")
	e.ambient_light_energy = 0.85
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.environment = e
	world.add_child(env)

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-36.0, -28.0, 0.0)
	key.light_color = Color("#ffe0b2")
	key.light_energy = 1.65
	world.add_child(key)

	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(24.0, 128.0, 0.0)
	fill.light_color = Color("#8fb8ff")
	fill.light_energy = 0.95
	world.add_child(fill)

	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 0.96
	world.add_child(cam)
	cam.position = Vector3(0.0, 0.04, 2.4)
	cam.look_at(Vector3.ZERO)

	pivot_3d = Node3D.new()
	pivot_3d.name = "WeaponFloatPivot"
	world.add_child(pivot_3d)

	model_holder = Node3D.new()
	model_holder.name = "WeaponModelHolder"
	pivot_3d.add_child(model_holder)

	display_rect = TextureRect.new()
	display_rect.texture = viewport.get_texture()
	display_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	display_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	display_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	display_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow_mat = ShaderMaterial.new()
	glow_mat.shader = RUNE_GLOW_SHADER
	display_rect.material = glow_mat
	add_child(display_rect)


func _sync_layout() -> void:
	pivot_offset = size * 0.5
	if display_rect != null:
		display_rect.position = Vector2.ZERO
		display_rect.size = size
	if shadow_poly != null:
		shadow_poly.position = Vector2(size.x * 0.5, size.y * 0.88)


func set_weapon(weapon_id: String, as_blueprint: bool = false, animate_pop: bool = true) -> void:
	var changed := (weapon_id != current_weapon_id) or (as_blueprint != blueprint_mode)
	current_weapon_id = weapon_id
	blueprint_mode = as_blueprint
	if model_holder == null:
		return

	if changed or model_holder.get_child_count() == 0:
		for c in model_holder.get_children():
			model_holder.remove_child(c)
			c.queue_free()

		if WEAPON_MODELS.has(weapon_id):
			var spec: Dictionary = WEAPON_MODELS[weapon_id]
			var ps := spec.scene as PackedScene
			if ps != null:
				var pose_outer := Node3D.new()
				pose_outer.rotation_degrees = spec.outer_rot
				pose_outer.scale = Vector3.ONE * float(spec.scale)
				model_holder.add_child(pose_outer)

				var pose_inner := Node3D.new()
				pose_inner.rotation_degrees = spec.inner_rot
				pose_outer.add_child(pose_inner)

				var inst := ps.instantiate() as Node3D
				inst.position = spec.offset
				if blueprint_mode:
					_apply_blueprint_ghost_material(inst)
				pose_inner.add_child(inst)

	if display_rect != null:
		if blueprint_mode:
			display_rect.modulate = Color(0.68, 0.88, 1.05, 0.86)
		else:
			display_rect.modulate = Color.WHITE

	if animate_pop and changed:
		trigger_forged_pop(0.18)


func _apply_blueprint_ghost_material(root_node: Node3D) -> void:
	var bp_mat := StandardMaterial3D.new()
	bp_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bp_mat.albedo_color = Color(0.32, 0.66, 0.96, 0.72)
	bp_mat.metallic = 0.2
	bp_mat.roughness = 0.35
	bp_mat.emission_enabled = true
	bp_mat.emission = Color("#3a8ee6")
	bp_mat.emission_energy_multiplier = 0.95
	for m in root_node.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).material_override = bp_mat


func trigger_forged_pop(strength: float = 0.26) -> void:
	_pop_vel += strength * 14.0
	_flash_energy = 1.0


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	_elapsed += dt

	if pivot_3d != null:
		pivot_3d.position.y = sin(_elapsed * 1.9) * 0.032
		pivot_3d.rotation.y = sin(_elapsed * 0.85) * 0.28
		pivot_3d.rotation.z = sin(_elapsed * 1.25) * 0.035

	var force := (1.0 - _pop_scale) * 240.0
	_pop_vel = (_pop_vel + force * dt) * exp(-16.0 * dt)
	_pop_scale += _pop_vel * dt
	scale = Vector2.ONE * _pop_scale

	if _flash_energy > 0.0:
		_flash_energy = maxf(0.0, _flash_energy - dt * 2.8)
		if display_rect != null and not blueprint_mode:
			display_rect.modulate = Color.WHITE.lerp(Color(1.38, 1.22, 0.84, 1.0), _flash_energy)
