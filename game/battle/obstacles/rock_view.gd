extends Node2D
## 障碍物显示：地面保持独立。原64px渲染中脚底锚点(32,45)，可见高度34px。
func _ready() -> void:
	var sprite := Sprite2D.new()
	sprite.name = "RockSprite"
	sprite.texture = preload("res://battle/art/terrain/rocks/upright_rock.png")
	sprite.centered = false
	sprite.offset = Vector2(-32,-45)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	sprite.material = mat
	add_child(sprite)
