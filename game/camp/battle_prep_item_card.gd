extends PanelContainer
## 战备的紧凑悬停卡。左侧先读装备名和主数值，攻击实录在右。

const Types := preload("res://art/ui/ui_type.gd")
const Palette := preload("res://camp/camp_palette.gd")
const FontFace := preload("res://camp/art/fonts/ark-pixel-12px-proportional-zh_hans.ttf")
const Title := preload("res://art/ui/description_title.gd")
const Preview := preload("res://battle/presentation/attack_preview.gd")
const Book := preload("res://forge/forge_book_skin.gd")
const TooltipSkin := preload("res://art/ui/tooltip_skin.gd")

var heading := Title.new("", Types.HEADING, Palette.TEXT_PRIMARY, FontFace)
var preview := Preview.new()
var value: Label
var attributes: Label
var description: Label
var traits: Label
var _icon := TextureRect.new()
var _value_caption: Label
var _conditional: Label
var _note: Label
var _rule := NinePatchRect.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_theme_stylebox_override("panel", TooltipSkin.panel(12, 12, 12))
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 4)
	add_child(column)
	var spread := HBoxContainer.new()
	spread.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spread.add_theme_constant_override("separation", 8)
	column.add_child(spread)
	var identity := VBoxContainer.new()
	identity.mouse_filter = Control.MOUSE_FILTER_IGNORE
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	identity.add_theme_constant_override("separation", 1)
	spread.add_child(identity)
	var title_row := HBoxContainer.new()
	title_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_row.add_theme_constant_override("separation", 4)
	identity.add_child(title_row)
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.custom_minimum_size = Vector2(24, 24)
	title_row.add_child(_icon)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(heading)

	var reading := HBoxContainer.new()
	reading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reading.add_theme_constant_override("separation", 4)
	identity.add_child(reading)
	_value_caption = _label(reading, Types.CAPTION, Palette.TEXT_SECONDARY)
	value = _label(reading, Types.HEADING, Palette.COIN_TEXT)
	_conditional = _label(reading, Types.CAPTION, Palette.COIN_TEXT)
	attributes = _label(identity, Types.CAPTION, Palette.TEXT_SECONDARY, true)

	preview.custom_minimum_size = Vector2(110, 95)
	preview.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	spread.add_child(preview)
	Book.set_rule(_rule)
	_rule.custom_minimum_size.y = 3
	column.add_child(_rule)
	description = _label(column, 14, Palette.TEXT_PRIMARY, true)
	traits = _label(column, Types.CAPTION, Palette.COIN_TEXT, true)
	_note = _label(column, Types.CAPTION, Palette.TEXT_SECONDARY, true)
	# 换物品后，小字号说明要在容器分配宽度后重新换行。
	minimum_size_changed.connect(reset_size)


func show_weapon(title: String, art: Texture2D, stats: Dictionary, effect: String,
		recording: String, note: String) -> void:
	custom_minimum_size.x = 250
	_value_caption.text = "攻击力"
	value.text = str(stats.attack_power)
	value.add_theme_color_override("font_color", Palette.COIN_TEXT)
	var full_hp_bonus: int = stats.sharp_full_hp_bonus
	_set_line(_conditional, "满血 +%d" % full_hp_bonus if full_hp_bonus > 0 else "")
	_set_line(attributes, "生命 %d\n移动力 %d" % [stats.hero_max_health, stats.hero_movement_power])
	_set_line(description, effect)
	var runes: Array = stats.rune_badges
	_set_line(traits, "符文 · " + "、".join(runes) if not runes.is_empty() else "")
	preview.set_source(null, recording)
	_present(title, art, note)


func show_crest(title: String, art: Texture2D, progress: Dictionary, sky: bool, note: String) -> void:
	custom_minimum_size.x = 216
	_value_caption.text = "经验"
	value.text = str(progress.get("experience", 0))
	value.add_theme_color_override("font_color", Palette.DUST_TEXT if sky else Palette.COIN_TEXT)
	_set_line(_conditional, "")
	_set_line(attributes, "")
	_set_line(description, "装备者变为空中单位。" if sky else "")
	var upgrades := PackedStringArray()
	for upgrade: String in progress.get("upgrades", []):
		upgrades.append("升级 · " + upgrade)
	_set_line(traits, "\n".join(upgrades))
	preview.set_source(null, "")
	_present(title, art, note)


func _present(title: String, art: Texture2D, note: String) -> void:
	heading.set_title(title)
	_icon.texture = art
	_set_line(_note, note)
	_rule.visible = description.visible or traits.visible or _note.visible
	show()
	reset_size()


func _label(parent: Container, pixels: int, tone: Color, wrap := false) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", FontFace)
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_color", tone)
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label


func _set_line(label: Label, caption: String) -> void:
	label.text = caption
	label.visible = not caption.is_empty()
