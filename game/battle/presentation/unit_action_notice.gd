extends Label
## 单位提示跟随血条；经验提示锚定退场格。二者使用同一段上浮与淡出。
const PIXEL_FONT := preload("res://camp/art/fonts/ark-pixel-12px-proportional-zh_hans.ttf")
const LIFETIME := 0.90
var head_row: Node2D
var age := 0.0
var _at_world_point := false
var _world_point: Vector2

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
	_play(message)

func show_at_world(point: Vector2, message: String) -> void:
	_at_world_point = true
	_world_point = point
	_play(message)

func _play(message: String) -> void:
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
	if _at_world_point: queue_free()

func _process(delta: float) -> void:
	age += delta
	if age >= LIFETIME:
		dismiss()
		return
	var anchor: Vector2
	var unit_scale: float
	if _at_world_point:
		var ui = get_parent_control()
		anchor = ui._screen_point(_world_point)
		unit_scale = ui.host.display.size.x / float(ui.host.view.size.x)
	elif is_instance_valid(head_row) and head_row.is_visible_in_tree():
		anchor = head_row.position
		unit_scale = head_row.scale.x
	else:
		dismiss()
		return
	var t := age / LIFETIME
	modulate.a = 1.0 - smoothstep(0.55, 1.0, t)
	scale = Vector2.ONE * maxf(1.0, roundf(unit_scale * 0.65))
	var extent := size * scale
	var rise := (1.0 - (1.0 - t) * (1.0 - t)) * 11.0
	var origin := anchor - Vector2(extent.x * 0.5, extent.y + (5.0 + rise) * unit_scale)
	var margin := Vector2(4, 4)
	position = origin.clamp(margin, (get_parent_control().size - extent - margin).max(margin)).round()
