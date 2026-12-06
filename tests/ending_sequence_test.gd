extends SceneTree
## 用隔离存档注入胜败终态，验证实际撤离、结算、保存与漫画 GUI 导航。
const Game = preload("res://title/title_screen.gd")
const Save = preload("res://title/camp_checkpoint.gd")
const Sequence = preload("res://title/comic_sequence.gd")
const Fade = preload("res://art/ui/screen_fade.gd")
var game: Game
var failures := 0
var checks := 0
var scratch := OS.get_temp_dir().path_join("watchkeepers-ending-%d" % OS.get_process_id())
var out := "res://../docs/reviews/ending-comic-20261206"

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	print("CHECK ", checks, " ", ok, " ", label)
	if not ok:
		failures += 1
		push_error(label)

func frames(count := 5) -> void:
	for i in count: await process_frame

func ready_screen() -> void:
	await frames()
	var deadline := Time.get_ticks_msec() + 5000
	while Fade.is_active(game) and Time.get_ticks_msec() < deadline:
		RenderingServer.force_draw(false)
		await process_frame
	check(not Fade.is_active(game), "转场正常结束")

func click(control: Control) -> void:
	var point := control.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = point
	root.push_input(motion, true)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)
		await frames(5)

func shot(name_: String) -> void:
	await frames()
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path(out.path_join(name_ + ".png")))

func start_battle(index: int, custom := false) -> Control:
	print("START ", index, " custom=", custom)
	var data: Dictionary = game._initial_camp.duplicate(true)
	data.island_index = index
	data.camp.dust_balance_g = 100
	data.camp.camp_stage = index + 1
	data.camp.tutorial_enabled = false
	game.expedition_level = Game.IslandCampaign.LEVELS[index].duplicate(true) if custom else null
	game._enter_camp(data)
	await ready_screen()
	var departure := game.attempt_depart()
	check(departure == OK, "正式出征/自定义关卡可进入 code=%d" % departure)
	await ready_screen()
	var ui: Control = game.active_subscene.get_node("AttackInteraction")
	var cells: Array = ui.host.view.get_child(0).deployment.valid_cells
	check(ui.deployment.place(cells[0]), "部署艾琳")
	await ui.deployment.finish()
	return ui

func finish_battle(ui: Control, outcome: StringName) -> void:
	ui.goblin_phase._finish_battle(outcome, "结局流程测试")
	var until := Time.get_ticks_msec() + 15000
	while Time.get_ticks_msec() < until:
		if game.title_menu.playing_ending: break
		if ui.turn_hud.result_panel.visible and not ui.turn_hud.result_panel.running: break
		await process_frame
	check(Time.get_ticks_msec() < until, "撤离和结算按实际时间线完成")
	await ready_screen()

