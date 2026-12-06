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
	scene.level = preload("res://levels/default_level.tres")
	var original: Dictionary = scene.level.cells.duplicate(true)
	root.add_child(scene)
	await create_timer(.3).timeout
	ui = scene.get_node("AttackInteraction")
	ui.set_process(false) # 不抢占系统指针；仍通过正式 _input / GUI 事件处理。
	gm = ui.get_node("LevelEditorPanel")
	roster = ui.roster
	var board = scene.view.get_child(0).state
	check(gm.tabs.get_tab_count() == 2 and gm.tabs.get_tab_title(0) == "单位" and gm.tabs.get_tab_title(1) == "地形" and gm.turn_limit_spin.is_visible_in_tree(), "Units and terrain share the persistent duration field")
	check(not ui.panel.is_ancestor_of(ui.get_node("LevelEditorPanel").weapon_picker) and gm.is_ancestor_of(ui.get_node("LevelEditorPanel").weapon_picker),"Weapon picker moved inside GM")
	check(roster.records.size() == 1,"Map loads enemies; player moves to configuration")
	await shot("gm-units-initial")
	check(gm.get_global_rect().end.y <= 720,"GM fits 1280x720")
	# 准备空格不修改地图原件；UI 放置工具通过真实 GUI 按钮触发。
	for cell in [Vector2i(0,3),Vector2i(0,4),Vector2i(0,5),Vector2i(0,6),Vector2i(1,6),Vector2i(2,5),Vector2i(3,5)]:
		roster.paint(cell,"plain")
	await settle() # 等待单位字段刷新后容器完成布局，再点击实际按钮。
	await click_at(gm.unit_buttons.goblin_raider.get_global_rect().get_center())
	check(gm.editing and gm.tool == "place","Actual place button enters editor")
	if not gm.editing:
		quit(1)
		return
	gm.select_unit_brush("goblin_raider")
	await click_cell(Vector2i(0,3))
	var second: Node2D = roster.unit_at(Vector2i(0,3))
	check(second != null and roster.records.size() == 2,"Board click places actual player")
	check(not ui.selected and ui.actor == null,"Placement does not move active player")
	await click_cell(Vector2i(0,3))
	check(roster.records.size() == 2 and not roster.last_error.is_empty(),"Occupied cell cannot duplicate units")
	var placements := [Vector2i(0,4),Vector2i(0,5),Vector2i(0,6),Vector2i(1,6)]
	for i in range(3):
		if i == 0:
			gm.select_unit_brush("goblin_raider")
			await click_cell(placements[i])
		else:
			# 旧试样仍可读档和编辑，但已从新放置图标中撤下。
			roster.place(["goblin_slinger","goblin_brute"][i-1],placements[i])
	check(roster.records.size() == 5,"Current placement plus legacy instances remain editable")
	roster.set_terrain_object(Vector2i(1,6),"collector")
	await settle()
	var collector: Node2D = scene.view.get_child(0).collectors[Vector2i(1,6)]
	check(board.terrain_health(Vector2i(1,6)) == 1 and not roster.records.has(collector),"Collector is 1 HP terrain, outside character roster")
	check(gm.unit_buttons.size() == 3 and gm.party_buttons.size() == 3,"Palette exposes players, melee and archer goblins and flying dragon")
	await shot("gm-collector")
	# 每个实例独立编辑；真实 SpinBox 回调使用同一数据更新链。
	gm.inspect(second)
	gm.spin_max_hp.value = 8
	gm.spin_hp.value = 6
	gm.spin_move.value = 5
	gm.spin_attack.value = 4
	gm.status_checks.burning.button_pressed = true
	check(roster.records[second].health == 6 and roster.records[second].movement_power == 5,"Instance numeric edits persist")
	check(ui.actor_health == 3 and ui.movement_power == 3,"Editing another unit leaves active stats unchanged")
	check(roster.records[second].attack_power == 4 and "burning" in roster.records[second].statuses,"Weapon and statuses saved per instance")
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
	check(roster.unit_at(Vector2i(3,5)) == null and roster.records.size() == 5,"Delete tool removes exactly the clicked unit")
	gm.inspect(second)
	gm.set_editing(false)
	await click_at(ui._screen_point(second.get_ui_head_position()+Vector2(0,8)))
	check(ui.actor == null and not ui.selected and gm.inspected == second,"Map click only inspects enemy; never selects a playable actor")
	ui.begin_attack()
	check(not ui.targeting and ui.attack_cells.is_empty(),"Editor cannot begin attacks")
	gm.spin_max_hp.value = 4
	check(roster.records[second].health == 4,"Max health clamps enemy health")
	gm.name_edit.grab_focus()
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_R
	ui._input(key)
	check(roster.records[second].health == 4,"Focused editor input does not reset stats")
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
	check(not gm.visible and gm.editing and ui.input_suspended,"F1 hides editor and releases board input")
	ui._input(key)
	check(gm.visible and gm.editing,"F1 restores panel")
	# 删除所有单位（包含原玩家与原敌人）后不留下幽灵占位或空指针。
	for unit in roster.records.keys(): roster.remove(unit)
	gm.inspect(null)
	await settle()
	ui._process(.1)
	check(roster.records.is_empty() and ui.actor == null and ui.enemy == null,"All units deletable, empty battlefield supported")
	gm.tabs.current_tab = 0
	await shot("gm-empty")
	var replacement: Node2D = roster.place("goblin_raider",Vector2i(2,5))
	gm.inspect(replacement)
	gm.spin_move.value = 4
	check(roster.records[replacement].movement_power == 4,"New enemy properties remain editable after clear")
	gm.set_editing(false)
	await click_cell(Vector2i(3,5))
	check(Board.from_world(replacement.position) == Vector2i(2,5) and ui.actor == null,"Ending brush never moves enemy or starts battle")
	# 小窗口保持工具页可滚动、面板不出屏。
	root.size = Vector2i(800,600)
	await settle()
	check(gm.get_global_rect().end.y <= 600 and gm.get_global_rect().position.x >= 0,"GM fits 800x600")
	await shot("gm-800x600")
	check(scene.level.cells == original,"Original map resource remains unchanged")
	print("GM editor failures=",failures)
	quit(1 if failures else 0)
