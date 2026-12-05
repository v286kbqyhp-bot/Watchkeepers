extends Node2D
## 箭头在棋盘平面投影；从受推单位当前格指向预计落点格，无前端横杠。
const Board = preload("res://battle/board/board_state.gd")
const Ghost = preload("res://battle/presentation/unit_preview_ghost.gd")
const IMPACT_SECONDS := 3.0 / 60.0
var entries: Array[Dictionary] = []
var ghosts: Dictionary = {}
var markers: Array[Label] = []
var object_parent: Node2D
var arrows := Node2D.new()
var _directions := {}
var _impact_time_left: Dictionary[Label, float] = {}
var _marker_font := SystemFont.new()

func _ready() -> void:
	# 先更新上一帧已显示的图标。单位稍后触到格边时，新图标能完整绘出第一帧。
	process_priority = -1
	set_process(false)
	_marker_font.font_names = PackedStringArray(["Apple Color Emoji", "Segoe UI Emoji", "Noto Color Emoji"])
	arrows.name = "PushDirections"
	arrows.z_index = 2 # 高于单位脚底；四邻站满时也能看见方向。
	arrows.hide()
	add_child(arrows)
	arrows.draw.connect(_draw_arrows)

func forget_unit(unit: Node2D) -> void:
	clear()
	if ghosts.has(unit):
		ghosts[unit].queue_free()
		ghosts.erase(unit)

## 收起瞄准预演。实战接触图标各自计时，允许占位或血量在此期间刷新。
func clear() -> void:
	entries.clear()
	_directions = {}
	arrows.hide()
	for ghost in ghosts.values(): ghost.hide()
	for marker in markers: marker.hide()

func update_preview(prediction: Array[Dictionary], footprint: Dictionary = {}) -> void:
	clear()
	entries = prediction.duplicate()
	_directions = footprint.duplicate()
	if _directions.is_empty():
		for entry in entries: _directions[entry.cell] = entry.direction
	arrows.visible = not _directions.is_empty()
	arrows.queue_redraw()
	var marker_index := 0
	for entry in entries:
		if entry.blocked == "edge": continue
		var unit: Node2D = entry.unit
		if not ghosts.has(unit):
			ghosts[unit] = Ghost.create(unit, object_parent, true)
		var landing := Board.to_world(Vector2(entry.destination))
		if entry.blocked != "":
			landing = entry.contact
			if marker_index == markers.size():
				markers.append(_create_marker())
			_show_marker(markers[marker_index], landing)
			marker_index += 1
		Ghost.place_at(ghosts[unit], unit, landing)

func _create_marker() -> Label:
	var marker := Label.new()
	marker.text = "💥"
	marker.add_theme_font_override("font", _marker_font)
	marker.add_theme_font_size_override("font_size", 16)
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marker.z_index = 20
	add_child(marker)
	return marker

func _show_marker(marker: Label, contact: Vector2) -> void:
	marker.position = contact - marker.get_minimum_size() * 0.5
	marker.show()

func show_impact(contact: Vector2) -> void:
	var marker := _create_marker()
	_show_marker(marker, contact)
	_impact_time_left[marker] = IMPACT_SECONDS
	set_process(true)

func _process(delta: float) -> void:
	for marker: Label in _impact_time_left.keys():
		_impact_time_left[marker] -= delta
		if _impact_time_left[marker] <= 0.000001:
			_impact_time_left.erase(marker)
			marker.hide()
			marker.queue_free()
	if _impact_time_left.is_empty():
		set_process(false)

static func project_arrow(cell: Vector2i, direction: Vector2i, along: float, across: float) -> Vector2:
	var side := Vector2(-direction.y, direction.x)
	return Board.to_world(Vector2(cell) + Vector2(direction) * along + side * across)

func _draw_arrows() -> void:
	for cell: Vector2i in _directions:
		var direction: Vector2i = _directions[cell]
		var length := 1.0 if Board.inside(cell+direction) else 0.5
		var polygon := PackedVector2Array()
		for point in [Vector2(0,-0.09),Vector2(0.58,-0.09),Vector2(0.58,-0.25),Vector2(1,0),Vector2(0.58,0.25),Vector2(0.58,0.09),Vector2(0,0.09)]:
			polygon.append(project_arrow(cell, direction, point.x * length, point.y))
		arrows.draw_colored_polygon(polygon, Ghost.YELLOW)

func _exit_tree() -> void:
	for ghost in ghosts.values():
		if is_instance_valid(ghost): ghost.queue_free()
