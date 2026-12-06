class_name ShopJuiceButton
extends Control
## 商店 Balatro 风格像素切角弹簧按钮。
## 采用双层立体厚片 + 阻尼弹簧缩放 + 悬停微摆 + 无效点击横向抖动，关闭抗锯齿以贴合像素柜台。

signal pressed
signal toggled(is_on: bool)

## 是否为开关切换态（用于锁定按钮）。
@export var toggle_mode := false
## 当前开关选中状态。
@export var button_pressed := false
## 禁用态（不可交互且压暗）。
@export var disabled := false
## 按钮顶面底色。
@export var face_color := Color("#36251d")
## 按钮立体底座色。
@export var base_color := Color("#1d130f")
## 按钮默认文字色。
@export var text_color := Color("#f5e6c8")
## 按钮硬边边框色（透明则无边框）。
@export var border_color := Color("#9e7949")
## 立体底座厚度与最大按压行程（像素）。
@export var depth_px := 4.0
## 45° 像素切角半径（像素）。
@export var corner_px := 4
## 鼠标悬停时的正弦微摆最大偏角（度）。
@export var hover_tilt_deg := 1.5
## 弹簧刚度系数（越大回弹越脆）。
@export var spring_stiffness := 260.0
## 弹簧阻尼系数（越大收尾越稳）。
@export var spring_damping := 18.0

## 报价直接挂在按钮上。固定命中区，按压与拒绝反馈仍作用于按钮表面。
var fixed_bounds := false
var keyboard_focus := false

var _shadow_panel: Panel
var _base_panel: Panel
var _face_panel: Panel
var _content: Control
var _hovered := false
var _held := false
var _scale_val := 1.0
var _scale_vel := 0.0
var _press_val := 0.0
var _rot_val := 0.0
var _shake_time := 0.0
var _elapsed := 0.0
var _phase := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	_shadow_panel = Panel.new()
	_shadow_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shadow_panel)

	_base_panel = Panel.new()
	_base_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_base_panel)

	_face_panel = Panel.new()
	_face_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_face_panel)

	_content = Control.new()
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face_panel.add_child(_content)


func _ready() -> void:
	_phase = randf() * TAU
	mouse_entered.connect(_on_enter)
	mouse_exited.connect(_on_exit)
	resized.connect(_sync_layout)
	if keyboard_focus:
		focus_mode = Control.FOCUS_ALL
		focus_entered.connect(_rebuild_styles)
		focus_exited.connect(_rebuild_styles)
	_rebuild_styles()
	_sync_layout()


func get_content_root() -> Control:
	return _content


func set_colors(p_face: Color, p_base: Color, p_text: Color, p_border := Color(0, 0, 0, 0)) -> void:
	face_color = p_face
	base_color = p_base
	text_color = p_text
	border_color = p_border
	_rebuild_styles()


func set_disabled_state(v: bool) -> void:
	disabled = v
	mouse_default_cursor_shape = Control.CURSOR_ARROW if disabled else Control.CURSOR_POINTING_HAND
	if disabled:
		_held = false
		_hovered = false
	_rebuild_styles()


func trigger_pop(strength := 0.14) -> void:
	_scale_vel += strength * 14.0


func trigger_shake() -> void:
	_shake_time = 0.28


func _make_box(col: Color, outline := Color(0, 0, 0, 0), outline_w := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(corner_px)
	s.corner_detail = 1
	s.anti_aliasing = false
	if outline.a > 0.01 and outline_w > 0:
		s.border_color = outline
		s.set_border_width_all(outline_w)
	return s


func _rebuild_styles() -> void:
	if _face_panel == null:
		return
	var f := Color("#3a302d") if disabled else face_color
	var b := Color("#211a18") if disabled else base_color
	if not disabled:
		if _held and _hovered:
			f = f.darkened(0.10)
		elif _hovered:
			f = f.lightened(0.09)
	_shadow_panel.add_theme_stylebox_override(&"panel", _make_box(Color(0.03, 0.02, 0.04, 0.52)))
	_base_panel.add_theme_stylebox_override(&"panel", _make_box(b))
	var b_col := border_color
	var b_w := 2 if b_col.a > 0.01 else 0
	if (_hovered or (keyboard_focus and has_focus())) and not disabled:
		b_col = Color("#f0cf82") if b_w > 0 else Color(1.0, 0.94, 0.80, 0.45)
		b_w = 2
	_face_panel.add_theme_stylebox_override(&"panel", _make_box(f, b_col, b_w))


func _sync_layout() -> void:
	if _face_panel == null:
		return
	pivot_offset = size * 0.5
	var face_h := maxf(8.0, size.y - depth_px)
	_shadow_panel.position = Vector2(0.0, depth_px + 2.0)
	_shadow_panel.size = Vector2(size.x, face_h)
	_base_panel.position = Vector2(0.0, depth_px)
	_base_panel.size = Vector2(size.x, face_h)
	_face_panel.size = Vector2(size.x, face_h)
	_content.size = Vector2(size.x, face_h)


func _on_enter() -> void:
	if disabled:
		return
	_hovered = true
	_scale_vel += 1.4
	_rebuild_styles()


func _on_exit() -> void:
	_hovered = false
	_rebuild_styles()


func _gui_input(event: InputEvent) -> void:
	if disabled:
		return
	if keyboard_focus and event.is_action_pressed("ui_accept") and has_focus():
		pressed.emit()
		trigger_pop()
		accept_event()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_held = true
			_scale_vel -= 2.2
			_rebuild_styles()
		else:
			var should_fire := _held and _hovered
			_held = false
			_rebuild_styles()
			if should_fire:
				_scale_vel += 2.8
				if toggle_mode:
					button_pressed = not button_pressed
					toggled.emit(button_pressed)
				pressed.emit()
		accept_event()


func _process(delta: float) -> void:
	_elapsed += delta
	var dt := minf(delta, 0.05)
	var target_scale := 1.0
	if not disabled:
		if _held and _hovered:
			target_scale = 0.96
		elif _hovered:
			target_scale = 1.045
	var force := (target_scale - _scale_val) * spring_stiffness
	_scale_vel = (_scale_vel + force * dt) * exp(-spring_damping * dt)
	_scale_val += _scale_vel * dt
	scale = Vector2.ONE if fixed_bounds else Vector2.ONE * _scale_val

	var target_press := 1.0 if (_held and _hovered and not disabled) else 0.0
	_press_val = lerpf(_press_val, target_press, 1.0 - exp(-32.0 * dt))
	var shake_x := 0.0
	if _shake_time > 0.0:
		_shake_time = maxf(0.0, _shake_time - dt)
		shake_x = sin(_shake_time * 58.0) * 5.0 * (_shake_time / 0.28)
	_face_panel.position = Vector2(shake_x, _press_val * depth_px)
	_base_panel.position.x = shake_x
	_shadow_panel.position.x = shake_x

	var target_rot := 0.0
	if _hovered and not disabled and not _held:
		target_rot = deg_to_rad(hover_tilt_deg) * sin(_elapsed * 4.2 + _phase)
	_rot_val = lerpf(_rot_val, target_rot, 1.0 - exp(-16.0 * dt))
	rotation = 0.0 if fixed_bounds else _rot_val
