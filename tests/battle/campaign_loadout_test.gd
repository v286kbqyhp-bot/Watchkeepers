extends "res://../tests/battle/first_island_playtest_test.gd"
## 从独立测试存档继续，通过编辑器和营地分别打第一关。
const Title := preload("res://title/title_screen.tscn")
const Save := preload("res://title/camp_checkpoint.gd")
const Editor := preload("res://level_editor/level_editor.tscn")
const Mission := preload("res://levels/island_mission.gd")

func await_result() -> void:
	for frame in 1500:
		var chest = ui.turn_hud.chest_reveal
		if is_instance_valid(chest):
			if chest.chest_button.is_visible_in_tree() and not chest.chest_button.disabled:
				await click(chest.chest_button.get_global_rect().get_center())
			elif chest.book.is_visible_in_tree():
				await click(chest.settle_button.get_global_rect().get_center())
		if ui.turn_hud.result_panel.visible and not ui.turn_hud.result_panel.running: return
		await process_frame
	check(false, "等待撤离和结算超时")

func editor_attempt() -> void:
	var editor := Editor.instantiate()
	root.add_child(editor)
	for member: Dictionary in editor.party_config:
		member.enabled = member.template == "druid"
		if member.enabled:
			member.weapon = "weapon_bow"
			member.attack_power = 9
	editor.playtest()
	ui = editor.playtest_scene.get_node("AttackInteraction")
	phase = ui.goblin_phase
	var data: Dictionary = ui.roster.records[ui.deployment.units[0]]
	check(ui.deployment.units.size() == 1 and data.template == "druid" and data.weapon == "weapon_bow" and data.attack_power == 9, "试玩只部署草稿中的九攻长弓德鲁伊")
	check(not ui.expedition_receipt.is_valid(), "试玩只预览结算")
	check(ui.deployment.place(Vector2i(3, 3)), "部署试玩角色")
	await ui.deployment.finish()
	for turn in phase.turn_limit:
		if phase.is_finished(): break
		await phase.end_turn()
	await await_result()
	editor.stop_playtest()
	check(not is_instance_valid(editor.playtest_scene) and editor.capture_level().enabled_party()[0].attack_power == 9, "返回编辑后保留试玩配置")
	editor.free()
	await frames(3)

func strike_with_saved_sword(hero: Node2D) -> void:
	var origin := Board.from_world(hero.position)
	ui.refresh_moves()
	for goblin: Node2D in phase._goblins():
		var target := Board.from_world(goblin.position)
		for offset: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var next := target + offset
			if next == origin or ui.reachable.has(next):
				await action(hero, "%s/%s" % [Mission.coordinate(next), Mission.coordinate(target)])
				return

func check_saved_member() -> void:
	var party: Array = ui.deployment.units
	var data: Dictionary = ui.roster.records[party[0]]
	check(party.size() == 1 and data.template == "eirvanna" and data.party_id == "ranger_1", "正式部署来自存档的已入队角色")
	check(data.weapon == "weapon_sword" and data.attack_power == 4 and data.forge_modifiers.flat_attack_bonus == 1, "长剑固有强化和已强化锋锐生效")
	check(data.crest == "crest_sky_1" and data.unit_type == "空中" and data.starting_crest_experience == 24, "天空纹章与已有经验来自同一份存档")

