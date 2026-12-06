extends PanelContainer
## 战斗顶栏与编辑器预览共享同一个回合读数和关卡详情。
const Types = preload("res://art/ui/ui_type.gd")
const LevelData = preload("res://levels/level_data.gd")
const Palette = preload("res://camp/camp_palette.gd")
const Book = preload("res://forge/forge_book_skin.gd")
const PIXEL_FONT = preload("res://camp/art/fonts/ark-pixel-12px-proportional-zh_hans.ttf")

var round_label := Label.new()
var stage_label := Label.new()
var remaining_label := Label.new()
var details := VBoxContainer.new()

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	var plate := PanelContainer.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_theme_stylebox_override("panel", preload("res://battle/presentation/field_skin.gd").paper(12, 4))
	column.add_child(plate)
	style_label(plate, round_label, Types.HEADING, Palette.TEXT_PRIMARY)
	round_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	details.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(details)
	style_label(details, stage_label, Types.CAPTION, Palette.COIN_TEXT)
	style_label(details, remaining_label, Types.CAPTION, Palette.TEXT_PRIMARY)

static func style_label(parent: Control, label: Label, font_size: int, color: Color) -> void:
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", PIXEL_FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	open_text(label)
	parent.add_child(label)

static func open_text(label: Label) -> void:
	label.add_theme_color_override("font_shadow_color", Palette.WALNUT_BASE)
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", 1)

static func open_button(button: Button) -> void:
	var empty := StyleBoxEmpty.new()
	for state in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled"]:
		button.add_theme_stylebox_override(state, empty)
	button.add_theme_font_override("font", PIXEL_FONT)
	button.add_theme_color_override("font_color", Palette.TEXT_PRIMARY)
	button.add_theme_color_override("font_hover_color", Palette.COIN_TEXT)
	button.add_theme_color_override("font_pressed_color", Palette.DUST_TEXT)
	button.add_theme_color_override("font_focus_color", Palette.COIN_TEXT)
	button.add_theme_color_override("font_disabled_color", Palette.TEXT_SECONDARY.darkened(.18))
	button.add_theme_color_override("font_outline_color", Palette.WALNUT_BASE)
	button.add_theme_constant_override("outline_size", 2)

func show_progress(number: int, current: int, total: int, completed: int, _finished: bool, _deploying: bool) -> void:
	var reading := "回合 %d/%d" % [current, total]
	var stage := LevelData.numbered_title(number)
	var remaining := "剩余 %d 回合" % maxi(0, total - completed)
	if round_label.text != reading: round_label.text = reading
	if stage_label.text != stage: stage_label.text = stage
	if remaining_label.text != remaining: remaining_label.text = remaining
