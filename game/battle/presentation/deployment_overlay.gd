extends Node2D
## 一层绘制所有合法部署格，绝不为每格实例化场景。
const Board = preload("res://battle/board/board_state.gd")
var state: Resource
var hovered := Vector2i(-1,-1)
var use_valid_cells := false
var valid_cells: Array[Vector2i] = []
## 整片区域同相呼吸，周期单位为秒；只绘制填充，不绘制格子边框。
@export_range(0.5,4.0,0.1) var pulse_seconds := 1.8
var pulse_time := 0.0

func _process(delta: float) -> void:
	if not state or not state.deploying:
		pulse_time = 0.0
		return
	pulse_time = fmod(pulse_time + delta, pulse_seconds)
	queue_redraw()

func _draw() -> void:
	if not state or not state.deploying:
		return
	var pulse := 0.5 - 0.5 * cos(TAU * pulse_time / pulse_seconds)
	var fill_alpha := pulse * 0.18 # 不透明度在 0%～18% 之间变化，峰值沿用最初静态效果。
	for cell in (valid_cells if use_valid_cells else state.flag_cells("deployable")):
		var center: Vector2 = Board.to_world(Vector2(cell))
		var points := PackedVector2Array([center+Vector2(0,-12),center+Vector2(24,0),center+Vector2(0,12),center+Vector2(-24,0)])
		var active: bool = cell == hovered
		draw_colored_polygon(points,Color(.22,.92,.44,.30 if active else fill_alpha))
