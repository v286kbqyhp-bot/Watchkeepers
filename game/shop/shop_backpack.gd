extends Control
## 出售与赎回共用的物品栏。交易由营地提交。
signal item_selected(item: Dictionary, cell: Button)
signal trade_confirmed
signal impact(offset: Vector2)

const Field := preload("res://battle/presentation/field_skin.gd")
const BookPopup := preload("res://art/ui/book_popup.gd")
const LandingImpact := preload("res://art/ui/landing_impact.gd")
const CrestArt := preload("res://art/crests/crest_art.gd")
const Amount := preload("res://art/currency/currency_amount.gd")
## 与背景像素柜台的陈列口对齐。顶部台面、两侧木柱和底座留在裁切区外。
const BAY := Rect2(75, 416, 965, 266)
const DRAWER_REST := Vector2.ZERO
const DRAWER_CLOSED := Vector2(0, BAY.size.y)
const ACTION_REST := Vector2(393, 208)
const ACTION_CLOSED := Vector2(393, BAY.size.y)
const CELL_SIZE := Vector2(107, 72)

var display_bay := Control.new()
var drawer := Control.new()
var grid := GridContainer.new()
var sale_button := Button.new()
var confirmation := BookPopup.new()
var confirm_button := Button.new()
var cancel_button := Button.new()
var _scroll := ScrollContainer.new()
var _heading := Label.new()
var _empty := Label.new()
var _action := PanelContainer.new()
var _question := Label.new()
var _quote_label := Label.new()
var _notes := Label.new()
var _quote: Amount
var _motion: Tween
var _action_motion: Tween
var _opened := false


func _ready() -> void:
	name = "ShopBackpack"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	display_bay.name = "CounterDisplayBay"
	display_bay.position = BAY.position
	display_bay.size = BAY.size
	display_bay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	display_bay.clip_contents = true
	add_child(display_bay)
	drawer.name = "SaleDrawer"
	drawer.position = DRAWER_CLOSED
	drawer.size = BAY.size + Vector2(0, 10)
	drawer.hide()
	display_bay.add_child(drawer)
	var surface := StyleBoxFlat.new()
	surface.bg_color = Color(Field.INK, 0.56)
	surface.border_color = Color("#5c4438")
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT]:
		surface.set_border_width(side, 1)
	surface.corner_radius_top_left = 4
	surface.corner_radius_top_right = 4
	surface.corner_detail = 1
	surface.anti_aliasing = false
	var frame := Panel.new()
	frame.name = "Frame"
	frame.add_theme_stylebox_override("panel", surface)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drawer.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_heading.position = Vector2(22, 9)
	Field.lettering(_heading, Field.WHITE, Field.Types.EMPHASIS)
	drawer.add_child(_heading)
	_empty.text = "背包是空的"
	_empty.position = Vector2(22, 52)
	Field.printed(_empty, Field.MUTED, Field.Types.BODY)
	drawer.add_child(_empty)
	_scroll.name = "InventoryScroll"
	_scroll.position = Vector2(22, 42)
	_scroll.size = Vector2(925, 154)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	var bar := _scroll.get_v_scroll_bar()
	bar.add_theme_stylebox_override("scroll", StyleBoxEmpty.new())
	for state in [&"grabber", &"grabber_highlight", &"grabber_pressed"]:
		bar.add_theme_stylebox_override(state, Field.Book.style(&"brass", &"normal", 3, 2))
	drawer.add_child(_scroll)
	grid.name = "InventoryGrid"
	grid.columns = 8
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_scroll.add_child(grid)

	_action.position = ACTION_CLOSED
	_action.custom_minimum_size.x = 180
	_action.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_action.z_index = 27
	_action.hide()
	display_bay.add_child(_action)
	sale_button.name = "SellButton"
	sale_button.text = "出售"
	sale_button.custom_minimum_size.y = 42
	sale_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_style_inventory_button(sale_button)
	_action.add_child(sale_button)
	_build_confirmation()


func _build_confirmation() -> void:
	confirmation.name = "SaleConfirmation"
	confirmation.z_index = 60
	confirmation.hide()
	add_child(confirmation)
	confirmation.dismiss_requested.connect(close_confirmation)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	confirmation.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame := PanelContainer.new()
	frame.mouse_filter = Control.MOUSE_FILTER_STOP
	frame.add_theme_stylebox_override("panel", Field.Book.workbook_style(26, 20))
	frame.custom_minimum_size.x = 390
	center.add_child(frame)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 12)
	frame.add_child(rows)
	var header := HBoxContainer.new()
	rows.add_child(header)
	Field.printed(_question, BookPopup.INK, Field.Types.HEADING)
	_question.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_question.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_question)
	var payout := HBoxContainer.new()
	payout.add_theme_constant_override("separation", 8)
	rows.add_child(payout)
	Field.printed(_quote_label, BookPopup.INK, Field.Types.BODY)
	payout.add_child(_quote_label)
	_quote = Amount.new(&"dust", 20, Field.Types.EMPHASIS, BookPopup.INK)
	payout.add_child(_quote)
	Field.printed(_notes, BookPopup.INK, Field.Types.BODY)
	_notes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rows.add_child(_notes)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_theme_constant_override("separation", 8)
	rows.add_child(buttons)
	cancel_button.name = "CancelSaleButton"
	cancel_button.text = "取消"
	cancel_button.pressed.connect(close_confirmation)
	confirm_button.name = "ConfirmSaleButton"
	confirm_button.text = "确认出售"
	confirm_button.pressed.connect(func(): trade_confirmed.emit())
	for button in [cancel_button, confirm_button]:
		button.custom_minimum_size = Vector2(100, 42)
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		BookPopup.style_button(button, &"brass" if button == confirm_button else &"clasp")
		buttons.add_child(button)
	for button in [cancel_button, confirm_button]:
		var other := confirm_button if button == cancel_button else cancel_button
		button.focus_neighbor_left = button.get_path_to(other)
		button.focus_neighbor_right = button.focus_neighbor_left


