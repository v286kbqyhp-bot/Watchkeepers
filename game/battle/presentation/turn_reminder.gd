extends VBoxContainer
## 只列出本轮既没移动、也没消耗攻击机会的队员，悬停题签单独出现。
const Field = preload("res://battle/presentation/field_skin.gd")
const Catalog = preload("res://battle/units/unit_catalog.gd")
var _list := PanelContainer.new()
var _names := VBoxContainer.new()
var _caption := Label.new()
var _key := PackedStringArray()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_theme_constant_override("separation",5)
	_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list.add_theme_stylebox_override("panel",Field.cloth(12,8))
	add_child(_list)
	_names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list.add_child(_names)
	var header := Label.new()
	Field.lettering(header, Field.GOLD)
	header.text = "尚未行动"
	_names.add_child(header)
	_list.hide()
	Field.lettering(_caption)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_caption)
	_caption.hide()

func update_members(units: Array, records: Dictionary) -> void:
	var key := PackedStringArray()
	for unit in units:
		key.append("%s/%s" % [unit.get_instance_id(),records[unit].name])
	if key == _key: return
	_key = key
	for i in range(_names.get_child_count()-1,0,-1):
		var old := _names.get_child(i)
		_names.remove_child(old)
		old.queue_free()
	for unit in units:
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_names.add_child(row)
		var icon := TextureRect.new()
		var id: String = Catalog.character_id(records[unit].template)
		var path := "res://battle/art/units/portraits/%s.png" % id
		icon.texture = load(path) if ResourceLoader.exists(path) else unit.idle_portrait()
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.custom_minimum_size = Vector2(26,26)
		row.add_child(icon)
		var name_label := Label.new()
		Field.lettering(name_label)
		name_label.text = records[unit].name
		row.add_child(name_label)
	_list.visible = not units.is_empty()

func place(button_rect: Rect2, caption: String, hovered: bool) -> void:
	_caption.text = caption
	_caption.visible = hovered
	visible = _list.visible or hovered
	if not visible: return
	reset_size()
	position = (button_rect.end - Vector2(size.x, button_rect.size.y + size.y + 5)).round()
