extends SceneTree
## 从右侧选波、摆怪、保存，在同窗战斗核对落点和个体属性。
const Editor = preload("res://level_editor/level_editor.tscn")
const Board = preload("res://battle/board/board_state.gd")
var editor
var panel
var failures := 0
var capture_dir := OS.get_environment("WAVE_CAPTURE_DIR")

func _initialize() -> void: run.call_deferred()

func check(value: bool, label: String) -> void:
	if not value:
		failures += 1
		push_error(label)

func frames(count := 5) -> void:
	for i in count: await process_frame

func click(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	root.push_input(motion, true)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.global_position = point
		event.pressed = down
		root.push_input(event, true)
		await frames()

func choose(wave: int) -> void:
	var picker: OptionButton = panel.wave_picker
	await click(picker.get_global_rect().get_center())
	var popup := picker.get_popup()
	check(popup.visible, "点击右侧波次打开菜单")
	var index := picker.get_item_index(wave)
	var row_height := float(popup.size.y) / picker.item_count
	await click(Vector2(popup.position) + Vector2(popup.size.x * 0.5, row_height * (index + 0.5)))
	check(editor.active_wave == wave and picker.get_selected_id() == wave, "可从菜单切至第%d波" % wave)

func capture(name: String) -> void:
	if capture_dir.is_empty(): return
	DirAccess.make_dir_recursive_absolute(capture_dir)
	await frames()
	RenderingServer.force_draw(false)
	check(root.get_texture().get_image().save_png(capture_dir.path_join(name + ".png")) == OK, "保存实际编辑画面")

func enter_round_count(digit: String) -> void:
	var field: LineEdit = panel.turn_limit_spin.get_line_edit()
	await click(field.get_global_rect().get_center())
	field.select_all()
	for down in [true, false]:
		var key := InputEventKey.new()
		key.keycode = digit.unicode_at(0) as Key
		key.unicode = digit.unicode_at(0)
		key.pressed = down
		root.push_input(key, true)
	await frames()

func second_level_duration() -> void:
	var source := "res://levels/first_island/02.tres"
	var path := "user://second-wave-duration-%d.tres" % OS.get_process_id()
	check(editor.load_level_file(source), "从磁盘打开第二关")
	await frames()
	panel = editor.editor_panel
	var field: SpinBox = panel.turn_limit_spin
	check(field.value == 3 and panel.wave_picker.item_count == 3, "第二关资源是三回合、三波")
	check(field.is_visible_in_tree() and field.get_global_rect().end.y <= panel.wave_picker.get_global_rect().position.y, "单位页选波处可直接修改总回合数")
	await enter_round_count("5")
	check(panel.wave_picker.item_count == 5, "输入五回合立刻出现第四与第五波")
	if panel.wave_picker.item_count != 5: return
	await choose(4)
	await click(panel.unit_buttons.goblin_raider.get_global_rect().get_center())
	var cell := Vector2i(3,3)
	await click(editor.interaction._screen_point(Board.to_world(cell)))
	check(panel.wave_summary.text.contains("D4 基础地精"), "第二关第四波可以手摆地精")
	await choose(5)
	await enter_round_count("3")
	check(editor.active_wave == 3 and panel.wave_picker.get_item_index(5) == -1, "缩回三回合时离开空的第五波")
	var overflow: int = panel.wave_picker.get_item_index(4)
	check(overflow >= 0 and panel.wave_picker.get_item_text(overflow).contains("超出") and not editor.capture_level().validation_errors().is_empty(), "保留已编辑的越界波，保存前指出其超出总回合数")
	await enter_round_count("5")
	check(editor.save_level_file(path) and editor.load_level_file(path), "另存五回合草稿并重新打开")
	await frames()
	panel = editor.editor_panel
	await choose(4)
	check(panel.turn_limit_spin.value == 5 and panel.wave_summary.text.contains("D4 基础地精"), "重开后保留五回合和第四波出生点")
	await capture("02-five-turns")
	await click(editor.playtest_button.get_global_rect().get_center())
	check(editor.playtest_scene != null, "五回合的第二关可以进入试玩")
	if editor.playtest_scene != null:
		var ui = editor.playtest_scene.get_node("AttackInteraction")
		check(ui.goblin_phase.turn_limit == 5 and ui.turn_hud.round_label.text.contains("/5"), "同窗试玩读取本关五回合")
		editor.stop_playtest()
	check(editor.Files.read(source).level.turn_limit == 3, "测试副本与原关卡独立")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func run() -> void:
	root.size = Vector2i(1280,720)
	editor = Editor.instantiate()
	root.add_child(editor)
	await frames()
	panel = editor.editor_panel
	var path := "user://wave-layout-%d.tres" % OS.get_process_id()
	var opening: Vector2i = editor.level.units[0].cell
	var second: Vector2i = editor.level.reinforcement_waves[2][0].cell
	check(editor.loaded_path == "res://levels/first_island/01.tres" and editor.active_wave == 1, "进入时直接编辑第一关第一波")
	check(panel.wave_picker.item_count == 3 and panel.wave_summary.text.contains(panel.Mission.coordinate(opening) + " 基础地精"), "第一波显示当前关卡的开场敌人与坐标")
	await capture("01-editor-wave-1")
	await choose(2)
	check(panel.wave_summary.text.contains(panel.Mission.coordinate(second) + " 基础地精") and editor.interaction.roster.unit_at(opening) == null, "切换波次只显示本波出生点")
	await capture("01-editor-wave-2")
	await choose(3)
	check(editor.interaction.roster.records.is_empty() and panel.wave_summary.text.contains("无怪"), "空波明确可见")
	await click(panel.unit_buttons.goblin_archer.get_global_rect().get_center())
	# 编辑器打开作者最新地图。用本次实际可放的格子测试第三波。
	var added := Vector2i(-1,-1)
	for y in range(Board.SIDE):
		for x in range(Board.SIDE - 1, -1, -1):
			var candidate := Vector2i(x,y)
			if candidate not in [opening, second] and panel.can_apply_brush(candidate):
				added = candidate
				break
		if Board.inside(added): break
	check(Board.inside(added), "第三波有可用的出生格")
	if not Board.inside(added): quit(1); return
	await click(editor.interaction._screen_point(Board.to_world(Vector2(added))))
	var archer: Node2D = editor.interaction.roster.unit_at(added)
	check(archer != null and panel.wave_summary.text.contains(panel.Mission.coordinate(added) + " 射箭地精"), "从真实兵种画笔在第三波放置射手")
	if archer == null: quit(1); return
	await click(panel.tool_buttons.select.get_global_rect().get_center())
	await click(editor.interaction._screen_point(Board.to_world(Vector2(added))))
	panel.spin_hp.value = 2
	await choose(1)
	check(editor.interaction.roster.unit_at(opening) != null and editor.interaction.roster.unit_at(added) == null, "第三波编辑不会改动开场")
	await choose(3)
	check(editor.save_level_file(path), "可在第三波另存完整关卡")
	await click(panel.tool_buttons.delete.get_global_rect().get_center())
	await click(editor.interaction._screen_point(Board.to_world(Vector2(added))))
	check(editor.interaction.roster.records.is_empty(), "可以删除本波出生点")
	var save_button: Button
	for child in editor.playtest_button.get_parent().get_children():
		if child.text == "保存": save_button = child
	await click(save_button.get_global_rect().get_center())
	check(editor.Files.read(path).level.reinforcement_waves[3].is_empty(), "保存覆盖当前文件，保留空波")
	await click(panel.unit_buttons.goblin_archer.get_global_rect().get_center())
	await click(editor.interaction._screen_point(Board.to_world(Vector2(added))))
	await click(panel.tool_buttons.select.get_global_rect().get_center())
	await click(editor.interaction._screen_point(Board.to_world(Vector2(added))))
	panel.spin_hp.value = 2
	await click(save_button.get_global_rect().get_center())
	check(editor.load_level_file(path), "保存后可从磁盘重开")
	await frames()
	panel = editor.editor_panel
	await choose(3)
	archer = editor.interaction.roster.unit_at(added)
	check(archer != null and editor.interaction.roster.records[archer].health == 2, "兵种、位置、单体血量往返一致")
	var draft: Resource = editor.capture_level()
	draft.turn_limit = 2
	check(not draft.validation_errors().is_empty() and draft.reinforcement_waves[3].size() == 1, "缩短回合时提示超出范围的非空波，不丢失出生点")
	var blocked: Resource = draft.duplicate(true)
	blocked.turn_limit = 3
	blocked.cells[added] = {"surface":"water"}
	check(not blocked.validation_errors().is_empty(), "改图后重新校验隐藏波次的出生格")
	await capture("01-editor-wave-3-example")
	await click(editor.playtest_button.get_global_rect().get_center())
	if editor.playtest_scene == null:
		check(false, "可从当前波次进入试玩")
		quit(1)
		return
	var ui = editor.playtest_scene.get_node("AttackInteraction")
	var phase = ui.goblin_phase
	phase.rng.seed = 5031
	var first: Node2D = ui.roster.unit_at(opening)
	check(first != null and ui.roster.records[first].health == 3 and ui.roster.unit_at(added) == null, "从第三波点试玩，开局仍只有第一波三血地精")
	ui.deployment.place(Vector2i(3,2))
	await ui.deployment.finish()
	check(phase.reinforcements.pending == {second:"goblin_raider"}, "第一回合预告第二波的精确格子与兵种")
	await phase.end_turn()
	var born: Array = ui.roster.records.values().filter(func(data): return data.spawn_cell == second and data.kind == "goblin")
	check(born.size() == 1 and born[0].health == 3 and born[0].max_health == 3, "不堵洞，第二波在指定格满三血出土")
	check(phase.reinforcements.pending == {added:"goblin_archer"}, "第二回合只预告自己摆好的第三波")
	await phase.reinforcements.emerge()
	var live: Node2D = ui.roster.unit_at(added)
	check(live != null and ui.roster.records[live].template == "goblin_archer" and ui.roster.records[live].health == 2, "第三波在所选格钻出，保留编辑属性")
	await frames()
	await click(editor.return_to_editor_button.get_global_rect().get_center())
	await frames()
	check(editor.active_wave == 3 and editor.interaction.roster.unit_at(added) == archer, "返回编辑保留当前波和草稿")
	await choose(1)
	panel.clear_scene()
	panel.turn_limit_spin.value = 1
	editor.view.get_child(0).state.set_cell(Vector2i(0,0), {"collector":true})
	editor.playtest()
	check(editor.playtest_scene != null and editor.playtest_scene.get_node("AttackInteraction").goblin_phase._goblins().is_empty(), "作者指定的单回合空开场不会被自动补怪")
	editor.stop_playtest()
	await second_level_duration()
	editor.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Editor wave layout failures=", failures)
	quit(1 if failures else 0)
