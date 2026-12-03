extends Node
## 营地自己的表现时钟。时刻以小时计，一昼夜时长以实际秒计。
@export_range(0.0, 24.0, 0.05) var start_hour := 7.5
@export_range(1.0, 1800.0, 1.0, "or_greater") var cycle_seconds := 120.0

# 来自原 HD-2D 大气控制器的钟表色标，末尾接回午夜。
const AMBIENT_NODES := [
	[0.0, Color(0.32, 0.40, 0.66)], [4.5, Color(0.36, 0.44, 0.70)],
	[6.1, Color(0.84, 0.72, 0.80)], [7.5, Color(0.96, 0.90, 0.82)],
	[10.0, Color(0.98, 0.99, 1.00)], [13.5, Color(1.00, 0.99, 0.96)],
	[16.2, Color(0.99, 0.91, 0.78)], [17.65, Color(0.94, 0.74, 0.68)],
	[18.85, Color(0.62, 0.48, 0.72)], [21.0, Color(0.35, 0.43, 0.68)],
	[24.0, Color(0.32, 0.40, 0.66)],
]
const MeadowGrass := preload("res://camp/camp_meadow_grass.gd")
const TreeShadows := preload("res://camp/camp_tree_shadows.gd")
# 两张林隙原图的亮带每向下一个纹素向左一个纹素。场景坐标使用原画 640×360。
const PAINTED_SLOPE := -1.0
const FAR_AIM_Y := 126.0
const STAGE_AIM_Y := 194.0
const ORBIT_RADIUS := Vector2(292.0, 218.0)

@onready var world: Node2D = $"../CampWorld"
@onready var display: ColorRect = $"../03c_CampLens/Grade"
@onready var grade: ShaderMaterial = display.material
@onready var far_mist: ShaderMaterial = world.get_node("01_FarForestLayers/DistantMist").material
@onready var grass: MeadowGrass = world.get_node("00_BattleGroundBase/MeadowGrass")
@onready var ground: Sprite2D = world.get_node("00_BattleGroundBase/ParallelGroundSprite")
@onready var hearth: PointLight2D = world.get_node("03_CampStage/Campfire/HearthLight")
@onready var sun: PointLight2D = world.get_node("03b_NearForestAndLight/MainSunbeams/SunlightOnStage")
@onready var canopy_shadow: Sprite2D = world.get_node("00_BattleGroundBase/GroundCanopyShadows")
@onready var tree_shadows: TreeShadows = world.get_node("00_BattleGroundBase/TreeShadows")
@onready var canopy_origin := canopy_shadow.position
@onready var overhead_canopy: Node2D = world.get_node("03b_NearForestAndLight/TopCanopy")
@onready var horizon: Node2D = world.get_node("00_FarHorizonBackdrop")
@onready var skylight: Node2D = horizon.get_node("DistantRays_0010")
@onready var sky_material: ShaderMaterial = skylight.get_node("Tile_1").material
@onready var sky_opacity := skylight.modulate.a
@onready var main_beam: Node2D = sun.get_parent()
@onready var morning_sun_energy := sun.energy
@onready var morning_hearth_energy := hearth.energy
@onready var shafts: Array[Node2D] = [
	world.get_node("01_FarForestLayers/FarSunbeams"),
	main_beam,
]
var shaft_opacities := PackedFloat32Array()
var shaft_rest: Array[Transform2D] = []
var source_focus_x := 0.0
var sun_position := Vector2.ZERO
var sun_texture_center := Vector2.ZERO
var foot_shadows: Array[Polygon2D] = []
var shadow_rest: Array[Transform2D] = []
var shadow_radii := PackedFloat32Array()
var hour := 0.0
var elapsed := 0.0

func _ready() -> void:
	overhead_canopy.visibility_changed.connect(sync_canopy_visibility)
	sync_canopy_visibility()
	for shaft in shafts:
		shaft_opacities.append(shaft.modulate.a)
		shaft_rest.append(shaft.transform)
	# 取原林隙点灯的轴线与队伍头肩所在平面的交点，作为晨午暮共同的光束基准。
	var original_source := world.to_local(sun.global_position)
	source_focus_x = original_source.x + PAINTED_SLOPE * (STAGE_AIM_Y - original_source.y)
	sun_texture_center = sun.position + sun.offset
	var stage := world.get_node("03_CampStage")
	for prop in stage.get_children():
		for child in prop.get_children():
			if child is Polygon2D and child.show_behind_parent and child.name in [&"FootShadow", &"PitGroundShadow"]:
				foot_shadows.append(child)
				shadow_rest.append(child.transform)
				var radius := 0.0
				for point: Vector2 in child.polygon:
					radius = maxf(radius, absf(point.x))
				shadow_radii.append(radius)
	grade.set_shader_parameter("hearth_falloff", hearth.texture)
	grass.set_wind_time(elapsed)
	set_hour(start_hour)
	sync_light_projection()

