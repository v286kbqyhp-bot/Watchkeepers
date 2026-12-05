extends Node2D
## 一层绘制所有地洞，只消费地图状态，不处理坠落死亡。
const Board = preload("res://battle/board/board_state.gd")
var shader_material: ShaderMaterial
func _ready() -> void:
	z_index = -5
	# 显式在洞层之前复制地面，避免读到自身或之后的单位/提示层。
	var ground_copy := BackBufferCopy.new()
	ground_copy.name = "GroundColorCapture"
	ground_copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(ground_copy)
	var polygon := Polygon2D.new()
	polygon.polygon = Board.diamond(Board.CENTER,Board.SIDE)
	shader_material = ShaderMaterial.new()
	shader_material.shader = preload("res://battle/terrain/pit/parallax_pit.gdshader")
	shader_material.set_shader_parameter("noise_texture",preload("res://battle/art/terrain/ground/blend_breakup.png"))
	polygon.material = shader_material
	add_child(polygon)
func set_cells(cells: Array[Vector2i]) -> void:
	var image := Image.create(8,8,false,Image.FORMAT_R8)
	image.fill(Color.BLACK)
	for cell in cells:
		image.set_pixel(cell.x,cell.y,Color.WHITE)
	shader_material.set_shader_parameter("pit_cells",ImageTexture.create_from_image(image))
	visible = not cells.is_empty()
func set_time(seconds: float) -> void:
	shader_material.set_shader_parameter("clock",seconds)
