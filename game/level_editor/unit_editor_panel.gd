extends PanelContainer
## 关卡编辑页分别维护出战单位、战场地形和关卡设置，草稿通过关卡编辑入口保存。
const Types = preload("res://art/ui/ui_type.gd")
const Roster = preload("res://battle/units/battle_unit_roster.gd")
const Board = preload("res://battle/board/board_state.gd")
const LevelData = preload("res://levels/level_data.gd")
const Mission = preload("res://levels/island_mission.gd")
const TreasureChest := preload("res://battle/units/treasure_chest.gd")
const ChestRewardsEditor := preload("res://level_editor/chest_rewards_editor.gd")
const PANEL_WIDTH := 224.0
const PANEL_INSET := 8.0
const MAX_PANEL_HEIGHT := 568.0
var interaction: Control
var inspected: Node2D
var selected_cell := Vector2i(-1,-1)
var editing := true
var tool := "select"
var collapsed := false
var syncing := false
var body_vbox: VBoxContainer
var toggle_btn: Button
var title_label: Label
var tabs: TabContainer
var wave_picker: OptionButton
var wave_summary: Label
var empty_wave_button: Button
var party_section: VBoxContainer
var turn_limit_spin: SpinBox
var tax_spin: SpinBox
var party_buttons: Dictionary = {}
var party_checks: Dictionary = {}
var inspected_party := ""
var delete_button: Button
var unit_buttons: Dictionary = {}
var unit_icons: Dictionary = {}
var chest_button: Button
var chest_form := ChestRewardsEditor.new()
var chest_cell := Vector2i(-1, -1)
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
const UNIT_IDS := ["goblin_raider","dragon","goblin_archer"] # 只有敌人可在地图上放置。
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
var status_checks: Dictionary = {}
var tool_buttons: Dictionary = {}
var message: Label
var kind_label: Label
var terrain_cell_label: Label
var scrolls: Array[ScrollContainer] = []

