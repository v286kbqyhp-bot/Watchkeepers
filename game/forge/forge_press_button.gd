extends "res://camp/camp_nav_button.gd"
## 保留营地按钮的弹簧、键鼠输入和焦点，用锻造手册图集绘制各状态。
const BOOK_SKIN := preload("res://forge/forge_book_skin.gd")
var skin_family: StringName = &"brass"
var _key_held := false

func _ready() -> void:
	super._ready()
	# 焦点属于整枚按钮，内容回弹时四角仍与外框同轴。
	focus_outline.reparent(self, false)
	focus_outline.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var focus_state := &"selected" if skin_family in [&"leather", &"wax"] else &"normal"
	focus_outline.add_theme_stylebox_override("panel", BOOK_SKIN.style(&"focus", focus_state))
	focus_exited.connect(_cancel_key_press)
	get_window().focus_exited.connect(_cancel_key_press)

func _cancel_key_press() -> void:
	if _key_held:
		_key_held = false
		_rebuild_styles()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not disabled:
		# 右页重排后按钮可能正好出现在静止指针下，按下与松开均以本次事件的落点为准。
		_hovered = Rect2(Vector2.ZERO, size).has_point(event.position)
	if not event.is_action("ui_accept") or event is InputEventMouseButton:
		super._gui_input(event)
		return
	if disabled or not has_focus():
		return
	accept_event()
	if event.is_echo():
		return
	if event.is_pressed():
		if not _key_held:
			_key_held = true
			_scale_vel -= 2.2
			_rebuild_styles()
	elif _key_held:
		_cancel_key_press()
		trigger_pop()
		pressed.emit()

func _rebuild_styles() -> void:
	if _face_panel == null:
		return
	var state: StringName = &"normal"
	if disabled:
		_key_held = false
		state = &"disabled"
	elif _key_held or (_held and _hovered):
		state = &"pressed"
	elif _hovered:
		state = &"hover"
	_face_panel.add_theme_stylebox_override("panel", BOOK_SKIN.style(skin_family, state))
	_base_panel.hide()
	_shadow_panel.hide()

func _process(delta: float) -> void:
	super._process(delta)
	# 沿用营地按钮弹簧，把位移传给文字及图标，避免带动像素边框倾斜。
	scale = Vector2.ONE
	rotation = 0.0
	var travel := roundf((1.0 - _scale_val) * 24.0) + (1.0 if _key_held else 0.0)
	_content.position = Vector2(roundf(_face_panel.position.x), travel)
	_face_panel.position = Vector2.ZERO
