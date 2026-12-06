extends SceneTree
## 原第一关与原 HUD 的单条引导审阅；--review 留在真实窗口，不触碰战役存档。
const Battle := preload("res://battle/battle_scene.tscn")
const First := preload("res://levels/first_island/01.tres")
const Board := preload("res://battle/board/board_state.gd")
var stage: Viewport = SubViewport.new()
var failures := 0
var ui: Control
var capture_dir := OS.get_environment("HARVEST_GUIDE_CAPTURE_DIR")
var review := "--review" in OS.get_cmdline_user_args()
var review_lessons: Array[String] = ["harvest"]
var review_title := "守望者 · 水晶收支引导审阅"
var review_name := "review-1280"
var verified_sizes := 0
var test_name := "Harvest guide"

func _initialize() -> void: run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func frames(count := 5) -> void:
	for i in count: await process_frame

func until(condition: Callable, message: String) -> bool:
	for i in 900:
		if condition.call(): return true
		await process_frame
	check(false, message)
	return false

func picture(name: String) -> Image:
	await frames(3)
	await RenderingServer.frame_post_draw
	var pixels := stage.get_texture().get_image()
	if not capture_dir.is_empty():
		DirAccess.make_dir_recursive_absolute(capture_dir)
		check(pixels.save_png(capture_dir.path_join(name + ".png")) == OK, "保存 " + name)
	return pixels

