extends SceneTree
var failures := 0
var ui
var scene

func _initialize() -> void: run.call_deferred()
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
func hover(point: Vector2, delta: float) -> Dictionary:
	var target: Dictionary = ui._hover_target_at(point)
	ui._advance_hover(delta,target)
	return target
func icon_point(row: Node2D, index: int) -> Vector2:
	return ui.get_global_transform().affine_inverse()*row.to_global(row.icon_center(index))
func cell_point(cell: Vector2i) -> Vector2:
	return ui._screen_point(ui.Board.to_world(Vector2(cell)))
func shot(name: String) -> void:
	await process_frame
	RenderingServer.force_draw(false)
	var folder := ProjectSettings.globalize_path("res://../docs/art/battle/hover-context")
	DirAccess.make_dir_recursive_absolute(folder)
	root.get_texture().get_image().save_png(folder.path_join(name+".png"))
func run() -> void:
	root.size = Vector2i(1280,720)
	scene = load("res://battle/battle_scene.tscn").instantiate()
	root.add_child(scene)
	await create_timer(.35).timeout
	ui = scene.get_node("AttackInteraction")
	# 使用正式命中、计时和绘制代码，注入指针坐标；避免原生光标与用户操作互相抢占。
	ui.set_process(false)
	ui.set_process_input(false)
	root.mouse_exited.disconnect(ui._on_unit_hover_mouse_exit)
	root.focus_exited.disconnect(ui._on_collector_focus_exit)
	ui.panel.hide()
	ui.actor_statuses.assign(["wet","dust","burning","dying"])
	ui.update_status_icons()
	for i in range(4):
		var point := icon_point(ui.actor_status_row,i)
		var target := hover(point,.1)
		check(target.get("kind") == "status" and target.status == ui.StatusRow.ORDER[i], "Status icon has priority over board")
		check(not ui.unit_tooltip.visible, "Status waits for dwell delay")
		hover(point,.21)
		check(ui.unit_tooltip.visible and ui.unit_tooltip.description.visible and not ui.unit_tooltip.grid.visible, "Status shows explanation only")
		check(ui.unit_tooltip.heading.text == ui.HoverDescriptions.STATUSES[ui.StatusRow.ORDER[i]].title, "Correct status title")
		await shot("status-"+ui.StatusRow.ORDER[i])
		check(ui.unit_tooltip.size == Vector2(288,320), "Status tooltip fixed 288x320")
		check(ui.unit_tooltip.animation_slot.size == Vector2(256,128), "Animation area fixed 256x128")
	# 相邻图标重叠处取最近中心；血条不产生任何浮框。
	var row = ui.actor_status_row
	check(row.status_at(row.icon_center(0)+Vector2(6.5,0)) == "wet", "Overlap resolves nearest icon")
	check(row.status_at(row.icon_center(1)-Vector2(6.5,0)) == "dust", "Overlap resolves next nearest icon")
	hover(ui.get_global_transform().affine_inverse()*row.to_global(Vector2.ZERO),0)
	check(not ui.unit_tooltip.visible and ui.hover_key == "", "Health bar has no tooltip")
	# 地精的同名图标有独立悬停身份，不借用玩家计时。
	hover(icon_point(ui.actor_status_row,0),.31)
	hover(icon_point(ui.enemy_status_row,0),0)
	check(not ui.unit_tooltip.visible, "Switching status owner resets timer")
	hover(icon_point(ui.enemy_status_row,0),.31)
	check(ui.unit_tooltip.heading.text == "潮湿", "Enemy status tooltip")
	# 移除状态后，原位置不得继续展示过时说明。
	var old_icon := icon_point(ui.actor_status_row,3)
	hover(old_icon,.31)
	ui.actor_statuses.clear()
	ui.update_status_icons()
	hover(old_icon,0)
	check(not ui.unit_tooltip.visible, "Removed status clears stale tooltip immediately")
	# 六种实际地形及动态附加状态。
	var board = scene.view.get_child(0).state
	var cell := Vector2i(5,1)
	var point := cell_point(cell)
	for surface in ui.Board.SURFACES:
		board.set_cell(cell,{"surface":surface,"burning":false,"sand_dust":false,"obstacle":""})
		hover(point,.31)
		check(not ui.unit_tooltip.visible, "Terrain without status has no tooltip")
	board.set_cell(cell,{"surface":"grass","burning":true,"sand_dust":true})
	hover(point,.31)
	check(ui.unit_tooltip.description.text.contains("燃烧") and ui.unit_tooltip.description.text.contains("沙尘"), "All current terrain flags update without moving pointer")
	await shot("terrain-combined")
	check(ui.unit_tooltip.size == Vector2(288,320), "Combined status text fits fixed dimensions")
	board.set_cell(cell,{"surface":"sand","burning":false,"sand_dust":true})
	hover(point,0)
	await shot("terrain-dust")
	board.set_cell(cell,{"surface":"grass","burning":true,"sand_dust":false})
	hover(point,0)
	await shot("terrain-burning")
	hover(cell_point(Vector2i(2,0)),.31)
	check(ui.unit_tooltip.description.text.contains("岩石阻挡"), "Rock obstacle is included")
	await shot("terrain-rock")
	hover(cell_point(Vector2i(2,6)),.31)
	check(not ui.unit_tooltip.visible, "Bare pit has no status tooltip")
	await shot("terrain-pit")
	# 同格内移动不重新等待，跨格则隐藏并重计时。
	board.set_cell(Vector2i(0,0),{"burning":true})
	var next := cell_point(Vector2i(0,0))
	hover(next,0)
	check(not ui.unit_tooltip.visible, "Changing cell hides old tooltip immediately")
	hover(next,.31)
	hover(next+Vector2(2,0),0)
	check(ui.unit_tooltip.visible, "Movement within same tile does not flicker")
	board.set_cell(Vector2i(0,0),{"burning":false})
	hover(next,0)
	check(not ui.unit_tooltip.visible, "Removing last tile status immediately hides tooltip")
	hover(Vector2.ZERO,0)
	check(not ui.unit_tooltip.visible, "Outside board clears tooltip")
	# 角色仍只显示名称及三行；状态/地块不会污染角色布局。
	var actor_point: Vector2 = ui._screen_point(ui.actor.get_ui_head_position()+Vector2(0,16))
	var actor_target := hover(actor_point,.31)
	check(actor_target.kind == "unit" and ui.unit_tooltip.grid.visible and not ui.unit_tooltip.description.visible, "Unit hover still overrides underlying tile")
	check(ui.unit_tooltip.values.size() == 3 and not ui.unit_tooltip.values.has("生命值"), "No health row reintroduced")
	await shot("unit")
	# 操作球优先，不在操作按钮后方误显示地块；点击仍触发原攻击入口。
	ui.selected = true
	ui.actor.selected = true
	ui.attack_button.disabled = false
	ui.pop_time = 1.0
	ui._process(.3)
	var button_point: Vector2 = ui.attack_button.get_global_rect().get_center()
	hover(button_point,.31)
	check(not ui.unit_tooltip.visible, "Action button suppresses contextual tooltip")
	var click := InputEventMouseButton.new()
	click.position = button_point
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	ui._input(click)
	check(ui.targeting, "Context tooltip does not block attack input")
	ui.deselect_actor()
	ui.info_panel.hide()
	# 状态图标的命中与说明布局随战场缩放保持一致。
	ui.actor_statuses.assign(["burning"])
	for dimensions in [Vector2i(800,600),Vector2i(1600,1000)]:
		root.size = dimensions
		await create_timer(.3).timeout
		ui.update_status_icons()
		ui._clear_unit_hover()
		var scaled_point := icon_point(ui.actor_status_row,0)
		hover(scaled_point,.31)
		await process_frame
		# 自动换行的最小高度更新后，复用正常每帧定位。
		hover(scaled_point,0)
		check(Rect2(Vector2.ZERO,Vector2(dimensions)).encloses(ui.unit_tooltip.get_global_rect()), "Tooltip fits resized viewport")
		await shot("status-%d" % dimensions.x)
	# 只读：展示不得消耗移动次数或改变地形数据。
	var before: Dictionary = board.cells.duplicate(true)
	var moves: int = ui.moves_left
	hover(cell_point(Vector2i(6,2)),.31)
	check(board.cells == before and ui.moves_left == moves, "Hover has no gameplay side effects")
	print("Hover context failures=",failures)
	quit(failures)