func run() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	root.size = Vector2i(1280, 720)
	camp = Title.instantiate()
	var path := "user://campaign_loadout_%d.save" % OS.get_process_id()
	camp.checkpoint_path = path
	camp.preferences_path = path + ".cfg"
	root.add_child(camp)
	camp.title_menu.new_game.pressed.emit()
	var saved := Save.read_slot(path, camp._initial_camp)
	if not check(not saved.is_empty(), "标题的新游戏实际写入独立存档"):
		quit(1)
		return
	check(saved.loadouts.ranger_2.crest == "crest_common_elf" and "crest_sky_1" not in saved.camp.owned_crests, "凯尔的普通纹章实际写入新档，背包没有开局赠送的天空纹章")
	camp._show_title()
	var support: Array = camp._unmet_reinforcements(camp.IslandCampaign.LEVELS[1])
	var recruits: Array = camp.build_party_combat_profiles(support)
	var elf: Dictionary = recruits.filter(func(member): return member.template == "elf").front()
	var druid: Dictionary = recruits.filter(func(member): return member.template == "druid").front()
	check(elf.crest == "crest_common_elf" and elf.unit_type == "陆地" and elf.weapon == "weapon_sword", "新战役的凯尔以普通纹章和长剑参加第二关")
	check(druid.unit_type == "陆地" and druid.weapon == "weapon_bow" and druid.max_health == 3, "默认长弓援军三点生命")
	# 模拟已获得并实际装备天空纹章的存档。
	saved.camp.tutorial_enabled = false
	saved.camp.owned_crests.append("crest_sky_1")
	saved.camp.crest_names["crest_sky_1"] = "天空纹章"
	saved.camp.dust_balance_g = 19
	saved.camp.upgrade_coins = 7
	saved.camp.crest_progress["crest_sky_1"] = {"experience":24, "upgrades":[]}
	saved.loadouts.ranger_2.crest = null
	saved.loadouts.ranger_1 = {"weapon":"weapon_sword", "crest":"crest_sky_1"}
	saved.forge.weapon_upgrades.weapon_sword["sword_damage"] = true
	saved.forge.weapon_rune_slots.weapon_sword[0].upgraded = true
	saved.forge.weapon_rune_slots.weapon_sword[0].invested_coins = 1
	check(Save.write_slot(path, saved) == OK, "写入独立的非默认测试存档")
	var digest := FileAccess.get_sha256(path)
	await editor_attempt()
	check(FileAccess.get_sha256(path) == digest, "试玩整场后正式存档逐字节一致")
	camp._show_title()
	camp.title_menu.continue_requested.emit()
	check(camp.dust_balance_g == 19 and camp.upgrade_coins == 7 and camp.campaign.index == 0, "继续游戏后仍在第一关，恢复自己的钱包")

	var edited: Resource = camp._destination().duplicate(true)
	edited.mission = null
	edited.player_party[0].attack_power = 100
	edited.playtest_inventory = {"crystals": 999, "coins": 0, "loadouts": {}, "runes": []}
	check(not edited.validation_errors().is_empty(), "编辑器仍校验试玩角色")
	camp.expedition_level = edited
	if check(camp.attempt_depart() == OK, "试玩属性越界也不会阻止正式出征"):
		ui = camp.active_subscene.get_node("AttackInteraction")
		check_saved_member()
		check(ui.host.preview_setup.is_empty(), "从营地打开含试玩库存的地图仍使用正式存档")
		check(ui.expedition_receipt.is_valid(), "没有额外任务的正式地图也使用营地钱包")
		camp.close_subscene()
	camp.expedition_level = null
	await frames(3)
	var legacy: Resource = preload("res://levels/default_level.tres").duplicate(true)
	legacy.units.append({"template":"druid", "cell":Vector2i(-1,-1)})
	check(not legacy.validation_errors().is_empty() and legacy.validation_errors(false).is_empty() and legacy.initial_units(false).all(func(entry): return entry.template not in legacy.PLAYER_IDS), "旧关卡忽略写在单位表里的试玩角色")
	legacy.units.append({"template":"goblin_raider", "cell":Vector2i(-1,-1)})
	check(not legacy.validation_errors(false).is_empty(), "正式关卡仍校验地图敌人")

	check(camp.attempt_depart() == OK, "第一关从正式营地重新出发")
	ui = camp.active_subscene.get_node("AttackInteraction")
	check_saved_member()
	var old_view: int = ui.host.view.get_instance_id()
	ui.restart_button.pressed.emit()
	await frames(4)
	ui = camp.active_subscene.get_node("AttackInteraction")
	phase = ui.goblin_phase
	check(ui.host.view.get_instance_id() != old_view and phase.round_index == 0 and FileAccess.get_sha256(path) == digest, "重开回到部署，钱包和关序保留")
	check_saved_member()
	phase.rng.seed = 5032
	var hero: Node2D = ui.deployment.units[0]
	check(ui.deployment.place(Vector2i(3,3)), "部署存档里的艾琳")
	await ui.deployment.finish()
	for turn in phase.turn_limit:
		if phase.is_finished(): break
		await strike_with_saved_sword(hero)
		await phase.end_turn()
	await await_result()
	var receipt: Dictionary = camp._battle_receipt.duplicate(true)
	check(phase.outcome == &"victory" and phase.completed_rounds == phase.turn_limit and ui.combat.goblin_kills.get("ranger_1", 0) > 0, "实际用存档长剑击杀地精并守完第一关")
	check(receipt.opening_balance == 19 and receipt.interest == Economy.interest_g(19), "正式结算用出发时的本金计息")
	await click(ui._return_button.get_global_rect().get_center())
	var completed := Save.read_slot(path, camp._initial_camp)
	check(completed.island_index == 1 and completed.camp.dust_balance_g == 19 + Economy.net_crystals(receipt) and completed.camp.upgrade_coins == 7 + receipt.coins, "只有正式战果推进一关，粉尘与硬币按本局增量入账")
	check(completed.loadouts == saved.loadouts and completed.camp.crest_progress.crest_sky_1.experience > 24, "回营保留出发装备并入账新获得的经验")
	print("Campaign saved party: attack=4 opening=", receipt.opening_balance, " interest=", receipt.interest,
		" crystals=", completed.camp.dust_balance_g, " coins=", completed.camp.upgrade_coins, " failures=", failures)
	camp.free()
	# 混音线程按真实时间释放回营前的战斗音乐。
	var audio_deadline := Time.get_ticks_msec() + 100
	while Time.get_ticks_msec() < audio_deadline: await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if FileAccess.file_exists(path + ".cfg"): DirAccess.remove_absolute(ProjectSettings.globalize_path(path + ".cfg"))
	quit(1 if failures else 0)
