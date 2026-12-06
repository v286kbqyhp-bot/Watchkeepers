extends "res://../tests/battle/harvest_guide_test.gd"
## 回合引导与两条连续阅读：同一次点击只推进一步，最后一条结束后实际可推进战斗。
var completed: Array[String] = []
var finished_count := 0

func _initialize() -> void:
	test_name = "Battle guide sequence"
	review_lessons.assign(["round"])
	review_title = "守望者 · 回合引导审阅"
	review_name = "round-review-1280"
	if "--sequence" in OS.get_cmdline_user_args():
		review_lessons.assign(["harvest", "round"])
		review_title = "守望者 · 新手引导审阅"
		review_name = "sequence-review-1280"
	capture_dir = OS.get_environment("BATTLE_GUIDE_CAPTURE_DIR")
	super._initialize()

func verify_guide(dimensions: Vector2i) -> void:
	stage.size = dimensions
	await frames(10)
	completed.clear()
	finished_count = 0
	var before_round: int = ui.goblin_phase.round_index
	var guide = ui.turn_hud.show_battle_guides(["harvest", "round"])
	guide.step_completed.connect(func(id: String): completed.append(id))
	guide.finished.connect(func(): finished_count += 1)
	await frames(10)
	check(guide.current_id() == "harvest" and paused, "连续引导从水晶收支开始")
	var same_layer: int = guide.get_instance_id()
	var point: Vector2 = guide.continue_label.get_global_rect().get_center()
	mouse(point, true)
	await frames(5)
	check(guide.current_id() == "harvest" and completed.is_empty(), "按住不会提前跳到下一条")
	mouse(point, false)
	await frames(8)
	check(is_instance_valid(guide) and guide.get_instance_id() == same_layer and guide.current_id() == "round" and paused, "松开切换到回合说明，全程保持同一个暂停层")
	check(completed == ["harvest"] and finished_count == 0 and not ui.turn_hud.budget.popup.visible and ui.turn_hud.round_popup.visible, "只完成一条，并切换到原回合浮框")
	mouse(point, false)
	await frames(5)
	check(guide.current_id() == "round" and paused, "重复松开事件不会连跳两条")
	check(guide.body.text.contains("第 %d 回合结束" % ui.goblin_phase.turn_limit), "说明读取当前关卡总回合数")
	var pixels := await picture("round-%d" % dimensions.x)
	var screen := Rect2(Vector2.ZERO, Vector2(dimensions))
	var sheet: Rect2 = guide.paper.get_global_rect()
	check(screen.encloses(sheet) and not sheet.intersects(guide.bar_rect) and not sheet.intersects(guide.detail_rect), "回合说明在窗口内，且不遮挡原回合牌和明细")
	check(sheet.encloses(guide.body.get_global_rect()) and sheet.encloses(guide.continue_label.get_global_rect()), "回合正文与继续提示完整落在纸内")
	check(pixels.get_pixel(8, dimensions.y - 10).s < 0.02, "回合引导外部依然压灰")
	var target := Vector2i(ui.turn_hud.round_label.get_global_rect().get_center())
	check(guide.bar_rect.has_point(Vector2(target)), "高亮框跟随真实回合牌")
	await click(ui.end_turn_button.get_global_rect().get_center())
	check(not is_instance_valid(guide) and not paused and completed == ["harvest", "round"] and finished_count == 1, "最后一条只结束一次并解除暂停")
	check(ui.goblin_phase.round_index == before_round and not ui.turn_hud.round_popup.visible, "读完的点击不穿透至结束回合，原明细收起")
	if dimensions.x == 2725:
		var completed_before: int = ui.goblin_phase.completed_rounds
		await click(ui.end_turn_button.get_global_rect().get_center())
		print("Continue gameplay: phase=", ui.goblin_phase.phase, ", round=", ui.goblin_phase.round_index, ", outcome=", ui.goblin_phase.outcome, ", disabled=", ui.end_turn_button.disabled)
		await until(func(): return (ui.goblin_phase.completed_rounds > completed_before or ui.goblin_phase.is_finished()) and not ui.goblin_phase.busy and not ui.goblin_phase.advancing, "引导结束后的下一次真实点击可推进战斗")
		check((ui.goblin_phase.phase == "telegraph" or ui.goblin_phase.is_finished()) and not paused, "敌人行动后正常进入下一轮或实际战果结算")
	verified_sizes += 1
