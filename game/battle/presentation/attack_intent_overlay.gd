extends Node2D
## 仅显示受威胁格，不显示敌方移动范围，不决定 AI 的攻击目标。
const Board = preload("res://battle/board/board_state.gd")
@export_range(0.5,4.0,0.1) var pulse_seconds := 1.8
var state: Resource
var pulse_time := 0.0
var use_runtime_cells := false
var runtime_cells: Array[Vector2i] = []
var quake_cells: Array[Vector2i] = []

func set_quake_cells(cells: Array[Vector2i]) -> void:
	quake_cells = cells
	visible = not runtime_cells.is_empty() or not quake_cells.is_empty()
	queue_redraw()

func set_runtime_cells(cells: Array[Vector2i]) -> void:
	use_runtime_cells = true
	runtime_cells = cells
	visible = not cells.is_empty() or not quake_cells.is_empty()
	queue_redraw()

func _process(delta: float) -> void:
	pulse_time = fmod(pulse_time+delta,pulse_seconds)
	queue_redraw()

func _draw() -> void:
	if not state:
		return
	var pulse := 0.5-0.5*cos(TAU*pulse_time/pulse_seconds)
	# 实际攻击预告不能在呼吸低谷消失；旧静态展示仍保留原参数。
	var alpha := .22+pulse*.12 if use_runtime_cells else pulse*.18
	var mark_color := Color(1.0,.12,.16,.65+pulse*.20 if use_runtime_cells else pulse*.30)
	for cell in (runtime_cells if use_runtime_cells else state.flag_cells("threatened")):
		_draw_warning(cell, Color(1.0,.12,.16,alpha), mark_color)
	for cell in quake_cells:
		_draw_warning(cell, Color(1.0,.72,.12,.30 + pulse*.12), Color(1.0,.84,.32,1.0))

func _draw_warning(cell: Vector2i, fill: Color, mark: Color) -> void:
	var center := Board.to_world(Vector2(cell))
	var points := Board.diamond(center)
	draw_colored_polygon(points, fill)
	points.append(points[0])
	draw_polyline(points, fill, 1., false)
	_draw_ground_rect(center, Rect2(-.09,-.36,.18,.48), mark)
	_draw_ground_rect(center, Rect2(-.09,.24,.18,.16), mark)

func _draw_ground_rect(center: Vector2, rect: Rect2, color: Color) -> void:
	var corners := PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)])
	var projected := PackedVector2Array()
	for p in corners:
		projected.append(center + Board.project_offset(p))
	draw_colored_polygon(projected,color)
