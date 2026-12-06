extends PanelContainer
## 单位头像固定在左下角。展开显示单位资料，地块说明使用同一套版式。
const Field = preload("res://battle/presentation/field_skin.gd")
const Book = preload("res://forge/forge_book_skin.gd")
const Catalog = preload("res://battle/units/unit_catalog.gd")
const Description = preload("res://battle/presentation/hover_descriptions.gd")
const Lens = preload("res://battle/presentation/terrain_lens.gd")
const StatusRow = preload("res://battle/presentation/status_icon_row.gd")
const CrestExperienceBar = preload("res://battle/presentation/crest_experience_bar.gd")

var terrain := false
var column := VBoxContainer.new()
var identity := VBoxContainer.new()
var portrait_button: Button
var expanded := false
var _requested_width := 0
var portrait := TextureRect.new()
var acted_label: Label
var experience: CrestExperienceBar
var _acted_material: ShaderMaterial
var heading := Label.new()
var unit_type_label: Label
var health := Label.new()
var attributes := Label.new()
var _movement := Label.new()
var equipment := Label.new()
var description := Label.new()
var _tile: Lens
var _landscape: Lens
var stats_grid: GridContainer
var status_box: PanelContainer
var _status_icons: HFlowContainer
var _status_key := PackedStringArray()
var _portrait_id := ""
var _compact := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	z_index = 12
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_constant_override("separation", 10)
	column.add_child(header)
	identity.mouse_filter = Control.MOUSE_FILTER_IGNORE
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	identity.add_theme_constant_override("separation", 5)
	if terrain:
		_tile = Lens.new()
		_tile.diamond = true
		header.add_child(_tile)
		header.add_child(identity)
		_landscape = Lens.new()
		header.add_child(_landscape)
		for unused in [portrait,health,attributes,_movement]: unused.free()
		_label(identity, heading, Field.WHITE)
		_label(identity, equipment, Field.GOLD)
		_label(column, description, Field.FADED, Field.Types.BODY)
	else:
		portrait_button = Button.new()
		portrait_button.name = "Portrait"
		portrait_button.toggle_mode = true
		portrait_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		portrait_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var frame_box := StyleBoxFlat.new()
		frame_box.bg_color = Field.DEEP
		frame_box.border_color = Field.GOLD_LINE
		frame_box.set_border_width_all(1)
		frame_box.set_corner_radius_all(1)
		frame_box.set_content_margin_all(2)
		portrait_button.add_theme_stylebox_override("normal", frame_box)
		var highlighted := frame_box.duplicate() as StyleBoxFlat
		highlighted.border_color = Field.GOLD
		highlighted.set_border_width_all(2)
		for state in [&"hover", &"pressed", &"hover_pressed", &"focus"]:
			portrait_button.add_theme_stylebox_override(state, highlighted)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		portrait_button.add_child(portrait)
		portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		portrait.offset_left = 3
		portrait.offset_top = 3
		portrait.offset_right = -3
		portrait.offset_bottom = -3
		_acted_material = ShaderMaterial.new()
		_acted_material.shader = preload("res://battle/presentation/acted_portrait.gdshader")
		acted_label = Label.new()
		acted_label.text = "回合\n已行动"
		acted_label.accessibility_name = "回合已行动"
		Field.lettering(acted_label)
		acted_label.add_theme_constant_override("line_spacing", 0)
		acted_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		acted_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		portrait.add_child(acted_label)
		acted_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		acted_label.hide()
		portrait_button.size_flags_vertical = Control.SIZE_SHRINK_END
		header.add_child(portrait_button)
		header.add_child(identity)
		var top_row := HBoxContainer.new()
		top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_row.add_theme_constant_override("separation", 6)
		identity.add_child(top_row)
		_label(top_row, heading, Field.WHITE)
		heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		unit_type_label = Label.new()
		unit_type_label.accessibility_name = "单位类型"
		_label(top_row, unit_type_label, Field.MUTED)
		var equip_pill := PanelContainer.new()
		equip_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		equip_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var pill_box := StyleBoxFlat.new()
		pill_box.bg_color = Field.DEEP
		pill_box.border_color = Field.GOLD_DIM
		pill_box.set_border_width_all(1)
		pill_box.set_corner_radius_all(2)
		pill_box.content_margin_left = 6
		pill_box.content_margin_right = 6
		pill_box.content_margin_top = 2
		pill_box.content_margin_bottom = 2
		equip_pill.add_theme_stylebox_override("panel", pill_box)
		_label(equip_pill, equipment, Field.MUTED, Field.Types.CAPTION)
		top_row.add_child(equip_pill)
		identity.add_child(Field.divider())
		_build_attributes(identity)
		experience = CrestExperienceBar.new()
		identity.add_child(experience)
		experience.hide()
		_label(column, description, Field.FADED, Field.Types.BODY)
		column.move_child(header, -1)
		identity.hide()
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fit_width(264,false)
	hide()

func _build_attributes(parent: Control) -> void:
	var lower := HBoxContainer.new()
	lower.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lower.add_theme_constant_override("separation", 0)
	parent.add_child(lower)
	stats_grid = GridContainer.new()
	stats_grid.columns = 6
	stats_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats_grid.add_theme_constant_override("v_separation", 0)
	stats_grid.add_theme_constant_override("h_separation", 5)
	lower.add_child(stats_grid)
	_stat("生命", Book.glyph(&"life"), health)
	_stat("攻击", Book.glyph(&"attack"), attributes)
	_stat("移动力", Book.glyph(&"move"), _movement)
	status_box = PanelContainer.new()
	status_box.name = "Statuses"
	status_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	status_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_box.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	lower.add_child(status_box)
	_status_icons = HFlowContainer.new()
	_status_icons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_icons.add_theme_constant_override("h_separation", 3)
	status_box.add_child(_status_icons)

