extends "res://../tests/battle_prep_layout_test.gd"
## 正式营地→第一关结算→第二关援军→回营。仅复用测试的 GPU/Input 工具。

func run() -> void:
	out = OS.get_environment("CAMP_CAPTURE_DIR")
	if out.is_empty(): out = "/tmp/watchkeepers-camp-progression"
	DirAccess.make_dir_recursive_absolute(out)
	get_root().set_flag(Window.FLAG_NO_FOCUS, true)
	stage = SubViewport.new()
	stage.size = Vector2i(1280, 720)
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(stage)
	stage.notify_mouse_entered()
	camp = load("res://camp/camp_scene.tscn").instantiate()
	camp.dust_balance_g = 100 # 隔离欠税弹窗；不改变正式初始余额。
	stage.add_child(camp)
	await create_timer(1.0).timeout
	check(camp.recruited_party() == ["ranger_1"], "初始队伍只有艾琳")
	check(camp.attempt_depart() == OK, "第一关正式出征")
	await frames(8)
	var ui = camp.active_subscene.get_node("AttackInteraction")
	check(ui.deployment.units.size() == 1 and ui.deployment.reserves.is_empty(), "第一关没有未入队同伴")
	ui.deployment.place(Vector2i(1, 1))
	await ui.deployment.finish()
	await finish_battle(ui)
	check(camp.campaign.index == 1 and camp.recruited_party() == ["ranger_1"], "第一关结算后仍为单人营地")
	check(camp.hero_sprites.ranger_1.visible and not camp.hero_sprites.ranger_2.visible and not camp.hero_sprites.ranger_3.visible, "营地人物和已入队名单一致")
	await capture("01-first-return-camp")
	await click_control(camp.ui_stage.get_node("EquipmentButton"))
	await frames(12)
	check(not camp.battle_prep.character_tabs.is_visible_in_tree(), "单人战备隐藏整个头像栏")
	await move_pointer(Vector2(15, 15))
	await capture("02-first-return-prep")
	camp._close_modal()
	check(camp.attempt_depart() == OK, "第二关从单人营地出发")
	await frames(8)
	ui = camp.active_subscene.get_node("AttackInteraction")
	check(ui.deployment.units.size() == 1 and ui.deployment.reserves.size() == 2, "第二关开场只有艾琳，保留两位战中援军")
	camp.close_subscene()
	await frames(8)
	check(camp.campaign.index == 1 and camp.recruited_party().size() == 1 and camp._reinforcement_party.is_empty(), "取消第二关不会提前入队或残留援军快照")
	check(camp.attempt_depart() == OK, "第二关可重新出发")
	await frames(8)
	ui = camp.active_subscene.get_node("AttackInteraction")
	ui.deployment.place(Vector2i(1, 1))
	await ui.deployment.finish()
	await ui.goblin_phase.end_turn()
	check(ui.deployment.support_deployment and ui.deployment.units.size() == 2, "第二波出土后实际进入两人援军部署")
	for unit in ui.deployment.units:
		ui.deployment.select(unit)
		var occupied: Dictionary = ui.roster.occupied()
		var cells: Array = Array(ui.host.view.get_child(0).deployment.valid_cells).filter(func(cell): return not occupied.has(cell))
		check(not cells.is_empty(), "援军有可用落点")
		if not cells.is_empty(): ui.deployment.place(cells[0])
	check(ui.deployment.ready_to_finish(), "两位援军分别落在不同空格")
	await ui.deployment.finish()
	check(ui.roster.records.values().filter(func(data): return data.kind == "player").size() == 3, "第二关战中三名角色均可用")
	# 经验入账的边界样例；击杀本身由 combat_resolution / kill_experience 专项验证。
	ui.combat.blocked_goblin_kills = 1
	await finish_battle(ui)
	check(camp.campaign.index == 2 and camp.recruited_party().size() == 3, "第二关结算后，三人正式入营")
	for id in camp.character_ids:
		check(camp.hero_sprites[id].visible, "营地显示 " + id)
		var gear = camp.expedition.loadout(id)
		check(gear.crest != null and gear.weapon != null, "同伴入营保留原有配装 " + id)
		check(camp.crest_progress.get(gear.crest, {}).get("experience", 0) >= 1, "战中援军的经验可随纹章入账 " + id)
	await capture("03-second-return-camp")
	await click_control(camp.ui_stage.get_node("EquipmentButton"))
	await frames(12)
	check(camp.battle_prep.character_tabs.is_visible_in_tree() and camp.battle_prep.character_tabs.get_child_count() == 3, "三人营地显示三个头像标签")
	for id in camp.recruited_party():
		await click_control(camp.battle_prep.character_tabs.get_node(id))
		await move_pointer(Vector2(15, 15))
		await capture("04-second-return-" + id)
	stage.queue_free()
	await frames(8)
	print("Camp party progression failures=", failures)
	quit(failures)

func finish_battle(ui: Control) -> void:
	for cell in ui.goblin_phase.initial_collectors:
		ui.combat.resolve("weapon_bow", cell + Vector2i.UP, cell, 1)
	check(ui.goblin_phase.is_finished() and not camp._battle_receipt.is_empty(), "实际采集器损毁生成正式结算")
	# 等待撤离与结果展示结束，再从真实回营入口取走战果。
	await create_timer(3.0).timeout
	camp.close_subscene()
	await frames(12)
