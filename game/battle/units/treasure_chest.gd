extends Node2D
## 只参与实体脚底排序与传送演出。箱子的内容由关卡传入战场。
const CLOSED := preload("res://battle/art/treasure/closed.png")
const SURFACE := preload("res://battle/units/treasure_chest.gdshader")
var sprite := Sprite2D.new()

func _ready() -> void:
	sprite.texture = CLOSED
	sprite.centered = false
	sprite.offset = Vector2(-24, -30)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var surface := ShaderMaterial.new()
	surface.shader = SURFACE
	sprite.material = surface
	add_child(sprite)
