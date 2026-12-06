extends "res://../tests/battle/harvest_guide_test.gd"
const Game := preload("res://title/title_screen.tscn")
const Fade := preload("res://art/ui/screen_fade.gd")
var camp: Control
var scratch := OS.get_temp_dir().path_join("camp-tutorial-%d" % OS.get_process_id())
var observed: Array[String] = []
var layout_checks := 0
var live := "--review" in OS.get_cmdline_user_args()
var completed := false

func _initialize() -> void:
	capture_dir = ProjectSettings.globalize_path("res://../docs/reviews/camp-tutorial-20261206")
	DirAccess.make_dir_recursive_absolute(capture_dir)
	DirAccess.make_dir_recursive_absolute(scratch)
	run.call_deferred()

func draw_frame() -> void: RenderingServer.force_draw(false)

func boot(continue_saved := false) -> void:
	camp = Game.instantiate()
	camp.checkpoint_path = scratch.path_join("camp.save")
	camp.preferences_path = scratch.path_join("display.cfg")
	root.add_child(camp)
	await frames(8)
	if continue_saved:
		camp._continue_game()
	else:
		camp._request_new_game()
		await frames(6)
		check(camp.title_menu.in_prologue(), "正式新游戏入口开始漫画")
		camp._finish_prologue()
	await until(func(): return not Fade.is_active(camp), "入场转场完成")

func fixture(rounds: int, support := false) -> void:
	var battle = camp.active_subscene
	var previous_id: int = battle.get_node("AttackInteraction").get_instance_id()
	var level: Resource = battle.level.duplicate(true)
	level.cells = {Vector2i(6,6):{"collector":true}}
	level.units.clear()
	level.treasure_chests.clear()
	level.auto_fill_opening = false
	level.turn_limit = rounds
	level.mission.waves = PackedInt32Array()
	level.mission.quake_rounds.clear()
	level.reinforcement_waves.clear()
	if support: level.reinforcement_waves[2] = [{"template":"goblin_raider", "cell":Vector2i(7,0), "movement_power":0}]
	check(level.validation_errors(false).is_empty(), "内存关卡合法")
	battle.level = level
	battle.restart_level()
	await until(func(): return battle.get_node("AttackInteraction").get_instance_id() != previous_id, "重建内存关卡")
	ui = battle.get_node("AttackInteraction")
	await frames(6)

func deploy() -> void:
	for unit in ui.deployment.units:
		ui.deployment.select(unit)
		var cells: Array = Array(ui.host.view.get_child(0).deployment.valid_cells)
		var free := cells.filter(func(cell): return ui.roster.unit_at(cell) == null)
		check(not free.is_empty() and ui.deployment.place(free[0]), "实际选择合法落点")
	ui.deployment.finish()
	await until(func(): return ui.goblin_phase.phase == "telegraph" and not ui.goblin_phase.busy and not ui.goblin_phase.advancing, "部署和预告完成")
	await frames(20)
	await drain_battle_guides()

func drain_battle_guides() -> void:
	for i in 30:
		if not root.has_meta(&"spotlight_guide"): break
		var guide = root.get_meta(&"spotlight_guide")
		check(not guide.current_id().begins_with("camp_"), "战斗内不弹营地入口")
		await click(Vector2(8,8))

func end_round() -> void:
	await click(ui.end_turn_button.get_global_rect().get_center())

func return_result() -> void:
	await until(func(): return ui.turn_hud.result_panel.visible, "正式战果完成撤离")
	check(ui.goblin_phase.outcome == &"victory", "实际末回合胜利")
	ui.turn_hud.result_panel.finish_tally()
	await frames(8)
	await click(ui._return_button.get_global_rect().get_center())
	await until(func(): return root.has_meta(&"spotlight_guide"), "回营自动引导")

func resize_native(dimensions: Vector2i) -> void:
	root.size = dimensions
	var started := Time.get_ticks_msec()
	var stable := started
	while Time.get_ticks_msec() - started < 3500:
		await process_frame
		if root.size != dimensions: stable = Time.get_ticks_msec()
		elif Time.get_ticks_msec() - stable > 700: return
	check(false, "原生窗口尺寸稳定")

func inspect_step(expected: String) -> void:
	var guide = root.get_meta(&"spotlight_guide")
	check(guide.current_id() == expected and paused, "自动展示 " + expected)
	var music: AudioStreamPlayer = root.get_node("BackgroundMusic").menu_player
	var position := music.get_playback_position()
	var stream := music.stream
	for dimensions in [Vector2i(1280,720),Vector2i(800,600),Vector2i(640,360),Vector2i(1440,810)]:
		await resize_native(dimensions)
		var paper_rect: Rect2 = guide.paper.get_global_rect()
		check(Rect2(Vector2.ZERO,root.size).encloses(paper_rect), expected + ": 说明在视口内")
		check(not paper_rect.intersects(guide.bar_rect), expected + ": 纸面不遮挡高亮目标")
		check(paper_rect.encloses(guide.body.get_global_rect()) and paper_rect.encloses(guide.continue_label.get_global_rect()), expected + ": 正文和继续提示完整")
		check(guide.body.get_line_count()*guide.body.get_line_height() <= guide.body.size.y + 2, expected + ": 正文不截断")
		if expected == "camp_party":
			for cid in camp.recruited_party():
				check(camp.hero_sprites[cid].is_visible_in_tree(), "三名队员都在实际画面内")
		var pixels := await picture(expected + "-" + str(dimensions.x))
		check(pixels.get_pixel(15,15).s < 0.03, expected + ": 目标外压灰")
		layout_checks += 1
	check(music.playing and not music.stream_paused and music.stream == stream and music.get_playback_position() > position, "营地引导 BGM 持续")
	if expected == "camp_depart":
		check(guide.body.text.contains("第二关") and camp.deploy_sub_lbl.text == "第二关", "说明和实际出征均为第二关")
	await click(guide.bar_rect.get_center())
	observed.append(expected)
	check(camp.active_subscene == null and camp.current_modal_id.is_empty(), "继续点击不穿透打开入口")

