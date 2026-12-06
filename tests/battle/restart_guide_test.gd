extends "res://../tests/battle/undo_guide_test.gd"
## 复用原第一关真实移动预览，检查 R 和按钮都重建本关并恢复部署、角色与地形。
var opening_health := 0
var restart_presses := 0

func _initialize() -> void:
	super._initialize()
	review_lessons.assign(["restart"])
	review_title = "守望者 · 重置本关引导审阅"
	review_name = "restart-review-1280"
	test_name = "Restart guide"
	capture_dir = OS.get_environment("RESTART_GUIDE_CAPTURE_DIR")

func verify_restart_layout(guide: CanvasLayer, name: String) -> void:
	var button: Rect2 = ui.restart_button.get_global_rect()
	var sheet: Rect2 = guide.paper.get_global_rect()
	check(guide.current_id() == "restart" and paused, "重置引导暂停在原战场")
	check(not ui.restart_button.disabled and guide.bar_rect.encloses(button), "高亮跟随原重置按钮")
	check(stage.get_visible_rect().encloses(sheet) and not sheet.intersects(guide.bar_rect), "纸面不超出窗口、不遮挡重置按钮")
	check(sheet.encloses(guide.body.get_global_rect()) and sheet.encloses(guide.continue_label.get_global_rect()), "正文及继续提示完整可读")
	check(guide.paper.scale.is_equal_approx(ui.hud_canvas.scale), "纸面随 HUD 缩放")
	var pixels := await picture(name)
	check(pixels.get_pixel(8,8).s < 0.02, "非目标区域压灰")
	var red := 0
	for weight in [0.3,0.5,0.7]:
		var point: Vector2 = guide.marks.arrow_start.lerp(guide.marks.arrow_end, weight)
		var color := pixels.get_pixelv(Vector2i(point))
		if color.r > 0.7 and color.g < 0.4 and color.b < 0.4: red += 1
	check(red > 0, "红色直箭头指向原重置按钮")
	verified_sizes += 1

func verify_rebuilt(host: Control, previous_ui: int, previous_view: int) -> void:
	await until(func(): return host.get_node("AttackInteraction").get_instance_id() != previous_ui, "重置重建实际战斗控件")
	ui = host.get_node("AttackInteraction")
	await frames(10)
	check(host.view.get_instance_id() != previous_view and ui.is_deploying() and ui.goblin_phase.round_index == 0, "回到本关部署阶段并归零回合进度")
	check(ui.turn_history.steps.is_empty() and ui.undo_move_button.disabled and not paused, "清除本场行动记录且无残留暂停")
	check(host.view.get_child(0).state.cells == host.level.create_board().cells, "本关地形完全恢复关卡原始数据")
	check(ui.deployment.units.size() == host.level.enabled_party().size(), "保留本关原出战阵容")
	for unit: Node2D in ui.deployment.units:
		check(not ui.roster.records[unit].deployed and ui.roster.records[unit].health == opening_health, "角色恢复开局生命值并等待重新部署")
	check(not stage.has_meta(&"spotlight_guide"), "旧引导层已清理")

func begin_again() -> bool:
	for unit: Node2D in ui.deployment.units:
		ui.deployment.select(unit)
		var placed := false
		for y in Board.SIDE:
			for x in Board.SIDE:
				var cell := Vector2i(x,y)
				if not placed and ui.deployment.legal(cell, unit): placed = ui.deployment.place(cell)
		if not placed:
			check(false, "重置后仍可合法重新部署")
			return false
	# 正常按下、按住、松开原传送按钮，验证重置后可继续玩。
	await frames(5)
	await click(ui.end_turn_button.get_global_rect().get_center())
	if not await until(func(): return ui.goblin_phase.phase == "telegraph" and not ui.goblin_phase.busy and not ui.goblin_phase.advancing, "重置后正常传送和敌方预告完成"): return false
	hero = ui.actor
	original_cell = Board.from_world(hero.position)
	return true

func verify_after_review() -> void:
	var host: Control = ui.host
	var previous_ui: int = ui.get_instance_id()
	var previous_view: int = host.view.get_instance_id()
	opening_health = ui.roster.records[hero].health
	ui.restart_button.pressed.connect(func(): restart_presses += 1)
	var guide = stage.get_meta(&"spotlight_guide")
	for dimensions in [Vector2i(1280,720),Vector2i(800,600),Vector2i(640,360),Vector2i(1440,810)]:
		await resize_review_window(dimensions)
		await verify_restart_layout(guide, "restart-%d" % dimensions.x)
	check(verified_sizes == 4, "四种窗口均完成重置引导检查")
	await key(KEY_R)
	check(is_instance_valid(guide) and paused and ui.get_instance_id() == previous_ui, "引导期间 R 不穿透重置")
	await click(ui.restart_button.get_global_rect().get_center())
	check(not is_instance_valid(guide) and not paused and restart_presses == 0 and ui.get_instance_id() == previous_ui, "点击按钮所在位置只继续引导，不执行底层重置")
	# 仅自动检查加入可恢复的受伤与地形损伤，审阅模式保留原关卡的真实移动状态。
	ui.roster.edit(hero, "health", maxi(1, opening_health - 1))
	var board = host.view.get_child(0).state
	for cell: Vector2i in board.cells:
		if board.terrain_kind(cell) == "rock":
			ui.combat._hurt_terrain(cell, 1, board)
			break
	await key(KEY_R)
	await verify_rebuilt(host, previous_ui, previous_view)
	await picture("after-R-deployment")
	if not await begin_again():
		quit(maxi(1,failures))
		return
	if not await make_move():
		quit(maxi(1,failures))
		return
	await resize_review_window(Vector2i(640,360))
	guide = ui.turn_hud.show_battle_guides(["restart", "round"])
	await frames(8)
	await click(Vector2(250,50))
	check(guide.current_id() == "round" and paused, "纸外点击可进入下一条讲解")
	await click(guide.paper.get_global_rect().get_center())
	check(not is_instance_valid(guide) and not paused, "读完队列正常恢复游戏")
	previous_ui = ui.get_instance_id()
	previous_view = host.view.get_instance_id()
	ui.restart_button.pressed.connect(func(): restart_presses += 1)
	await click(ui.restart_button.get_global_rect().get_center())
	await verify_rebuilt(host, previous_ui, previous_view)
	check(restart_presses == 1, "紧凑窗口真实按钮点击恰好重置一次")
	await picture("after-button-deployment-640")
	await resize_review_window(Vector2i(1280,720))
	if not await begin_again():
		quit(maxi(1,failures))
		return
	var completed_before: int = ui.goblin_phase.completed_rounds
	await click(ui.end_turn_button.get_global_rect().get_center())
	await until(func(): return (ui.goblin_phase.completed_rounds > completed_before or ui.goblin_phase.is_finished()) and not ui.goblin_phase.busy and not ui.goblin_phase.advancing, "两次重置后仍可结束回合继续战斗")
	host.queue_free()
	await frames(10)
	print(test_name, " failures=", failures)
	quit(failures)
