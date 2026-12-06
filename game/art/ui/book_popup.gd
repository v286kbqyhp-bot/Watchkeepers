extends ColorRect
## 使用锻造手册里的纸页与按钮。仅在完成一次面板外点击后请求关闭。

signal dismiss_requested

const Book := preload("res://forge/forge_book_skin.gd")
const SettingsIcon := preload("res://battle/presentation/field_badge.gd")
const Palette := preload("res://camp/camp_palette.gd")
const FONT := preload("res://camp/art/fonts/ark-pixel-12px-proportional-zh_hans.ttf")
const FALLBACK := preload("res://camp/art/fonts/fusion-pixel-12px-proportional-zh_hans.ttf")
const INK := Palette.CANVAS
const BODY_SIZE := 18
const BACK_SIGN := "<"
const BACK_SIZE := Vector2(44, 44)
const BACK_FONT_SIZE := 36
const BUTTON_STATES := [&"normal", &"hover", &"pressed", &"disabled", &"hover_pressed"]

var _outside_pressed := false


func _ready() -> void:
	color = Color(0.05, 0.03, 0.04, 0.72)
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	theme = Theme.new()
	theme.default_font = lettering()
	theme.default_font_size = BODY_SIZE
	theme.set_color(&"font_color", &"Label", INK)
	theme.set_color(&"default_color", &"RichTextLabel", INK)
	visibility_changed.connect(func(): _outside_pressed = false)


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT: return
	accept_event()
	if event.pressed:
		_outside_pressed = true
	elif _outside_pressed:
		_outside_pressed = false
		if not event.canceled and get_viewport().gui_get_hovered_control() == self:
			dismiss_requested.emit()


static func lettering() -> FontVariation:
	var font := FontVariation.new()
	font.base_font = FONT
	font.fallbacks = [FALLBACK]
	return font


static func style_button(button: Button, family: StringName = &"clasp", padding := 12) -> void:
	for state: StringName in BUTTON_STATES:
		var art := &"pressed" if state == &"hover_pressed" else state
		button.add_theme_stylebox_override(state, Book.style(family, art, padding, 4))
	button.add_theme_stylebox_override(&"focus", Book.style(&"focus", &"focus"))
	for tint: StringName in [&"font_color", &"font_focus_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_disabled_color"]:
		button.add_theme_color_override(tint, INK)
	button.add_theme_font_override(&"font", FONT)
	button.add_theme_font_size_override(&"font_size", BODY_SIZE)
	button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


## 仅用于已约定的场景导航；二级弹窗右上角关闭统一使用 style_close。
static func style_back(button: Button, destination := "返回") -> void:
	button.text = BACK_SIGN
	button.accessibility_name = destination
	button.tooltip_text = destination
	button.custom_minimum_size = BACK_SIZE
	button.size_flags_horizontal = Control.SIZE_SHRINK_END
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	style_button(button, &"clasp", 4)
	button.add_theme_font_size_override(&"font_size", BACK_FONT_SIZE)
	# 方舟像素字体的墨迹中心与字形框中心有偏差。
	for state: StringName in BUTTON_STATES:
		var face := button.get_theme_stylebox(state)
		face.content_margin_left = 6
		face.content_margin_right = 2
		face.content_margin_top = 0
		face.content_margin_bottom = 8


static func style_close(button: Button) -> void:
	button.text = "×"
	button.accessibility_name = "关闭"
	button.tooltip_text = "关闭"
	button.custom_minimum_size = Vector2(44, 44)
	style_button(button, &"clasp", 4)
	button.add_theme_font_size_override(&"font_size", 28)
	# 对齐方舟字体乘号的可见墨迹，而不是字形框。
	for state: StringName in BUTTON_STATES:
		var face := button.get_theme_stylebox(state)
		face.content_margin_left = 7
		face.content_margin_right = 3
		face.content_margin_top = 0
		face.content_margin_bottom = 8


static func settings_entry(id: String, action: Callable) -> Button:
	var button := SettingsIcon.new()
	button.symbol = SettingsIcon.SETTINGS
	button.name = id
	button.accessibility_name = "设置"
	button.tooltip_text = "设置"
	button.custom_minimum_size = Vector2(44, 44)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(action)
	return button


static func focus_loop(controls: Array) -> void:
	for i in controls.size():
		var control: Control = controls[i]
		control.focus_next = control.get_path_to(controls[(i + 1) % controls.size()])
		control.focus_previous = control.get_path_to(controls[posmod(i - 1, controls.size())])
		control.focus_neighbor_top = control.focus_previous
		control.focus_neighbor_bottom = control.focus_next
