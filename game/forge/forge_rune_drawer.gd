extends Control
## 中页下缘的符文背包。格子跟随库存实例，翻卷与拖动只改变展示。
signal rune_selected(uid: String)
signal close_requested
signal reveal_changed

const BOOK := preload("res://forge/forge_book_skin.gd")
const BookPopup := preload("res://art/ui/book_popup.gd")
const CATALOG := preload("res://forge/forge_catalog.gd")
const FONT := preload("res://camp/art/fonts/ark-pixel-12px-proportional-zh_hans.ttf")
const GAP := 4
const CREAM := Color("#f4e9ce")

var panel := Panel.new()
var handle := Button.new()
var count_label := Label.new()
var scroll := ScrollContainer.new()
var grid := GridContainer.new()
var drag_ghost := Control.new()
var _carried_stone := TextureRect.new()
var opened := false
var reveal := 0.0
var _tween: Tween
var _state: ForgeState
var _weapon := ""
var _selected := ""
var _cell_size := 40
var _columns := 4
var _faces := {}
var _dragged_cell: Button
var _inspected_cell: Button

func _init() -> void:
	name = "RuneBackpack"
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hide()
	panel.name = "SlidingPocket"
	panel.add_theme_stylebox_override("panel", BOOK.style(&"banner"))
	add_child(panel)

	handle.name = "CloseRuneBackpack"
	handle.text = "符文背包"
	handle.alignment = HORIZONTAL_ALIGNMENT_LEFT
	handle.accessibility_name = "收起符文背包"
	handle.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	handle.add_theme_font_override("font", FONT)
	for key in [&"font_color", &"font_hover_color", &"font_focus_color", &"font_pressed_color"]:
		handle.add_theme_color_override(key, CREAM)
	for key in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
		handle.add_theme_stylebox_override(key, StyleBoxEmpty.new())
	handle.add_theme_stylebox_override("focus", BOOK.style(&"focus", &"selected"))
	handle.pressed.connect(func(): close_requested.emit())
	panel.add_child(handle)
	count_label.add_theme_font_override("font", FONT)
	count_label.add_theme_color_override("font_color", Color("#d5c7a9"))
	count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	count_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	handle.add_child(count_label)
	var arrow := Label.new()
	arrow.name = "FoldArrow"
	arrow.text = BookPopup.BACK_SIGN
	arrow.add_theme_font_override("font", FONT)
	arrow.add_theme_font_size_override("font_size", 24)
	arrow.add_theme_color_override("font_color", BookPopup.INK)
	arrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var clasp := Panel.new()
	clasp.name = "FoldClasp"
	clasp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clasp.add_theme_stylebox_override("panel", BOOK.style(&"clasp"))
	clasp.size = Vector2(24,24)
	handle.add_child(clasp)
	clasp.add_child(arrow)
	arrow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	scroll.name = "InventoryScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	var bar := scroll.get_v_scroll_bar()
	bar.custom_minimum_size.x = 6
	bar.add_theme_stylebox_override("scroll", StyleBoxEmpty.new())
	for key in [&"grabber", &"grabber_highlight", &"grabber_pressed"]:
		bar.add_theme_stylebox_override(key, BOOK.style(&"brass", &"normal", 3, 2))
	panel.add_child(scroll)
	grid.name = "InventoryGrid"
	grid.add_theme_constant_override("h_separation", GAP)
	grid.add_theme_constant_override("v_separation", GAP)
	scroll.add_child(grid)
	_faces = {
		"filled": BOOK.style(&"clasp"), "empty": BOOK.style(&"leather", &"hover"),
		"selected": BOOK.style(&"entry", &"selected"), "hover": BOOK.style(&"brass"),
		"pressed": BOOK.style(&"brass", &"pressed"), "focus": BOOK.style(&"focus"),
	}
	drag_ghost.name = "CarriedRune"
	drag_ghost.z_index = 20
	drag_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drag_ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	drag_ghost.hide()
	_carried_stone.name = "CarriedStone"
	_carried_stone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drag_ghost.add_child(_carried_stone)

func fit(sheet: Vector2, compact: bool) -> void:
	var width := roundi(sheet.x * 0.84)
	var columns := clampi(floori((width - 18.0) / 51.0), 4, 8)
	var cell_size := clampi(floori((width - 28.0 - (columns - 1) * GAP) / columns), 24, 50)
	var changed := columns != _columns or cell_size != _cell_size
	_columns = columns
	_cell_size = cell_size
	var head := 27 if compact else 32
	var foot := 8 if compact else 11
	var grid_size := Vector2(columns * cell_size + (columns - 1) * GAP, 2 * cell_size + GAP)
	var inset := roundf((width - grid_size.x) * 0.5)
	size = Vector2(width, head + grid_size.y + foot)
	position = Vector2(roundf((sheet.x-width)*0.5), roundf(sheet.y * 0.915) - size.y)
	panel.size = size
	handle.position = Vector2(inset,2)
	handle.size = Vector2(grid_size.x,head-3)
	handle.add_theme_font_size_override("font_size", 16 if compact else 18)
	count_label.add_theme_font_size_override("font_size", 13 if compact else 15)
	count_label.position = Vector2(0,0)
	count_label.size = Vector2(handle.size.x-31,handle.size.y)
	handle.get_node("FoldClasp").position = Vector2(handle.size.x-24, roundf((handle.size.y-24)*0.5))
	scroll.position = Vector2(inset, head)
	scroll.size = grid_size + Vector2(9,0)
	grid.columns = columns
	panel.position.y = roundf((1.0-reveal) * size.y)
	if changed and _state:
		_sync_cells()