func _ready() -> void:
	name = "UnitStatsController"
	# 汉字、数字和快捷键共用游戏像素字体。
	var ui_font := preload("res://camp/art/fonts/ark-pixel-12px-proportional-zh_hans.ttf").duplicate() as FontFile
	ui_font.fallbacks = [ThemeDB.fallback_font]
	theme = Theme.new()
	theme.default_font = ui_font
	theme.default_font_size = Types.CAPTION
	anchor_left = 1.0
	anchor_right = 1.0
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	offset_right = -PANEL_INSET
	offset_top = PANEL_INSET
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08,0.09,0.13,0.86)
	style.border_color = Color(0.38,0.44,0.58,0.72)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.content_margin_left = 6
	style.content_margin_right = 6
	style.content_margin_top = 5
	style.content_margin_bottom = 5
	add_theme_stylebox_override("panel",style)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation",4)
	add_child(root)
	var header := HBoxContainer.new()
	root.add_child(header)
	var title := Label.new()
	title.text = "关卡编辑"
	title.add_theme_font_size_override("font_size", 14)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	title_label = title
	toggle_btn = _button(header,"收起",_toggle_collapse)
	toggle_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	body_vbox = VBoxContainer.new()
	body_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_vbox.add_theme_constant_override("separation",4)
	root.add_child(body_vbox)
	var level: LevelData = interaction.host.level
	turn_limit_spin = _integer_field(body_vbox, "总回合数", level.turn_limit, 1)
	turn_limit_spin.tooltip_text = "每回合可编排一波。第一波是开场，后续波次在前一回合末出土。"
	tax_spin = _integer_field(body_vbox, "本关税收", level.tax_g(), 0)
	tax_spin.suffix = "g"
	tax_spin.tooltip_text = "本关结算时缴纳的水晶克数。填 0 免税。"
	tax_spin.value_changed.connect(func(amount: float): level.tax_override_g = int(amount))
	wave_picker = _option_row(body_vbox, "出怪波次", [])
	wave_picker.custom_minimum_size.x = 136
	wave_picker.item_selected.connect(func(index: int): interaction.host.select_wave(wave_picker.get_item_id(index)))
	wave_summary = _label(body_vbox, "")
	empty_wave_button = _button(body_vbox, "设为空波", func():
		if interaction.host.active_wave == 1: interaction.host.level.auto_fill_opening = false
		else: interaction.host.level.reinforcement_waves[interaction.host.active_wave] = []
		sync_from_interaction()
	)
	tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_vbox.add_child(tabs)
	var units := _tab("单位")
	party_section = VBoxContainer.new()
	units.add_child(party_section)
	_label(party_section,"出战角色 · 勾选可上场，点图标调属性")
	var party_palette := GridContainer.new()
	party_palette.columns = 3
	party_section.add_child(party_palette)
	for entry in interaction.host.party_config:
		var template: String = entry.template
		var column := VBoxContainer.new()
		party_palette.add_child(column)
		party_buttons[template] = _palette_button(column,entry.name,_unit_icon(template),func(): inspect_party(template))
		var check := CheckBox.new()
		check.text = "出战"
		check.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		check.focus_mode = Control.FOCUS_NONE
		check.set_pressed_no_signal(entry.enabled)
		check.toggled.connect(func(value: bool):
			_party_data(template).enabled = value
			inspect_party(template)
		)
		column.add_child(check)
		party_checks[template] = check
	_button(party_section, "试玩战备", interaction.host.open_playtest_equipment).name = "PlaytestEquipmentButton"
	_label(units,"敌人与宝箱 · 点图标后在地图放置")
	var unit_tools := HBoxContainer.new()
	units.add_child(unit_tools)
	tool_buttons.select = _button(unit_tools, "选择 / 调属性", set_tool.bind("select"))
	tool_buttons.delete = _button(unit_tools, "删除", _delete_or_arm_brush)
	tool_buttons.select.toggle_mode = true
	tool_buttons.delete.toggle_mode = true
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
	brush_icons.chest = preload("res://battle/art/treasure/closed.png")
	chest_button = _palette_button(unit_palette, "宝箱", brush_icons.chest, func(): set_tool("chest"))
	tool_buttons.chest = chest_button
	kind_label = _label(units,"点角色图标放置；选中场上角色后调属性。")
	units.add_child(chest_form)
	chest_form.quantity_changed.connect(_edit_chest_quantity)
	chest_form.delete_requested.connect(func(): _remove_chest(chest_cell))
	unit_form = VBoxContainer.new()
	unit_form.add_theme_constant_override("separation",4)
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
	weapon_picker = _option_row(unit_form,"基础武器",interaction.WeaponTargeting.NAMES)
	weapon_picker.item_selected.connect(func(index: int): _edit("weapon",interaction.WeaponTargeting.IDS[index]))
	spin_attack = _spin(unit_form,"攻击力",0,99,"attack_power")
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
	delete_button = _button(unit_form,"删除所选敌人",func():
		if is_instance_valid(inspected):
			interaction.roster.remove(inspected)
			inspected = null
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
	message = _label(body_vbox,"选择笔刷后点击棋盘；右键 / Esc 结束笔刷。")
	clear_button = _button(body_vbox,"一键清空场景",clear_scene)
	clear_button.tooltip_text = "清空地图上的敌人及全部地形，保留出战名单；不会自动覆盖关卡文件。"
	turn_limit_spin.value_changed.connect(_refresh_wave_choices)
	_refresh_wave_choices(turn_limit_spin.value)
	_label(body_vbox,"F1 显示 / 隐藏编辑面板")
	tabs.tab_changed.connect(func(_index: int): set_editing(false))
	_mount_brush_preview.call_deferred()
	inspected = null
	get_viewport().size_changed.connect(_fit_height)
	_fit_height()
	_terrain_limits()
	sync_from_interaction()

func _refresh_wave_choices(rounds: float) -> void:
	var limit := int(rounds)
	var current: int = interaction.host.active_wave
	var choices := range(1, limit + 1)
	# 缩短时保留已摆敌人的越界波，允许找回或清空；空的尾波随回合数收回。
	for wave: int in interaction.host.level.reinforcement_waves:
		if wave > limit and wave != current and not interaction.host.level.reinforcement_waves[wave].is_empty():
			choices.append(wave)
	if current > limit and not interaction.roster.records.is_empty(): choices.append(current)
	choices.sort()
	wave_picker.clear()
	for wave: int in choices:
		var timing := "开场" if wave == 1 else "第%d回合末" % (wave - 1)
		if wave > limit: timing = "超出总回合数"
		wave_picker.add_item("%s · %s" % [LevelData.numbered_title(wave, "波"), timing], wave)
	if not choices.has(current):
		interaction.host.select_wave(limit, true)
	else:
		wave_picker.select(wave_picker.get_item_index(current))

func _refresh_wave_summary() -> void:
	var wave: int = interaction.host.active_wave
	party_section.visible = wave == 1
	chest_button.visible = wave == 1
	var labels := PackedStringArray()
	for unit: Node2D in interaction.roster.records:
		var data: Dictionary = interaction.roster.records[unit]
		labels.append("%s %s" % [Mission.coordinate(Board.from_world(unit.position)), data.name])
	var automatic: bool = wave > 1 and labels.is_empty() and not interaction.host.level.reinforcement_waves.has(wave)
	if automatic and interaction.host.level.mission != null:
		automatic = interaction.host.level.mission.wave_quota(wave - 1) > 0
	var automatic_opening: bool = wave == 1 and labels.is_empty() and interaction.host.level.auto_fill_opening
	empty_wave_button.visible = automatic or automatic_opening
	if automatic_opening: wave_summary.text = "开场自动补三只敌人。可直接摆放或设为空波。"
	elif automatic: wave_summary.text = "自动增援。点敌人图标后在棋盘落子，可指定本波出生点。"
	elif labels.is_empty(): wave_summary.text = "本波无怪。点敌人图标，再点出生格。"
	else: wave_summary.text = "　".join(labels)

func _mount_brush_preview() -> void:
	brush_preview = preload("res://level_editor/brush_preview.gd").new()
	brush_preview.editor = self
	interaction.add_child(brush_preview)
	interaction.move_child(brush_preview, get_index())

func _label(parent: Control, text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", Types.CAPTION)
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
	button.add_theme_constant_override("icon_max_width",30)
	button.custom_minimum_size = Vector2(60,48)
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
	if template in preload("res://levels/level_data.gd").PLAYER_IDS:
		inspect_party(template)
		return
	if template not in UNIT_IDS: return
	brush_unit = template
	set_tool("place")

func _party_data(template: String) -> Dictionary:
	for entry in interaction.host.party_config:
		if entry.template == template: return entry
	return {}

func inspect_party(template: String) -> void:
	if not party_buttons.has(template): return
	chest_cell = Vector2i(-1, -1)
	inspected = null
	inspected_party = template
	tool = "select"
	set_editing(true)

func select_terrain_brush(surface: String) -> void:
	brush_surface = surface
	_terrain_limits()
	set_tool("paint")

func brush_caption() -> String:
	if tool == "chest": return "宝箱"
	if tool == "place": return Roster.defaults(brush_unit).name
	return TERRAIN_NAMES[Board.SURFACES.find(brush_surface)] if tool == "paint" else {"erase":"普通地面","rock":"石头","erase_rock":"替换为普通地面","collector":"水晶采集器"}.get(tool,"")

func brush_texture() -> Texture2D:
	if tool == "place": return unit_icons.get(brush_unit)
	return brush_icons.get(brush_surface if tool == "paint" else {"erase":"plain","erase_rock":"rock"}.get(tool,tool))

func _wave_placement_error(cell: Vector2i) -> String:
	if interaction.host.active_wave == 1 and interaction.host.view.get_child(0).state.chests.has(cell):
		return "该格已有宝箱。"
	if interaction.host.active_wave == 1: return ""
	if interaction.roster.records.size() >= 6: return "本波已有六只增援。"
	return interaction.host.level.wave_site_error(interaction.host.active_wave, interaction.host.view.get_child(0).state, cell)

func can_apply_brush(cell: Vector2i) -> bool:
	if not Board.inside(cell): return false
	var roster = interaction.roster
	var board: Board = interaction.host.view.get_child(0).state
	if tool == "chest":
		return interaction.host.active_wave == 1 and roster.unit_at(cell) == null and board.can_set_chest(cell)
	if tool == "place":
		return roster.placement_error(brush_unit,cell).is_empty() and _wave_placement_error(cell).is_empty()
	var occupied: bool = roster.unit_at(cell) != null
	if board.chests.has(cell) and (tool in ["rock", "collector"] or (tool == "paint" and brush_surface in ["pit", "stone"])): return false
	if tool == "rock" or (tool == "paint" and brush_surface == "stone"): return not occupied
	if tool == "collector": return not occupied
	return true

func clear_scene() -> void:
	set_editing(false)
	interaction.host.level.units.clear()
	interaction.host.level.auto_fill_opening = false
	interaction.host.level.reinforcement_waves.clear()
	for wave in range(2, int(turn_limit_spin.value) + 1):
		interaction.host.level.reinforcement_waves[wave] = []
	for unit in interaction.roster.records.keys(): interaction.roster.remove(unit)
	var world = interaction.host.view.get_child(0)
	for cell: Vector2i in world.state.chests.keys(): world.state.remove_chest(cell)
	world.state.cells.clear()
	world.state.cell_changed.emit(Vector2i.ZERO)
	world.state.emit_changed()
	interaction.roster.refresh()
	inspected = null
	selected_cell = Vector2i(-1,-1)
	terrain_property_form.hide()
	sync_from_interaction()
	terrain_cell_label.text = "空场景：选择地形或物件开始编辑。"
	message.text = "地图已清空，出战名单保留。关卡文件尚未覆盖。"

func _tab(title: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = title
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(scroll)
	scrolls.append(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation",4)
	scroll.add_child(content)
	return content

func _row(parent: Control, title: String, field: Control) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var label := Label.new()
	label.text = title
	label.add_theme_font_size_override("font_size", Types.CAPTION)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	field.custom_minimum_size.x = 90
	row.add_child(field)

func _option_row(parent: Control, title: String, values: Array) -> OptionButton:
	var option := OptionButton.new()
	option.fit_to_longest_item = false
	option.focus_mode = Control.FOCUS_NONE
	for value in values: option.add_item(value)
	_row(parent,title,option)
	return option

func _integer_field(parent: Control, title: String, value: int, minimum: int) -> SpinBox:
	var field := SpinBox.new()
	field.min_value = minimum
	field.max_value = 99
	field.allow_greater = true
	field.update_on_text_changed = true
	field.rounded = true
	field.value = value
	_row(parent, title, field)
	return field

func _spin(parent: Control, title: String, low: int, high: int, key: String) -> SpinBox:
	var spin := SpinBox.new()
	spin.min_value = low
	spin.max_value = high
	spin.step = 1
	spin.value_changed.connect(func(value: float): _edit(key,int(value)))
	_row(parent,title,spin)
	return spin

func _fit_height() -> void:
	for scroll in scrolls: scroll.custom_minimum_size = Vector2(0,48)
	var panel_width := PANEL_WIDTH
	if collapsed:
		var header := title_label.get_parent_control()
		panel_width = maxf(144.0, header.get_combined_minimum_size().x + get_theme_stylebox("panel").get_minimum_size().x)
	offset_left = -PANEL_INSET - panel_width
	offset_right = -PANEL_INSET
	var room := get_parent_control().size.y - 2.0 * PANEL_INSET
	offset_bottom = offset_top + (0.0 if collapsed else minf(MAX_PANEL_HEIGHT, room))

func _toggle_collapse() -> void:
	collapsed = not collapsed
	body_vbox.visible = not collapsed
	toggle_btn.text = "展开" if collapsed else "收起"
	_refresh_header()
	_fit_height()

func _refresh_header() -> void:
	if title_label == null: return
	title_label.text = "编辑 · " + {"select":"选择单位","place":"放置敌人","chest":"放置宝箱","delete":"删除物件","select_terrain":"选择地块","paint":"绘制地形","erase":"擦除地表","rock":"放置石头","erase_rock":"替换为普通地面","collector":"放置水晶采集器"}.get(tool,tool) if collapsed else "关卡编辑"

func set_editing(value: bool, keep_focus := false) -> void:
	# false 只结束画笔；编辑器永远不恢复战斗点击。
	editing = true
	interaction.input_suspended = true
	if not value:
		tool = "select"
		chest_cell = Vector2i(-1, -1)
		var focus := get_viewport().gui_get_focus_owner()
		if not keep_focus and focus != null and is_ancestor_of(focus): focus.release_focus()
	if value:
		interaction.deselect_actor()
		interaction._clear_unit_hover()
	for key in tool_buttons: tool_buttons[key].set_pressed_no_signal(value and tool == key)
	for template in unit_buttons: unit_buttons[template].set_pressed_no_signal(value and tool == "place" and brush_unit == template)
	for template in party_buttons: party_buttons[template].set_pressed_no_signal(tool == "select" and inspected_party == template)
	for surface in terrain_buttons: terrain_buttons[surface].set_pressed_no_signal(value and tool == "paint" and brush_surface == surface)
	for key in object_buttons: object_buttons[key].set_pressed_no_signal(value and tool == key)
	if not value and is_instance_valid(brush_preview) and brush_preview.is_node_ready(): brush_preview.clear()
	_refresh_header()
	if message:
		message.text = "编辑中：%s；右键 / Esc 结束笔刷。" % {"select":"点选属性","place":"放置敌人","chest":"放置宝箱","delete":"删除物件","select_terrain":"选择地块","paint":"绘制地形","erase":"擦除地表","rock":"放置石头","erase_rock":"替换为普通地面","collector":"放置水晶采集器"}.get(tool,tool)
	sync_from_interaction()

func set_tool(value: String) -> void:
	chest_cell = Vector2i(-1, -1)
	tool = value
	inspected_party = ""
	if value != "select": inspected = null
	if is_instance_valid(brush_preview) and brush_preview.is_node_ready(): brush_preview.clear()
	set_editing(true)
	sync_from_interaction()

func inspect(unit: Node2D) -> void:
	# 只有显式点选的实例可编辑；选择动作同时退出放置画笔。
	tool = "select"
	inspected_party = ""
	inspected = unit
	chest_cell = Vector2i(-1, -1)
	if is_instance_valid(brush_preview) and brush_preview.is_node_ready(): brush_preview.clear()
	if editing: set_editing(true)
	sync_from_interaction()

func sync_from_interaction() -> void:
	if unit_form == null: return
	_refresh_wave_summary()
	interaction.roster.pull_legacy()
	syncing = true
	var party: bool = tool == "select" and not inspected_party.is_empty()
	var has_unit: bool = party or (tool == "select" and interaction.roster.records.has(inspected))
	unit_form.visible = has_unit
	var chests: Dictionary = interaction.host.view.get_child(0).state.chests
	chest_form.visible = tool in ["select", "chest"] and chests.has(chest_cell)
	if chest_form.visible:
		kind_label.text = "%s 宝箱" % Mission.coordinate(chest_cell)
		chest_form.show_rewards(chests[chest_cell])
		syncing = false
		return
	if not has_unit:
		if tool == "chest":
			kind_label.text = "每关最多一只宝箱。点空格放置，点宝箱修改奖励。"
		elif editing and tool == "place":
			kind_label.text = "正在放置：%s · 放好后选中再调属性。" % Roster.defaults(brush_unit).name
		elif interaction.host.active_wave > 1:
			kind_label.text = "点击棋盘上的敌人可以修改本波的生命和移动力。"
		else:
			kind_label.text = "玩家在出战名单里配置；地图上点选敌人调属性。"
		syncing = false
		return
	var data: Dictionary = _party_data(inspected_party).duplicate(true) if party else interaction.roster.records[inspected]
	if party:
		data.kind = "player"
		var kit = interaction.host.playtest_kit
		var gear: Dictionary = kit.loadout(kit.character_id_for(inspected_party))
		data.unit_type = "空中" if gear.crest != null and kit.CrestArt.is_sky(gear.crest) else "陆地"
	var collector: bool = data.kind == "collector"
	delete_button.visible = not party
	if party:
		kind_label.text = "%s · %s" % [data.name,"已选出战，试玩时部署" if data.enabled else "未选出战"]
		party_buttons[inspected_party].text = data.name
		party_checks[inspected_party].set_pressed_no_signal(data.enabled)
	else:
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
	spin_moves_left.get_parent().hide() # 回合行动次数不属于关卡编辑。
	weapon_picker.get_parent().visible = data.kind == "player" # 地精普通／技能攻击由类型决定。
	spin_cooldown.get_parent().visible = data.template == "goblin_slinger"
	for key in status_checks: status_checks[key].set_pressed_no_signal(key in data.statuses)
	facing_label.visible = not party and is_instance_valid(inspected) and inspected.has_method("get_facing_label")
	facing_buttons.visible = facing_label.visible
	if facing_label.visible: facing_label.text = "朝向：" + inspected.get_facing_label()
	syncing = false

func _inspect_chest(cell: Vector2i) -> void:
	inspected = null
	inspected_party = ""
	selected_cell = cell
	chest_cell = cell
	sync_from_interaction()
	scrolls[0].ensure_control_visible.call_deferred(chest_form)
	message.text = "已选中宝箱，可以添加或移除奖励。"

func _delete_or_arm_brush() -> void:
	if chest_form.is_visible_in_tree():
		_remove_chest(chest_cell)
	else:
		set_tool("delete")

func _remove_chest(cell: Vector2i) -> void:
	var board: Board = interaction.host.view.get_child(0).state
	if not board.chests.has(cell): return
	board.remove_chest(cell)
	selected_cell = Vector2i(-1, -1)
	set_tool("delete" if tool == "delete" else "select")
	message.text = "宝箱已删除。"

func _edit_chest_quantity(id: String, amount: int) -> void:
	var board: Board = interaction.host.view.get_child(0).state
	if syncing or not chest_form.visible or not board.chests.has(chest_cell): return
	var contents := board.chests[chest_cell].duplicate()
	if amount > 0: contents[id] = amount
	else: contents.erase(id)
	board.set_chest(chest_cell, contents)
	chest_form.show_rewards(contents)

func _edit(key: String, value: Variant) -> void:
	if not syncing and tool == "select" and not inspected_party.is_empty():
		var data := _party_data(inspected_party)
		if key not in preload("res://levels/level_data.gd").FIELDS: return
		if key == "name":
			value = str(value).strip_edges().left(24)
			if value.is_empty(): return
		data[key] = value
		if key == "weapon":
			data.attack_power = 2 if value == "weapon_sword" else 1
			interaction.host.playtest_kit.use_draft_weapon(inspected_party)
		elif key == "unit_type":
			var kit = interaction.host.playtest_kit
			var id: String = kit.character_id_for(inspected_party)
			if value == "空中": kit.choose_crest(id, "crest_sky")
			elif kit.CrestArt.is_sky(str(kit.loadout(id).crest)): kit.choose_crest(id, "crest_common")
		data.health = mini(data.health,data.max_health)
		sync_from_interaction()
		return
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

func brush_cell_at(point: Vector2) -> Vector2i:
	if tool == "chest":
		var hit: Vector2i = interaction.host.view.get_child(0).chest_at(point)
		if Board.inside(hit): return hit
	return Board.from_world(point)

func _pick_object(cell: Vector2i, point: Vector2) -> Node2D:
	var world = interaction.host.view.get_child(0)
	var unit: Node2D = interaction.roster.pick(point)
	var chest: Node2D = world.chest_views.get(world.chest_at(point))
	# 实体跨格时按绘制前后命中可见部分，箱盖可以伸出棋盘。
	if chest != null:
		if unit == null or chest.position.y > unit.position.y: return chest
		if chest.position.y == unit.position.y and chest.get_index() > unit.get_index(): return chest
	var occupant: Node2D = interaction.roster.unit_at(cell)
	if tool == "delete" and chest == null and occupant != null: return occupant
	if unit != null: return unit
	return occupant if occupant != null else world.chest_views.get(cell)

func board_click(cell: Vector2i, point: Vector2) -> void:
	var world = interaction.host.view.get_child(0)
	if tool in ["select", "delete"]:
		var target := _pick_object(cell, point)
		selected_cell = Board.from_world(target.position) if target != null else cell
		if target is TreasureChest:
			if tool == "delete": _remove_chest(selected_cell)
			else: _inspect_chest(selected_cell)
		elif tool == "select":
			inspect(target)
		elif interaction.roster.remove(target):
			inspected = null
			sync_from_interaction()
			message.text = "单位已删除。"
		else: message.text = "该位置没有单位或宝箱。"
		return
	if not Board.inside(cell):
		message.text = "请选择棋盘内的格子。"
		return
	selected_cell = cell
	match tool:
		"chest":
			if world.state.chests.has(cell):
				_inspect_chest(cell)
				return
			if not world.state.chests.is_empty():
				message.text = "每关最多放置一只宝箱。"
				return
			if not can_apply_brush(cell):
				message.text = "请在开场的可进入空格放置宝箱。"
				return
			var amount: int = preload("res://economy/prototype.tres").map_chest_coins
			world.state.set_chest(cell, {Mission.Rewards.COIN: amount} if amount > 0 else {})
			_inspect_chest(cell)
		"place":
			var error := _wave_placement_error(cell)
			if not error.is_empty():
				message.text = error
				return
			var unit: Node2D = interaction.roster.place(brush_unit,cell)
			if unit == null: message.text = interaction.roster.last_error
			else:
				if interaction.host.active_wave > 1:
					interaction.host.level.reinforcement_waves.get_or_add(interaction.host.active_wave, [])
				else: interaction.host.level.auto_fill_opening = false
				sync_from_interaction()
				message.text = "已放置 %s；可继续点击空格放置。" % interaction.roster.records[unit].name
		"select_terrain": _inspect_terrain()
		"rock", "erase_rock", "collector":
			if tool != "erase_rock" and world.state.chests.has(cell):
				message.text = "该格已有宝箱，请先移除。"
				return
			var kind := "" if tool == "erase_rock" else tool
			var ok: bool = interaction.roster.set_terrain_object(cell,kind)
			message.text = ("已%s (%d, %d)。" % ["替换为普通地面" if kind.is_empty() else "替换为"+brush_caption(),cell.x,cell.y]) if ok else interaction.roster.last_error
			_inspect_terrain()
		"paint", "erase":
			if tool == "paint" and brush_surface in ["pit", "stone"] and world.state.chests.has(cell):
				message.text = "该格已有宝箱，请先移除。"
				return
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
	terrain_property_form.visible = not state.terrain_kind(selected_cell).is_empty()
	interaction.update_status_icons()
	message.text = "已修改 (%d, %d) 的生命值为 %d。" % [selected_cell.x,selected_cell.y,int(value)]

func _finish_brush() -> void:
	set_tool("select")
	message.text = "已结束笔刷，点击场上敌人调整属性。"

func handle_input(event: InputEvent) -> bool:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F1:
		visible = not visible
		if not visible: set_editing(false)
		get_viewport().set_input_as_handled()
		return true
	var focus := get_viewport().gui_get_focus_owner()
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if focus is LineEdit and chest_form.is_ancestor_of(focus) and not focus.get_global_rect().has_point(event.position):
			(focus.get_parent() as SpinBox).apply()
			focus.release_focus()
	if event is InputEventMouse and is_visible_in_tree() and get_global_rect().has_point(event.position): return true
	if not is_visible_in_tree(): return true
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
				# 消除缩放逆变换在整数像素边缘的浮点误差，让可见像素能被点中。
				var point: Vector2 = interaction._world_point(local).snappedf(1.0 / 1024.0)
				board_click(brush_cell_at(point),point)
	if event is InputEventMouseButton or event is InputEventKey: get_viewport().set_input_as_handled()
	return true
