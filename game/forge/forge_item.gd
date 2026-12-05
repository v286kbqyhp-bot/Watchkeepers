extends Button
## 武器签以底色表示选择，正面的符石可随悬停和按压平移、缩放。
signal inspect_requested(item: Button)
signal inspect_ended(item: Button)

const FONT := preload("res://camp/art/fonts/ark-pixel-12px-proportional-zh_hans.ttf")
const BOOK := preload("res://forge/forge_book_skin.gd")
const EQUIP_FLASH := preload("res://forge/rune_equip_flash.gdshader")
const CAMP_PALETTE := preload("res://camp/camp_palette.gd")
enum Kind { WEAPON, BLUEPRINT, SOCKET }

var kind := Kind.WEAPON
var selected := false
var item_title := ""
var preview_text := ""
var visual := Control.new()
var art := TextureRect.new()
var empty_slot := TextureRect.new()
var drop_corners := Panel.new()
var _condensed := false
var _equip_imprint: TextureRect
var tab_paper := TextureRect.new()
var _tab_state := -1
var name_ribbon := NinePatchRect.new()
var caption := Label.new()
var item_note := Label.new()
var underline := NinePatchRect.new()
var on_select := Callable()
var _image_key := ""
var _hover := false
var _keyboard_focus := false
var _held := false
var _pointer_ratio := Vector2.ZERO
var _offset := Vector2.ZERO
var _velocity := Vector2.ZERO
var _zoom := 1.0
var _zoom_velocity := 0.0
var _placed := false

func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for state_name in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state_name, StyleBoxEmpty.new())
	visual.name = "ImageMotion"
	for node in [tab_paper, visual, art, empty_slot, name_ribbon, caption, item_note, underline]:
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tab_paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tab_paper.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(tab_paper)
	add_child(visual)
	visual.add_child(art)
	visual.add_child(empty_slot)
	visual.move_child(empty_slot, 0)
	drop_corners.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drop_corners.add_theme_stylebox_override("panel", BOOK.style(&"focus"))
	drop_corners.hide()
	visual.add_child(drop_corners)
	name_ribbon.texture = BOOK.CONTROLS
	name_ribbon.region_rect = BOOK.region(&"banner")
	name_ribbon.patch_margin_left = 8
	name_ribbon.patch_margin_right = 8
	name_ribbon.patch_margin_top = 8
	name_ribbon.patch_margin_bottom = 8
	add_child(name_ribbon)
	add_child(caption)
	add_child(item_note)
	add_child(underline)
	for line in [caption, item_note]:
		line.add_theme_font_override("font", FONT)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	item_note.add_theme_color_override("font_color", CAMP_PALETTE.HERO_BASE)
	empty_slot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	empty_slot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	empty_slot.texture = BOOK.glyph(&"rim")
	BOOK.set_rule(underline, true)
	mouse_entered.connect(func():
		_hover = true
		_zoom_velocity += 0.65
		inspect_requested.emit(self)
		_wake())
	mouse_exited.connect(func():
		_hover = false
		_pointer_ratio = Vector2.ZERO
		inspect_ended.emit(self)
		_wake())
	focus_entered.connect(func():
		_keyboard_focus = not _hover
		if _keyboard_focus:
			inspect_requested.emit(self)
		_wake())
	focus_exited.connect(func():
		_keyboard_focus = false
		if not _hover:
			inspect_ended.emit(self)
		_wake())
	button_down.connect(func():
		inspect_ended.emit(self)
		_held = true
		_zoom_velocity -= 1.0
		_wake())
	button_up.connect(func():
		_held = false
		_wake())
	pressed.connect(func():
		if on_select.is_valid():
			on_select.call())
	resized.connect(_layout_item)

func is_index_tab() -> bool:
	return kind in [Kind.WEAPON, Kind.BLUEPRINT]