func sync_canopy_visibility() -> void:
	canopy_shadow.visible = overhead_canopy.is_visible_in_tree()

func sync_light_projection() -> void:
	tree_shadows.sync_light_projection(world, hearth)
	# 与 PointLight2D 的纹理、中心和半径同源。使用镜头局部 UV，支持裁幅和视差。
	var light_to_display := display.get_global_transform().affine_inverse() * hearth.global_transform
	var center := (light_to_display * hearth.offset) / display.size
	var extent := light_to_display.get_scale().abs() * hearth.texture.get_size() * hearth.texture_scale / display.size
	grade.set_shader_parameter("hearth_uv", Vector4(center.x, center.y, 1.0 / extent.x, 1.0 / extent.y))
	var world_scale := world.global_transform.get_scale()
	sky_material.set_shader_parameter("sky_frame", Vector4(world.global_position.x, world.global_position.y, 1.0 / world_scale.x, 1.0 / world_scale.y))
	align_sun_light()

func align_sun_light() -> void:
	# 点灯原点决定法线受光方向，offset 反向补偿，使灯的纹理仍与可见光束对齐。
	sun.position = main_beam.to_local(world.to_global(sun_position))
	sun.offset = sun_texture_center - sun.position

func advance(delta: float) -> void:
	if delta <= 0.0:
		return
	elapsed += delta
	grass.set_wind_time(elapsed)
	far_mist.set_shader_parameter("wind_seconds", elapsed)
	set_hour(hour + delta * 24.0 / cycle_seconds)

static func ambient_at(t: float) -> Color:
	for i in range(1, AMBIENT_NODES.size()):
		var end_hour: float = AMBIENT_NODES[i][0]
		if t <= end_hour:
			var start: Color = AMBIENT_NODES[i - 1][1]
			return start.lerp(AMBIENT_NODES[i][1], smoothstep(AMBIENT_NODES[i - 1][0], end_hour, t))
	return AMBIENT_NODES[0][1]

static func plateau(t: float, a: float, b: float, c: float, d: float) -> float:
	return smoothstep(a, b, t) * (1.0 - smoothstep(c, d, t))