func _label(parent: Control, label: Label, color: Color, pixels := Field.Types.CAPTION) -> void:
	Field.printed(label,color,pixels)
	label.add_theme_constant_override("line_spacing",0)
	parent.add_child(label)

func _stat(caption: String, texture: Texture2D, value: Label) -> void:
	var key := HBoxContainer.new()
	key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	key.add_theme_constant_override("separation", 0)
	stats_grid.add_child(key)
	var icon := TextureRect.new()
	icon.texture = texture
	icon.custom_minimum_size = Vector2(16, 16)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	key.add_child(icon)
	_label(stats_grid, value, Field.WHITE)
	value.accessibility_name = caption
	value.custom_minimum_size.x = 26

func fit_width(width: int, compact: bool) -> void:
	if _requested_width == width and compact == _compact: return
	_requested_width = width
	_compact = compact
	var padding := 9 if compact else 11
	var pad_y := 7 if compact else 9
	var face := 44 if compact else 60
	if terrain or expanded:
		add_theme_stylebox_override("panel", Field.paper(padding, pad_y))
	else:
		var clear := StyleBoxEmpty.new()
		for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			clear.set_content_margin(side, padding if side in [SIDE_LEFT, SIDE_RIGHT] else pad_y)
		add_theme_stylebox_override("panel", clear)
	description.custom_minimum_size.x = width - 2 * padding
	description.size.x = description.custom_minimum_size.x
	column.add_theme_constant_override("separation", 3 if compact else 5)
	heading.add_theme_font_size_override("font_size", Field.Types.EMPHASIS)
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	custom_minimum_size.x = width if terrain or expanded else face + padding * 2
	if not terrain: custom_minimum_size.y = face + pad_y * 2
	size.x = custom_minimum_size.x
	if terrain:
		_tile.custom_minimum_size = Vector2.ONE*(34 if compact else 48)
		_landscape.custom_minimum_size = Vector2(46,36) if compact else Vector2(72,52)
	else:
		portrait_button.custom_minimum_size = Vector2.ONE * face
		stats_grid.add_theme_constant_override("h_separation", 2 if compact else 5)
		for label in [health,attributes,_movement]:
			label.add_theme_font_size_override("font_size", Field.Types.BODY)
			label.custom_minimum_size.x = 0 if compact else 26
		for i in [0,2,4]:
			stats_grid.get_child(i).get_child(0).custom_minimum_size = Vector2.ONE*(14 if compact else 16)

func set_expanded(value: bool) -> void:
	if expanded == value: return
	expanded = value
	identity.visible = value
	portrait_button.set_pressed_no_signal(value)
	description.visible = value and not description.text.is_empty()
	var width := _requested_width
	_requested_width = 0
	fit_width(width, _compact)

func contains_pointer(point: Vector2) -> bool:
	if not is_visible_in_tree(): return false
	var area: Control = self if terrain or expanded else portrait_button
	return area.get_global_rect().has_point(point)

func set_details(data: Dictionary, current_statuses: Array, weapon: Dictionary,
		status_key: String, _moves: int, already_acted: bool, full_health_target := true, experience_total := -1) -> void:
	column.show()
	if already_acted != acted_label.visible:
		portrait.material = _acted_material if already_acted else null
		acted_label.visible = already_acted
	heading.text = str(data.name)
	unit_type_label.text = "飞行" if data.unit_type == "空中" else str(data.unit_type)
	portrait_button.accessibility_name = "%s资料" % data.name
	experience.set_total(experience_total)
	health.text = "%d/%d" % [data.health,data.max_health]
	attributes.text = ForgeCatalog.attack_text(data.attack_power, data.get("forge_modifiers", {}), full_health_target)
	_movement.text = "%d格" % data.movement_power
	var keys := PackedStringArray(current_statuses)
	if keys != _status_key:
		_status_key = keys
		stats_grid.get_parent().add_theme_constant_override("separation", 0 if keys.is_empty() else 6)
		for child in _status_icons.get_children():
			_status_icons.remove_child(child)
			child.queue_free()
		for key in keys:
			if not StatusRow.TEXTURES.has(key): continue
			var icon := TextureRect.new()
			icon.texture = StatusRow.TEXTURES[key]
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.custom_minimum_size = Vector2(18,18)
			icon.accessibility_name = Description.status(key).get("title","")
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_status_icons.add_child(icon)
	equipment.text = str(weapon.get("title",""))
	equipment.visible = not equipment.text.is_empty()
	if equipment.get_parent() is PanelContainer:
		equipment.get_parent().visible = equipment.visible
	var detail := Description.status(status_key)
	description.text = detail.get("body","")
	description.visible = expanded and not description.text.is_empty()
	var id: String = Catalog.character_id(data.template)
	if _portrait_id != id:
		_portrait_id = id
		var path := "res://battle/art/units/portraits/%s.png" % id
		portrait.texture = load(path) if ResourceLoader.exists(path) else null

func show_blank() -> void:
	set_expanded(false)
	hide()

func set_explanation(detail: Dictionary) -> void:
	heading.text = detail.title
	description.text = detail.body

func inspect_cell(view: SubViewport, cell: Vector2i, board: Resource) -> void:
	_tile.inspect(view,cell,board)
	_landscape.inspect(view,cell,board)
	equipment.text = preload("res://levels/island_mission.gd").coordinate(cell)