func display_inventory(state: ForgeState, weapon: String, selected: String) -> void:
	if state != _state:
		for child in grid.get_children():
			grid.remove_child(child)
			child.queue_free()
		_inspected_cell = null
	if state != _state or weapon != _weapon:
		scroll.scroll_vertical = 0
	_state = state
	_weapon = weapon
	_selected = selected
	_sync_cells()

func _sync_cells() -> void:
	var inventory := _state.rune_inventory
	var total := _columns * maxi(2, ceili(float(inventory.size()) / _columns))
	var keep := {}
	for i in total:
		var entry: Dictionary = inventory[i] if i < inventory.size() else {}
		var uid := String(entry.get("uid", ""))
		var id := "BackpackRune_" + uid if not uid.is_empty() else "EmptyCell_%d" % i
		keep[id] = true
		var cell := grid.get_node_or_null(NodePath(id)) as Button
		if not cell:
			cell = _make_cell(id, entry)
			grid.add_child(cell)
		if cell.get_index() != i:
			grid.move_child(cell, i)
		cell.custom_minimum_size = Vector2.ONE * _cell_size
		if not uid.is_empty():
			cell.add_theme_stylebox_override("normal", _faces.selected if uid == _selected else _faces.filled)
			var stone := cell.get_node("RuneStone") as TextureRect
			# 48 图有透明留边，最外层晶面仍落在方格内。
			var icon_size := 16 * maxi(1, floori((_cell_size + 1) / 16.0))
			stone.custom_minimum_size = Vector2.ONE * icon_size
			stone.size = stone.custom_minimum_size
			stone.position = (Vector2.ONE * (_cell_size - icon_size) * 0.5).round()
	for cell in grid.get_children():
		if not keep.has(String(cell.name)):
			if cell == _inspected_cell:
				_inspected_cell = null
			grid.remove_child(cell)
			cell.queue_free()
	_update_count()

func _inspect_cell(cell: Button, entered: bool) -> void:
	if entered:
		_inspected_cell = cell
	elif _inspected_cell == cell:
		_inspected_cell = null
	_update_count()

func _update_count() -> void:
	if not _state:
		return
	var count := "%d 枚" % _state.rune_inventory.size()
	count_label.text = "%s  ·  %s" % [_inspected_cell.accessibility_name, count] if is_instance_valid(_inspected_cell) else count

func _make_cell(id: String, entry: Dictionary) -> Button:
	var cell := Button.new()
	cell.name = id
	cell.add_theme_stylebox_override("disabled", _faces.empty)
	if entry.is_empty():
		cell.disabled = true
		cell.focus_mode = Control.FOCUS_NONE
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.accessibility_name = "空背包格"
		return cell
	var uid := String(entry.uid)
	var rune_id := String(entry.rune_id)
	var rune_name := String(CATALOG.get_rune(rune_id).name)
	cell.accessibility_name = rune_name
	cell.mouse_default_cursor_shape = Control.CURSOR_DRAG
	cell.mouse_entered.connect(_inspect_cell.bind(cell, true))
	cell.mouse_exited.connect(_inspect_cell.bind(cell, false))
	cell.focus_entered.connect(_inspect_cell.bind(cell, true))
	cell.focus_exited.connect(_inspect_cell.bind(cell, false))
	for key in [&"hover", &"pressed", &"focus"]:
		cell.add_theme_stylebox_override(key, _faces[String(key)])
	cell.add_theme_stylebox_override("hover_pressed", _faces.pressed)
	cell.add_child(BOOK.rune_icon(rune_id,32))
	cell.pressed.connect(func(): rune_selected.emit(uid))
	cell.set_drag_forwarding(_start_drag.bind(cell, uid, rune_id), Callable(), Callable())
	return cell

func _start_drag(at: Vector2, cell: Button, uid: String, rune_id: String) -> Variant:
	if not opened or _state.find_inventory_index(uid) < 0:
		return null
	drag_ghost.size = cell.size
	BOOK.show_stone(_carried_stone, rune_id)
	_carried_stone.size = cell.get_node("RuneStone").size
	_carried_stone.position = ((drag_ghost.size - _carried_stone.size) * 0.5).round()
	drag_ghost.show()
	move_carried_rune(cell.get_global_transform_with_canvas() * at)
	_dragged_cell = cell
	cell.get_node("RuneStone").hide()
	return {"backpack": get_instance_id(), "state": _state.get_instance_id(), "weapon": _weapon, "uid": uid}

func move_carried_rune(viewport_point: Vector2) -> void:
	var stage := drag_ghost.get_parent() as CanvasItem
	var local_point := stage.get_global_transform_with_canvas().affine_inverse() * viewport_point
	drag_ghost.position = (local_point - drag_ghost.size * 0.5).round()

func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END:
		drag_ghost.hide()
		if is_instance_valid(_dragged_cell):
			_dragged_cell.get_node("RuneStone").show()
		_dragged_cell = null

func set_open(value: bool) -> void:
	if opened == value:
		return
	opened = value
	if _tween:
		_tween.kill()
	if opened:
		show()
		scroll.scroll_vertical = 0
	else:
		_inspected_cell = null
	mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED if opened else Control.MOUSE_BEHAVIOR_DISABLED
	focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED if opened else Control.FOCUS_BEHAVIOR_DISABLED
	var target := 1.0 if opened else 0.0
	_tween = create_tween()
	_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_method(_set_reveal, reveal, target, maxf(0.05, absf(target-reveal) * (0.22 if opened else 0.16)))
	if not opened:
		_tween.tween_callback(hide)

func _set_reveal(amount: float) -> void:
	reveal = amount
	panel.position.y = roundf((1.0-reveal) * size.y)
	reveal_changed.emit()
