extends PanelContainer
## 同一左下角按指针切换单位或地块。属性数值从同一列起排。
const Field = preload("res://battle/presentation/field_skin.gd")
const Book = preload("res://forge/forge_book_skin.gd")
const Catalog = preload("res://battle/units/unit_catalog.gd")
const Description = preload("res://battle/presentation/hover_descriptions.gd")
const Lens = preload("res://battle/presentation/terrain_lens.gd")
const StatusRow = preload("res://battle/presentation/status_icon_row.gd")
const BOOT = preload("res://battle/art/ui/field/movement-boot.png")

var terrain := false
var column := VBoxContainer.new()
var portrait := TextureRect.new()
var heading := Label.new()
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
	var identity := VBoxContainer.new()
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
		var frame := PanelContainer.new()
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var frame_box := StyleBoxFlat.new()
		frame_box.bg_color = Field.DEEP
		frame_box.border_color = Field.GOLD_LINE
		frame_box.set_border_width_all(1)
		frame_box.set_corner_radius_all(1)
		frame_box.set_content_margin_all(2)
		frame.add_theme_stylebox_override("panel", frame_box)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(portrait)
		header.add_child(frame)
		header.add_child(identity)
		var top_row := HBoxContainer.new()
		top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_row.add_theme_constant_override("separation", 6)
		identity.add_child(top_row)
		_label(top_row, heading, Field.WHITE)
		heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
		_label(column, description, Field.FADED, Field.Types.BODY)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fit_width(264,false)
	hide()

func _build_attributes(parent: Control) -> void:
	var lower := HBoxContainer.new()
	lower.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lower.add_theme_constant_override("separation", 10)
	parent.add_child(lower)
	stats_grid = GridContainer.new()
	stats_grid.columns = 6
	stats_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats_grid.add_theme_constant_override("v_separation", 0)
	stats_grid.add_theme_constant_override("h_separation", 5)
	lower.add_child(stats_grid)
	_stat("生命", Book.glyph(&"life"), health)
	_stat("攻击", Book.glyph(&"attack"), attributes)
	_stat("移动次数", BOOT, _movement)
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
	if custom_minimum_size.x == width and compact == _compact: return
	_compact = compact
	var padding := 9 if compact else 11
	add_theme_stylebox_override("panel", Field.paper(padding, 7 if compact else 9))
	description.custom_minimum_size.x = width - 2 * padding
	description.size.x = description.custom_minimum_size.x
	column.add_theme_constant_override("separation", 3 if compact else 5)
	heading.add_theme_font_size_override("font_size", Field.Types.EMPHASIS)
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	custom_minimum_size.x = width
	if not terrain: custom_minimum_size.y = 66 if compact else 88
	size.x = width
	if terrain:
		_tile.custom_minimum_size = Vector2.ONE*(34 if compact else 48)
		_landscape.custom_minimum_size = Vector2(46,36) if compact else Vector2(72,52)
	else:
		portrait.custom_minimum_size = Vector2.ONE*(40 if compact else 56)
		stats_grid.add_theme_constant_override("h_separation", 3 if compact else 5)
		for label in [health,attributes,_movement]:
			label.add_theme_font_size_override("font_size", Field.Types.BODY)
			label.custom_minimum_size.x = 18 if compact else 26
		for i in [0,2,4]:
			stats_grid.get_child(i).get_child(0).custom_minimum_size = Vector2.ONE*(14 if compact else 16)

func set_details(data: Dictionary, current_statuses: Array, weapon: Dictionary, status_key: String, moves: int) -> void:
	column.show()
	heading.text = str(data.name)
	health.text = "%d/%d" % [data.health,data.max_health]
	attributes.text = str(data.attack_power)
	_movement.text = str(moves)
	var keys := PackedStringArray(current_statuses)
	if keys != _status_key:
		_status_key = keys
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
	description.visible = not description.text.is_empty()
	var id: String = Catalog.character_id(data.template)
	if _portrait_id != id:
		_portrait_id = id
		var path := "res://battle/art/units/portraits/%s.png" % id
		portrait.texture = load(path) if ResourceLoader.exists(path) else null

func show_blank() -> void:
	column.hide()
	show()

func set_explanation(detail: Dictionary) -> void:
	heading.text = detail.title
	description.text = detail.body

func inspect_cell(view: SubViewport, cell: Vector2i, board: Resource) -> void:
	_tile.inspect(view,cell,board)
	_landscape.inspect(view,cell,board)
	equipment.text = preload("res://levels/island_mission.gd").coordinate(cell)
