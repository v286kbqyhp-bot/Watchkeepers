extends Control
## 编辑器专用预览：复用棋盘菱形投影，所有控件点击穿透。
const Board = preload("res://battle/board/board_state.gd")
var editor: Control
var hovered := Vector2i(-1,-1)
var pointer_inside := true
var cursor: PanelContainer
var icon: TextureRect
var caption: Label
var valid_target := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	cursor = PanelContainer.new()
	cursor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cursor)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cursor.add_child(row)
	icon = TextureRect.new()
	icon.custom_minimum_size = Vector2(24,21)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	caption = Label.new()
	caption.theme = editor.theme
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(caption)
	cursor.hide()
	get_window().mouse_exited.connect(func(): pointer_inside = false; clear())
	get_window().mouse_entered.connect(func(): pointer_inside = true)
	get_window().focus_exited.connect(clear)

func clear() -> void:
	hovered = Vector2i(-1,-1)
	cursor.hide()
	queue_redraw()

func _process(_delta: float) -> void:
	update_pointer(get_local_mouse_position())

func update_pointer(point: Vector2) -> void:
	var ui = editor.interaction
	if not pointer_inside or not editor.is_visible_in_tree() or not editor.editing or editor.tool not in ["place","chest","paint","erase","rock","erase_rock","collector"] or not ui._over_board(point):
		clear()
		return
	hovered = editor.brush_cell_at(ui._world_point(point).snappedf(1.0 / 1024.0))
	if not Board.inside(hovered):
		clear()
		return
	valid_target = editor.can_apply_brush(hovered)
	icon.texture = editor.brush_texture()
	caption.text = editor.brush_caption() + ("" if valid_target else " · 不可放置")
	cursor.reset_size()
	cursor.position = point+Vector2(18,18)
	cursor.position.x = minf(cursor.position.x,editor.position.x-cursor.size.x-8) if editor.position.x > 0 else cursor.position.x
	cursor.position.y = minf(cursor.position.y,ui.size.y-cursor.size.y-8)
	cursor.position = cursor.position.max(Vector2(8,8))
	cursor.show()
	editor.terrain_cell_label.text = "当前格：(%d, %d)" % [hovered.x,hovered.y]
	queue_redraw()

func _draw() -> void:
	if not cursor.visible or not Board.inside(hovered): return
	var ui = editor.interaction
	var points := PackedVector2Array()
	var center := Board.to_world(Vector2(hovered))
	for corner in Board.diamond(center):
		points.append(ui._screen_point(corner))
	draw_colored_polygon(points,Color(.65,.28,1,.30) if valid_target else Color(1,.15,.1,.30))
	points.append(points[0])
	draw_polyline(points,Color(.9,.9,1) if valid_target else Color(1,.2,.15),2.0)
