extends RichTextLabel
## 说明标题从左到右逐字上跳、落回基线，停顿后重播。

class LetterHop extends RichTextEffect:
	const STEP := 0.14
	const AIR_TIME := 0.30
	const REST := 1.12

	func _process_custom_fx(glyph: CharFXTransform) -> bool:
		var cycle: float = (int(glyph.env.count) - 1) * STEP + AIR_TIME + REST
		var since_takeoff := fmod(glyph.elapsed_time, cycle) - glyph.relative_index * STEP
		if since_takeoff > 0.0 and since_takeoff < AIR_TIME:
			glyph.offset.y -= roundf(float(glyph.env.rise) * sin(PI * since_takeoff / AIR_TIME))
		return true

var caption := ""
var _hop := LetterHop.new()
var _rise: float

func _init(initial := "", font_size := 20, ink := Color.WHITE, font: Font = null) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	fit_content = true
	scroll_active = false
	autowrap_mode = TextServer.AUTOWRAP_OFF
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if font:
		add_theme_font_override("normal_font", font)
	add_theme_font_size_override("normal_font_size", font_size)
	add_theme_color_override("default_color", ink)
	_rise = clampf(roundf(font_size * 0.18), 3.0, 6.0)
	var room := StyleBoxEmpty.new()
	room.content_margin_top = _rise
	add_theme_stylebox_override("normal", room)
	set_title(initial)
	visibility_changed.connect(_on_visibility_changed)

func set_title(value: String, restart := false) -> void:
	if value == caption and not restart:
		return
	caption = value
	accessibility_name = value
	clear()
	if value.is_empty():
		return
	if DisplayServer.accessibility_should_reduce_animation():
		add_text(value)
		return
	push_customfx(_hop, {"count": value.length(), "rise": _rise})
	add_text(value)
	pop()

func _on_visibility_changed() -> void:
	if is_visible_in_tree() and not caption.is_empty():
		set_title(caption, true)
