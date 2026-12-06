extends "res://art/ui/book_popup.gd"
## 一场战斗只打开一只宝箱。读完奖励书页后进入战果界面。
signal finished

const Field := preload("res://battle/presentation/field_skin.gd")
const Item := preload("res://art/ui/reward_item.gd")
const ItemTooltip := preload("res://art/ui/item_tooltip.gd")
const OPENING := preload("res://battle/art/treasure/opening.png")
const INTERIOR := preload("res://battle/art/treasure/interior.png")
const GLOW := preload("res://battle/presentation/chest_glow.gdshader")
const COLUMNS := 6
const FRAME_COUNT := 36
const FPS := 12.0

var chest_button := TextureButton.new()
var book := PanelContainer.new()
var entries := VBoxContainer.new()
var settle_button := Button.new()
var quantity := Label.new()
var tooltip := ItemTooltip.new(quantity)
var _art := AtlasTexture.new()
var _light := ShaderMaterial.new()
var _open_label := Label.new()
var _scroll := ScrollContainer.new()
var _contents: Dictionary
var _hovered: Control

func _ready() -> void:
	super._ready()
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_art.atlas = OPENING
	_art.filter_clip = true
	_light.shader = GLOW
	_light.set_shader_parameter("interior", INTERIOR)
	chest_button.material = _light
	_frame(0)
	chest_button.name = "OpenChest"
	chest_button.accessibility_name = "打开宝箱"
	chest_button.ignore_texture_size = true
	chest_button.texture_normal = _art
	chest_button.stretch_mode = TextureButton.STRETCH_SCALE
	chest_button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	chest_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	chest_button.pressed.connect(_open)
	center.add_child(chest_button)
	_open_label.text = "打开宝箱"
	Field.lettering(_open_label, Field.WHITE, Field.Types.EMPHASIS)
	_open_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chest_button.add_child(_open_label)
	_open_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_open_label.position.y += 8
	focus_loop([chest_button])

	book.name = "RewardBook"
	book.mouse_filter = Control.MOUSE_FILTER_STOP
	book.add_theme_stylebox_override("panel", Book.workbook_style(30, 24))
	center.add_child(book)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	book.add_child(column)
	var heading := Label.new()
	heading.text = "宝箱奖励"
	Field.printed(heading, INK, Field.Types.HEADING)
	column.add_child(heading)
	var rule := NinePatchRect.new()
	Book.set_rule(rule)
	rule.custom_minimum_size.y = 7
	column.add_child(rule)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	column.add_child(_scroll)
	entries.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	entries.add_theme_constant_override("separation", 4)
	_scroll.add_child(entries)
	settle_button.text = "进入结算"
	style_button(settle_button, &"brass")
	settle_button.custom_minimum_size = Vector2(112, 40)
	settle_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	settle_button.pressed.connect(advance)
	column.add_child(settle_button)
	book.hide()
	Field.printed(quantity, Field.GOLD, Field.Types.BODY)
	quantity.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	quantity.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(tooltip)
	tooltip.hide()
	dismiss_requested.connect(advance)
	get_window().focus_exited.connect(_clear_tooltip)
	get_window().mouse_exited.connect(_clear_tooltip)
	entries.minimum_size_changed.connect(_fit_book)
	resized.connect(_fit_book)
	resized.connect(_fit_chest)
	_fit_chest()

func present(contents: Dictionary) -> void:
	_contents = contents
	chest_button.grab_focus()

func _frame(index: int) -> void:
	var side := OPENING.get_width() / COLUMNS
	_art.region = Rect2(Vector2i(index % COLUMNS, index / COLUMNS) * side, Vector2i.ONE * side)
	_light.set_shader_parameter("strength", smoothstep(12.0, 26.0, float(index)))

func _fit_chest() -> void:
	var side := OPENING.get_width() / COLUMNS
	var available := minf(size.x - 24, size.y - 54)
	var zoom := maxi(1, roundi(available * 0.72 / side))
	chest_button.custom_minimum_size = Vector2.ONE * side * zoom

func _open() -> void:
	if chest_button.disabled or not chest_button.visible: return
	chest_button.disabled = true
	_open_label.hide()
	var motion := create_tween()
	if DisplayServer.accessibility_should_reduce_animation():
		_frame(FRAME_COUNT - 1)
	else:
		motion.tween_method(_frame, 0, FRAME_COUNT - 1, (FRAME_COUNT - 1) / FPS)
	motion.tween_interval(0.55)
	motion.tween_callback(_show_book)

func _show_book() -> void:
	chest_button.hide()
	for id: String in _contents:
		_add_item(id, _contents[id])
	book.show()
	_scroll.scroll_vertical = 0
	_fit_book()
	focus_loop(entries.get_children() + [settle_button])
	settle_button.grab_focus()

func _add_item(id: String, amount: int) -> void:
	var info := Item.details(id)
	var row := HBoxContainer.new()
	row.name = id
	row.focus_mode = Control.FOCUS_ALL
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.mouse_default_cursor_shape = Control.CURSOR_HELP
	row.add_theme_constant_override("separation", 10)
	var count := Item.quantity_text(id, amount)
	row.accessibility_name = "%s %s" % [info.name, count]
	row.accessibility_description = info.desc
	entries.add_child(row)
	row.add_child(Item.icon(id, 36))
	var title := Label.new()
	title.text = info.name
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Field.printed(title, INK, Field.Types.EMPHASIS)
	row.add_child(title)
	var number := Label.new()
	number.text = count
	Field.printed(number, INK, Field.Types.EMPHASIS)
	row.add_child(number)
	row.mouse_entered.connect(_inspect.bind(row, info, count))
	row.focus_entered.connect(_inspect.bind(row, info, count))
	row.mouse_exited.connect(_leave.bind(row))
	row.focus_exited.connect(_leave.bind(row))

func _inspect(row: Control, info: Dictionary, count: String) -> void:
	_hovered = row
	quantity.text = "数量　" + count
	tooltip.display_item(info)
	_place_tooltip()

func _leave(row: Control) -> void:
	if _hovered == row: _clear_tooltip()

func _clear_tooltip() -> void:
	_hovered = null
	tooltip.showing = false

func _place_tooltip() -> void:
	if not is_instance_valid(_hovered): return
	var local := get_global_transform().affine_inverse()
	var rect := local * _hovered.get_global_rect()
	var page := local * book.get_global_rect()
	var at := Vector2(rect.get_center().x - tooltip.size.x * 0.5, page.position.y - tooltip.size.y - 6)
	if at.y < 4:
		if page.end.x + 6 + tooltip.size.x <= size.x - 4:
			at = Vector2(page.end.x + 6, rect.get_center().y - tooltip.size.y * 0.5)
		else:
			at.y = rect.position.y - tooltip.size.y - 6
			if at.y < 4: at.y = rect.end.y + 6
	tooltip.position = at.clamp(Vector2.ONE * 4, (size - tooltip.size - Vector2.ONE * 4).max(Vector2.ONE * 4)).round()

func _fit_book() -> void:
	book.custom_minimum_size.x = minf(420, size.x - 12)
	_scroll.custom_minimum_size.y = minf(entries.get_combined_minimum_size().y, maxf(40, size.y - 164))
	_place_tooltip()

func advance() -> void:
	if not book.visible: return
	book.hide()
	_clear_tooltip()
	tooltip.modulate.a = 0
	finished.emit()
