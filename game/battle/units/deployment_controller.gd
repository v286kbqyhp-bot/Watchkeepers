extends Node
## 开局部署：沿用角色图集图标、底栏按钮、静止虚影和绿色格覆盖。
const Board = preload("res://battle/board/board_state.gd")
const Ghost = preload("res://battle/presentation/unit_preview_ghost.gd")
const DEFAULT_AREA := Rect2i(1, 1, 3, 6)
const FALLBACK_COLUMNS := [1, 2, 3, 4, 0, 5, 6, 7]
var interaction: Control
var active := false
var units: Array[Node2D] = []
var selected_unit: Node2D
var member_inspected := false
var buttons: Dictionary = {}
var palette: HBoxContainer
var preview: Node2D
const SupportDialogue := preload("res://battle/presentation/support_dialogue.gd")
var reserves: Dictionary[String, Dictionary] = {}
var support_deployment := false
var support_due := false

func begin() -> void:
	if active: return
	var ui = interaction
	ui.roster.pull_legacy()
	ui.deselect_actor()
	_hold_reserves()
	active = true
	ui.goblin_phase.phase = "deployment"
	var world = ui.host.view.get_child(0)
	world.state.deploying = true
	world.state.cell_changed.connect(_on_cell_changed)
	world.show_boundary_during_deployment = true
	world._sync_phase()
	world.deployment.use_valid_cells = true
	world.deployment.show()
	for collector in ui.host.intact_collectors():
		collector.hide() # 部署时露出格里的矿晶。完成部署后由光束显出采集器。
	for chest in world.chest_views.values(): chest.hide()
	palette = HBoxContainer.new()
	palette.name = "DeploymentParty"
	palette.theme = ui.turn_hud.theme
	palette.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	palette.offset_left = 24
	palette.offset_top = -176
	palette.offset_bottom = -88
	palette.add_theme_constant_override("separation",8)
	ui.hud_canvas.add_child(palette)
	ui.blocking_controls.append(palette)
	for unit: Node2D in ui.roster.records:
		if ui.roster.records[unit].kind == "player": units.append(unit)
	_build_party_buttons()
	ui.redeploy_button.reparent(palette)
	ui.unit_state_changed.connect(_refresh_cells)
	if not units.is_empty(): select(units[0], false)
	refresh()

func _hold_reserves() -> void:
	var ui = interaction
	var later: PackedStringArray = ui.host.level.party_reinforcements(2)
	if later.is_empty(): return
	var players: Array = ui.roster.records.keys().filter(func(unit): return ui.roster.records[unit].kind == "player")
	var opening := players.filter(func(unit): return ui.roster.records[unit].template not in later)
	if opening.is_empty(): return
	if ui.actor not in opening: ui.roster.activate(opening[0])
	for unit: Node2D in players:
		var data: Dictionary = ui.roster.records[unit]
		if data.template not in later: continue
		reserves[data.template] = {"unit": unit, "data": data}
		ui.roster.records.erase(unit)
		unit.hide()
		data.row.hide()

func _build_party_buttons() -> void:
	var ui = interaction
	for unit in units:
		var data: Dictionary = ui.roster.records[unit]
		data.deployed = false
		unit.hide()
		ui.host.transfer_fx.show_placement_preview(unit)
		var button := Button.new()
		ui.turn_hud.Field.button(button)
		button.add_theme_color_override("icon_normal_color", Color(.78, .78, .78))
		button.add_theme_color_override("icon_pressed_color", Color.WHITE)
		button.toggle_mode = true
		button.custom_minimum_size = Vector2(92,76)
		button.expand_icon = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.add_theme_constant_override("icon_max_width",48)
		button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		# 与编辑器角色图标相同：当前正式待机图集首帧裁掉透明边缘。
		button.icon = unit.idle_portrait()
		button.pressed.connect(func(): select(unit))
		palette.add_child(button)
		buttons[unit] = button

