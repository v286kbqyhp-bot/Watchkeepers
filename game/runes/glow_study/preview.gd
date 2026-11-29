extends Control

## 试样颜色，待与武器共同审阅。
@export var glow_color := Color(0.63, 0.25, 1.0)
## 刻印自发光倍率。0 为关闭，0.7 为当前试样值。
@export_range(0.0, 5.0) var glyph_energy := 0.7
## 石头边缘自发光倍率。
@export_range(0.0, 1.0) var edge_energy := 0.4
## 石体整体自发光倍率。
@export_range(0.0, 1.0) var stone_energy := 0.25
## 外层晶面的不透明度，越低越清楚地透出背面的晶面。
@export_range(0.05, 1.0) var opacity := 0.48
## 屏幕光晕倍率。Compatibility 渲染也使用此光晕。
@export_range(0.0, 2.0) var glow_strength := 0.7
## 光晕采样间距，单位为预览内部像素。
@export_range(1.0, 12.0) var glow_radius := 3.0
## 原图 8×8 单元坐标，仅选一枚做材质试样，尚未关联具体能力。
@export var glyph_cell := Vector2i(1, 0)
## 悬浮高度振幅，单位为预览模型单位。
@export var float_amplitude := 0.045

var stone: Node3D
var elapsed := 0.0
var stone_material: ShaderMaterial
var glow_material: ShaderMaterial
var interior_material: ShaderMaterial
var visual: Node3D

func _ready() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(640, 480)
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.msaa_3d = Viewport.MSAA_4X
	add_child(viewport)
	var world := Node3D.new()
	viewport.add_child(world)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color(0.025, 0.035, 0.055)
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color(0.6, 0.7, 0.8)
	environment.environment.ambient_light_energy = 0.45
	world.add_child(environment)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-50, -25, 0)
	light.light_energy = 1.1
	world.add_child(light)
	var rim_light := DirectionalLight3D.new()
	rim_light.rotation_degrees = Vector3(35, 110, 0)
	rim_light.light_energy = 0.8
	world.add_child(rim_light)
	visual = preload("res://runes/rune_visual.gd").new()
	world.add_child(visual)
	visual.set_process(false)
	stone = visual.stone
	stone_material = visual.stone_material
	interior_material = visual.interior_material
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 3.7
	world.add_child(camera)
	camera.position = Vector3(0, 4.5, 3.2)
	camera.look_at(Vector3.ZERO)
	var display := TextureRect.new()
	display.texture = viewport.get_texture()
	display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	display.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	display.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(display)
	display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glow_material = ShaderMaterial.new()
	glow_material.shader = preload("res://runes/glow_study/glow.gdshader")
	display.material = glow_material

func _process(delta: float) -> void:
	elapsed += delta
	stone.position.y = sin(elapsed * 1.4) * float_amplitude
	stone.rotation.y = sin(elapsed * 0.6) * 0.14
	update_materials()

func update_materials() -> void:
	visual.glow_color = glow_color
	visual.glyph_energy = glyph_energy
	visual.edge_energy = edge_energy
	visual.stone_energy = stone_energy
	visual.glyph_cell = glyph_cell
	visual.opacity = opacity
	visual.update_materials()
	glow_material.set_shader_parameter("glow_strength", glow_strength)
	glow_material.set_shader_parameter("glow_radius", glow_radius)
