extends PanelContainer
## 说明面板；动画入口set_preview接收独立Control/场景，不执行技能。
var heading: Label
var description: Label
var preview_slot: PanelContainer
var preview_content: Node
var content_key := ""
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(270,0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(.06,.065,.09,.97)
	style.border_color = Color(.40,.34,.55)
	style.set_border_width_all(1)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	add_theme_stylebox_override("panel",style)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation",12)
	add_child(column)
	heading = Label.new()
	heading.add_theme_font_size_override("font_size",20)
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(heading)
	description = Label.new()
	description.custom_minimum_size.x = 238
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_font_size_override("font_size",16)
	description.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(description)
	preview_slot = PanelContainer.new()
	preview_slot.custom_minimum_size = Vector2(238,100)
	preview_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(preview_slot)
	var empty := Label.new()
	empty.text = "演示区域"
	empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	empty.modulate = Color(.6,.6,.65)
	empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_slot.add_child(empty)
	preview_content = empty
func show_info(key: String, title: String, text: String) -> void:
	if key != content_key:
		content_key = key
		heading.text = title
		description.text = text
		size = Vector2.ZERO
	show()
func set_preview(scene: PackedScene) -> void:
	if is_instance_valid(preview_content):
		preview_slot.remove_child(preview_content)
		preview_content.queue_free()
	preview_content = null
	if scene:
		preview_content = scene.instantiate()
		preview_slot.add_child(preview_content)
	else:
		var empty := Label.new()
		empty.text = "演示区域"
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		empty.modulate = Color(.6,.6,.65)
		empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
		preview_slot.add_child(empty)
		preview_content = empty