func run() -> void:
	Engine.max_fps = 60
	if OS.has_environment("ENDING_CAPTURE_DIR"): out = OS.get_environment("ENDING_CAPTURE_DIR")
	DirAccess.make_dir_recursive_absolute(scratch)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280, 720)
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	check(game is Game, "项目正式入口使用主菜单战役宿主")
	game.checkpoint_path = scratch.path_join("camp.save")
	game.preferences_path = scratch.path_join("display.cfg")
	root.add_child(game)
	await frames(8)
	if "--check-card" in OS.get_cmdline_user_args():
		root.set_flag(Window.FLAG_NO_FOCUS, true)
		game.title_menu.begin_ending()
		await ready_screen()
		for i in 4:
			var deadline := Time.get_ticks_msec() + 5000
			while game.title_menu.poster.sequence.state != Sequence.State.READY and Time.get_ticks_msec() < deadline:
				RenderingServer.force_draw(false)
				await process_frame
			check(game.title_menu.poster.sequence.panel_index == i, "点击前停在第 %d 格" % (i + 1))
			await click(game.title_menu.poster.reader)
		await check_ending_card()
		print("Ending card checks=", checks, " failures=", failures)
		game.queue_free()
		await frames(8)
		quit(failures)
		return
	if "--review" in OS.get_cmdline_user_args():
		game.title_menu.begin_ending()
		await ready_screen()
		if "--card" in OS.get_cmdline_user_args():
			var seq: Sequence = game.title_menu.poster.sequence
			seq.page_index = seq.pages.size() - 1
			seq.panel_index = 0
			seq._show_panel()
		root.title = "守望者 · 结局漫画预览"
		root.grab_focus()
		print("Ending review ready: panel=", game.title_menu.poster.sequence.panel_index,
			" isolated save=", game.checkpoint_path)
		return
	var ui := await start_battle(0)
	await finish_battle(ui, &"victory")
	check(not game.title_menu.playing_ending and game.active_subscene != null, "非末关胜利保留正常结算")
	await click(ui._return_button)
	await ready_screen()
	check(game.campaign.index == 1 and game.ui_stage.visible, "非末关仍正常回营和推进")
	game._return_to_main_menu()
	await ready_screen()
	await click(game.title_menu.resume_game)
	await ready_screen()
	check(game.campaign.index == 1 and game.ui_stage.visible and not game.title_menu.visible, "未通关存档继续回到营地")
	ui = await start_battle(4)
	await finish_battle(ui, &"defeat")
	check(not game.title_menu.playing_ending and game.active_subscene != null, "末关失败不播放结局")
	await click(ui._return_button)
	await ready_screen()
	check(game.campaign.index == 4 and game.campaign.destination() != null, "末关失败保留重试入口")
	ui = await start_battle(4, true)
	await finish_battle(ui, &"victory")
	check(not game.title_menu.playing_ending, "自定义/试玩第五关不触发正式战役结局")
	await click(ui._return_button)
	await ready_screen()
	check(game.campaign.index == 4, "自定义关卡不推进战役")
	ui = await start_battle(4)
	await finish_battle(ui, &"victory")
	check(game.title_menu.playing_ending and game.active_subscene == null, "正式第五关结算后自动进入结局")
	check(not game.camp_world.visible and not game.ui_stage.visible, "结局期间不露出营地")
	var saved := Save.read_slot(game.checkpoint_path, game._initial_camp)
	check(not saved.is_empty() and saved.island_index == 5, "已保存第五关战果和完成进度")
	check(not game._cover_music.stream_paused and game._cover_music.playing, "结局恢复共享主菜单音乐")
	var sequence: Sequence = game.title_menu.poster.sequence
	check(sequence.pages.size() == 2 and sequence.pages[0].panels.size() == 4, "结局使用提供的四图单页和致谢页")
	for i in 4:
		await create_timer(0.4).timeout
		check(sequence.panel_index == i and sequence.page_root.get_child_count() == i + 1, "逐格出现并保留 %d" % i)
		check(sequence.lines.is_empty() and sequence.sound_count == 0, "原画无附加对白及音节")
		var panel: Control = sequence.panel_root
		var border: ColorRect = panel.get_node("PanelFrame")
		var art: Sprite2D = panel.get_node("Layer_00")
		check(border.get_index() < art.get_index() and art.position == Vector2(6, 6), "边框位于原图下层，完整保留画面")
		check(art.texture.get_size() == Vector2(1376, 768), "使用原始分辨率图片")
		await shot("panel-%d" % (i + 1))
		if i < 3: await click(game.title_menu.poster.reader)
	check(not game._settings_navigation().camp.is_valid(), "结局设置不允许返回营地")
	await click(game.title_menu._prologue_controls.get_node("PrologueSettingsButton"))
	check(game.title_menu.prologue_settings.visible, "结局齿轮打开原设置")
	game.title_menu.prologue_settings.close()
	for extent in [Vector2i(1920,1080), Vector2i(800,600), Vector2i(640,360)]:
		root.size = extent
		await frames(10)
		for panel in sequence.page_root.get_children():
			check(root.get_visible_rect().encloses(panel.get_global_rect()), "四格在窗口内 %s" % extent)
		await shot("complete-%d" % extent.x)
	root.size = Vector2i(1280,720)
	await frames(10)
	await click(game.title_menu.poster.reader)
	await check_ending_card()
	check(game.title_menu.commands.is_visible_in_tree() and not game.title_menu.playing_ending, "四格读完返回主菜单")
	check(game.active_subscene == null and not game._playing, "结局不会误开第一关")
	var completed_slot := FileAccess.get_file_as_bytes(game.checkpoint_path)
	game.queue_free()
	await frames(4)
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	game.checkpoint_path = scratch.path_join("camp.save")
	game.preferences_path = scratch.path_join("display.cfg")
	root.add_child(game)
	sequence = game.title_menu.poster.sequence
	for replay in 2:
		await ready_screen()
		await click(game.title_menu.resume_game)
		await ready_screen()
		check(game.campaign.index == Game.IslandCampaign.LEVELS.size() and game.title_menu.playing_ending
			and not game.ui_stage.visible and not game.camp_world.visible and game.active_subscene == null,
			"第 %d 次继续直接重播结局" % (replay + 1))
		check(sequence.page_index == 0 and sequence.panel_index == 0 and sequence.pages[0].panels.size() == 4, "从结局第一格开始")
		for panel_index in 4:
			for i in 180:
				if sequence.state == Sequence.State.READY: break
				await process_frame
			check(sequence.panel_index == panel_index and sequence.state == Sequence.State.READY, "重播按原顺序推进")
			await click(game.title_menu.poster.reader)
		check(game.title_menu.ending_return_button.is_visible_in_tree(), "重播后仍经过致谢页")
		await click(game.title_menu.ending_return_button)
		await ready_screen()
		check(game.title_menu.resume_game.is_visible_in_tree() and not game.title_menu.playing_ending, "返回标题继续可用")
		check(FileAccess.get_file_as_bytes(game.checkpoint_path) == completed_slot, "重播保持原通关存档与结算")
	game._new_game()
	await ready_screen()
	check(sequence.pages.size() == 2 and not game.title_menu.playing_ending, "重新新游戏恢复开场两页漫画")
	game.queue_free()
	await frames(8)
	print("Ending sequence checks=", checks, " failures=", failures)
	quit(failures)


