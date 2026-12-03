extends Node2D
## 箭头在棋盘平面投影；从受推单位当前格指向预计落点格，无前端横杠。
const Board = preload("res://battle/board/board_state.gd")
const Ghost = preload("res://battle/presentation/unit_preview_ghost.gd")
var entries: Array[Dictionary] = []
var ghosts: Dictionary = {}
var markers: Array[Label] = []
var object_parent: Node2D

func forget_unit(unit: Node2D) -> void:
	clear()
	if ghosts.has(unit):
		ghosts[unit].queue_free()
		ghosts.erase(unit)

func clear() -> void:
	entries.clear()
	for ghost in ghosts.values(): ghost.hide()
	for marker in markers: marker.hide()
	queue_redraw()

func update_preview(prediction: Array[Dictionary]) -> void:
	clear()
	entries = prediction.duplicate() # 不清空调用方锁定的攻击快照。
	var marker_index := 0
	for entry in entries:
		var unit: Node2D = entry.unit
		if entry.blocked == "":
			if not ghosts.has(unit):
				ghosts[unit] = Ghost.create(unit, object_parent, true)
			Ghost.place(ghosts[unit], unit, entry.destination)
		elif entry.blocked != "edge":
			if marker_index == markers.size():
				var marker := Label.new()
				marker.text = "💥"
				var font := SystemFont.new()
				font.font_names = PackedStringArray(["Apple Color Emoji", "Segoe UI Emoji", "Noto Color Emoji"])
				marker.add_theme_font_override("font", font)
				marker.add_theme_font_size_override("font_size", 16)
				marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
				marker.z_index = 20
				add_child(marker)
				markers.append(marker)
			var marker := markers[marker_index]
			marker.position = entry.contact - marker.get_minimum_size() * 0.5
			marker.show()
			marker_index += 1
	queue_redraw()

static func project_arrow(cell: Vector2i, direction: Vector2i, along: float, across: float) -> Vector2:
	var side := Vector2(-direction.y, direction.x)
	return Board.to_world(Vector2(cell) + Vector2(direction) * along + side * across)

func _draw() -> void:
	for entry in entries:
		var polygon := PackedVector2Array()
		for point in [Vector2(0,-0.09),Vector2(0.58,-0.09),Vector2(0.58,-0.25),Vector2(1,0),Vector2(0.58,0.25),Vector2(0.58,0.09),Vector2(0,0.09)]:
			polygon.append(project_arrow(entry.cell, entry.direction, point.x, point.y))
		draw_colored_polygon(polygon, Ghost.YELLOW)

func _exit_tree() -> void:
	for ghost in ghosts.values():
		if is_instance_valid(ghost): ghost.queue_free()
