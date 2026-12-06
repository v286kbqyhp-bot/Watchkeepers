extends Panel
## 商店商品与宝箱奖励共用说明卡。底行由调用方提供报价或本次获得数量。
const Field := preload("res://battle/presentation/field_skin.gd")
const Title := preload("res://art/ui/description_title.gd")

var heading := Title.new("", 22, Field.WHITE, Field.FONT)
var body := Label.new()
var tag := Label.new()
var _badge := Panel.new()
var _footer: Control
var showing := false
var _zoom := 0.85

func _init(footer: Control) -> void:
	_footer = footer
	size = Vector2(360, 126)
	pivot_offset = Vector2(180, 126)
	z_index = 25
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	modulate.a = 0
	add_theme_stylebox_override("panel", Field.paper(0, 0))
	heading.position = Vector2(18, 12)
	heading.size = Vector2(210, 30)
	_shadow(heading)
	add_child(heading)
	_badge.position = Vector2(246, 14)
	_badge.size = Vector2(96, 26)
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_badge)
	Field.printed(tag, Color.WHITE, Field.Types.CAPTION)
	_shadow(tag)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_badge.add_child(tag)
	tag.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Field.printed(body, Field.WHITE, Field.Types.BODY)
	_shadow(body)
	body.position = Vector2(18, 48)
	body.size = Vector2(324, 48)
	body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(body)
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.position = Vector2(210, 96)
	footer.size = Vector2(132, 22)
	add_child(footer)

func _shadow(label: Control) -> void:
	label.add_theme_color_override("font_shadow_color", Color(0.06, 0.03, 0.04, 0.65))
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", 2)

func display_item(item: Dictionary) -> void:
	heading.set_title(item.name, true)
	tag.text = item.rarity
	var face := StyleBoxFlat.new()
	face.bg_color = item.rarity_color.darkened(0.25)
	face.set_corner_radius_all(3)
	face.corner_detail = 1
	face.anti_aliasing = false
	_badge.add_theme_stylebox_override("panel", face)
	body.text = item.desc
	body.size.y = maxf(48, body.get_minimum_size().y)
	_footer.position.y = body.position.y + body.size.y
	size.y = _footer.position.y + 30
	pivot_offset = Vector2(size.x * 0.5, size.y)
	_zoom = 0.86
	showing = true
	show()

func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	var alpha := 1.0 if showing else 0.0
	var reduced := DisplayServer.accessibility_should_reduce_animation()
	modulate.a = alpha if reduced else lerpf(modulate.a, alpha, 1.0 - exp(-22.0 * dt))
	_zoom = 1.0 if reduced else lerpf(_zoom, 1.0 if showing else 0.90, 1.0 - exp(-20.0 * dt))
	scale = Vector2.ONE * _zoom
	if not showing and modulate.a < 0.002: hide()
