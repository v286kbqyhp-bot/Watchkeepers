extends SceneTree
## 通过关卡编辑器改一份第二关副本，再从营地验证同一份文件的实际账单。
const Editor := preload("res://level_editor/level_editor.tscn")
const Camp := preload("res://camp/camp_scene.tscn")
const Second := preload("res://levels/first_island/02.tres")
const Files := preload("res://level_editor/level_files.gd")
const Economy := preload("res://economy/prototype.tres")
var stage := SubViewport.new()
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func frames(count := 5) -> void:
	for i in count: await process_frame

func wait_for_input() -> void:
	for i in 180:
		if not stage.is_input_disabled(): return
		RenderingServer.force_draw(false)
		await process_frame
	check(false, "转场结束后恢复编辑器输入")

func click(control: Control) -> void:
	await wait_for_input()
	var point := control.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = point
	stage.push_input(motion, true)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.pressed = pressed
		stage.push_input(event, true)
		await frames()

func enter_amount(spin: SpinBox, amount: int) -> void:
	var field := spin.get_line_edit()
	await click(field)
	field.select_all()
	for digit in str(amount):
		for pressed in [true, false]:
			var event := InputEventKey.new()
			event.keycode = digit.unicode_at(0) as Key
			event.unicode = digit.unicode_at(0)
			event.pressed = pressed
			stage.push_input(event, true)

func check_camp(level: Resource, amount: int, protect_collectors: bool) -> void:
	var camp = Camp.instantiate()
	camp.expedition_level = level.duplicate(true)
	if protect_collectors:
		camp.expedition_level.turn_limit = 1
		camp.expedition_level.auto_fill_opening = false
		camp.expedition_level.units.clear()
		camp.expedition_level.reinforcement_waves.clear()
	camp.dust_balance_g = 16
	stage.add_child(camp)
	check(camp.tax_value.text == "%d g" % amount, "营地显示目的地税额")
	camp.open_forge()
	check(camp.forge_state.next_tax_g() == amount, "锻造显示本关税额")
	check(camp.forge_state.would_trigger_low_reserve_warning(4) == Economy.needs_warning(12, amount, false), "消费提示按本关税额计算")
	camp.close_subscene()
	camp.dust_balance_g = 0
	check(camp.attempt_depart() == OK, "正式出征加载编辑器保存的关卡")
	var ui = camp.active_subscene.get_node("AttackInteraction")
	check(ui.harvest_projection().tax == amount, "实战采集预估读取本关税额")
	check(ui.deployment.place(ui.host.view.get_child(0).deployment.valid_cells[0]), "开场部署艾琳")
	await ui.deployment.finish()
	var deployed: int = ui.goblin_phase.initial_collectors.size()
	if protect_collectors:
		await ui.goblin_phase.end_turn()
	else:
		for cell: Vector2i in ui.goblin_phase.initial_collectors:
			ui.combat.resolve("weapon_bow", cell + Vector2i.UP, cell, 1)
	var sheet = ui.turn_hud.result_panel
	for i in 900:
		if sheet.visible and not sheet.running: break
		await process_frame
	var receipt: Dictionary = camp._battle_receipt
	check(receipt.get("tax", -1) == amount, "正式账单使用编辑值")
	if protect_collectors:
		check(deployed > 0 and receipt.get("outcome") == &"victory" and receipt.get("harvest") == 2 * deployed, "全保胜利每台采集器实际入账两克")
	if sheet.visible and not receipt.is_empty():
		check(sheet.get_node("%Entries").get_child(2).target == -amount, "国王税收行列出实际扣额")
		var balance := Economy.net_crystals(receipt)
		camp.close_subscene()
		check(camp.dust_balance_g == maxi(0, balance) and camp.unpaid_tax_g == maxi(0, -balance), "实收和欠税与账单相符")
	else:
		check(false, "本场正常结算")
	camp.free()
	await frames()

func run() -> void:
	stage.size = Vector2i(1280, 720)
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	stage.notify_mouse_entered()
	var path := "user://level-tax-%d.tres" % OS.get_process_id()
	var draft := Second.duplicate(true)
	draft.tax_override_g = -1
	var growing := Economy.duplicate()
	growing.tax_base_g = 10
	growing.tax_growth = 1.2
	check(draft.tax_g(growing) == 12, "未配置的旧关使用阶段成长税额")
	check(Files.write(draft, path).is_empty(), "创建独立测试副本")
	var editor = Editor.instantiate()
	stage.add_child(editor)
	check(editor.load_level_file(path), "编辑器打开第二关副本")
	await frames()
	var panel = editor.editor_panel
	check(panel.tax_spin.value == Economy.tax_g(2) and editor.capture_level().tax_override_g == -1, "编辑器显示默认税额，打开草稿保留继承")
	check(panel.tax_spin.is_visible_in_tree() and panel.tax_spin.global_position.y > panel.turn_limit_spin.global_position.y and panel.tax_spin.global_position.y < panel.wave_picker.global_position.y, "税收位于总回合数和出怪波次之间")
	for amount: int in [17, 0]:
		await enter_amount(panel.tax_spin, amount)
		await click(editor.playtest_button)
		var ui = editor.playtest_scene.get_node("AttackInteraction")
		var label := "−%d" % amount if amount > 0 else "0"
		var forecast: Dictionary = ui.harvest_projection()
		check(forecast.tax == amount and ui.turn_hud.tax_label.text == label, "未保存的编辑值立即用于试玩和收支明细")
		check(forecast.harvest == 2 * forecast.surviving and forecast.capacity == 2 * forecast.deployed, "试玩预估按每台完好采集器两克计算")
		await wait_for_input()
		editor.stop_playtest()
		await wait_for_input()
		for action: Button in editor.playtest_button.get_parent().get_children():
			if action.text == "保存": await click(action)
		check(editor.load_level_file(path), "重新打开已保存的副本")
		await frames()
		panel = editor.editor_panel
		check(panel.tax_spin.value == amount and editor.level.tax_override_g == amount, "已保存的税额回显")
		await check_camp(Files.read(path).level, amount, amount == 0)
	editor.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Level tax failures=", failures)
	quit(1 if failures else 0)
