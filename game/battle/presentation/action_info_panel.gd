extends PanelContainer
## 说明仅在有关操作需要时出现。仅接受显式提供的效果场景。
const Title = preload("res://art/ui/description_title.gd")
const Ark = preload("res://camp/art/fonts/ark-pixel-12px-proportional-zh_hans.ttf")
const Field = preload("res://battle/presentation/field_skin.gd")
var heading := Title.new("", Field.Types.EMPHASIS, Field.PRINT, Ark)
var description := Label.new()
var preview_slot := PanelContainer.new()
var preview_content: Node
var content_key := ""
var _effect: PackedScene

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 1)
	add_child(column)
	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_constant_override("separation", 2)
	column.add_child(header)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	heading.add_theme_constant_override("shadow_offset_x", 1)
	heading.add_theme_constant_override("shadow_offset_y", 1)
	header.add_child(heading)
	preview_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_slot.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	header.add_child(preview_slot)
	preview_slot.hide()
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_font_override("font", Ark)
	description.add_theme_font_size_override("font_size", Field.Types.BODY)
	description.add_theme_color_override("font_color", Field.PRINT)
	description.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	description.add_theme_constant_override("shadow_offset_x", 1)
	description.add_theme_constant_override("shadow_offset_y", 1)
	description.add_theme_constant_override("line_spacing", 0)
	description.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(description)
	set_compact(false)
	hide()

func set_compact(value: bool) -> void:
	var extent := 34 if value else 54
	preview_slot.custom_minimum_size = Vector2(extent, extent)

func show_info(key: String, title: String, body: String, effect: PackedScene = null) -> void:
	if key != content_key or heading.caption != title:
		heading.set_title(title,true)
		content_key = key
	description.text = body
	description.visible = not body.is_empty()
	if _effect != effect:
		_effect = effect
		if is_instance_valid(preview_content):
			preview_slot.remove_child(preview_content)
			preview_content.queue_free()
			preview_content = null
		if effect != null:
			preview_content = effect.instantiate()
			preview_slot.add_child(preview_content)
	preview_slot.visible = is_instance_valid(preview_content)
	show()
