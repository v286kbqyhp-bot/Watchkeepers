extends "res://../tests/battle/harvest_guide_test.gd"
## 原第一关、真实 Window 输入：任意位置继续后，玩家点击原头像查看资料与动态攻击演示。
var live_review := "--review" in OS.get_cmdline_user_args()
var portrait_presses := 0

func _initialize() -> void:
	review = true
	review_lessons.assign(["portrait"])
	review_title = "守望者 · 角色资料引导审阅"
	review_name = "portrait-review-1280"
	test_name = "Portrait guide"
	capture_dir = OS.get_environment("PORTRAIT_GUIDE_CAPTURE_DIR")
	super._initialize()

func verify_portrait(guide: CanvasLayer, name: String) -> void:
	var face: Rect2 = ui.unit_tooltip.portrait_button.get_global_rect()
	var screen: Rect2 = stage.get_visible_rect()
	var sheet: Rect2 = guide.paper.get_global_rect()
	check(guide.current_id() == "portrait" and paused, "角色资料引导暂停战场")
	check(not ui.unit_tooltip.expanded and not ui.info_panel.is_visible_in_tree(), "引导保留头像入口，由玩家自行展开资料")
	check(guide.bar_rect.encloses(face), "高亮框随原头像位置和大小更新")
	check(screen.encloses(sheet) and not sheet.intersects(guide.bar_rect), "纸面完整且不挡头像")
	check(sheet.encloses(guide.body.get_global_rect()) and sheet.encloses(guide.continue_label.get_global_rect()), "正文和继续提示在纸内")
	check(guide.paper.scale.is_equal_approx(ui.hud_canvas.scale), "纸面跟随 HUD 缩放")
	check(guide.body.text.contains("移动力") and not guide.body.text.contains("移动次数"), "说明统一使用移动力")
	check(not guide.body.text.contains("经验") and guide.body.text.contains("攻击演示"), "只说明已确认的资料与攻击演示入口")
	var pixels := await picture(name)
	check(pixels.get_pixel(8, 8).s < 0.02, "其余画面压灰")
	var red := 0
	for point in [0.3, 0.5, 0.7]:
		var sample: Vector2 = guide.marks.arrow_start.lerp(guide.marks.arrow_end, point)
		var color := pixels.get_pixelv(Vector2i(sample))
		if color.r > 0.7 and color.g < 0.4 and color.b < 0.4: red += 1
	check(red > 0, "原红色直箭头指向头像")
	verified_sizes += 1

func verify_open_dossier(name: String) -> void:
	print("Dossier opening ", name, ": expanded=", ui.unit_tooltip.expanded, ", focus=", root.has_focus(), ", face=", ui.unit_tooltip.portrait_button.get_global_rect(), ", presses=", portrait_presses)
	await click(ui.unit_tooltip.portrait_button.get_global_rect().get_center())
	await frames(12)
	check(ui.unit_tooltip.expanded and ui.unit_tooltip.identity.is_visible_in_tree(), "读完后真实点击头像可展开资料")
	var unit: Node2D = ui._pinned_unit()
	var data: Dictionary = ui.roster.records[unit]
	check(ui.unit_tooltip.health.text == "%d/%d" % [data.health, data.max_health], "资料显示当前角色生命值")
	check(not ui.unit_tooltip.attributes.text.is_empty() and ui.unit_tooltip._movement.text == "%d格" % data.movement_power, "资料显示攻击力和移动力")
	check(ui.info_panel.is_visible_in_tree() and ui.info_panel.preview_content is VideoStreamPlayer, "展开原攻击实录播放器")
	var player = ui.info_panel.preview_content
	if player is VideoStreamPlayer:
		check(player.is_playing() and player.stream.resource_path.ends_with("/eirvanna-ground-staff.ogv"), "播放当前角色实际装备的法杖演示")
		var before: float = player.stream_position
		await RenderingServer.frame_post_draw
		var first_pixels: PackedByteArray = player.get_video_texture().get_image().get_data()
		await frames(20)
		check(player.stream_position > before or player.stream_position < before - 0.1, "录像时间推进，未残留引导暂停")
		var changed_pixels := false
		for i in 8:
			await frames(15)
			await RenderingServer.frame_post_draw
			if player.get_video_texture().get_image().get_data() != first_pixels:
				changed_pixels = true
				break
		check(changed_pixels, "攻击录像实际帧像素持续变化")
	var bounds: Rect2 = ui.unit_tooltip.get_global_rect()
	check(stage.get_visible_rect().encloses(bounds), "缩放后资料卡完整在窗口内")
	await picture(name)
	print("Dossier closing ", name, ": expanded=", ui.unit_tooltip.expanded, ", focus=", root.has_focus(), ", face=", ui.unit_tooltip.portrait_button.get_global_rect(), ", presses=", portrait_presses)
	await click(ui.unit_tooltip.portrait_button.get_global_rect().get_center())
	print("Dossier closed ", name, ": expanded=", ui.unit_tooltip.expanded, ", info=", ui.info_panel.visible, ", presses=", portrait_presses)
	check(not ui.unit_tooltip.expanded and not ui.info_panel.is_visible_in_tree(), "头像再次点击可以收起")

