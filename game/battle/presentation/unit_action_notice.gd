extends Label
## 复用商店飘字的 0.90 秒时长和淡出曲线。一处反馈只从最近一次点击重新播放。
const PIXEL_FONT := preload("res://camp/art/fonts/ark-pixel-12px-proportional-zh_hans.ttf")
const LIFETIME := 0.90
var head_row: Node2D
var age := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 3
	add_theme_font_override(&"font", PIXEL_FONT)
	add_theme_font_size_override(&"font_size", 12)
	add_theme_color_override(&"font_color", Color("f6dea8"))
	add_theme_color_override(&"font_shadow_color", Color("30261e"))
	add_theme_constant_override(&"shadow_offset_x", 0)
	add_theme_constant_override(&"shadow_offset_y", 1)
	hide()
	set_process(false)

func show_for(row: Node2D, message: String) -> void:
	head_row = row
	text = message
	reset_size()
	age = 0.0
	show()
	set_process(true)
	_process(0.0)

func dismiss() -> void:
	hide()
	head_row = null
	set_process(false)

func _process(delta: float) -> void:
	age += delta
	if age >= LIFETIME or not is_instance_valid(head_row) or not head_row.is_visible_in_tree():
		dismiss()
		return
	var t := age / LIFETIME
	modulate.a = 1.0 - smoothstep(0.55, 1.0, t)
	var unit_scale := head_row.scale.x
	scale = Vector2.ONE * maxf(1.0, roundf(unit_scale * 0.65))
	var extent := size * scale
	var rise := (1.0 - (1.0 - t) * (1.0 - t)) * 11.0
	var origin := head_row.position - Vector2(extent.x * 0.5, extent.y + (5.0 + rise) * unit_scale)
	var margin := Vector2(4, 4)
	position = origin.clamp(margin, (get_parent_control().size - extent - margin).max(margin)).round()
