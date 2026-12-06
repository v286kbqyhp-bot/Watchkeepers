extends "res://../tests/battle/harvest_guide_test.gd"
## 原第一关先实际移动一次；窗口输入检查继续、按钮／Z 撤回和回合边界。
var live_review := "--review" in OS.get_cmdline_user_args()
var hero: Node2D
var original_cell := Vector2i.ZERO
var moved_cell := Vector2i.ZERO
var button_presses := 0

func _initialize() -> void:
	review = true
	review_lessons.assign(["undo"])
	review_title = "守望者 · 撤回行动引导审阅"
	review_name = "undo-review-1280"
	test_name = "Undo guide"
	capture_dir = OS.get_environment("UNDO_GUIDE_CAPTURE_DIR")
	super._initialize()

func prepare_review() -> bool:
	root.grab_focus()
	await frames(3)
	hero = ui.actor
	original_cell = Board.from_world(hero.position)
	return await make_move()

func make_move() -> bool:
	if not ui.selected:
		# 与现有撤回实机测试一致，点击角色实际站立的格心。
		await click(ui._screen_point(hero.position))
	if not ui.selected:
		check(false, "通过真实窗口点击选择首关角色")
		return false
	var destination := Vector2i(-1,-1)
	for cell: Vector2i in ui.reachable:
		var point: Vector2 = ui._screen_point(Board.to_world(cell))
		if ui._ball_at(point) < 0 and ui._over_board(point) and ui._hover_target_at(point).get("kind") == "cell":
			destination = cell
			break
	if not Board.inside(destination):
		check(false, "原第一关存在可点击的合法移动格")
		return false
	await click(ui._screen_point(Board.to_world(destination)))
	if not await until(func(): return hero.anim_state != "walk", "等待真实行走动画结束"): return false
	moved_cell = destination
	var moved: bool = Board.from_world(hero.position) == destination and ui.turn_history.steps.size() == 1
	check(moved and ui.can_undo_last_action() and not ui.undo_move_button.disabled, "正常移动后原撤回按钮可用")
	return moved

func verify_undo_layout(guide: CanvasLayer, name: String) -> void:
	var button: Rect2 = ui.undo_move_button.get_global_rect()
	var sheet: Rect2 = guide.paper.get_global_rect()
	check(guide.current_id() == "undo" and paused, "撤回引导暂停在真实已移动状态")
	check(not ui.undo_move_button.disabled and guide.bar_rect.encloses(button), "原撤回按钮保持可用并被框选")
	check(stage.get_visible_rect().encloses(sheet) and not sheet.intersects(guide.bar_rect), "纸面在窗口内且不挡撤回按钮")
	check(sheet.encloses(guide.body.get_global_rect()) and sheet.encloses(guide.continue_label.get_global_rect()), "说明文字及继续提示完整")
	check(guide.paper.scale.is_equal_approx(ui.hud_canvas.scale), "说明随原 HUD 缩放")
	var foot: Vector2 = ui._screen_point(ui._unit_foot_position(hero))
	check(ui.action_arc.position.distance_to(foot) < 120 * ui.hud_canvas.scale.x, "暂停缩放时原操作圆钮仍在角色脚边")
	for unit: Node2D in ui.roster.records:
		var row: Node2D = ui.roster.records[unit].row
		var head: Vector2 = ui._screen_point(unit.get_ui_head_position() + Vector2(0,-11))
		check(row.position.distance_to(head) < 1.0, "暂停缩放时血条仍跟随实际角色")
	var pixels := await picture(name)
	check(pixels.get_pixel(8,8).s < 0.02, "其余画面压灰")
	var red := 0
	for weight in [0.3,0.5,0.7]:
		var point: Vector2 = guide.marks.arrow_start.lerp(guide.marks.arrow_end, weight)
		var color := pixels.get_pixelv(Vector2i(point))
		if color.r > 0.7 and color.g < 0.4 and color.b < 0.4: red += 1
	check(red > 0, "原红色直箭头指向撤回按钮")
	verified_sizes += 1

func check_restored(message: String) -> void:
	check(Board.from_world(hero.position) == original_cell and ui.turn_history.steps.is_empty()
		and ui.roster.records[hero].moves_left == 1 and ui.undo_move_button.disabled, message)

func run() -> void:
	await super.run()
	if live_review or failures > 0: return
	await verify_after_review()

func verify_after_review() -> void:
	ui.undo_move_button.pressed.connect(func(): button_presses += 1)
	var guide = stage.get_meta(&"spotlight_guide")
	var round_before: int = ui.goblin_phase.round_index
	for dimensions in [Vector2i(1280,720),Vector2i(800,600),Vector2i(640,360),Vector2i(1440,810)]:
		await resize_review_window(dimensions)
		await verify_undo_layout(guide, "undo-%d" % dimensions.x)
	check(verified_sizes == 4, "四个窗口均完成检查")
	# 阅读时 Z 不执行撤回；点击按钮所在位置只结束说明。
	await key(KEY_Z)
	check(is_instance_valid(guide) and paused and Board.from_world(hero.position) == moved_cell and ui.turn_history.steps.size() == 1, "阅读中 Z 不穿透撤回")
	await click(ui.undo_move_button.get_global_rect().get_center())
	check(not is_instance_valid(guide) and not paused and button_presses == 0 and ui.turn_history.steps.size() == 1, "继续点击不穿透到撤回")
	await key(KEY_Z)
	check_restored("读完后 Z 实际还原移动、移动机会与按钮状态")
	for dimensions in [Vector2i(640,360),Vector2i(1280,720)]:
		await resize_review_window(dimensions)
		if not await make_move():
			quit(maxi(1,failures))
			return
		await click(ui.undo_move_button.get_global_rect().get_center())
		check_restored("缩放后按钮实际撤回移动 %d" % dimensions.x)
	check(button_presses == 2, "两次撤回按钮点击各响应一次")
	await picture("after-undo-1280")
	if not await make_move():
		quit(maxi(1,failures))
		return
	guide = ui.turn_hud.show_battle_guides(["undo", "round"])
	await frames(8)
	await click(Vector2(500,160))
	check(guide.current_id() == "round" and paused, "纸外点击继续下一条讲解")
	await click(guide.paper.get_global_rect().get_center())
	check(not is_instance_valid(guide) and not paused and ui.goblin_phase.round_index == round_before, "队列最后一条读完正常恢复游戏")
	var completed_before: int = ui.goblin_phase.completed_rounds
	await click(ui.end_turn_button.get_global_rect().get_center())
	await until(func(): return (ui.goblin_phase.completed_rounds > completed_before or ui.goblin_phase.is_finished()) and not ui.goblin_phase.busy and not ui.goblin_phase.advancing, "结束回合实际继续战斗")
	await key(KEY_Z)
	check(ui.turn_history.steps.is_empty() and ui.undo_move_button.disabled, "结束回合后不能撤回上一回合的行动")
	ui.host.queue_free()
	await frames(10)
	print(test_name, " failures=", failures)
	quit(failures)