func show_items(items: Array[Dictionary], redeeming: bool) -> void:
	_heading.text = "赎回" if redeeming else "背包"
	_empty.text = "暂无可赎回物品" if redeeming else "背包是空的"
	sale_button.text = "赎回" if redeeming else "出售"
	for cell in grid.get_children():
		grid.remove_child(cell)
		cell.queue_free()
	_empty.visible = items.is_empty()
	_scroll.visible = not items.is_empty()
	var item_group := ButtonGroup.new()
	for item in items:
		var cell := Button.new()
		cell.name = "SaleItem_" + String(item.uid)
		cell.toggle_mode = true
		cell.button_group = item_group
		cell.custom_minimum_size = CELL_SIZE
		cell.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		cell.accessibility_name = item.name
		_style_inventory_button(cell)
		cell.pressed.connect(func(): item_selected.emit(item, cell))
		grid.add_child(cell)
		var icon: TextureRect
		if item.kind == "rune":
			icon = Field.Book.rune_icon(item.id, 46)
		else:
			icon = TextureRect.new()
			icon.texture = CrestArt.texture_for(item.id) if item.kind == "crest" else Field.Book.weapon_plate(item.id)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var extent := 49 if item.kind == "weapon" else 46
		icon.position = Vector2(floorf((CELL_SIZE.x - extent) * 0.5), 2)
		icon.size = Vector2.ONE * extent
		cell.add_child(icon)
		var caption := Label.new()
		caption.text = item.name
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		caption.position = Vector2(5, 47)
		caption.size.x = CELL_SIZE.x - 10
		Field.lettering(caption, Field.WHITE, Field.Types.BODY)
		cell.add_child(caption)


func _style_inventory_button(button: Button) -> void:
	Field.button(button)
	var states := {
		&"normal": Color("#291d19"), &"hover": Color("#3b2c22"),
		&"pressed": Color("#493628"), &"hover_pressed": Color("#493628"),
		&"focus": Color.TRANSPARENT,
	}
	for state: StringName in states:
		var face := StyleBoxFlat.new()
		face.bg_color = states[state]
		face.set_corner_radius_all(3)
		face.corner_detail = 1
		face.anti_aliasing = false
		if state == &"focus":
			face.border_color = Color("#ba9a78")
			face.set_border_width_all(1)
		button.add_theme_stylebox_override(state, face)


func set_open(value: bool) -> void:
	if _opened == value: return
	_opened = value
	if _motion: _motion.kill()
	impact.emit(Vector2.ZERO)
	drawer.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED if value else Control.MOUSE_BEHAVIOR_DISABLED
	drawer.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED if value else Control.FOCUS_BEHAVIOR_DISABLED
	if value:
		drawer.show()
		_scroll.scroll_vertical = 0
	if DisplayServer.accessibility_should_reduce_animation():
		drawer.position = DRAWER_REST if value else DRAWER_CLOSED
		drawer.visible = value
		return
	_motion = create_tween()
	_motion.tween_property(drawer, "position", DRAWER_REST if value else DRAWER_CLOSED, 0.23 if value else 0.16) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN if value else Tween.EASE_OUT)
	if value:
		_motion.tween_method(_land, 0.0, 1.0, LandingImpact.DURATION)
	else:
		_motion.tween_callback(drawer.hide)


func _land(progress: float) -> void:
	var offset := LandingImpact.offset(progress)
	drawer.position = DRAWER_REST + offset
	impact.emit(offset)


func show_action(value: bool) -> void:
	if _action.visible == value: return
	if _action_motion: _action_motion.kill()
	_action.visible = value
	_action.position = ACTION_REST if DisplayServer.accessibility_should_reduce_animation() else ACTION_CLOSED
	if value and _action.position != ACTION_REST:
		_action_motion = create_tween()
		_action_motion.tween_property(_action, "position", ACTION_REST, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func ask_confirmation(item: Dictionary, redeeming: bool, shortfall: int) -> void:
	var action := "赎回" if redeeming else "出售"
	_question.text = "%s「%s」？" % [action, item.name]
	confirm_button.text = "确认" + action
	confirm_button.disabled = shortfall > 0
	BookPopup.focus_loop([cancel_button] if confirm_button.disabled else [cancel_button, confirm_button])
	_quote_label.text = "原价" if redeeming else "所得"
	_quote.set_amount(item.value_g)
	var notes := PackedStringArray()
	if redeeming:
		if shortfall > 0: notes.append("粉尘不足，还差 %d g。" % shortfall)
	else:
		if not String(item.equipped_by).is_empty(): notes.append("出售时会从%s身上卸下。" % item.equipped_by)
		if int(item.get("socketed_runes", 0)) > 0: notes.append("已装配的符文会随武器售出。")
		if item.tax_g > 0: notes.append("其中 %d g 用于补缴税款。" % item.tax_g)
	_notes.text = "\n".join(notes)
	_notes.visible = not notes.is_empty()
	get_parent().move_child(self, -1)
	confirmation.show()
	cancel_button.grab_focus()


func close_confirmation() -> void:
	confirmation.hide()
	if sale_button.is_visible_in_tree(): sale_button.grab_focus()
