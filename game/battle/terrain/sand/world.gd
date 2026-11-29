extends "res://battle/terrain/water/world.gd"
var sand_enabled := true
func _ready() -> void:
	super._ready()
	water_material.shader = preload("res://battle/terrain/sand/ground_sand.gdshader")
	water_material.set_shader_parameter("sand_color",preload("res://battle/art/terrain/sand/sand_color.jpg"))
	water_material.set_shader_parameter("sand_height",preload("res://battle/art/terrain/sand/sand_height.jpg"))
	water_material.set_shader_parameter("sand_normal",preload("res://battle/art/terrain/sand/sand_normal.jpg"))
	set_layout(1)
	set_sand_layout(1)
func set_sand_layout(value: int) -> void:
	var regions := Image.create(12,12,false,Image.FORMAT_R8)
	regions.fill(Color.BLACK)
	var cells := [Vector2i(2,4),Vector2i(2,5),Vector2i(3,5),Vector2i(4,5),Vector2i(3,6),Vector2i(4,6),Vector2i(5,5)]
	if value == 2:
		cells = [Vector2i(0,1),Vector2i(1,0),Vector2i(1,5),Vector2i(2,5),Vector2i(2,6),Vector2i(6,2)]
	if value == 3:
		cells = [Vector2i(2,1),Vector2i(3,1),Vector2i(4,1),Vector2i(1,2),Vector2i(1,3),Vector2i(2,4),Vector2i(3,5),Vector2i(4,5),Vector2i(5,5),Vector2i(6,4),Vector2i(5,3),Vector2i(5,2)]
	for c in cells:
		regions.set_pixel(c.x+2,c.y+2,Color.WHITE)
	water_material.set_shader_parameter("sand_regions",ImageTexture.create_from_image(regions))
func handle_key(key: int) -> void:
	if key == KEY_S:
		sand_enabled = not sand_enabled
		water_material.set_shader_parameter("sand_enabled",sand_enabled)
	elif key == KEY_3:
		set_sand_layout(3)
	elif key == KEY_1 or key == KEY_2:
		set_sand_layout(1 if key == KEY_1 else 2)
	else:
		super.handle_key(key)