func mouse(point: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	event.position = point
	event.global_position = point
	event.pressed = pressed
	stage.push_input(event, true)

func key(code: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = pressed
		stage.push_input(event, true)
		await frames(2)

func click(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	stage.push_input(motion, true)
	await frames(2)
	mouse(point, true)
	await frames(5)
	mouse(point, false)
	await frames(4)

func prepare_review() -> bool:
	return true

func review_level() -> Resource:
	return First

func resize_review_window(dimensions: Vector2i) -> void:
	root.size = dimensions
	root.grab_focus()
	# 与标题窗口测试相同：macOS 窗口事件按墙钟推进，固定帧率不能代表已完成缩放。
	var since := Time.get_ticks_msec()
	var stable := since
	while Time.get_ticks_msec() - since < 3500:
		await process_frame
		if root.size != dimensions or not root.has_focus():
			stable = Time.get_ticks_msec()
		elif Time.get_ticks_msec() - stable >= 700:
			return
	check(false, "原生窗口缩放和焦点尚未稳定：%s" % dimensions)

func check_pixels(before: Image, after: Image, rect: Rect2) -> void:
	var area := Rect2i(rect.grow(-7))
	var compared := 0
	var unchanged := 0
	for y in range(area.position.y, area.end.y, 3):
		for x in range(area.position.x, area.end.x, 3):
			compared += 1
			if before.get_pixel(x, y).is_equal_approx(after.get_pixel(x, y)): unchanged += 1
	check(compared > 100 and unchanged >= compared * 0.99, "框内原收支条和原明细保留真实像素 %s (%d/%d)" % [rect, unchanged, compared])

func verify_guide(dimensions: Vector2i) -> void:
	stage.size = dimensions
	await frames(10)
	# 与现有 HUD 像素测试相同：固定真实战场的当前帧，避免 TIME shader 和预告动画干扰对照。
	var live_texture: Texture2D = ui.host.display.texture
	ui.host.display.texture = ImageTexture.create_from_image(ui.host.view.get_texture().get_image())
	ui.set_process(false)
	ui.turn_hud.budget.popup.show()
	var before := await picture("before-%d" % dimensions.x)
	ui.turn_hud.budget.popup.hide()
	var round_before: int = ui.goblin_phase.round_index
	var scene_id: int = ui.host.get_instance_id()
	var guide = ui.turn_hud.show_harvest_guide()
	await frames(10)
	check(paused and guide.paper.is_visible_in_tree() and ui.turn_hud.budget.popup.visible, "引导暂停战场并展开原浮框")
	var after := await picture("guide-%d" % dimensions.x)
	check_pixels(before, after, guide.bar_rect)
	check_pixels(before, after, guide.detail_rect)
	var screen := Rect2(Vector2.ZERO, Vector2(dimensions))
	var sheet: Rect2 = guide.paper.get_global_rect()
	check(screen.encloses(sheet) and not sheet.intersects(guide.bar_rect) and not sheet.intersects(guide.detail_rect), "纸面适配窗口且不挡高亮目标")
	check(sheet.encloses(guide.body.get_global_rect()) and sheet.encloses(guide.continue_label.get_global_rect()), "正文和点击继续在纸内")
	var gray := after.get_pixelv(Vector2i(8, dimensions.y - 10))
	check(gray.s < 0.02, "目标以外的战场 HUD 实际压灰")
	var reds := 0
	for y in range(dimensions.y):
		for x in range(dimensions.x):
			var color := after.get_pixel(x, y)
			if color.r > 0.7 and color.g < 0.4 and color.b < 0.4 and not guide.bar_rect.has_point(Vector2(x,y)) and not guide.detail_rect.has_point(Vector2(x,y)): reds += 1
	check(reds > 30, "实机显示原红色直箭头")
	ui.host.display.texture = live_texture
	ui.set_process(true)
	for code in [KEY_R, KEY_Z, KEY_ESCAPE, KEY_TAB]: await key(code)
	check(is_instance_valid(guide) and paused and ui.host.get_instance_id() == scene_id and ui.goblin_phase.round_index == round_before and not ui.turn_hud.settings_overlay.visible, "引导期间快捷键不触发重置、撤回、设置或回合推进")
	mouse(ui.end_turn_button.get_global_rect().get_center(), true)
	await frames(5)
	check(is_instance_valid(guide) and paused, "按住鼠标不提前关闭")
	mouse(ui.end_turn_button.get_global_rect().get_center(), false)
	await frames(10)
	check(not is_instance_valid(guide) and not paused and not ui.turn_hud.budget.popup.visible and ui.goblin_phase.round_index == round_before, "松开只完成本条引导，不穿透到结束回合")
	ui.turn_hud.settings_button.grab_focus()
	guide = ui.turn_hud.show_harvest_guide()
	await frames()
	guide.queue_free()
	await frames()
	check(not paused and not stage.has_meta(&"spotlight_guide") and ui.turn_hud.settings_button.has_focus(), "异常移除恢复暂停和原键盘焦点")
	verified_sizes += 1

func run() -> void:
	root.title = review_title
	root.content_scale_size = Vector2i.ZERO
	root.size = Vector2i(1280, 720)
	if review:
		# 审阅与正式游戏一致，直接挂到窗口。暂停时不能依赖会一并暂停的
		# SubViewportContainer 转发真实鼠标，否则注入子视口的测试会掩盖失效。
		stage.free()
		stage = root
	else:
		stage.size = root.size
		stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(stage)
		var image := TextureRect.new()
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		image.texture = stage.get_texture()
		root.add_child(image)
	var battle := Battle.instantiate()
	battle.level = review_level()
	stage.add_child(battle)
	if stage is SubViewport: stage.notify_mouse_entered()
	await frames(15)
	ui = battle.get_node("AttackInteraction")
	for unit in ui.deployment.units:
		ui.deployment.select(unit)
		var placed := false
		for y in Board.SIDE:
			for x in Board.SIDE:
				var cell := Vector2i(x,y)
				if not placed and ui.deployment.legal(cell, unit): placed = ui.deployment.place(cell)
		check(placed, "在原关卡合法格部署角色")
	ui.deployment.finish()
	if not await until(func(): return ui.goblin_phase.phase == "telegraph" and not ui.goblin_phase.busy and not ui.goblin_phase.advancing, "等待原开场光束和敌方预告结束"):
		quit(failures)
		return
	await frames(15)
	if not review:
		for dimensions in [Vector2i(1280,720), Vector2i(800,600), Vector2i(640,360), Vector2i(2725,1533)]:
			await verify_guide(dimensions)
		check(verified_sizes == 4, "四个视口的全部验证流程均执行完成")
		stage.size = Vector2i(1280,720)
		await frames(10)
		await click(ui.turn_hud.settings_button.get_global_rect().get_center())
		check(ui.turn_hud.settings_overlay.visible, "退出引导后真实设置按钮恢复可点击")
		ui.turn_hud.close_settings()
		battle.queue_free()
		await frames(10)
		print(test_name, " failures=", failures)
		quit(failures)
		return
	root.move_to_center()
	var review_ready: bool = await prepare_review()
	if not review_ready:
		quit(maxi(1, failures))
		return
	var guide = ui.turn_hud.show_battle_guides(review_lessons)
	guide.step_completed.connect(func(id: String): print("Guide step completed: ", id))
	guide.finished.connect(func(): print("Guide finished; gameplay resumed"))
	await frames(10)
	await picture(review_name)
	root.grab_focus()
	DisplayServer.window_move_to_foreground()
	await frames(2)
	var review_window_focused: bool = DisplayServer.window_is_focused(root.get_window_id())
	print("Review window focused=", review_window_focused)
	print(test_name, " review ready")
