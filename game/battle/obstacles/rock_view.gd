extends Node2D
## Stylized Station 苔藓岩石试放：64px 等轴渲染，苔藓底座接地点(32,51)，共享单位 Y 排序。
const ANGLES = [
	preload("res://battle/art/terrain/rocks/stylized_station_rock_0.png"),
	preload("res://battle/art/terrain/rocks/stylized_station_rock_1.png"),
	preload("res://battle/art/terrain/rocks/stylized_station_rock_2.png"),
	preload("res://battle/art/terrain/rocks/stylized_station_rock_3.png"),
]
var variant := 0
var _palette := ShaderMaterial.new()
var cracked := false:
	set(value):
		if cracked == value: return
		cracked = value
		_palette.set_shader_parameter("cracked", value)

func _ready() -> void:
	var sprite := Sprite2D.new()
	sprite.name = "RockSprite"
	sprite.texture = ANGLES[posmod(variant, ANGLES.size())]
	sprite.centered = false
	sprite.offset = Vector2(-32,-51)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_palette.shader = preload("res://battle/obstacles/rock_palette.gdshader")
	_palette.set_shader_parameter("crack_seed", float(variant + 1))
	_palette.set_shader_parameter("cracked", cracked)
	sprite.material = _palette
	add_child(sprite)
