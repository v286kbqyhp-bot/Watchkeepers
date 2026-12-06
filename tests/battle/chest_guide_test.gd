extends "res://../tests/battle/harvest_guide_test.gd"
## 原第一关副本只加入现有宝箱，窗口输入验证讲解、回合自动拾取和战后开箱。
const CHEST := Vector2i(4,1)
const LOOT := {"coin": 2}
var live_review := "--review" in OS.get_cmdline_user_args()
var hero: Node2D
var original_cell := Vector2i.ZERO

func _initialize() -> void:
	review = true
	review_lessons.assign(["chest"])
	review_title = "守望者 · 宝箱引导审阅"
	review_name = "chest-review-1280"
	test_name = "Chest guide"
	capture_dir = OS.get_environment("CHEST_GUIDE_CAPTURE_DIR")
	if not live_review:
		root.set_flag(Window.FLAG_NO_FOCUS, true)
		process_frame.connect(func(): RenderingServer.force_draw(false))
	super._initialize()

func resize_review_window(dimensions: Vector2i) -> void:
	root.size = dimensions
	var since := Time.get_ticks_msec()
	var stable := since
	while Time.get_ticks_msec() - since < 3500:
		await process_frame
		if root.size != dimensions: stable = Time.get_ticks_msec()
		elif Time.get_ticks_msec() - stable >= 700: return
	check(false, "原生窗口缩放未稳定：%s" % dimensions)

func review_level() -> Resource:
	var level := First.duplicate(true)
	level.treasure_chests.clear()
	level.treasure_chests[CHEST] = LOOT.duplicate()
	return level

func prepare_review() -> bool:
	root.grab_focus()
	await frames(3)
	hero = ui.actor
	original_cell = Board.from_world(hero.position)
	await click(ui._screen_point(hero.position))
	var ready: bool = ui.selected and ui.reachable.has(CHEST)
	check(ready, "从原部署位置真实选人，宝箱位于可达格")
	ui.deselect_actor()
	return ready

func verify_chest_layout(guide: CanvasLayer, dimensions: Vector2i) -> void:
	var chest = ui.host.view.get_child(0).chest_views[CHEST]
	var sheet: Rect2 = guide.paper.get_global_rect()
	check(guide.current_id() == "chest" and paused and chest.visible, "暂停并高亮实际地图宝箱")
	check(guide.body.text.contains("不用走到") and guide.body.text.contains("回合结束后会自动拾取"), "引导明确说明无需走过去，回合结束自动收取")
	check(stage.get_visible_rect().encloses(sheet) and not sheet.intersects(guide.bar_rect), "说明完整留在窗口内，且不遮挡宝箱")
	check(sheet.encloses(guide.body.get_global_rect()) and sheet.encloses(guide.continue_label.get_global_rect()), "正文与点击继续完整留在纸面内")
	check(guide.body.get_line_count() * guide.body.get_line_height() <= guide.body.size.y + 2, "正文没有裁切")
	check(guide.paper.scale.is_equal_approx(ui.hud_canvas.scale), "纸面跟随 HUD 缩放")
	var source: Image = chest.sprite.texture.get_image()
	var used := source.get_used_rect()
	var first: Vector2 = ui._screen_point(chest.sprite.to_global(Vector2(used.position) + chest.sprite.offset))
	var last: Vector2 = ui._screen_point(chest.sprite.to_global(Vector2(used.end) + chest.sprite.offset))
	var actual := Rect2(first,last-first).abs()
	check(guide.bar_rect.encloses(actual) and guide.bar_rect.size.distance_to(actual.size) < 10, "框选跟随原箱体像素及真实战场缩放")
	for button in ui.action_balls:
		if button.is_visible_in_tree(): check(not button.get_global_rect().intersects(actual), "审阅宝箱不被角色操作圆钮遮挡")
	var pixels := await picture("chest-%d" % dimensions.x)
	check(pixels.get_pixel(8,8).s < 0.02, "其余战场与 HUD 压灰")
	var gold := 0
	for y in range(int(actual.position.y), int(actual.end.y)):
		for x in range(int(actual.position.x), int(actual.end.x)):
			var color := pixels.get_pixel(x,y)
			if color.r > 0.65 and color.g > 0.4 and color.g - color.b > 0.15: gold += 1
	check(gold > 30, "框内保留原宝箱金色像素")
	var red := 0
	for weight in [0.3,0.5,0.7]:
		var point: Vector2 = guide.marks.arrow_start.lerp(guide.marks.arrow_end, weight)
		var color := pixels.get_pixelv(Vector2i(point))
		if color.r > 0.7 and color.g < 0.4 and color.b < 0.4: red += 1
	check(red > 0, "原红色直箭头指向宝箱")
	verified_sizes += 1

