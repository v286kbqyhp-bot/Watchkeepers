extends Node2D
## 复用战场的两个草叶图块。种植点使用营地原画像素，随地面视差整体移动。
const WIND := preload("res://camp/pixel_wind_sway.gdshader")
const BLADES := preload("res://battle/art/terrain/grass/leaves_02_out.tres")
const LEAVES := preload("res://battle/art/terrain/grass/leaves_01_out.tres")

@export var planting_points: PackedVector2Array
var wind_materials: Array[ShaderMaterial] = []

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 16248
	var blades := make_wind_material(BLADES)
	var leaves := make_wind_material(LEAVES)
	for center in planting_points:
		# 屏幕纵深控制簇宽和叶高。中间的火盆与队伍留出空地。
		var depth := smoothstep(166.0, 310.0, center.y)
		var spread := lerpf(9.0, 24.0, depth)
		var count := rng.randi_range(3, 7)
		for i in count:
			var tuft := Sprite2D.new()
			var art: AtlasTexture = LEAVES if i == 1 else BLADES
			tuft.material = leaves if art == LEAVES else blades
			tuft.texture = art.atlas
			tuft.region_enabled = true
			tuft.region_rect = art.region.grow(3.0)
			tuft.offset.y = -8.0
			tuft.light_mask = 6
			tuft.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			var x := rng.randf_range(-spread, spread)
			var y := rng.randf_range(-spread * 0.22, spread * 0.22)
			tuft.position = (center + Vector2(x, y)).round()
			var height := lerpf(0.36, 0.82, depth) * rng.randf_range(0.76, 1.14)
			height *= lerpf(1.0, 0.58, absf(x) / spread)
			tuft.scale = Vector2(height * rng.randf_range(0.78, 1.12), height)
			if i % 3 == 0:
				tuft.flip_h = true
			tuft.self_modulate = Color("#708a50").lerp(Color("#a2b475"), rng.randf())
			add_child(tuft)

func make_wind_material(art: AtlasTexture) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = WIND
	var rect := art.region.grow(3.0)
	mat.set_shader_parameter("atlas_rect", Vector4(rect.position.x, rect.position.y, rect.size.x, rect.size.y))
	mat.set_shader_parameter("amp_px", 2.6)
	mat.set_shader_parameter("speed", 1.6)
	mat.set_shader_parameter("root_uv_y", 0.76)
	mat.set_shader_parameter("top_uv_y", 0.17)
	mat.set_shader_parameter("shade_floor", 0.54)
	wind_materials.append(mat)
	return mat

func set_wind_time(seconds: float) -> void:
	# 将每棵叶子的模型原点还原到地面原画，调整窗口或移动镜头时风仍然连续。
	var slope := -0.038 / global_transform.get_scale().x
	var field := Vector2(slope, -global_position.x * slope)
	for mat in wind_materials:
		mat.set_shader_parameter("wind_seconds", seconds)
		mat.set_shader_parameter("wind_field", field)
