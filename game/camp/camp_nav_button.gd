extends "res://shop/juice_button.gd"
## 沿用商店弹簧按钮，为营地导航补充键盘焦点与确认。
const MenuSkin := preload("res://camp/camp_menu_skin.gd")
const TAB_INK := Color("#242319")

var focus_outline: Panel
var facility_index := -1
var facility_caption: Label
var facility_art: Control
var use_depart_skin := false
var _facility_selected := false
var _image_mask: BitMap

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if facility_index >= 0:
		fixed_bounds = true
		facility_art = Control.new()
		facility_art.name = "FacilityArt"
		facility_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(facility_art)
		_face_panel.reparent(facility_art, false)
		_base_panel.hide()
		_shadow_panel.hide()
		_set_hit_mask(MenuSkin.tag(facility_index, 0).texture)
	elif use_depart_skin:
		fixed_bounds = true
		_shadow_panel.hide()
		_base_panel.hide()
		_set_hit_mask(MenuSkin.start(0).texture)
	super._ready()
	focus_mode = Control.FOCUS_ALL
	focus_outline = Panel.new()
	focus_outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_content_root().add_child(focus_outline)
	var style := StyleBoxFlat.new()
	if facility_index >= 0:
		focus_outline.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		focus_outline.offset_left = -12
		focus_outline.offset_right = 12
		focus_outline.offset_top = -10
		focus_outline.offset_bottom = -8
		style.bg_color = Color("#705737")
	else:
		focus_outline.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		focus_outline.offset_left = 25 if use_depart_skin else 8
		focus_outline.offset_top = 5
		focus_outline.offset_right = -8
		focus_outline.offset_bottom = -5
		style.bg_color = Color.TRANSPARENT
		style.border_color = Color("#ece1b8")
		style.set_border_width_all(2)
	focus_outline.add_theme_stylebox_override("panel", style)
	focus_outline.visible = false
	focus_entered.connect(func(): focus_outline.visible = true)
	focus_exited.connect(func(): focus_outline.visible = false)


func _rebuild_styles() -> void:
	if facility_index >= 0:
		var state := (2 if _held and _hovered else 1) if _facility_selected else 0
		_face_panel.add_theme_stylebox_override("panel", MenuSkin.tag(facility_index, state))
		if is_instance_valid(facility_caption):
			facility_caption.add_theme_color_override("font_color", TAB_INK if _facility_selected else text_color)
		return
	if use_depart_skin:
		var state := (2 if _held else 1) if _hovered and not disabled else 0
		var tone := Color("#b6b2a2") if disabled else Color.WHITE
		_face_panel.add_theme_stylebox_override("panel", MenuSkin.start(state, tone))
		return
	super._rebuild_styles()


func select_facility(selected: bool) -> void:
	if _facility_selected != selected:
		_facility_selected = selected
		_rebuild_styles()


func facility_rect() -> Rect2:
	if facility_art == null:
		return Rect2(Vector2.ZERO, size)
	return Rect2(facility_art.position, size * facility_art.scale)


func _has_point(point: Vector2) -> bool:
	# 保留原落点，同时让伸出后的标签也能点击，避免边缘反复移入移出。
	var rest := Rect2(Vector2.ZERO, size)
	if _image_mask == null:
		return rest.has_point(point)
	return _face_contains(point, rest) or (facility_art != null and _face_contains(point, facility_rect()))


func _set_hit_mask(texture: Texture2D) -> void:
	_image_mask = BitMap.new()
	_image_mask.create_from_image_alpha(texture.get_image())


func _face_contains(point: Vector2, rect: Rect2) -> bool:
	if not rect.has_point(point):
		return false
	var uv := (point - rect.position) / rect.size
	return _image_mask.get_bitv(Vector2i(uv * Vector2(_image_mask.get_size())))


func _gui_input(event: InputEvent) -> void:
	super._gui_input(event)
	if not disabled and has_focus() and event.is_action_pressed("ui_accept"):
		pressed.emit()
		trigger_pop()
		accept_event()
