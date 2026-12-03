extends PanelContainer
## 角色、状态图标与地块共用的只读悬浮框；灰底、浅描边与居中名称沿用已确认样式。
## 半透明为作者要求的适配；不使用第三方图像或新增游戏规则。
# 屏幕像素。后续状态动画统一按2:1区域接入，不随世界像素倍率放大。
const EXPLANATION_SIZE := Vector2(288,320)
const ANIMATION_SIZE := Vector2(256,128)
var animation_slot: Control
var heading: Label
var grid: GridContainer
var description: Label
var values: Dictionary = {}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 100
	custom_minimum_size = Vector2(236, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(.23,.25,.25,.84)
	style.border_color = Color(.82,.84,.84,.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.shadow_color = Color(0,0,0,.25)
	style.shadow_size = 3
	style.shadow_offset = Vector2(0,3)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 10
	style.content_margin_bottom = 14
	add_theme_stylebox_override("panel",style)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation",9)
	add_child(column)
	heading = Label.new()
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size",21)
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(heading)
	grid = GridContainer.new()
	grid.columns = 2
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_theme_constant_override("h_separation",24)
	grid.add_theme_constant_override("v_separation",7)
	column.add_child(grid)
	for caption in ["移动力","剩余移动次数","单位类型"]:
		var label := Label.new()
		label.text = caption
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.add_theme_font_size_override("font_size",16)
		label.add_theme_color_override("font_color",Color(.92,.94,.94))
		grid.add_child(label)
		var value := Label.new()
		value.mouse_filter = Control.MOUSE_FILTER_IGNORE
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value.add_theme_font_size_override("font_size",16)
		grid.add_child(value)
		values[caption] = value
	animation_slot = Control.new()
	animation_slot.name = "AnimationSlot"
	animation_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	animation_slot.custom_minimum_size = ANIMATION_SIZE
	column.add_child(animation_slot)
	animation_slot.hide()
	description = Label.new()
	description.mouse_filter = Control.MOUSE_FILTER_IGNORE
	description.custom_minimum_size.x = 204
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_font_size_override("font_size",16)
	description.add_theme_constant_override("line_spacing",4)
	column.add_child(description)
	description.hide()
	hide()

func set_details(data: Dictionary) -> void:
	custom_minimum_size = Vector2(236,0)
	animation_slot.hide()
	grid.show()
	description.hide()
	description.custom_minimum_size.x = 204
	heading.text = str(data["name"])
	values["移动力"].text = "%d 格" % data.movement_power if data.movement_power >= 0 else "—"
	values["剩余移动次数"].text = "%d 次" % data.moves_left if data.moves_left >= 0 else "—"
	values["单位类型"].text = str(data.unit_type)
	reset_size()

func set_explanation(title: String, body: String) -> void:
	custom_minimum_size = EXPLANATION_SIZE
	animation_slot.show()
	description.custom_minimum_size.x = ANIMATION_SIZE.x
	grid.hide()
	description.show()
	heading.text = title
	description.text = body
	reset_size()
