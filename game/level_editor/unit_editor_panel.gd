extends PanelContainer
## 同一战场的 GM：按实例编辑单位；独立地形页；编辑草稿，由关卡编辑入口负责显式保存。
const Roster = preload("res://battle/units/battle_unit_roster.gd")
const Board = preload("res://battle/board/board_state.gd")
var interaction: Control
var inspected: Node2D
var selected_cell := Vector2i(-1,-1)
var editing := false
var tool := "select"
var collapsed := false
var syncing := false
var body_vbox: VBoxContainer
var toggle_btn: Button
var title_label: Label
var tabs: TabContainer
var edit_toggle: CheckButton
var unit_buttons: Dictionary = {}
var unit_icons: Dictionary = {}
var brush_unit := "elf"
var weapon_picker: OptionButton
var unit_type_picker: OptionButton
const TERRAIN_NAMES := ["普通地面","水地","沙地","草地","石地","地洞"]
var terrain_buttons: Dictionary = {}
var brush_surface := "plain"
var brush_preview: Control
var brush_icons: Dictionary = {}
var object_buttons: Dictionary = {}
var clear_button: Button
var collector_state_picker: OptionButton
var terrain_property_form: VBoxContainer
var terrain_health_spin: SpinBox
var terrain_property_label: Label
const UNIT_IDS := ["elf","goblin_raider","druid","eirvanna","dragon"] # 旧地精试样只兼容读档，不再作为新放置入口。
var terrain_burning: CheckBox
var terrain_dust: CheckBox
var name_edit: LineEdit
var spin_move: SpinBox
var spin_moves_left: SpinBox
var spin_hp: SpinBox
var spin_max_hp: SpinBox
var spin_attack: SpinBox
var spin_cooldown: SpinBox
var facing_label: Label
var unit_form: VBoxContainer
var facing_buttons: GridContainer
var reset_button: Button
var status_checks: Dictionary = {}
var tool_buttons: Dictionary = {}
var message: Label
var kind_label: Label
var terrain_cell_label: Label
var scrolls: Array[ScrollContainer] = []