func show_item(item_kind: Kind, title: String, subtitle: String, image_id: String, chosen: bool, action: Callable) -> void:
	kind = item_kind
	item_title = title
	selected = chosen
	on_select = action
	disabled = not action.is_valid()
	mouse_filter = Control.MOUSE_FILTER_IGNORE if disabled else Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE if disabled else Control.FOCUS_ALL
	accessibility_name = (title + " " + subtitle).strip_edges()
	caption.text = title
	item_note.text = subtitle
	if kind == Kind.SOCKET:
		caption.text = subtitle
		item_note.text = title

	empty_slot.visible = kind == Kind.SOCKET and image_id.is_empty()
	var key := str(kind) + image_id
	if key != _image_key:
		stop_equip_effect()
		_image_key = key
		art.material = null
		art.texture = null
		art.self_modulate = Color.WHITE
		if not image_id.is_empty():
			if is_index_tab():
				art.texture = BOOK.glyph(StringName(image_id))
			else:
				BOOK.show_stone(art, image_id)
	art.visible = art.texture != null
	tooltip_text = ""
	_layout_item()
	_wake()

func _layout_item() -> void:
	if size.x < 1 or size.y < 1:
		return
	tab_paper.visible = is_index_tab()
	if is_index_tab():
		_layout_index_tab()
		return
	caption.visible = true
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item_note.visible = not _condensed and not item_note.text.is_empty()
	var narrow := size.x < 122 or size.y < 108
	var caption_h := 23.0 if narrow else 27.0
	var note_h := (16.0 if narrow else 20.0) if item_note.visible else 1.0
	var caption_y := size.y - caption_h - note_h - 2.0
	var image_area := Vector2(size.x, maxf(16, caption_y - 2.0))
	visual.size = image_area
	visual.pivot_offset = image_area * 0.5
	var diameter := maxf(16, floorf(minf(size.x * 0.83, image_area.y)/16.0)*16.0)
	art.size = Vector2.ONE * diameter
	art.position = ((image_area - art.size) * 0.5).round()
	art.pivot_offset = art.size * 0.5
	art.rotation = 0
	empty_slot.size = Vector2.ONE * diameter
	empty_slot.position = ((image_area - empty_slot.size) * 0.5).round()
	drop_corners.position = empty_slot.position - Vector2(4,4)
	drop_corners.size = empty_slot.size + Vector2(8,8)
	caption.position = Vector2(0, caption_y)
	caption.size = Vector2(size.x, caption_h)
	caption.add_theme_font_size_override("font_size", 17 if narrow else 20)
	item_note.add_theme_font_size_override("font_size", 13 if narrow else 15)
	item_note.position = Vector2(0, size.y - note_h)
	item_note.size = Vector2(size.x, note_h)
	var text_width := ceilf(FONT.get_string_size(caption.text, HORIZONTAL_ALIGNMENT_CENTER, -1, caption.get_theme_font_size("font_size")).x)
	name_ribbon.size = Vector2(minf(size.x - 2, text_width + (23 if narrow else 32)), caption_h + 4)
	name_ribbon.position = Vector2(roundf((size.x - name_ribbon.size.x) * 0.5), caption_y - 1)
	underline.size = Vector2(minf(size.x - 2, text_width + 12), 5)
	underline.position = Vector2(roundf((size.x - underline.size.x) * 0.5), caption_y + caption_h - 2)
	_present()

func _layout_index_tab() -> void:
	tab_paper.size = size
	caption.hide()
	item_note.hide()
	underline.hide()
	name_ribbon.hide()
	var span := 32.0 if size.y >= 40 and size.x >= 38 else 16.0
	visual.size = size
	visual.pivot_offset = size * 0.5
	art.size = Vector2.ONE * span
	art.position = ((Vector2(size.x,size.y-8)-art.size)*0.5).round()
	art.rotation = 0
	art.pivot_offset = art.size*0.5
	visual.position = Vector2.ZERO
	visual.scale = Vector2.ONE
	visual.rotation = 0

