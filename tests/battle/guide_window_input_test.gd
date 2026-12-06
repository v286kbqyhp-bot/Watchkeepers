extends "res://../tests/battle/harvest_guide_test.gd"
## 输入从真实窗口进入，不能直接注入内部 SubViewport 绕过暂停时的转发。

func _initialize() -> void:
	review = true
	review_lessons.assign(["harvest", "round"])
	review_title = "守望者 · 引导窗口点击检查"
	super._initialize()

func window_click(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	root.push_input(motion, true)
	await frames(2)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.pressed = pressed
		root.push_input(event, true)
		await frames(5)

func run() -> void:
	await super.run()
	var guide = stage.get_meta(&"spotlight_guide")
	var initial_round: int = ui.goblin_phase.round_index
	# 在同一次暂停阅读中改变真实窗口大小，验证缩放后目标、纸面和点击路径。
	for dimensions in [Vector2i(800,600), Vector2i(640,360), Vector2i(1440,810), Vector2i(1280,720)]:
		root.size = dimensions
		await frames(12)
		var actual_size := root.get_visible_rect().size
		var screen := Rect2(Vector2.ZERO, actual_size)
		check(screen.encloses(guide.paper.get_global_rect()), "缩放中纸面不超出真实窗口")
		check(guide.bar_rect.encloses(ui.turn_hud.budget.get_global_rect()), "缩放中高亮跟随原收支条")
		check(guide.detail_rect.encloses(ui.turn_hud.budget.popup.get_global_rect()), "缩放中高亮跟随原明细")
		check(guide.paper.scale.is_equal_approx(ui.hud_canvas.scale), "纸面与战场 HUD 使用相同缩放倍率")
		await picture("window-resize-%d" % dimensions.x)
	await window_click(Vector2(640, 600))
	check(is_instance_valid(guide) and guide.current_id() == "round", "真实窗口纸外点击可进入下一条")
	await window_click(guide.paper.get_global_rect().get_center())
	check(not is_instance_valid(guide) and not paused, "真实窗口纸面正文点击可结束引导并恢复游戏")
	check(ui.goblin_phase.round_index == initial_round, "继续点击不穿透至游戏")
	# 高亮区域、空白角落、底部游戏按钮上都同样可以继续。
	for target in ["highlight", "corner", "button"]:
		guide = ui.turn_hud.show_battle_guides(["harvest"])
		await frames(5)
		var point: Vector2 = guide.bar_rect.get_center()
		if target == "corner": point = Vector2(8, root.size.y - 8)
		if target == "button": point = ui.end_turn_button.get_global_rect().get_center()
		await window_click(point)
		check(not is_instance_valid(guide) and not paused and ui.goblin_phase.round_index == initial_round, "任意位置继续且不穿透：" + target)
	var completed_before: int = ui.goblin_phase.completed_rounds
	await window_click(ui.end_turn_button.get_global_rect().get_center())
	await until(func(): return (ui.goblin_phase.completed_rounds > completed_before or ui.goblin_phase.is_finished()) and not ui.goblin_phase.busy and not ui.goblin_phase.advancing, "真实窗口结束回合可以继续正常游戏")
	check(not paused, "继续游戏后没有残留暂停")
	await picture("window-game-resumed")
	ui.host.queue_free()
	await frames(10)
	print("Guide window input failures=", failures)
	quit(failures)