func _ready() -> void:
	name = "UnitStatsController"
	# 默认字体只含拉丁字形；显式使用项目中文字库补字，避免系统回退缺字。
	var ui_font := ThemeDB.fallback_font.duplicate() as FontFile
	ui_font.fallbacks = [preload("res://camp/art/fonts/ark-pixel-12px-proportional-zh_hans.ttf")]
	theme = Theme.new()
	theme.default_font = ui_font
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_bottom = 1.0
	offset_left = -334
	offset_right = -14
	offset_top = 14
	offset_bottom = -14
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08,0.09,0.13,0.86)
	style.border_color = Color(0.38,0.44,0.58,0.72)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	add_theme_stylebox_override("panel",style)
	add_theme_font_size_override("font_size",14)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation",8)
	add_child(root)
	var header := HBoxContainer.new()
	root.add_child(header)
	var title := Label.new()
	title.text = "战场 GM"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	title_label = title
	toggle_btn = _button(header,"收起",_toggle_collapse)
	body_vbox = VBoxContainer.new()
	body_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_vbox.add_theme_constant_override("separation",8)
	root.add_child(body_vbox)
	edit_toggle = CheckButton.new()
	edit_toggle.text = "编辑模式（暂停战斗点击）"
	edit_toggle.focus_mode = Control.FOCUS_NONE
	edit_toggle.toggled.connect(set_editing)
	body_vbox.add_child(edit_toggle)
	tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_vbox.add_child(tabs)
	var units := _tab("单位")
	var unit_tools := HBoxContainer.new()
	units.add_child(unit_tools)
	for pair in [["select","选择 / 调属性"],["delete","删除"]]:
		var id: String = pair[0]
		var button := _button(unit_tools,pair[1],func(): set_tool(id))
		button.toggle_mode = true
		tool_buttons[id] = button
	var unit_palette := GridContainer.new()
	unit_palette.columns = 3
	units.add_child(unit_palette)
	for id in UNIT_IDS:
		var template: String = id
		var texture := _unit_icon(template)
		unit_icons[template] = texture
		var button := _palette_button(unit_palette,Roster.defaults(template).name,texture,func(): select_unit_brush(template))
		button.tooltip_text = Roster.LABELS[Roster.IDS.find(template)]
		unit_buttons[template] = button
	kind_label = _label(units,"点角色图标放置；选中场上角色后调属性。")
	unit_form = VBoxContainer.new()
	unit_form.add_theme_constant_override("separation",6)
	units.add_child(unit_form)
	name_edit = LineEdit.new()
	name_edit.max_length = 24
	_row(unit_form,"名称",name_edit)
	name_edit.text_submitted.connect(func(value: String): _edit("name",value))
	name_edit.focus_exited.connect(func():
		if not syncing: _edit("name",name_edit.text)
	)
	spin_hp = _spin(unit_form,"当前生命值",0,99,"health")
	spin_max_hp = _spin(unit_form,"最大生命值",1,12,"max_health")
	spin_move = _spin(unit_form,"移动力（格）",0,14,"movement_power")
	spin_moves_left = _spin(unit_form,"剩余移动次数",0,99,"moves_left")
	unit_type_picker = _option_row(unit_form,"单位类型",["陆地","空中"])
	unit_type_picker.item_selected.connect(func(index: int): _edit("unit_type",["陆地","空中"][index]))
	weapon_picker = _option_row(unit_form,"武器／攻击样稿",interaction.WeaponTargeting.NAMES)
	weapon_picker.item_selected.connect(func(index: int): _edit("weapon",interaction.WeaponTargeting.IDS[index]))
	spin_attack = _spin(unit_form,"攻击力（试算）",0,99,"attack_power")
	spin_cooldown = _spin(unit_form,"技能冷却（回合）",0,99,"skill_cooldown")
	_label(unit_form,"额外状态（地形状态由所在格附加）")
	var statuses := GridContainer.new()
	statuses.columns = 2
	unit_form.add_child(statuses)
	for i in range(interaction.StatusRow.ORDER.size()):
		var id: String = interaction.StatusRow.ORDER[i]
		var checkbox := CheckBox.new()
		checkbox.text = ["潮湿","沙尘","燃烧","濒死"][i]
		checkbox.focus_mode = Control.FOCUS_NONE
		checkbox.toggled.connect(func(_value: bool): _edit_statuses())
		status_checks[id] = checkbox
		statuses.add_child(checkbox)
	facing_label = _label(unit_form,"")
	facing_buttons = GridContainer.new()
	facing_buttons.columns = 2
	unit_form.add_child(facing_buttons)
	for pair in [["左上",Vector2i.LEFT],["右上",Vector2i.UP],["左下",Vector2i.DOWN],["右下",Vector2i.RIGHT]]:
		var direction: Vector2i = pair[1]
		_button(facing_buttons,pair[0],func():
			if is_instance_valid(inspected) and inspected.has_method("set_facing_dir"):
				inspected.set_facing_dir(direction)
				sync_from_interaction()
		)
	_button(unit_form,"删除所选单位",func():
		if is_instance_valid(inspected):
			interaction.roster.remove(inspected)
			inspected = null
			sync_from_interaction()
	)
	reset_button = _button(unit_form,"重置所选角色行动",func():
		if not interaction.roster.records.has(inspected): return
		if inspected != interaction.actor: interaction.roster.activate(inspected)
		interaction.reset_actions()
		sync_from_interaction()
	)
	var terrain := _tab("地形")
	terrain_cell_label = _label(terrain,"选择地形，再点击格子即可替换。")
	var palette := GridContainer.new()
	palette.columns = 3
	terrain.add_child(palette)
	for i in range(Board.SURFACES.size()):
		var surface: String = Board.SURFACES[i]
		if surface == "stone": continue # 石头使用下方可破坏地形，不再与石地贴图混淆。
		var texture: Texture2D = load("res://level_editor/art/brushes/%s.png" % surface)
		brush_icons[surface] = texture
		var button := _palette_button(palette,TERRAIN_NAMES[i],texture,func(): select_terrain_brush(surface))
		terrain_buttons[surface] = button
	var objects := terrain
	_label(objects,"有生命值的地形（替换整格）")
	var object_palette := GridContainer.new()
	object_palette.columns = 2
	objects.add_child(object_palette)
	brush_icons.rock = preload("res://battle/art/terrain/rocks/stylized_station_rock_0.png")
	var collector_icon := AtlasTexture.new()
	collector_icon.atlas = preload("res://battle/art/units/crystal_collector/working.png")
	collector_icon.region = Rect2(0,0,80,96)
	brush_icons.collector = collector_icon
	object_buttons.rock = _palette_button(object_palette,"石头",brush_icons.rock,func(): set_tool("rock"))
	object_buttons.collector = _palette_button(object_palette,"水晶采集器",brush_icons.collector,func(): set_tool("collector"))
	tool_buttons.erase_rock = _button(objects,"替换为普通地面",func(): set_tool("erase_rock"))
	tool_buttons.erase_rock.toggle_mode = true
	tool_buttons.select_terrain = _button(objects,"选择 / 编辑地形",func(): set_tool("select_terrain"))
	tool_buttons.select_terrain.toggle_mode = true
	terrain_property_form = VBoxContainer.new()
	objects.add_child(terrain_property_form)
	terrain_property_label = _label(terrain_property_form,"")
	terrain_health_spin = SpinBox.new()
	terrain_health_spin.min_value = 0
	terrain_health_spin.step = 1
	_row(terrain_property_form,"当前生命值",terrain_health_spin)
	terrain_health_spin.value_changed.connect(_edit_terrain_health)
	collector_state_picker = _option_row(terrain_property_form,"采集器外观",["运转","损坏","摧毁"])
	collector_state_picker.item_selected.connect(func(index: int):
		if syncing: return
		interaction.host.view.get_child(0).state.set_cell(selected_cell,{"collector_state":Board.COLLECTOR_STATES[index]})
	)
	terrain_property_form.hide()
	terrain_burning = CheckBox.new()
	terrain_burning.text = "燃烧（草地）"
	terrain.add_child(terrain_burning)
	terrain_dust = CheckBox.new()
	terrain_dust.text = "沙尘（沙地）"
	terrain.add_child(terrain_dust)
	message = _label(body_vbox,"选择笔刷后点击棋盘；右键 / Esc 停止编辑。")
	clear_button = _button(body_vbox,"一键清空场景",clear_scene)
	clear_button.tooltip_text = "删除所有单位、石头及地形状态，恢复普通地面；不会自动覆盖关卡文件。"
	_label(body_vbox,"修改后需另存关卡 · F1 显示 / 隐藏 GM")
	tabs.tab_changed.connect(func(_index: int): set_editing(false))
	brush_preview = preload("res://level_editor/brush_preview.gd").new()
	brush_preview.editor = self
	interaction.add_child.call_deferred(brush_preview)
	inspected = null
	get_viewport().size_changed.connect(_fit_height)
	_fit_height()
	_terrain_limits()
	sync_from_interaction()