func run() -> void:
	await super.run()
	if live_review: return
	ui.unit_tooltip.portrait_button.pressed.connect(func(): portrait_presses += 1)
	var guide = stage.get_meta(&"spotlight_guide")
	var round_before: int = ui.goblin_phase.round_index
	# 同一个暂停中的引导连续缩放，而非每次重新创建。
	for dimensions in [Vector2i(1280,720), Vector2i(800,600), Vector2i(640,360), Vector2i(1440,810)]:
		await resize_review_window(dimensions)
		await verify_portrait(guide, "portrait-%d" % dimensions.x)
	check(verified_sizes == 4, "四个窗口均完成引导布局检查")
	# 点在被指向的头像上也只结束当前讲解，不提前展开底层资料。
	await click(ui.unit_tooltip.portrait_button.get_global_rect().get_center())
	check(not is_instance_valid(guide) and not paused and not ui.unit_tooltip.expanded, "点击头像所在位置只继续引导，不穿透")
	for dimensions in [Vector2i(1280,720), Vector2i(640,360)]:
		await resize_review_window(dimensions)
		await verify_open_dossier("dossier-%d" % dimensions.x)
	await resize_review_window(Vector2i(1280,720))
	# 重复完整按下／松开，检查录像运行后头像仍能反复展开和收起。
	for i in 6:
		await click(ui.unit_tooltip.portrait_button.get_global_rect().get_center())
		check(ui.unit_tooltip.expanded and ui.info_panel.is_visible_in_tree(), "重复展开资料 %d" % i)
		await click(ui.unit_tooltip.portrait_button.get_global_rect().get_center())
		check(not ui.unit_tooltip.expanded and not ui.info_panel.is_visible_in_tree(), "重复收起资料 %d" % i)
	check(portrait_presses == 16, "16 次完整点击各响应一次，无漏点或重复响应")
	guide = ui.turn_hud.show_battle_guides(["portrait", "round"])
	await frames(8)
	await click(Vector2(600,400))
	check(is_instance_valid(guide) and guide.current_id() == "round" and paused, "纸外点击可从头像说明进入下一条")
	await click(guide.paper.get_global_rect().get_center())
	check(not is_instance_valid(guide) and not paused and ui.goblin_phase.round_index == round_before, "队列最后一条恢复游戏且不穿透")
	var completed_before: int = ui.goblin_phase.completed_rounds
	await click(ui.end_turn_button.get_global_rect().get_center())
	await until(func(): return (ui.goblin_phase.completed_rounds > completed_before or ui.goblin_phase.is_finished()) and not ui.goblin_phase.busy and not ui.goblin_phase.advancing, "看完资料后可实际结束回合继续战斗")
	ui.host.queue_free()
	await frames(10)
	print(test_name, " failures=", failures)
	quit(failures)