func check_ending_card() -> void:
	await create_timer(0.4).timeout
	var seq: Sequence = game.title_menu.poster.sequence
	check(seq.page_index == 1 and seq.page_root.get_child_count() == 1, "四格之后进入独立致谢页")
	var labels: Array = seq.panel_root.get_children().filter(func(n): return n is Label)
	check(labels.size() == 1 and labels[0].text == "Thanks for playing", "致谢文案正确")
	check(game.title_menu.ending_return_button.is_visible_in_tree() and not game.title_menu.poster.reader.visible, "致谢页显示返回标题按钮，不再整页点击退出")
	check(game.title_menu.poster.portraits.visible and game.title_menu.poster.elapsed == 0.0, "致谢页复用主封面原画取景")
	check(not game.title_menu._prologue_controls.visible and not game.title_menu.poster.menu_ink.visible and not game.title_menu.poster.wordmark.visible, "致谢页没有原菜单、标题标识、返回箭头和齿轮")
	check(game.title_menu.ending_return_button is Game.TitleMenu.NavButton, "返回标题复用既有弹簧 UI 按钮")
	await click(game.title_menu.poster)
	check(game.title_menu.playing_ending, "点击空白保留致谢页")
	for extent in [Vector2i(1280,720), Vector2i(1920,1080), Vector2i(640,360)]:
		root.size = extent
		await frames(8)
		var caption: Label = game.title_menu.ending_return_ink.caption
		var physical_scale := caption.get_global_transform_with_canvas().get_scale() * root.get_stretch_transform().get_scale()
		check(physical_scale.is_equal_approx(Vector2.ONE), "返回文字按屏幕原生像素绘制 %s" % extent)
		check((caption.position + caption.size * 0.5).distance_to(game.title_menu.ending_return_ink.size * 0.5) <= 1.0 and caption.get_minimum_size().x <= game.title_menu.ending_return_ink.size.x, "缩放后文字居中且完整容纳 %s" % extent)
		check(root.get_visible_rect().encloses(game.title_menu.ending_return_button.get_global_rect()), "返回按钮在窗口内 %s" % extent)
		await shot("thanks-%d" % extent.x)
	await click(game.title_menu.ending_return_button)
	await ready_screen()
	check(game.title_menu.commands.is_visible_in_tree() and not game.title_menu.ending_return_button.visible, "实际点击返回标题，按钮随致谢页关闭")
