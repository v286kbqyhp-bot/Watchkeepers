extends Node
## 开局部署：沿用角色图集图标、底栏按钮、静止虚影和绿色格覆盖。
const Board = preload("res://battle/board/board_state.gd")
const Ghost = preload("res://battle/presentation/unit_preview_ghost.gd")
var interaction: Control
var active := false
var units: Array[Node2D] = []
var selected_unit: Node2D
var buttons: Dictionary = {}
var palette: HBoxContainer
var preview: Node2D

func begin() -> void:
	if active: return
	var ui = interaction
	ui.roster.pull_legacy()
	ui.deselect_actor()
	active = true
	ui.goblin_phase.phase = "deployment"
	var world = ui.host.view.get_child(0)
	world.state.deploying = true
	world.show_boundary_during_deployment = true
	world._sync_phase()
	world.deployment.use_valid_cells = true
	world.deployment.show()
	palette = HBoxContainer.new()
	palette.name = "DeploymentParty"
	palette.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	palette.offset_left = 24
	palette.offset_top = -176
	palette.offset_bottom = -88
	palette.add_theme_constant_override("separation",8)
	ui.add_child(palette)
	ui.blocking_controls.append(palette)
	for unit: Node2D in ui.roster.records:
		var data: Dictionary = ui.roster.records[unit]
		if data.kind != "player": continue
		units.append(unit)
		data.deployed = false
		unit.hide()
		var button := Button.new()
		button.toggle_mode = true
		button.custom_minimum_size = Vector2(92,76)
		button.expand_icon = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.add_theme_constant_override("icon_max_width",48)
		button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		# 与编辑器角色图标相同：当前正式待机图集首帧裁掉透明边缘。
		var clip: Dictionary = unit.clips[unit.clip_name]
		var icon := AtlasTexture.new()
		icon.atlas = clip.views.front.resource
		icon.region = Rect2(icon.atlas.get_image().get_region(Rect2i(0,0,80,80)).get_used_rect())
		button.icon = icon
		button.pressed.connect(func(): select(unit))
		palette.add_child(button)
		buttons[unit] = button
	ui.redeploy_button.reparent(palette)
	if not units.is_empty(): select(units[0])
	refresh()

func select(unit: Node2D) -> void:
	if not active or unit not in units: return
	selected_unit = unit
	if is_instance_valid(preview): preview.queue_free()
	preview = Ghost.create(unit,interaction.host.view.get_child(0).world_objects)
	refresh()

func legal(cell: Vector2i, unit: Node2D) -> bool:
	# 等轴坐标 x 递增朝右下；x=0..3 是画面左上半边。
	if not Board.inside(cell) or cell.x >= 4 or not is_instance_valid(unit): return false
	var occupant: Node2D = interaction.roster.unit_at(cell)
	if occupant != null and occupant != unit and occupant not in units: return false
	var terrain: Dictionary = interaction.host.view.get_child(0).state.get_cell(cell)
	if terrain.get("collector",false) or terrain.get("obstacle","") == "rock" or terrain.get("surface","") == "stone": return false
	return terrain.get("surface","") != "pit" or interaction.roster.records[unit].unit_type == "空中"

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
		select(displaced)
	else:
		for unit in units:
			if not interaction.roster.records[unit].deployed:
				select(unit)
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
	if not units.is_empty(): select(units[0])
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
	if is_instance_valid(preview): preview.queue_free()
	palette.hide()
	var world = interaction.host.view.get_child(0)
	world.state.deploying = false
	world.deployment.hide()
	interaction.goblin_phase.phase = "ready"
	interaction.hint.text = "地精行动中…"
	await interaction.goblin_phase.plan()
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
	var world = interaction.host.view.get_child(0)
	world.deployment.valid_cells.clear()
	for x in range(4):
		for y in range(8):
			var cell := Vector2i(x,y)
			if legal(cell,selected_unit): world.deployment.valid_cells.append(cell)
	world.deployment.queue_redraw()
	var placed := 0
	for unit in units:
		var data: Dictionary = interaction.roster.records[unit]
		if data.deployed: placed += 1
		buttons[unit].text = data.name + (" ✓" if data.deployed else "")
		buttons[unit].set_pressed_no_signal(unit == selected_unit)
	interaction.hint.text = "部署 %d/%d · 选择角色图标，点击左上半边空格；可反复调整" % [placed,units.size()]
	interaction._update_end_turn_button()

func _process(_delta: float) -> void:
	if not active or not is_instance_valid(preview): return
	var point: Vector2 = interaction.get_local_mouse_position()
	var cell := Board.from_world(interaction._world_point(point))
	preview.hide()
	if interaction._over_board(point) and legal(cell,selected_unit): Ghost.place(preview,selected_unit,cell)
