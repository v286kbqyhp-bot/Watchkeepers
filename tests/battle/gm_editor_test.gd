extends SceneTree
const Board = preload("res://battle/board/board_state.gd")
var failures := 0
var scene
var ui
var gm
var roster
var folder := ""
func _initialize() -> void: run.call_deferred()
func check(value: bool, label: String) -> void:
	if not value:
		failures += 1
		push_error(label)
func settle() -> void:
	for i in range(3): await process_frame
func shot(name: String) -> void:
	await settle()
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png(folder.path_join(name+".png"))
func click_at(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	root.push_input(motion,true)
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = point
		event.global_position = point
		root.push_input(event,true)
	await process_frame
func click_cell(cell: Vector2i) -> void:
	await click_at(ui._screen_point(Board.to_world(Vector2(cell))))
func run() -> void:
	folder = ProjectSettings.globalize_path("res://../docs/art/battle/gm-editor")
	DirAccess.make_dir_recursive_absolute(folder)
	root.size = Vector2i(1280,720)
	scene = load("res://level_editor/level_editor.tscn").instantiate()
	var original: Dictionary = scene.level.cells.duplicate(true)
	root.add_child(scene)
	await create_timer(.3).timeout
	ui = scene.get_node("AttackInteraction")
	ui.set_process(false) # 不抢占系统指针；仍通过正式 _input / GUI 事件处理。
	gm = ui.get_node("LevelEditorPanel")
	roster = ui.roster
	var board = scene.view.get_child(0).state
	check(gm.tabs.get_tab_count() == 2,"Characters and terrain in separate tabs")
	check(not ui.panel.is_ancestor_of(ui.get_node("LevelEditorPanel").weapon_picker) and gm.is_ancestor_of(ui.get_node("LevelEditorPanel").weapon_picker),"Weapon picker moved inside GM")
	check(roster.records.size() == 2,"Existing units registered")
	await shot("gm-units-initial")
	check(gm.get_global_rect().end.y <= 720,"GM fits 1280x720")
	# 准备空格不修改地图原件；UI 放置工具通过真实 GUI 按钮触发。
	for cell in [Vector2i(0,3),Vector2i(0,4),Vector2i(0,5),Vector2i(0,6),Vector2i(1,6),Vector2i(2,5),Vector2i(3,5)]:
		roster.paint(cell,"plain")
	await settle() # 等待单位字段刷新后容器完成布局，再点击实际按钮。
	await click_at(gm.unit_buttons.elf.get_global_rect().get_center())
	check(gm.editing and gm.tool == "place","Actual place button enters editor")
	if not gm.editing:
		quit(1)
		return
	gm.select_unit_brush("elf")
	await click_cell(Vector2i(0,3))
	var second: Node2D = roster.unit_at(Vector2i(0,3))
	check(second != null and roster.records.size() == 3,"Board click places actual player")
	check(not ui.selected and ui.source_cell == Vector2i(1,4),"Placement does not move active player")
	await click_cell(Vector2i(0,3))
	check(roster.records.size() == 3 and not roster.last_error.is_empty(),"Occupied cell cannot duplicate units")
	var placements := [Vector2i(0,4),Vector2i(0,5),Vector2i(0,6),Vector2i(1,6)]
	for i in range(3):
		if i == 0:
			gm.select_unit_brush("goblin_raider")
			await click_cell(placements[i])
		else:
			# 旧试样仍可读档和编辑，但已从新放置图标中撤下。
			roster.place(["goblin_slinger","goblin_brute"][i-1],placements[i])
	check(roster.records.size() == 6,"Current placement plus legacy instances remain editable")
	roster.set_terrain_object(Vector2i(1,6),"collector")
	await settle()
	var collector: Node2D = scene.view.get_child(0).collectors[Vector2i(1,6)]
	check(board.terrain_health(Vector2i(1,6)) == 1 and not roster.records.has(collector),"Collector is 1 HP terrain, outside character roster")
	check(gm.unit_buttons.size() == 5,"Palette exposes players, basic goblin and flying dragon")
	await shot("gm-collector")
	# 每个实例独立编辑；真实 SpinBox 回调使用同一数据更新链。
	gm.inspect(second)
	gm.spin_max_hp.value = 8
	gm.spin_hp.value = 6
	gm.spin_move.value = 5
	gm.weapon_picker.item_selected.emit(1)
	gm.status_checks.burning.button_pressed = true
	check(roster.records[second].health == 6 and roster.records[second].movement_power == 5,"Instance numeric edits persist")
	check(ui.actor_health == 3 and ui.movement_power == 3,"Editing another unit leaves active stats unchanged")
	check(roster.records[second].weapon == "weapon_bow" and "burning" in roster.records[second].statuses,"Weapon and statuses saved per instance")
	var slinger: Node2D = roster.unit_at(Vector2i(0,5))
	gm.inspect(slinger)
	check(gm.spin_cooldown.get_parent().visible and gm.spin_cooldown.value == 3,"Slinger-specific cooldown field")
	gm.spin_cooldown.value = 1
	gm.spin_attack.value = 4
	check(roster.records[slinger].skill_cooldown == 1 and roster.records[slinger].attack_power == 4,"Slinger edits persist")
	await shot("gm-slinger")
	gm.set_tool("place")
	gm.select_unit_brush("goblin_raider")
	await click_cell(Vector2i(3,5))
	check(roster.unit_at(Vector2i(3,5)) != null,"Temporary unit placed for delete tool")
	await click_at(gm.tool_buttons.delete.get_global_rect().get_center())
	await click_cell(Vector2i(3,5))
	check(roster.unit_at(Vector2i(3,5)) == null and roster.records.size() == 6,"Delete tool removes exactly the clicked unit")
	gm.inspect(second)
	gm.set_editing(false)
	await click_at(ui._screen_point(second.get_ui_head_position()+Vector2(0,8)))
	check(ui.actor == second and ui.selected and ui.weapon_id == "weapon_bow" and ui.actor_health == 6,"Gameplay selects second player with its own stats")
	check(Vector2i(0,4) not in ui.reachable,"All spawned units block movement")
	ui.begin_attack()
	check(Vector2i(0,4) in ui.attack_cells and Vector2i(0,5) not in ui.attack_cells,"Bow stops at newly placed unit")
	ui.cancel_attack()
	# 当前实例修改最大生命后钳制，不能被旧的缓存覆盖。
	gm.spin_max_hp.value = 4
	ui.update_status_icons()
	check(ui.actor_health == 4 and roster.records[second].health == 4,"Max health clamps current health")
	ui.enemy_statuses.assign(["dust"])
	ui.reset_actions()
	check("dust" in ui.enemy_statuses,"Resetting one player preserves other unit states")
	# 编辑框输入 R 不可触发重置，S 不可触发地形快捷键。
	gm.name_edit.grab_focus()
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_R
	ui._input(key)
	check(ui.actor_health == 4,"Focused GM input isolates battle shortcuts")
	gm.name_edit.release_focus()
	# 清除地形保留单位，所有地形和附加状态进入同一 BoardState。
	gm.tabs.current_tab = 1
	await settle()
	var terrain_cell := Vector2i(2,5)
	gm.selected_cell = terrain_cell
	for index in range(Board.SURFACES.size()):
		gm.select_terrain_brush(Board.SURFACES[index])
		gm._terrain_limits()
		gm.terrain_burning.button_pressed = index == 3
		gm.terrain_dust.button_pressed = index == 2
		gm._paint_selected(false)
		check(board.get_cell(terrain_cell).surface == Board.SURFACES[index],"Terrain tab paints all supported surfaces")
		if index == 3:
			check(board.get_cell(terrain_cell).burning,"Grass burning state")
			await shot("gm-terrain-burning")
		if index == 2: check(board.get_cell(terrain_cell).sand_dust,"Sand dust state")
	gm._paint_selected(true)
	var cleared: Dictionary = board.get_cell(terrain_cell)
	check(cleared.surface == "plain" and not cleared.burning and not cleared.sand_dust and cleared.get("obstacle","") == "","Erase resets terrain and flags")
	check(roster.unit_at(Vector2i(1,6)) == null,"Collector is not a character")
	roster.paint(Vector2i(1,6),"grass",true)
	roster.paint(Vector2i(1,6),"plain")
	await settle()
	check(not scene.view.get_child(0).collectors.has(Vector2i(1,6)),"Ground brush replaces collector terrain")
	roster.set_terrain_object(Vector2i(1,6),"collector")
	await settle()
	check(not roster.paint(Vector2i(-1,0),"water"),"Out-of-bounds paint rejected")
	gm.select_terrain_brush("water")
	gm.set_tool("paint")
	await click_at(gm.toggle_btn.get_global_rect().get_center())
	await settle()
	check(gm.collapsed and gm.editing and gm.size.y < 80,"Collapsed GM keeps tool active and frees the board")
	await click_cell(Vector2i(7,0))
	check(board.get_cell(Vector2i(7,0)).get("surface") == "water","Covered right-side cells editable after collapse")
	await click_at(gm.toggle_btn.get_global_rect().get_center())
	await settle()
	# 采集器不受推，但阻挡其他单位的移动／推动。
	var preview = ui.PushPrediction.predict("weapon_sword",Vector2i(1,5),Vector2i(1,6),board,roster.occupied(),roster.fixed_cells())
	check(preview.is_empty(),"Collector has no movable ghost")
	var neighbour: Node2D = roster.place("goblin_raider",Vector2i(2,6))
	check(neighbour == null,"Pit still rejects land placement")
	roster.paint(Vector2i(2,6),"plain")
	neighbour = roster.place("goblin_raider",Vector2i(2,6))
	preview = ui.PushPrediction.predict("weapon_sword",Vector2i(3,6),Vector2i(2,6),board,roster.occupied(),roster.fixed_cells())
	check(preview.size() == 1 and preview[0].blocked == "terrain","Collector blocks other pushed units")
	ui.push_overlay.update_preview(preview)
	preview = ui.PushPrediction.predict("weapon_sword",Vector2i(2,5),Vector2i(2,6),board,roster.occupied(),roster.fixed_cells())
	ui.push_overlay.update_preview(preview)
	check(ui.push_overlay.ghosts.has(neighbour),"Free destination creates a cached unit ghost")
	roster.remove(neighbour)
	check(ui.push_overlay.entries.is_empty() and not ui.push_overlay.ghosts.has(neighbour),"Removing targeted unit clears preview and cached ghost")
	# 隐藏面板退出编辑模式；再显示不会拦截普通战斗点击。
	key.keycode = KEY_F1
	ui._input(key)
	check(not gm.visible and not gm.editing,"F1 hides editor and releases board input")
	ui._input(key)
	check(gm.visible and not gm.editing,"F1 restores panel")
	# 删除所有单位（包含原玩家与原敌人）后不留下幽灵占位或空指针。
	for unit in roster.records.keys(): roster.remove(unit)
	gm.inspect(null)
	await settle()
	ui._process(.1)
	check(roster.records.is_empty() and ui.actor == null and ui.enemy == null,"All units deletable, empty battlefield supported")
	gm.tabs.current_tab = 0
	await shot("gm-empty")
	var replacement: Node2D = roster.place("elf",Vector2i(2,5))
	gm.inspect(replacement)
	gm.set_editing(false)
	await click_cell(Vector2i(2,5))
	check(ui.actor == replacement and ui.selected and not ui.reachable.is_empty(),"Player can be restored and played after empty state")
	gm.spin_move.value = 4
	check(ui.movement_power == 4,"New active player still editable")
	await click_cell(Vector2i(3,5))
	check(ui.source_cell == Vector2i(3,5) and ui.moves_left == 0,"Movement still spends the per-unit action")
	roster.paint(Vector2i(2,5),"stone")
	ui.undo_last_action()
	check(ui.source_cell == Vector2i(3,5) and ui.moves_left == 0,"Undo cannot restore into newly edited rock")
	roster.paint(Vector2i(2,5),"plain")
	ui.undo_last_action()
	check(ui.source_cell == Vector2i(2,5) and ui.moves_left == 1,"Movement undo still restores active instance")
	roster.paint(Vector2i(2,6),"pit")
	gm.unit_type_picker.item_selected.emit(1)
	check(Vector2i(2,6) in ui.reachable,"Air type can enter pits")
	gm.unit_type_picker.item_selected.emit(0)
	check(Vector2i(2,6) not in ui.reachable,"Land type cannot enter pits")
	ui.deselect_actor()
	# 小窗口保持工具页可滚动、面板不出屏。
	root.size = Vector2i(800,600)
	await settle()
	check(gm.get_global_rect().end.y <= 600 and gm.get_global_rect().position.x >= 0,"GM fits 800x600")
	await shot("gm-800x600")
	check(scene.level.cells == original,"Original map resource remains unchanged")
	print("GM editor failures=",failures)
	quit(1 if failures else 0)
