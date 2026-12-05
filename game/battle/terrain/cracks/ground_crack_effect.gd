extends Node2D
## 路线C视觉组件。外部传入格子与种子；不改变地形，不生成敌人。
signal finished
const Board = preload("res://battle/board/board_state.gd")
const DURATION := 3.8
const FULLY_OPEN := 1.0
const FADE_START := 2.8
var clock := 0.0
var dust_clock := 0.0
var playing := false
var manual := false
var held_open := false
var crack_material: ShaderMaterial
var dust: Node2D
var particles: Array[Dictionary] = []
var last_cell := Vector2i(-1,-1)

static func seed_for_cell(cell: Vector2i) -> int:
	return cell.x * 31 + cell.y * 79 + 11

func _ready() -> void:
	z_index = -2
	var plane := Polygon2D.new()
	plane.name = "CrackOverlay"
	plane.polygon = Board.diamond(Vector2.ZERO)
	crack_material = ShaderMaterial.new()
	crack_material.shader = preload("res://battle/terrain/cracks/radial_crack.gdshader")
	plane.material = crack_material
	add_child(plane)
	dust = Node2D.new()
	dust.name = "DustOverlay"
	dust.z_index = 3
	dust.draw.connect(_draw_dust)
	add_child(dust)
	visible = false

func play(cell: Vector2i, pattern_seed: int = 1, hold_open: bool = false) -> void:
	last_cell = cell
	position = Board.to_world(Vector2(cell))
	held_open = hold_open
	crack_material.set_shader_parameter("seed",float(pattern_seed))
	particles.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = pattern_seed
	for i in range(16):
		particles.append({"birth":0.65+float(i)*0.065,"life":rng.randf_range(0.65,1.1),
		"x":rng.randf_range(-10,10),"y":rng.randf_range(-3,3),
		"vx":rng.randf_range(-5,5),"rise":rng.randf_range(7,13),"size":rng.randf_range(2.0,3.2)})
	playing = true
	set_time(0.10 if hold_open else 0.0) # 交回玩家时第一帧已经有短裂，编辑器 C 仍从零播放。

func set_time(value: float) -> void:
	clock = maxf(value, 0.0) if held_open else clampf(value, 0.0, DURATION)
	visible = held_open or clock < DURATION
	dust_clock = fmod(clock, DURATION) if held_open else clock
	var growth := 0.0
	if clock < 0.28:
		growth = floor(clock/0.28*3.0)/3.0*0.48
	elif clock < 0.52:
		growth = 0.48
	else:
		growth = 0.48+0.52*floor(clampf((clock-0.52)/0.48,0.0,1.0)*4.0)/4.0
	crack_material.set_shader_parameter("growth",growth)
	crack_material.set_shader_parameter("opacity",1.0 if held_open else 1.0-clampf((clock-FADE_START)/0.8,0.0,1.0))
	dust.queue_redraw()
	if playing and not held_open and clock >= DURATION:
		playing = false
		finished.emit()

## 保持同一条成形裂纹，出土或撞上堵洞者时从原扬尘段重新起烟。
func disturb() -> void:
	set_time(FULLY_OPEN)

func finish_emergence() -> void:
	held_open = false
	set_time(minf(clock, FADE_START))

func _process(delta: float) -> void:
	if playing and not manual:
		set_time(clock+delta)

func _draw_dust() -> void:
	for p in particles:
		var age: float = dust_clock-p.birth
		if age < 0.0 or age >= p.life:
			continue
		var t: float = age/p.life
		var center := Vector2(p.x+p.vx*age,p.y-p.rise*age).round()
		var radius: float = floor(p.size*(0.7+t*0.8))
		var alpha: float = floor((1.0-t)*4.0)/4.0*0.55
		var color := Color(0.56,0.47,0.32,alpha)
		dust.draw_rect(Rect2(center-Vector2(radius,1),Vector2(radius*2.0+1,3)),color)
		dust.draw_rect(Rect2(center-Vector2(1,radius),Vector2(3,radius*2.0+1)),Color(0.65,0.55,0.38,alpha*0.65))
