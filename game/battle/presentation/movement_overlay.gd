extends Node2D
const Board = preload("res://battle/board/board_state.gd")
const ACTIVE_FILL_ALPHA := 0.30
var cells: Array = []
var hovered := Vector2i(-1,-1)
var selection_tile: Polygon2D
var clock := 0.45
func _process(delta: float) -> void:
	clock = fmod(clock+delta,1.8)
	queue_redraw()
func _draw() -> void:
	var alpha := (0.5-0.5*cos(TAU*clock/1.8))*0.18
	for cell in cells:
		var p: Vector2 = Board.to_world(Vector2(cell))
		if is_instance_valid(selection_tile) and selection_tile.visible and selection_tile.position == p:
			continue
		draw_colored_polygon(Board.diamond(p),Color(.22,.92,.44,ACTIVE_FILL_ALPHA if cell == hovered else alpha))
