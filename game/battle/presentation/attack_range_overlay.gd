extends Node2D
## 紫色选择范围恒定不透明度；红框仅保留四角各自的三分之一边长。
const Board = preload("res://battle/board/board_state.gd")
var cells: Array[Vector2i] = []
var hovered := Vector2i(-1,-1)
var show_corners := false
func corners(cell: Vector2i) -> PackedVector2Array:
	var p := Board.to_world(Vector2(cell))
	return PackedVector2Array([p+Vector2(0,-12),p+Vector2(24,0),p+Vector2(0,12),p+Vector2(-24,0)])
func _draw() -> void:
	for cell in cells:
		draw_colored_polygon(corners(cell),Color(.65,.28,1.0,.36))
	if not show_corners or hovered not in cells: return
	var points := corners(hovered)
	for i in range(4):
		var corner := points[i]
		var before := corner.lerp(points[(i+3)%4],1.0/3.0)
		var after := corner.lerp(points[(i+1)%4],1.0/3.0)
		draw_polyline(PackedVector2Array([before,corner,after]),Color(1,0,0,1),2.0,true)