func _label(parent: Control, text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",13)
	parent.add_child(label)
	return label

func _button(parent: Control, text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func _palette_button(parent: Control, title: String, texture: Texture2D, callback: Callable) -> Button:
	var button := _button(parent,title,callback)
	button.toggle_mode = true
	button.icon = texture
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width",48)
	button.custom_minimum_size = Vector2(92,76)
	button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return button

func _unit_icon(template: String) -> Texture2D:
	# 复用当前正式角色图集第 0 帧，不另画头像；裁掉透明边缘方便辨认。
	var manifest = JSON.parse_string(FileAccess.get_file_as_string("res://battle/art/units/combat/clips.json"))
	var character: String = Roster.Catalog.character_id(template)
	var clips: Dictionary = manifest.characters[character]
	var key: String = Roster.defaults(template).weapon.trim_prefix("weapon_")
	var idle := "air_idle" if Roster.defaults(template).unit_type == "空中" else "ground_idle"
	var clip: Dictionary = clips.get(idle,clips.get("idle",clips.get(key,{})))
	var atlas := AtlasTexture.new()
	atlas.atlas = load("res://battle/art/units/combat/"+clip.views.front.texture)
	atlas.region = Rect2(atlas.atlas.get_image().get_region(Rect2i(0,0,80,80)).get_used_rect())
	return atlas

func select_unit_brush(template: String) -> void:
	if template not in UNIT_IDS: return
	brush_unit = template
	set_tool("place")

func select_terrain_brush(surface: String) -> void:
	brush_surface = surface
	_terrain_limits()
	set_tool("paint")

func brush_caption() -> String:
	if tool == "place": return Roster.defaults(brush_unit).name
	return TERRAIN_NAMES[Board.SURFACES.find(brush_surface)] if tool == "paint" else {"erase":"普通地面","rock":"石头","erase_rock":"替换为普通地面","collector":"水晶采集器"}.get(tool,"")

func brush_texture() -> Texture2D:
	if tool == "place": return unit_icons.get(brush_unit)
	return brush_icons.get(brush_surface if tool == "paint" else {"erase":"plain","erase_rock":"rock"}.get(tool,tool))

func can_apply_brush(cell: Vector2i) -> bool:
	if not Board.inside(cell): return false
	var roster = interaction.roster
	if tool == "place": return roster.placement_error(brush_unit,cell).is_empty()
	var occupied: bool = roster.unit_at(cell) != null
	if tool == "rock" or (tool == "paint" and brush_surface == "stone"): return not occupied
	if tool == "collector": return not occupied
	return true

func clear_scene() -> void:
	set_editing(false)
	for unit in interaction.roster.records.keys(): interaction.roster.remove(unit)
	var world = interaction.host.view.get_child(0)
	world.state.cells.clear()
	world.state.cell_changed.emit(Vector2i.ZERO)
	world.state.emit_changed()
	interaction.roster.refresh()
	inspected = null
	selected_cell = Vector2i(-1,-1)
	terrain_property_form.hide()
	sync_from_interaction()
	terrain_cell_label.text = "空场景：选择地形或物件开始编辑。"
	message.text = "已清空全部单位、石头、地形与状态，恢复普通地面。关卡文件尚未覆盖。"

func _tab(title: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = title
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(scroll)
	scrolls.append(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation",8)
	scroll.add_child(content)
	return content

func _row(parent: Control, title: String, field: Control) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var label := Label.new()
	label.text = title
	label.add_theme_font_size_override("font_size",13)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	field.custom_minimum_size.x = 116
	row.add_child(field)

func _option_row(parent: Control, title: String, values: Array) -> OptionButton:
	var option := OptionButton.new()
	option.fit_to_longest_item = false
	option.focus_mode = Control.FOCUS_NONE
	for value in values: option.add_item(value)
	_row(parent,title,option)
	return option

func _spin(parent: Control, title: String, low: int, high: int, key: String) -> SpinBox:
	var spin := SpinBox.new()
	spin.min_value = low
	spin.max_value = high
	spin.step = 1
	spin.value_changed.connect(func(value: float): _edit(key,int(value)))
	_row(parent,title,spin)
	return spin

func _fit_height() -> void:
	for scroll in scrolls: scroll.custom_minimum_size = Vector2(296,100)
	anchor_bottom = 0.0 if collapsed else 1.0
	offset_bottom = 14 if collapsed else -14
	if collapsed: reset_size()

func _toggle_collapse() -> void:
	collapsed = not collapsed
	body_vbox.visible = not collapsed
	toggle_btn.text = "展开" if collapsed else "收起"
	_fit_height()
	_refresh_header()

func _refresh_header() -> void:
	if title_label == null: return
	title_label.text = "GM · " + {"select":"选择单位","place":"放置单位","delete":"删除单位","select_terrain":"选择地块","paint":"绘制地形","erase":"擦除地表","rock":"放置石头","erase_rock":"替换为普通地面","collector":"放置水晶采集器"}.get(tool,tool) if collapsed and editing else "战场 GM"

func set_editing(value: bool) -> void:
	editing = value
	interaction.input_suspended = value
	if not value:
		if tool == "place": tool = "select"
		var focus := get_viewport().gui_get_focus_owner()
		if focus != null and is_ancestor_of(focus): focus.release_focus()
	edit_toggle.set_pressed_no_signal(value)
	if value:
		interaction.deselect_actor()
		interaction._clear_unit_hover()
	for key in tool_buttons: tool_buttons[key].set_pressed_no_signal(value and tool == key)
	for template in unit_buttons: unit_buttons[template].set_pressed_no_signal(value and tool == "place" and brush_unit == template)
	for surface in terrain_buttons: terrain_buttons[surface].set_pressed_no_signal(value and tool == "paint" and brush_surface == surface)
	for key in object_buttons: object_buttons[key].set_pressed_no_signal(value and tool == key)
	if not value and is_instance_valid(brush_preview) and brush_preview.is_node_ready(): brush_preview.clear()
	_refresh_header()
	if message:
		message.text = "编辑中：%s；点击棋盘。右键 / Esc 结束。" % {"select":"选择单位","place":"放置单位","delete":"删除单位","select_terrain":"选择地块","paint":"绘制地形","erase":"擦除地表","rock":"放置石头","erase_rock":"替换为普通地面","collector":"放置水晶采集器"}.get(tool,tool) if value else "战斗点击已恢复。"
	sync_from_interaction()

func set_tool(value: String) -> void:
	tool = value
	if value != "select": inspected = null
	if is_instance_valid(brush_preview) and brush_preview.is_node_ready(): brush_preview.clear()
	set_editing(true)
	sync_from_interaction()

func inspect(unit: Node2D) -> void:
	# 只有显式点选的实例可编辑；选择动作同时退出放置画笔。
	tool = "select"
	inspected = unit
	if is_instance_valid(brush_preview) and brush_preview.is_node_ready(): brush_preview.clear()
	if editing: set_editing(true)
	sync_from_interaction()

func sync_from_interaction() -> void:
	if unit_form == null: return
	interaction.roster.pull_legacy()
	syncing = true
	var has_unit: bool = tool == "select" and interaction.roster.records.has(inspected)
	unit_form.visible = has_unit
	if not has_unit:
		kind_label.text = ("正在放置：%s · 放好后选中再调属性。" % Roster.defaults(brush_unit).name) if editing and tool == "place" else "点角色图标放置；选中场上角色后调属性。"
		syncing = false
		return
	var data: Dictionary = interaction.roster.records[inspected]
	var collector: bool = data.kind == "collector"
	reset_button.visible = data.kind == "player"
	var cell := Board.from_world(inspected.position)
	kind_label.text = "已选中：%s #%d · (%d, %d)" % [data.name,data.id,cell.x,cell.y]
	name_edit.text = data.name
	spin_max_hp.value = data.max_health
	spin_hp.max_value = data.max_health
	spin_hp.value = data.health
	spin_move.value = maxi(0,data.movement_power)
	spin_moves_left.value = maxi(0,data.moves_left)
	spin_attack.value = data.attack_power
	spin_cooldown.value = data.skill_cooldown
	unit_type_picker.select(1 if data.unit_type == "空中" else 0)
	weapon_picker.select(interaction.WeaponTargeting.IDS.find(data.weapon))
	for field in [spin_max_hp,spin_move,spin_moves_left,spin_attack,unit_type_picker,weapon_picker]: field.get_parent().visible = not collector
	weapon_picker.get_parent().visible = data.kind == "player" # 地精普通／技能攻击由类型决定。
	spin_cooldown.get_parent().visible = data.template == "goblin_slinger"
	for key in status_checks: status_checks[key].set_pressed_no_signal(key in data.statuses)
	facing_label.visible = inspected.has_method("get_facing_label")
	facing_buttons.visible = facing_label.visible
	if facing_label.visible: facing_label.text = "朝向：" + inspected.get_facing_label()
	syncing = false

func _edit(key: String, value: Variant) -> void:
	if syncing or tool != "select" or not interaction.roster.records.has(inspected): return
	if interaction.roster.edit(inspected,key,value):
		sync_from_interaction()

func _edit_statuses() -> void:
	if syncing: return
	var values: Array[String] = []
	for key in status_checks:
		if status_checks[key].button_pressed: values.append(key)
	_edit("statuses",values)

func _terrain_limits() -> void:
	terrain_burning.disabled = brush_surface != "grass"
	terrain_dust.disabled = brush_surface != "sand"
	if terrain_burning.disabled: terrain_burning.button_pressed = false
	if terrain_dust.disabled: terrain_dust.button_pressed = false

func _paint_selected(erase: bool) -> void:
	if Board.inside(selected_cell): terrain_cell_label.text = "所选格：(%d, %d)" % [selected_cell.x,selected_cell.y]
	var ok: bool = interaction.roster.paint(selected_cell,"plain" if erase else brush_surface,not erase and terrain_burning.button_pressed,not erase and terrain_dust.button_pressed)
	message.text = ("已替换 (%d, %d) → %s；继续点格子绘制。" % [selected_cell.x,selected_cell.y,"普通地面" if erase else brush_caption()]) if ok else interaction.roster.last_error

func board_click(cell: Vector2i, point: Vector2) -> void:
	if tool == "select":
		# 高角色的头部可能投影到棋盘边界外；选择看见的角色，不先拒绝其背后地面。
		var unit: Node2D = interaction.roster.pick(point)
		if unit == null and Board.inside(cell): unit = interaction.roster.unit_at(cell)
		selected_cell = Board.from_world(unit.position) if unit != null else cell
		inspect(unit)
		return
	if not Board.inside(cell):
		message.text = "请选择棋盘内的格子。"
		return
	selected_cell = cell
	match tool:
		"place":
			var unit: Node2D = interaction.roster.place(brush_unit,cell)
			if unit == null: message.text = interaction.roster.last_error
			else:
				sync_from_interaction()
				message.text = "已放置 %s；可继续点击空格放置。" % interaction.roster.records[unit].name
		"delete":
			var unit: Node2D = interaction.roster.unit_at(cell)
			if unit == null: unit = interaction.roster.pick(point)
			if interaction.roster.remove(unit):
				if inspected == unit: inspected = null
				sync_from_interaction()
				message.text = "单位已删除。"
			else: message.text = "该位置没有单位。"
		"select_terrain": _inspect_terrain()
		"rock", "erase_rock", "collector":
			var kind := "" if tool == "erase_rock" else tool
			var ok: bool = interaction.roster.set_terrain_object(cell,kind)
			message.text = ("已%s (%d, %d)。" % ["替换为普通地面" if kind.is_empty() else "替换为"+brush_caption(),cell.x,cell.y]) if ok else interaction.roster.last_error
			_inspect_terrain()
		"paint", "erase":
			_paint_selected(tool == "erase")
			_inspect_terrain()
	terrain_cell_label.text = "所选格：(%d, %d)" % [cell.x,cell.y]

func _inspect_terrain() -> void:
	var state = interaction.host.view.get_child(0).state
	var kind: String = state.terrain_kind(selected_cell)
	syncing = true
	terrain_property_form.visible = not kind.is_empty()
	terrain_property_label.text = ("石头 · 最大生命 2（不显示血条）" if kind == "rock" else "水晶采集器 · 最大生命 1") + " · (%d, %d)" % [selected_cell.x,selected_cell.y]
	terrain_health_spin.max_value = state.terrain_max_health(selected_cell)
	terrain_health_spin.value = state.terrain_health(selected_cell)
	collector_state_picker.get_parent().visible = kind == "collector"
	if kind == "collector": collector_state_picker.select(Board.COLLECTOR_STATES.find(state.get_cell(selected_cell).get("collector_state","working")))
	syncing = false

func _edit_terrain_health(value: float) -> void:
	if syncing: return
	var state = interaction.host.view.get_child(0).state
	if state.terrain_kind(selected_cell).is_empty(): return
	state.set_cell(selected_cell,{"terrain_health":int(value)})
	interaction.update_status_icons()
	message.text = "已修改 (%d, %d) 的生命值为 %d。" % [selected_cell.x,selected_cell.y,int(value)]

func _finish_brush() -> void:
	if tool == "place":
		set_tool("select")
		message.text = "已结束放置，点击场上角色调整属性。"
	else: set_editing(false)

func handle_input(event: InputEvent) -> bool:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F1:
		visible = not visible
		if not visible: set_editing(false)
		get_viewport().set_input_as_handled()
		return true
	if event is InputEventMouse and is_visible_in_tree() and get_global_rect().has_point(event.position): return true
	var focus := get_viewport().gui_get_focus_owner()
	if event is InputEventMouseButton and event.pressed and focus != null and is_ancestor_of(focus): focus.release_focus()
	if focus != null and is_ancestor_of(focus) and event is InputEventKey: return true
	if not editing: return false
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_finish_brush()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT: _finish_brush()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			var local: Vector2 = interaction.get_global_transform().affine_inverse() * event.position
			if interaction._over_board(local):
				var point: Vector2 = interaction._world_point(local)
				board_click(Board.from_world(point),point)
	if event is InputEventMouseButton or event is InputEventKey: get_viewport().set_input_as_handled()
	return true