func begin_support(waves: PackedInt32Array) -> bool:
	if reserves.is_empty(): return false
	if 2 in waves: support_due = true
	if not support_due: return false
	var ui = interaction
	var world = ui.host.view.get_child(0)
	var occupied: Dictionary = ui.roster.occupied()
	# 极端拥挤的自编地图也要能继续。先给陆地队员留出可用格，再计算本次可部署的人数。
	var available := PackedStringArray()
	for template: String in ["druid", "elf"]:
		if not reserves.has(template): continue
		var entry: Dictionary = reserves[template]
		var cells := _open_cells(world.state, occupied, entry.data.unit_type == "空中", [])
		if cells.is_empty(): continue
		available.append(template)
		occupied[cells[0]] = true
	if available.is_empty(): return false
	var dialogue := SupportDialogue.new()
	dialogue.settings_overlay = ui.turn_hud.settings_overlay
	dialogue.show_elf = "elf" in available
	dialogue.show_druid = "druid" in available
	if dialogue.show_elf: dialogue.elf_name = reserves.elf.data.name
	if dialogue.show_druid: dialogue.druid_name = reserves.druid.data.name
	ui.add_child(dialogue)
	await dialogue.finished
	for button: Button in buttons.values():
		palette.remove_child(button)
		button.queue_free()
	buttons.clear()
	units.clear()
	for template: String in ["elf", "druid"]:
		if template not in available: continue
		var entry: Dictionary = reserves[template]
		ui.roster.records[entry.unit] = entry.data
		units.append(entry.unit)
		reserves.erase(template)
	support_deployment = true
	active = true
	ui.goblin_phase.phase = "support_deployment"
	world.state.deploying = true
	world.deployment.show()
	palette.show()
	_build_party_buttons()
	palette.move_child(ui.redeploy_button, -1)
	select(units[0], false)
	refresh()
	return true

func select(unit: Node2D, inspect := true) -> void:
	if not active or unit not in units: return
	selected_unit = unit
	member_inspected = inspect
	if is_instance_valid(preview): preview.queue_free()
	preview = Ghost.create(unit,interaction.host.view.get_child(0).world_objects)
	refresh()

func legal(cell: Vector2i, unit: Node2D) -> bool:
	return active and unit in units and cell in interaction.host.view.get_child(0).deployment.valid_cells

func _open_cells(state: Resource, occupied: Dictionary, airborne: bool, replaceable: Array) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for x in range(DEFAULT_AREA.position.x, DEFAULT_AREA.end.x):
		for y in range(DEFAULT_AREA.position.y, DEFAULT_AREA.end.y):
			var cell := Vector2i(x, y)
			if _can_deploy_at(cell, state, occupied, airborne, replaceable):
				cells.append(cell)
	if cells.size() <= 2:
		# 原作在拥挤地图按列扩区，扫描完整列后才判断是否已经有四个备选格。
		for x: int in FALLBACK_COLUMNS:
			for y in range(8):
				var cell := Vector2i(x, y)
				if cell not in cells and _can_deploy_at(cell, state, occupied, airborne, replaceable):
					cells.append(cell)
			if cells.size() >= 4:
				break
	return cells

func _can_deploy_at(cell: Vector2i, state: Resource, occupied: Dictionary, airborne: bool, replaceable: Array) -> bool:
	if state.chests.has(cell): return false
	if occupied.has(cell):
		if occupied[cell] not in replaceable: return false
	var waves = interaction.goblin_phase.reinforcements
	if waves != null and waves.pending.has(cell):
		return false
	# 部署使用统一地形条件，飞行单位也不能投放在洞上。清水、草地、沙地可用。
	return state.terrain_allows_entry(cell, false, airborne) and not state.get_cell(cell).get("burning", false)

func _on_cell_changed(_cell: Vector2i) -> void:
	_refresh_cells()