func run() -> void:
	stage.free()
	stage = root
	root.size = Vector2i(1280,720)
	root.content_scale_size = Vector2i.ZERO
	root.set_flag(Window.FLAG_NO_FOCUS,true)
	process_frame.connect(draw_frame)
	await boot()
	await fixture(1)
	check(camp.recruited_party() == ["ranger_1"], "新游戏只有艾琳")
	await deploy()
	await end_round()
	await return_result()
	check(camp.campaign.index == 1 and camp.recruited_party() == ["ranger_1"], "首关结算回营仍只有艾琳")
	if live:
		root.title = "守望者 · 营地引导验收"
		root.set_flag(Window.FLAG_NO_FOCUS,false)
		root.grab_focus()
		DisplayServer.window_move_to_foreground()
		process_frame.disconnect(draw_frame)
		await picture("live-review")
		print("Camp tutorial review ready; focused=", root.has_focus())
		return
	for id in ["camp_prep","camp_forge","camp_shop","camp_depart"]:
		await inspect_step(id)
	check(not paused and not root.has_meta(&"spotlight_guide"), "四个入口说明完成后恢复营地")
	var saved: Dictionary = camp.Checkpoint.read_slot(camp.checkpoint_path,camp._initial_camp)
	for id in observed: check(saved.camp.tutorial_seen.get(id,false), "逐项已读写盘 " + id)
	camp.free()
	await frames(8)
	await boot(true)
	await frames(30)
	check(not root.has_meta(&"spotlight_guide") and camp.campaign.index == 1, "继续游戏不重播营地说明，保持第二关进度")
	await resize_native(Vector2i(1280,720))
	await click(camp.deploy_btn.get_global_rect().get_center())
	await until(func(): return camp.active_subscene_kind == "battle" and not Fade.is_active(camp), "点击开始实际进入第二关")
	check(camp.active_subscene.level.level_number == 2, "引导后的真实开始按钮进入第二关")
	await fixture(2,true)
	check(ui.deployment.units.size() == 1 and ui.deployment.reserves.size() == 2, "第二关开场单人，两位队友等候增援")
	await deploy()
	await end_round()
	await until(func(): return ui.deployment.support_deployment, "第二波对白后进入实际援军部署")
	check(camp.recruited_party().size() == 1, "第二关战中不提前改为三人营地")
	await deploy()
	check(ui.roster.records.values().filter(func(data): return data.kind == "player").size() == 3, "三人实际参加第二关")
	await end_round()
	await return_result()
	check(camp.campaign.index == 2 and camp.recruited_party().size() == 3, "第二关结算后营地三人，下一关为第三关")
	await inspect_step("camp_party")
	await resize_native(Vector2i(1280,720))
	for cid in camp.recruited_party():
		var sprite: Sprite2D = camp.hero_sprites[cid]
		await click(sprite.to_global(Vector2(0,-28)))
		await frames(20)
		if root.has_meta(&"spotlight_guide"):
			check(root.get_meta(&"spotlight_guide").current_id() == "prep", "战备内部原引导保留且独立")
			await click(Vector2(8,8))
		check(camp.current_modal_id == "squad" and camp.battle_prep.character_id == cid, "点击实际角色打开对应战备 " + cid)
		check(camp.battle_prep.character_tabs.is_visible_in_tree() and camp.battle_prep.character_tabs.get_child_count() == 3, "战备中显示三个头像")
		await picture("prep-" + cid)
		await click(camp.battle_prep.find_child("ReturnToCampButton",true,false).get_global_rect().get_center())
		await frames(20)
		check(not root.has_meta(&"spotlight_guide"), "返回营地不重复入口或三人说明")
	check(layout_checks == 20 and observed.size() == 5, "五条新引导与四种尺寸完整执行")
	saved = camp.Checkpoint.read_slot(camp.checkpoint_path,camp._initial_camp)
	check(saved.camp.tutorial_seen.get("camp_party",false) and saved.camp.recruited_character_ids.size() == 3, "三人状态与已读存档")
	camp.free()
	await frames(8)
	await boot(true)
	await frames(30)
	check(not root.has_meta(&"spotlight_guide") and camp.recruited_party().size() == 3, "读档保留三人且不重播")
	camp.free()
	await frames(8)
	var old_camp = preload("res://camp/camp_scene.tscn").instantiate()
	root.add_child(old_camp)
	await frames(20)
	check(not old_camp.tutorial_enabled and not root.has_meta(&"spotlight_guide"), "非新游戏营地不补弹")
	old_camp.free()
	root.get_node("BackgroundMusic").free()
	await frames(8)
	completed = true
	var result := FileAccess.open(capture_dir.path_join("results.json"), FileAccess.WRITE)
	result.store_string(JSON.stringify({"failures":failures,"complete":completed,"steps":observed,"layouts":layout_checks},"\t"))
	result.close()
	print("Camp tutorial failures=", failures)
	quit(1 if failures else 0)
