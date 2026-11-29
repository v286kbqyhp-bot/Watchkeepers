extends Node2D
const Board = preload("res://battle/board/board_state.gd")
var cells: Array = []
var hovered := Vector2i(-1,-1)
var clock := 0.45
func _process(delta: float) -> void:
	clock = fmod(clock+delta,1.8)
	queue_redraw()
func _draw() -> void:
	var alpha := (0.5-0.5*cos(TAU*clock/1.8))*0.18
	for cell in cells:
		var p: Vector2 = Board.to_world(Vector2(cell))
		draw_colored_polygon(PackedVector2Array([p+Vector2(0,-12),p+Vector2(24,0),p+Vector2(0,12),p+Vector2(-24,0)]),Color(.22,.92,.44,.30 if cell == hovered else alpha))
