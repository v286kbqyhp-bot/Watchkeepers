extends "res://shop/juice_button.gd"
## 沿用商店弹簧按钮，为营地导航补充键盘焦点与确认。
var focus_outline: Panel

func _ready() -> void:
	super._ready()
	focus_mode = Control.FOCUS_ALL
	focus_outline = Panel.new()
	focus_outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_outline.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	focus_outline.offset_left = 4
	focus_outline.offset_top = 4
	focus_outline.offset_right = -4
	focus_outline.offset_bottom = -4
	var style := StyleBoxFlat.new()
	style.bg_color = Color.TRANSPARENT
	style.border_color = Color("#ece1b8")
	style.set_border_width_all(2)
	focus_outline.add_theme_stylebox_override("panel", style)
	get_content_root().add_child(focus_outline)
	focus_outline.visible = false
	focus_entered.connect(func(): focus_outline.visible = true)
	focus_exited.connect(func(): focus_outline.visible = false)

func _gui_input(event: InputEvent) -> void:
	super._gui_input(event)
	if not disabled and has_focus() and event.is_action_pressed("ui_accept"):
		pressed.emit()
		trigger_pop()
		accept_event()