func set_hour(value: float) -> void:
	hour = fposmod(value, 24.0)
	var dawn := plateau(hour, 5.1, 6.0, 7.2, 8.4)
	var day := plateau(hour, 6.2, 8.2, 16.3, 18.4)
	var dusk := plateau(hour, 16.4, 17.3, 18.4, 19.5)
	var night := 1.0 - plateau(hour, 5.4, 7.0, 17.5, 19.4)
	var angle := (hour - 6.0) * PI / 12.0
	var elevation := sin(angle) * 72.0
	var horizon := Color(1.0, 0.72, 0.52) if hour < 12.0 else Color(1.0, 0.48, 0.18)
	var low_angle := pow(clampf(1.0 - elevation / 35.0, 0.0, 1.0), 1.25)
	var sunshine := Color(1.0, 0.97, 0.90).lerp(horizon, low_angle)
	var above_horizon := smoothstep(-5.0, 5.0, elevation)
	var sky_key := Color(0.56, 0.74, 1.0).lerp(sunshine, above_horizon)
	var ambient := ambient_at(hour)

	var shadows := Color(0.84, 0.90, 1.00).lerp(Color(0.56, 0.64, 0.94), night)
	shadows = shadows.lerp(Color(0.58, 0.68, 0.98), dawn * 0.92)
	shadows = shadows.lerp(Color(0.66, 0.34, 0.58), dusk * 0.95)
	grade.set_shader_parameter("ambient_color", ambient)
	grade.set_shader_parameter("sun_color", sky_key)
	grade.set_shader_parameter("sun_strength", lerpf(0.07 * night, 0.17 * clampf(elevation / 24.0, 0.0, 1.0), above_horizon))
	grade.set_shader_parameter("shadow_tint", shadows)
	grade.set_shader_parameter("shadow_tint_strength", lerpf(0.22, 0.44, maxf(night, maxf(dawn, dusk))))
	grade.set_shader_parameter("exposure_ev", lerpf(0.02, -0.42, night) + dusk * 0.04)
	grade.set_shader_parameter("lift", dawn * 0.004 + day * 0.001 + night * 0.012)
	grade.set_shader_parameter("contrast", 1.05 + dusk * 0.06 - night * 0.016)
	grade.set_shader_parameter("saturation", 1.05 + dusk * 0.09 + dawn * 0.04 - night * 0.03)
	grade.set_shader_parameter("bloom_threshold", lerpf(0.90, 0.73, night) - dusk * 0.05)
	grade.set_shader_parameter("bloom_intensity", lerpf(0.14, 0.28, night) + dusk * 0.07 + dawn * 0.024)
	grade.set_shader_parameter("bloom_tint", Color(1.0, 0.92, 0.78).lerp(Color(1.0, 0.66, 0.38), dusk).lerp(Color(1.0, 0.82, 0.56), night))
	grade.set_shader_parameter("vignette_strength", lerpf(0.16, 0.30, night) + dusk * 0.06)

	var flicker := 0.07 * sin(elapsed * 6.2) + 0.035 * cos(elapsed * 10.5)
	hearth.energy = morning_hearth_energy * (1.0 + 1.80 * night + 0.65 * dusk) * (1.0 + flicker)
	update_sun_path(angle, elevation, sunshine, ambient)
	grade.set_shader_parameter("hearth_adaptation", (night * 0.97 + dusk * 0.12) if hearth.enabled else 0.0)
	canopy_shadow.self_modulate.a = lerpf(1.0, 0.32, night)

	var vapor := Color(0.77, 0.83, 0.80).lerp(Color(0.91, 0.82, 0.68), dawn * 0.65)
	vapor = vapor.lerp(Color(0.91, 0.72, 0.65), dusk * 0.75).lerp(Color(0.62, 0.72, 0.84), night)
	far_mist.set_shader_parameter("mist_tint", vapor)
	far_mist.set_shader_parameter("density", 0.30 + 0.16 * dawn + 0.09 * dusk - 0.03 * night)

func update_sun_path(angle: float, elevation: float, sunshine: Color, ambient: Color) -> void:
	# 镜头面朝北，右为东。天空亮区和人物点灯共用这一条东升西落的椭圆投影。
	var east := cos(angle)
	var altitude := sin(angle)
	sun_position = Vector2(source_focus_x + ORBIT_RADIUS.x * east, ground.position.y - ORBIT_RADIUS.y * altitude)
	var direct := smoothstep(0.0, 10.0, elevation)
	var high_sun := smoothstep(30.0, 70.0, elevation)
	var slope := (source_focus_x - sun_position.x) / maxf(STAGE_AIM_Y - sun_position.y, 45.0)
	var tint := sunshine * ambient
	tint.b *= 0.86
	sky_material.set_shader_parameter("sun_position", sun_position)
	skylight.modulate = Color(tint, sky_opacity * smoothstep(-12.0, 10.0, elevation))
	for i in shafts.size():
		var aim_y := FAR_AIM_Y if i == 0 else STAGE_AIM_Y
		# 水平错切只改变光束方向，原图上下边缘继续藏在树冠和地面内。
		var shear := slope - PAINTED_SLOPE
		var project := Transform2D(Vector2.RIGHT, Vector2(shear, 1.0), Vector2(-shear * aim_y, 0.0))
		shafts[i].transform = project * shaft_rest[i]
		shafts[i].modulate = Color(tint, shaft_opacities[i] * direct * lerpf(1.0, 0.75, high_sun))

	align_sun_light()
	sun.height = lerpf(64.0, 142.0, maxf(altitude, 0.0))
	sun.color = sunshine * Color(1.0, 0.98, 0.84)
	sun.energy = morning_sun_energy * direct * lerpf(0.91, 0.70, high_sun)
	tree_shadows.set_light(east, altitude, direct if sun.enabled else 0.0, hearth.energy if hearth.enabled else 0.0)

	# 人物和灌木的脚影从接地点向背光侧延伸。
	var cast := -east * direct * 1.35 / (0.82 + maxf(altitude, 0.0))
	for i in foot_shadows.size():
		var rest := shadow_rest[i]
		foot_shadows[i].position = rest.origin + Vector2(cast * shadow_radii[i], 0.0)
		foot_shadows[i].scale = rest.get_scale() * Vector2(1.0 + absf(cast), 1.0)
	canopy_shadow.position = canopy_origin + Vector2(12.0 * cast, 0.0)
