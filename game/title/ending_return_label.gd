extends Control
## 游戏原有像素字体、酒红选择与双竖线；以整数像素倍数绘制。
var selected := false
var caption := Label.new()
var bars: Array[ColorRect] = []
var _origin := Vector2.ZERO
var _screen_scale := Vector2.ZERO

func _ready() -> void:
	_origin = position
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var font: FontFile = preload("res://camp/art/fonts/ark-pixel-12px-proportional-zh_hans.ttf").duplicate()
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	font.hinting = TextServer.HINTING_NONE
	font.allow_system_fallback = false
	var fallback: FontFile = preload("res://camp/art/fonts/fusion-pixel-12px-proportional-zh_hans.ttf").duplicate()
	fallback.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	fallback.hinting = TextServer.HINTING_NONE
	fallback.allow_system_fallback = false
	font.fallbacks = [fallback]
	caption.text = "返回标题"
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.add_theme_font_override("font", font)
	caption.add_theme_color_override("font_outline_color", Color("#fffaf0"))
	add_child(caption)
	for i in 2:
		var bar := ColorRect.new()
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bar)
		bars.append(bar)
	_process(0.0)

func _process(_delta: float) -> void:
	if not is_visible_in_tree(): return
	var window_scale := get_viewport().get_stretch_transform().get_scale().abs()
	var parent_transform: Transform2D = get_parent().get_global_transform_with_canvas()
	var physical: Vector2 = parent_transform.get_scale().abs() * window_scale
	if not physical.is_equal_approx(_screen_scale):
		_screen_scale = physical
		scale = Vector2.ONE / physical
		var origin_pixels: Vector2 = (parent_transform * _origin) * window_scale
		position = _origin + (origin_pixels.round() - origin_pixels) / physical
		size = (Vector2(144, 29) * physical).round()
		caption.add_theme_font_size_override("font_size", 12 * maxi(1, roundi(2 * physical.y)))
		caption.add_theme_constant_override("outline_size", maxi(1, roundi(physical.y)))
		# Set the new font before shrinking bounds; otherwise Label retains the old
		# larger minimum size and pushes the centered text outside a small window.
		for i in 2:
			bars[i].position = (Vector2(8 if i == 0 else 134, 6) * physical).round()
			bars[i].size = (Vector2(2, 18) * physical).round().max(Vector2.ONE)
	# Font metrics can be taller than the original menu hit area. Center that
	# native line box explicitly, including after the font cache updates.
	caption.size = Vector2(size.x, maxf(size.y, caption.get_minimum_size().y))
	caption.position = ((size - caption.size) * 0.5).round()
	var ink := Color("#79283b") if selected else Color("#1e3830")
	caption.add_theme_color_override("font_color", ink)
	for bar in bars:
		bar.visible = selected
		bar.color = ink
