extends Node2D
## Shared, continuous fog layer. State survives unit departure; no lifetime timer.
const Board = preload("res://battle/board/board_state.gd")
const RISE_SECONDS := 1.6
var ages: Dictionary = {}
var clock := 0.0
var fog_material: ShaderMaterial
var data := Image.create(12,12,false,Image.FORMAT_R8)
var data_texture: ImageTexture

func _ready() -> void:
	z_index = 5
	data.fill(Color.BLACK)
	data_texture = ImageTexture.create_from_image(data)
	var noise := FastNoiseLite.new()
	noise.seed = 821
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.025
	noise.fractal_octaves = 3
	var texture := NoiseTexture2D.new()
	texture.width = 256
	texture.height = 256
	texture.seamless = true
	texture.noise = noise
	fog_material = ShaderMaterial.new()
	fog_material.shader = preload("res://battle/terrain/sand/sandstorm.gdshader")
	fog_material.set_shader_parameter("noise_tex",texture)
	fog_material.set_shader_parameter("dust_cells",data_texture)
	var plane := Polygon2D.new()
	var bounds := Board.BOUNDS.grow(42.0)
	plane.polygon = PackedVector2Array([bounds.position,Vector2(bounds.end.x,bounds.position.y),bounds.end,Vector2(bounds.position.x,bounds.end.y)])
	plane.material = fog_material
	add_child(plane)
	visible = false

func set_cells(cells: Array[Vector2i]) -> void:
	for cell in ages.keys():
		if cell not in cells:
			ages.erase(cell)
	for cell in cells:
		if not ages.has(cell):
			ages[cell] = 0.0
	visible = not ages.is_empty()
	_update_texture()

func _update_texture() -> void:
	data.fill(Color.BLACK)
	for cell in ages:
		var amount := smoothstep(0.0,RISE_SECONDS,float(ages[cell]))
		data.set_pixel(cell.x+2,cell.y+2,Color(amount,0,0,1))
	data_texture.update(data)

func _process(delta: float) -> void:
	advance(delta)

func advance(delta: float) -> void:
	clock += delta
	var growing := false
	for cell in ages:
		if ages[cell] < RISE_SECONDS:
			ages[cell] = minf(float(ages[cell])+delta,RISE_SECONDS)
			growing = true
	if growing:
		_update_texture()
	fog_material.set_shader_parameter("clock",clock)
