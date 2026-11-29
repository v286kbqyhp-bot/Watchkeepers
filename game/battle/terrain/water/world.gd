extends "res://battle/terrain/base/landscape.gd"
## 水面直接由现有地面材质绘制，不添加水面网格或屏幕拷贝。
var water_material: ShaderMaterial
var water_enabled := true
var paused := false
var elapsed := 0.0
var layout := 1
func _ready() -> void:
	super._ready()
	water_material = get_node("ContinuousGround").material.duplicate() as ShaderMaterial
	water_material.shader = preload("res://battle/terrain/water/ground_water.gdshader")
	get_node("ContinuousGround").material = water_material
	set_layout(1)
func set_layout(value: int) -> void:
	layout = value
	water_material.set_shader_parameter("water_field",load("res://battle/art/terrain/water/fields/field-%d.png" % value))
func set_water_enabled(value: bool) -> void:
	water_enabled = value
	water_material.set_shader_parameter("water_enabled",value)
func _process(delta: float) -> void:
	if not paused:
		elapsed += delta
	if water_material:
		water_material.set_shader_parameter("clock",elapsed)
func handle_key(key: int) -> void:
	match key:
		KEY_SPACE: paused = not paused
		KEY_W: set_water_enabled(not water_enabled)
		KEY_1: set_layout(1)
		KEY_2: set_layout(2)
