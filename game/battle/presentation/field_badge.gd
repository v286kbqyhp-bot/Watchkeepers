extends Button
## 设置为共用圆形齿轮，推进和结束回合使用带文字的主行动按钮。
const Field = preload("res://battle/presentation/field_skin.gd")
enum { SETTINGS, ADVANCE, PENDING }
var symbol := ADVANCE:
	set(value):
		if symbol != value:
			symbol = value
			queue_redraw()

func _ready() -> void:
	if symbol == SETTINGS:
		var gear_material := Field.round_icon_material()
		gear_material.set_shader_parameter("settings_gear", true)
		material = gear_material
	clip_text = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var empty := StyleBoxEmpty.new()
	for state in [&"normal",&"hover",&"pressed",&"hover_pressed",&"disabled",&"focus"]:
		add_theme_stylebox_override(state, empty)
	for ink in [&"font_color",&"font_pressed_color",&"font_hover_color",&"font_focus_color",&"font_hover_pressed_color",&"font_disabled_color",&"font_outline_color"]:
		add_theme_color_override(ink, Color.TRANSPARENT)
	add_theme_constant_override("outline_size",0)

func _has_point(point: Vector2) -> bool:
	if symbol == SETTINGS: return point.distance_to(size * 0.5) <= minf(size.x, size.y) * 0.5
	return Rect2(Vector2.ZERO, size).has_point(point)

func _draw() -> void:
	var state := 0
	match get_draw_mode():
		BaseButton.DRAW_HOVER: state = 1
		BaseButton.DRAW_PRESSED, BaseButton.DRAW_HOVER_PRESSED: state = 2
		BaseButton.DRAW_DISABLED: state = 3
	if has_focus() and state == 0: state = 1
	if symbol == SETTINGS or size.x < size.y * 1.45:
		var extent := floorf(minf(size.x, size.y))
		var target := Rect2(((size - Vector2.ONE * extent) * 0.5).round(), Vector2.ONE * extent)
		draw_texture_rect_region(Field.BADGES, target, Rect2(48 * state, 48 * symbol, 48, 48))
		return
	# 宽型斜切主按钮（方案 2 标志性香槟金 / 火漆红斜切按钮）
	var w := size.x
	var h := size.y
	var dy := 1.0 if state == 2 else 0.0
	var slant := minf(12.0, h * 0.30)
	var ch := 5.0
	var fill: Color
	var rim: Color
	var ink: Color
	if state == 3:
		fill = Color("#3a423dc8")
		rim = Color("#656e67")
		ink = Color("#8f9891")
	elif symbol == PENDING:
		fill = Color("#742822") if state == 2 else (Color("#b5483d") if state == 1 else Field.SEAL)
		rim = Field.GOLD if state == 1 else Field.GOLD_LINE
		ink = Field.WHITE
	else:
		fill = Color("#b39958") if state == 2 else (Color("#ecd698") if state == 1 else Color("#d8be7a"))
		rim = Color("#fff3cf") if state == 1 else Field.GOLD
		ink = Color("#141e19")
	var shadow_pts := PackedVector2Array([
		Vector2(slant + 1, 3), Vector2(w - ch, 3), Vector2(w, ch + 3),
		Vector2(w, h), Vector2(2, h), Vector2(2, h - 2),
	])
	draw_colored_polygon(shadow_pts, Color(0.03, 0.05, 0.04, 0.52))
	var pts := PackedVector2Array([
		Vector2(slant, 1 + dy), Vector2(w - ch - 1, 1 + dy), Vector2(w - 1, ch + 1 + dy),
		Vector2(w - 1, h - ch - 2 + dy), Vector2(w - ch - 1, h - 2 + dy), Vector2(1, h - 2 + dy),
	])
	draw_colored_polygon(pts, fill)
	var loop := pts.duplicate()
	loop.append(pts[0])
	draw_polyline(loop, Field.INK, 2.0)
	var inner := PackedVector2Array([
		Vector2(slant + 0.5, 2 + dy), Vector2(w - ch - 1.5, 2 + dy), Vector2(w - 2, ch + 1.5 + dy),
		Vector2(w - 2, h - ch - 2.5 + dy), Vector2(w - ch - 1.5, h - 3 + dy), Vector2(2.5, h - 3 + dy),
		Vector2(slant + 0.5, 2 + dy),
	])
	draw_polyline(inner, rim, 1.0)
	# 绘制居中文字与右侧箭头
	var caption := text if not text.is_empty() else "结束回合"
	var font_px := get_theme_font_size("font_size")
	var text_size := Field.FONT.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px)
	var pending := symbol == PENDING and state != 3
	var arrow_w := 14.0 if h >= 38 else 11.0
	var gap := 6.0
	var total_w := text_size.x + gap + (3.0 if pending else arrow_w)
	var start_x := roundf((w - total_w) * 0.5)
	# 这套像素字的可见字面中心比行框中心低一像素。
	var baseline_y := roundf((h + Field.FONT.get_ascent(font_px) - Field.FONT.get_descent(font_px)) * 0.5 + dy) - 1
	draw_string(Field.FONT, Vector2(start_x, baseline_y), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px, ink)
	var ax := start_x + text_size.x + gap
	var ay := roundf(h * 0.5 + dy)
	if pending:
		Field.draw_exclamation(self, Vector2(ax, ay - 6), ink)
	else:
		var arrow := PackedVector2Array([
			Vector2(ax, ay - 2), Vector2(ax + arrow_w - 6, ay - 2),
			Vector2(ax + arrow_w - 6, ay - 5), Vector2(ax + arrow_w, ay),
			Vector2(ax + arrow_w - 6, ay + 5), Vector2(ax + arrow_w - 6, ay + 2),
			Vector2(ax, ay + 2),
		])
		draw_colored_polygon(arrow, ink)