func place(at: Vector2, extent: Vector2) -> void:
	position = at.round()
	size = extent.round()
	if is_index_tab():
		_wake()
		return
	if not _placed:
		_offset.y = -_lift() if selected else 0.0
		_placed = true
	_present()
	_wake()

func _lift() -> float:
	return clampf(size.y * 0.043, 3, 10)

func pop() -> void:
	_zoom_velocity += 2.0
	_wake()

func set_socket_condensed(value: bool) -> void:
	if value != _condensed:
		_condensed = value
		_layout_item()

func set_drop_hint(value: bool) -> void:
	drop_corners.visible = value

func stop_equip_effect() -> void:
	if is_instance_valid(_equip_imprint):
		art.remove_child(_equip_imprint)
		_equip_imprint.queue_free()
		_equip_imprint = null

func play_equip_effect() -> void:
	if kind != Kind.SOCKET or not art.texture:
		return
	stop_equip_effect()
	_equip_imprint = TextureRect.new()
	_equip_imprint.name = "EquipImprint"
	_equip_imprint.texture = art.texture
	_equip_imprint.expand_mode = art.expand_mode
	_equip_imprint.stretch_mode = art.stretch_mode
	_equip_imprint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.add_child(_equip_imprint)
	_equip_imprint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var flash := ShaderMaterial.new()
	flash.shader = EQUIP_FLASH
	flash.set_shader_parameter("strength", 1.0)
	_equip_imprint.material = flash
	pop()
	var tween := _equip_imprint.create_tween()
	tween.tween_property(flash, "shader_parameter/strength", 0.0, 0.32).set_delay(0.09)
	tween.tween_callback(_equip_imprint.queue_free)

func _wake() -> void:
	if is_index_tab():
		if int(selected) != _tab_state:
			tab_paper.texture = BOOK.index_tab(selected)
			_tab_state = int(selected)
		set_process(false)
		return
	name_ribbon.visible = selected
	caption.add_theme_color_override("font_color", CAMP_PALETTE.TEXT_PRIMARY if name_ribbon.visible else CAMP_PALETTE.WALNUT_BASE)
	underline.visible = _keyboard_focus or (_hover and not selected)
	set_process(true)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_keyboard_focus = false
	if event is InputEventKey and event.is_action_pressed("ui_accept"):
		_keyboard_focus = true
		_wake()
	if event is InputEventMouseMotion and not is_index_tab() and size.x > 0:
		_pointer_ratio = (2.0 * event.position / size - Vector2.ONE).clamp(Vector2(-1,-1), Vector2.ONE)
		set_process(true)

func _process(delta: float) -> void:
	if is_index_tab():
		set_process(false)
		return
	var active := not disabled and (_hover or _keyboard_focus)
	var target_y := -_lift() if selected else 0.0
	var target := Vector2(0, target_y)
	var zoom := 1.0
	if active:
		target += Vector2(_pointer_ratio.x * 2.8, -_lift() * 0.90)
		zoom = 1.075
	if _held:
		target.y += _lift() * 0.75
		zoom = 0.955
	# 分步算弹簧，低帧率时抬起、按下和松手仍使用相同的实际时长。
	var elapsed := minf(delta, 0.25)
	var steps := maxi(1, ceili(elapsed * 90))
	var dt := elapsed / steps
	for i in steps:
		_velocity += ((target - _offset) * 320.0 - _velocity * 27.0) * dt
		_offset += _velocity * dt
		_zoom_velocity += ((zoom - _zoom) * 320.0 - _zoom_velocity * 22.0) * dt
		_zoom += _zoom_velocity * dt
	if _offset.distance_squared_to(target) < 0.003 and _velocity.length_squared() < 0.06 and absf(_zoom_velocity) < 0.007 and absf(_zoom - zoom) < 0.0005:
		_offset = target
		_velocity = Vector2.ZERO
		_zoom = zoom
		_zoom_velocity = 0
		set_process(false)
	_present()

func _present() -> void:
	if is_index_tab():
		return
	visual.position = _offset
	visual.scale = Vector2.ONE * _zoom