func walk_to_chest() -> bool:
	if not ui.selected: await click(ui._screen_point(hero.position))
	await click(ui._screen_point(Board.to_world(CHEST)))
	if not await until(func(): return hero.anim_state != "walk", "等待真实行走完成"): return false
	var waiting: bool = Board.from_world(hero.position) == CHEST and ui.collected_chest.is_empty()
	check(waiting and ui.host.view.get_child(0).chest_views.has(CHEST), "真实走到宝箱也不提前拾取")
	return waiting

func run() -> void:
	await super.run()
	if live_review or failures > 0: return
	var guide = stage.get_meta(&"spotlight_guide")
	var music: AudioStreamPlayer = ui.host.get_node("BattleMusic")
	var track := music.stream
	var music_position := music.get_playback_position()
	for dimensions in [Vector2i(1280,720),Vector2i(800,600),Vector2i(640,360),Vector2i(1440,810)]:
		await resize_review_window(dimensions)
		await verify_chest_layout(guide, dimensions)
	check(verified_sizes == 4, "四种窗口均完成宝箱引导检查")
	check(music.playing and music.stream == track and music.get_playback_position() > music_position, "暂停展示引导及缩放期间 BGM 持续")
	await click(ui._screen_point(Board.to_world(CHEST)))
	check(not is_instance_valid(guide) and not paused and Board.from_world(hero.position) == original_cell and ui.collected_chest.is_empty(), "点击宝箱区域只继续讲解，不穿透移动或拾取")
	await resize_review_window(Vector2i(640,360))
	if not await walk_to_chest():
		quit(maxi(1,failures))
		return
	await key(KEY_Z)
	check(ui.collected_chest.is_empty() and ui.host.view.get_child(0).chest_views.has(CHEST), "撤回移动时宝箱仍保留")
	guide = ui.turn_hud.show_battle_guides(["chest", "round"])
	await frames(8)
	await click(Vector2(8,8))
	check(guide.current_id() == "round" and paused, "纸外任意位置可进入下一条讲解")
	await click(guide.paper.get_global_rect().get_center())
	check(not is_instance_valid(guide) and not paused, "读完队列恢复游戏")
	await click(ui.end_turn_button.get_global_rect().get_center())
	if not await until(func(): return (ui.goblin_phase.completed_rounds == 1 or ui.goblin_phase.is_finished()) and not ui.goblin_phase.busy and not ui.goblin_phase.advancing, "第一回合实际结算"):
		quit(maxi(1, failures))
		return
	var chest: Node2D = ui.host.view.get_child(0).chest_views.get(CHEST)
	check(ui.collected_chest == LOOT and is_instance_valid(chest) and chest.is_visible_in_tree()
		and Board.from_world(hero.position) == original_cell, "人物留在原格，回合结束自动收取，地图宝箱仍可见")
	check(music.playing, "回合结束与收箱时音乐持续")
	await picture("after-first-round")
	if not ui.goblin_phase.is_finished():
		guide = ui.turn_hud.show_battle_guides(["chest", "round"])
		await frames(8)
		check(guide.current_id() == "round", "地图上已收取的宝箱跳过讲解，后续讲解仍显示")
		await click(Vector2(8,8))
		check(not paused and not stage.has_meta(&"spotlight_guide"), "空目标跳过后仍正常恢复")
	await resize_review_window(Vector2i(1280,720))
	for round_number in range(4):
		if ui.goblin_phase.is_finished(): break
		var completed_before: int = ui.goblin_phase.completed_rounds
		await click(ui.end_turn_button.get_global_rect().get_center())
		if not await until(func(): return (ui.goblin_phase.completed_rounds > completed_before or ui.goblin_phase.is_finished()) and not ui.goblin_phase.busy and not ui.goblin_phase.advancing, "真实结束回合继续游戏"):
			quit(maxi(1,failures))
			return
	if not await until(func(): return is_instance_valid(ui.turn_hud.chest_reveal) and ui.turn_hud.chest_reveal.chest_button.is_visible_in_tree(), "战斗结束撤离后显示原开箱界面"):
		quit(maxi(1,failures))
		return
	var reveal = ui.turn_hud.chest_reveal
	await picture("after-battle-chest")
	await click(reveal.chest_button.get_global_rect().get_center())
	if not await until(func(): return reveal.book.visible, "真实点击播放原开盖动画并显示奖励"):
		quit(maxi(1,failures))
		return
	check(reveal.entries.get_child_count() == LOOT.size() and reveal.entries.has_node("coin"), "奖励书页展示实际拾取内容")
	await picture("chest-rewards")
	await click(reveal.settle_button.get_global_rect().get_center())
	await until(func(): return ui.turn_hud.result_panel.visible, "实际点击进入结算恢复原流程")
	ui.host.queue_free()
	await frames(10)
	print(test_name, " failures=", failures)
	quit(failures)
