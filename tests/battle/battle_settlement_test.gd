extends SceneTree
## 用首关副本隔离敌方随机性。真实回合、奖励、GUI 返回与营地余额沿正式路径验证。
const Camp = preload("res://camp/camp_scene.tscn")
const LevelOne = preload("res://levels/first_island/01.tres")
const Book = preload("res://forge/forge_book_skin.gd")
const Settlement = preload("res://battle/presentation/battle_settlement.gd")
const Economy = preload("res://economy/prototype.tres")
const Rewards = preload("res://levels/mission_rewards.gd")
var stage := SubViewport.new()
var failures := 0
var capture_dir := OS.get_environment("SETTLEMENT_CAPTURE_DIR")

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func frames(count: int) -> void:
	for i in count: await process_frame

func click(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	stage.push_input(motion, true)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.pressed = down
		stage.push_input(event, true)
		await frames(4)

func pixels() -> Image:
	RenderingServer.force_draw(false)
	return stage.get_texture().get_image()

func capture(name: String) -> void:
	if capture_dir.is_empty(): return
	check(pixels().save_png(capture_dir.path_join(name + ".png")) == OK, "保存实机画面 " + name)

func check_interest_light(icon: TextureRect) -> void:
	var crop := pixels().get_region(Rect2i(icon.get_global_rect()))
	var coins := 0
	var highlights := 0
	var shadows := 0
	for y in crop.get_height():
		for x in crop.get_width():
			var color := crop.get_pixel(x, y)
			if color.r - color.b < 0.28 or color.g - color.b < 0.13: continue # 排除账页底色
			coins += 1
			if color.r >= 0.80 and color.g >= 0.55: highlights += 1
			if color.r < 0.73 and color.g < 0.51: shadows += 1
	check(coins > 0 and highlights >= coins * 0.25 and shadows >= coins * 0.06,
		"存款金币在实际尺寸中同时可见金色亮面和叠边阴影 %s" % stage.size)

func check_opaque(sheet: Settlement) -> void:
	var probe := ColorRect.new()
	probe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.get_parent().add_child(probe)
	sheet.get_parent().move_child(probe, sheet.get_index())
	probe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var content: Control = sheet.get_node("%Paper/Margins")
	content.modulate.a = 0
	sheet.outcome_label.modulate.a = 0
	for fall in [0.85, 1.0]:
		sheet._set_fall(fall)
		probe.color = Color("#101018")
		await frames(2)
		var dark := pixels()
		probe.color = Color("#fff8d8")
		await frames(2)
		var bright := pixels()
		check(dark.get_pixel(0, 0) != bright.get_pixel(0, 0), "明暗底图确实切换")
		for frame in [sheet.get_node("%TitlePlate"), sheet.get_node("%Paper")]:
			# 取像素中心真正落在纸面内的像素，包含四边；缩放后左上角可能落在半像素之间。
			var rect: Rect2 = frame.get_global_rect()
			var first := Vector2i((rect.position - Vector2.ONE * 0.5).ceil())
			var end := Vector2i((rect.end - Vector2.ONE * 0.5).ceil())
			var area := Rect2i(first, end - first).intersection(Rect2i(Vector2i.ZERO, stage.size))
			check(area.has_area() and dark.get_region(area).get_data() == bright.get_region(area).get_data(),
				"落框及停稳后，%s 包括边角的全部像素均不透底" % frame.name)
	content.modulate.a = 1
	sheet.outcome_label.modulate.a = 1
	probe.free()

func new_camp(wallet: int, mixed_rewards := false) -> Control:
	var camp = Camp.instantiate()
	camp.expedition_level = LevelOne.duplicate(true)
	camp.expedition_level.auto_fill_opening = false
	camp.expedition_level.units.clear()
	camp.expedition_level.reinforcement_waves.clear()
	camp.dust_balance_g = wallet
	camp.campaign.rng.seed = 1305
	if mixed_rewards:
		camp.expedition_level.mission.reward_pool = PackedStringArray(["blueprint:weapon_hammer", "crystal", "rune_sharp", "crest_common"])
		camp.unlocked_blueprints.clear()
		camp.campaign.rng.seed = 8
	stage.add_child(camp)
	check(camp.attempt_depart() == OK, "从营地出征")
	return camp

func test_victory() -> void:
	var camp = new_camp(24)
	var battle = camp.active_subscene
	var music: AudioStreamPlayer = battle.get_node("BattleMusic")
	var battle_track := music.stream as AudioStreamOggVorbis
	check(music.playing and battle_track != null and battle_track.loop and battle_track.resource_path.ends_with("/tiny_swords_duel.ogg"),
		"进战场即播放已选战斗曲并开启整段循环")
	var ui = battle.get_node("AttackInteraction")
	var sheet: Settlement = ui.turn_hud.result_panel
	var back: Button = battle.find_child("ReturnToCampButton", true, false)
	# 测试专用空片段只提供完成信号，检查结算没有用固定延迟猜测撤离时长。
	var player := AnimationPlayer.new()
	battle.add_child(player)
	var library := AnimationLibrary.new()
	var clip := Animation.new()
	clip.length = 0.55
	library.add_animation(&"leave", clip)
	player.add_animation_library(&"", library)
	battle.evacuation_player = player
	battle.evacuation_clip = &"leave"
	await frames(4)
	check(ui.deployment.place(Vector2i(3, 2)), "放下出战角色")
	await ui.deployment.finish()
	for turn in battle.level.turn_limit:
		check(not sheet.visible, "普通回合没有结算框")
		await ui.goblin_phase.end_turn()
	check(player.is_playing() and not sheet.visible and not back.is_visible_in_tree(), "撤离期间战果和返回键都不可见")
	var original: Transform2D = battle.view.canvas_transform
	var receipt: Dictionary = camp._battle_receipt.duplicate(true)
	var reward_state: int = camp.campaign.rng.state
	var inventory: int = camp.forge_state.rune_inventory.size()
	var was_falling := false
	var shook_world := false
	var row_by_row := false
	var rolled_amount := false
	var sample_count := 0
	var kept_battle_music := true
	var checked_victory_music := false
	while sample_count < 600:
		# 逐帧取样，输出每两帧一张的原速动画。
		if sample_count % 2 == 0: capture("frame-%03d" % sample_count)
		if player.is_playing(): check(not sheet.visible, "撤离播放期间未抢先落框")
		if sheet._fall < 1.0:
			kept_battle_music = kept_battle_music and music.playing and music.stream == battle_track
		elif not checked_victory_music:
			checked_victory_music = true
			check(music.playing and music.stream.resource_path.ends_with("/won.wav"), "胜利标题触底当帧切入胜利短曲")
		if sheet.visible:
			was_falling = was_falling or (sheet._fall > 0.0 and sheet._fall < 1.0)
			if battle.view.canvas_transform.origin != original.origin:
				shook_world = true
				check(sheet._fall == 1.0 and sheet._impact_px != Vector2.ZERO, "接触后棋盘与账页同帧震动")
			var first = sheet._rows.front()
			row_by_row = row_by_row or (first.modulate.a == 1.0 and sheet._rows.back().modulate.a == 0.0)
			rolled_amount = rolled_amount or (first.counter.value > 0 and first.counter.value < receipt.harvest)
			if not sheet.running: break
			check(not back.is_visible_in_tree(), "逐行入账期间返回键收起")
		await process_frame
		sample_count += 1
	check(sheet.visible and not sheet.running and sample_count < 600, "结算动画自然播完")
	check(kept_battle_music and checked_victory_music, "撤离与胜利落框期间保持战斗曲直到接触")
	if not capture_dir.is_empty():
		for i in 72:
			await process_frame
			sample_count += 1
			if sample_count % 2 == 0: capture("frame-%03d" % sample_count)
	if not DisplayServer.accessibility_should_reduce_animation():
		check(was_falling and shook_world and row_by_row and rolled_amount, "实测落框、整屏震动、逐行显示与中间计数")
	check(battle.view.canvas_transform == original and sheet._impact_px == Vector2.ZERO, "震动结束回到原位")
	check(sheet.get_node("%LeftSword").texture.region == Book.weapon_plate("weapon_sword").region and sheet.get_node("%RightSword").texture == sheet.get_node("%LeftSword").texture, "两把剑共用锻造长剑")
	check(back.is_visible_in_tree() and sheet.is_ancestor_of(back) and back.text == "返回营地", "账页下方出现正式返回入口")
	check(camp.dust_balance_g == 24 and camp.forge_state.rune_inventory.size() == inventory and camp.campaign.rng.state == reward_state, "动画不重复抽奖或改变钱包")
	var total = sheet.get_node("%Total").get_child(0)
	check(total.counter.value == receipt.harvest + receipt.interest - receipt.tax, "合计为实际税后净收益")
	var rows := sheet.get_node("%Entries").get_children()
	check(rows.size() == 3 and rows[0].source_icon.texture.atlas == Settlement.Collector.ATLAS and
		rows[1].source_icon.texture == Settlement.COIN_PILE and rows[2].source_icon.texture == Settlement.TAX_CROWN,
		"三行依次展示实际采集器、钱堆与选定的金冠")
	var awards = sheet.get_node("%Rewards").get_child(0)
	check(sheet.outcome_label.get_parent() == sheet.get_node("%TitlePlate") and sheet.outcome_label.text == "战斗胜利", "战斗胜利在双剑之间")
	check(awards.items.size() == receipt.rewards.size() and awards.items[0].name == Rewards.COIN, "强化硬币与实际符文在同一奖励栏")
	await check_opaque(sheet)
	for extent in [Vector2i(640,360), Vector2i(800,600), Vector2i(2739,1541), Vector2i(1280,720)]:
		stage.size = extent
		await frames(5)
		var bounds := Rect2(Vector2.ZERO, Vector2(extent))
		check(bounds.encloses(sheet.sheet.get_global_rect()) and bounds.encloses(back.get_global_rect()), "标题、账单与返回均在视口内 %s" % extent)
		check(back.get_global_rect().position.y >= sheet.get_node("%Paper").get_global_rect().end.y, "返回在纸面下方")
		for item in awards.items:
			check(sheet.get_node("%Paper").get_global_rect().encloses(item.get_global_rect()), "奖励图标与数量未被裁切")
		check(rows[0].source_icon.size.y > rows[0].heading.get_theme_font_size("normal_font_size"), "行首图标大于文字")
		check_interest_light(rows[1].source_icon)
		capture("victory-%d" % extent.x)
	if not capture_dir.is_empty():
		var digits := total.counter.digits as Control
		var crop := Rect2i(digits.get_global_rect()).grow(2)
		var before := pixels().get_region(crop)
		await frames(11)
		check(DisplayServer.accessibility_should_reduce_animation() or before.get_data() != pixels().get_region(crop).get_data(), "静止结算页的金额持续逐字浮动")
	await click(ui.turn_hud.settings_button.get_global_rect().get_center())
	check(ui.turn_hud.settings_overlay.visible and sheet.visible, "结算页可打开设置")
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	stage.push_input(escape, true)
	check(not ui.turn_hud.settings_overlay.visible and sheet.visible, "Esc 从设置回到同一账页")
	await click(back.get_global_rect().get_center())
	check(camp.active_subscene == null and camp.dust_balance_g == 24 + receipt.harvest + receipt.interest - receipt.tax
		and camp.forge_state.rune_inventory.size() == inventory + receipt.runes.size(), "真实按住、松开后按该账单一次入账")
	camp.free()
	await frames(2)

func test_defeat() -> void:
	var camp = new_camp(0)
	var music: AudioStreamPlayer = camp.active_subscene.get_node("BattleMusic")
	var battle_track := music.stream
	var ui = camp.active_subscene.get_node("AttackInteraction")
	var sheet: Settlement = ui.turn_hud.result_panel
	await frames(3)
	ui.deployment.place(Vector2i(3,2))
	await ui.deployment.finish()
	for cell in ui.goblin_phase.initial_collectors:
		ui.combat.resolve("weapon_bow", cell + Vector2i.UP, cell, 1)
	if not DisplayServer.accessibility_should_reduce_animation():
		check(ui.host.transfer_fx.running and not sheet.visible, "失败时也先让留在场上的队员撤离")
		check(music.playing and music.stream == battle_track, "真实失败撤离期间战斗曲继续")
	await ui.host.transfer_fx.wait_until_settled()
	check(sheet.visible and sheet.detail_label.text.contains("采集器全部被摧毁"), "默认撤离完成后显示真实失败原因")
	var kept_battle_music := true
	for _frame in 120:
		if sheet._fall >= 1.0: break
		kept_battle_music = kept_battle_music and music.playing and music.stream == battle_track
		await process_frame
	check(kept_battle_music and sheet._fall == 1.0 and music.playing and
		music.stream.resource_path.ends_with("/music_box_game_over_i.mp3"), "失败标题触底当帧切入失败短曲")
	var cue := music.get_stream_playback()
	await click(Vector2(120,20))
	check(music.get_stream_playback() == cue, "跳过余下的入账动画不会重播失败短曲")
	check(not sheet.running and camp.active_subscene != null, "提前展开账单的点击不会同时回营")
	check(sheet.get_node("%Total").get_child(0).counter.value == -8 and camp._battle_receipt.runes.size() == 1, "采集器全毁仍计两克、税后为负八克、发一枚符文")
	check_interest_light(sheet.get_node("%Entries").get_child(1).source_icon)
	capture("defeat")
	await click(sheet._return_button.get_global_rect().get_center())
	check(camp.active_subscene == null and camp.unpaid_tax_g == 8 and camp.dust_balance_g == 0, "缺税数与实际回营相同")
	check(not is_instance_valid(music), "实际回营移除战斗和结算播放器")
	camp.free()

func test_mixed_rewards() -> void:
	var economy := Economy
	var original_draws := economy.victory_draws
	economy.victory_draws = 4
	var camp = new_camp(14, true)
	var ui = camp.active_subscene.get_node("AttackInteraction")
	var sheet: Settlement = ui.turn_hud.result_panel
	var coins: int = camp.upgrade_coins
	var inventory: int = camp.forge_state.rune_inventory.size()
	var crests: int = camp.owned_crests.size()
	await frames(3)
	ui.deployment.place(Vector2i(3, 2))
	await ui.deployment.finish()
	for turn in camp.active_subscene.level.turn_limit: await ui.goblin_phase.end_turn()
	await ui.host.transfer_fx.wait_until_settled()
	economy.victory_draws = original_draws
	var receipt: Dictionary = camp._battle_receipt.duplicate(true)
	sheet.finish_tally()
	var music: AudioStreamPlayer = camp.active_subscene.get_node("BattleMusic")
	check(sheet._fall == 1.0 and music.playing and music.stream.resource_path.ends_with("/won.wav"), "直接展开账单时也在标题落定后播放胜利短曲")
	await frames(3)
	var items: Array = sheet.get_node("%Rewards").get_child(0).items
	check(items.size() == 5 and receipt.rewards.size() == 5, "配表关卡能在同一栏显示五种不同的真实奖励")
	var textures := {"coin": Settlement.CurrencyAmount.COIN, "blueprint_weapon_hammer": Settlement.BLUEPRINT,
		"crystal": Settlement.CurrencyAmount.CRYSTAL, "rune_sharp": Book.RUNE_STONES.rune_sharp, "crest_common": Settlement.CREST}
	for item in items:
		check(item.get_child(0).texture == textures.get(String(item.name)) and item.get_child(1).get_parsed_text() == "×1", "奖励按物品显示对应图标与数量")
	check(camp.forge_state.unlocked_blueprints.is_empty() and camp.owned_crests.size() == crests, "结算预览期间背包不变")
	capture("mixed-rewards")
	await click(sheet._return_button.get_global_rect().get_center())
	check(camp.active_subscene == null and camp.upgrade_coins == coins + 1 and camp.dust_balance_g == 14 + receipt.harvest + receipt.interest - receipt.tax + 1,
		"到账的硬币和水晶各一份，水晶算入净收益")
	check(camp.forge_state.rune_inventory.size() == inventory + 1 and camp.owned_crests.size() == crests + 1
		and camp.forge_state.uncrafted_blueprints().has("weapon_hammer") and camp.unlocked_blueprints.has("weapon_hammer"),
		"回营后符文、可装备纹章和可制作的图纸与奖励栏对应")
	check(camp.expedition.equip("ranger_2", "crest", camp.owned_crests.back()) == OK, "新纹章可以装备")
	var mission = camp.expedition_level.mission
	mission.reward_pool = PackedStringArray(["blueprint:weapon_hammer", "blueprint:weapon_hammer"])
	var rng := RandomNumberGenerator.new()
	var duplicate := Economy.battle_receipt({}, &"victory", mission, [], rng)
	check(duplicate.rewards == {"blueprint:weapon_hammer": 1}, "相同图纸在一次出征中只发一次")
	check(mission.available_rewards(camp.unlocked_blueprints).is_empty(), "已经解锁的图纸不会重复出现在结算栏")
	camp.free()

func run() -> void:
	if not capture_dir.is_empty(): DirAccess.make_dir_recursive_absolute(capture_dir)
	stage.size = Vector2i(1280,720)
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	await test_victory()
	await test_defeat()
	await test_mixed_rewards()
	print("Battle settlement failures=", failures)
	quit(1 if failures else 0)
