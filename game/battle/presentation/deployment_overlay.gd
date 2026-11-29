extends Node2D
## 一层绘制所有合法部署格，绝不为每格实例化场景。
const Board = preload("res://battle/board/board_state.gd")
var state: Resource
var hovered := Vector2i(-1,-1)

func _draw() -> void:
	if not state or not state.deploying:
		return
	for cell in state.flag_cells("deployable"):
		var center: Vector2 = Board.to_world(Vector2(cell))
		var points := PackedVector2Array([center+Vector2(0,-12),center+Vector2(24,0),center+Vector2(0,12),center+Vector2(-24,0)])
		var active: bool = cell == hovered
		draw_colored_polygon(points,Color(.22,.92,.44,.30 if active else .18))
		points.append(points[0])
		draw_polyline(points,Color(.43,1.,.60,1. if active else .8),1.,false)