func _refresh_cells() -> void:
	if not active: return
	var world = interaction.host.view.get_child(0)
	if selected_unit != null:
		var airborne: bool = interaction.roster.records[selected_unit].unit_type == "空中"
		world.deployment.valid_cells = _open_cells(world.state, interaction.roster.occupied(), airborne, units)
	else:
		world.deployment.valid_cells.clear()
	world.deployment.queue_redraw()

func place(cell: Vector2i) -> bool:
	if not active or not legal(cell,selected_unit): return false
	var displaced: Node2D = interaction.roster.unit_at(cell)
	if displaced != null and displaced != selected_unit:
		interaction.roster.records[displaced].deployed = false
		displaced.hide()
	else:
		displaced = null
	selected_unit.position = Board.to_world(Vector2(cell))
	selected_unit.snap_to_cell()
	selected_unit.show()
	interaction.roster.records[selected_unit].deployed = true
	interaction.roster.records[selected_unit].spawn_cell = cell
	if selected_unit == interaction.actor:
		interaction.source_cell = cell
		interaction.initial_source_cell = cell
	if displaced != null:
		select(displaced, false)
	else:
		for unit in units:
			if not interaction.roster.records[unit].deployed:
				select(unit, false)
				break
	refresh()
	interaction.roster.refresh()
	return true

func reset_placements() -> void:
	if not active: return
	interaction.deselect_actor()
	for unit in units:
		interaction.roster.records[unit].deployed = false
		unit.hide()
	if not units.is_empty(): select(units[0], false)
	refresh()
	interaction.roster.refresh()

func ready_to_finish() -> bool:
	if not active: return false
	for unit in units:
		if not interaction.roster.records[unit].deployed: return false
	return true

func finish() -> void:
	if not ready_to_finish(): return
	active = false
	if is_instance_valid(preview):
		preview.hide()
		preview.queue_free()
	palette.hide()
	var world = interaction.host.view.get_child(0)
	world.state.deploying = false
	world.deployment.hide()
	var phase = interaction.goblin_phase
	phase.advancing = true
	interaction.hint.text = ""
	phase.changed.emit()
	await interaction.host.play_arrival(units, not support_deployment)
	if support_deployment:
		support_deployment = false
		phase.phase = "round_complete"
		await phase.start_next_round()
		phase.advancing = false
		phase.changed.emit()
		interaction._update_end_turn_button()
		return
	phase.phase = "ready"
	phase.advancing = false
	interaction.hint.text = "地精行动中…"
	await phase.plan()
	if phase.reinforcements == null and not phase.is_finished():
		interaction.hint.text = "地精已预告 · 选择角色移动和攻击"
	interaction._update_end_turn_button()

func handle_input(event: InputEvent) -> bool:
	if not active: return false
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var point: Vector2 = interaction.get_global_transform().affine_inverse()*event.position
		if not interaction._over_board(point): return false
		var cell := Board.from_world(interaction._world_point(point))
		if not place(cell):
			var occupant: Node2D = interaction.roster.unit_at(cell)
			if occupant in units: select(occupant)
		interaction.get_viewport().set_input_as_handled()
	return event is InputEventMouseButton or event is InputEventKey

func refresh() -> void:
	_refresh_cells()
	var placed := 0
	for unit in units:
		var data: Dictionary = interaction.roster.records[unit]
		if data.deployed: placed += 1
		buttons[unit].text = data.name + (" ✓" if data.deployed else "")
		buttons[unit].set_pressed_no_signal(unit == selected_unit)
	interaction.hint.text = "部署 %d/%d · 选择角色图标，点击绿色格子；可反复调整" % [placed,units.size()]
	if support_deployment: interaction.hint.text = "援军部署 %d/%d · 点击绿色格子" % [placed, units.size()]
	interaction._update_end_turn_button()

func _process(_delta: float) -> void:
	if not active or not is_instance_valid(preview): return
	var point: Vector2 = interaction.get_local_mouse_position()
	var cell := Board.from_world(interaction._world_point(point))
	preview.hide()
	if interaction._over_board(point) and legal(cell,selected_unit): Ghost.place(preview,selected_unit,cell)
