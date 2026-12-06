extends SceneTree
const Campaign = preload("res://camp/island_campaign.gd")
const Camp = preload("res://camp/camp_scene.tscn")
const Editor = preload("res://level_editor/level_editor.tscn")
const Files = preload("res://level_editor/level_files.gd")
const Board = preload("res://battle/board/board_state.gd")
const Goblins = preload("res://battle/ai/goblin_rules.gd")
var failures := 0
var checks := 0

func _initialize() -> void: run.call_deferred()
func check(value: bool, description: String) -> bool:
	checks += 1
	if not value:
		failures += 1
		push_error(description)
	return value
func frames() -> void:
	for i in 4: await process_frame

func editors() -> void:
	var editor = Editor.instantiate()
	root.add_child(editor)
	for level in Campaign.LEVELS:
		var path: String = level.resource_path
		var title := "第%s关" % "一二三四五"[level.level_number - 1]
		check(level.display_name == title and path.get_file() == "%02d.tres" % level.level_number, "关卡及文件使用序号")
		check(editor.load_level_file(path), "编辑器打开 " + path)
		check(editor.editor_panel.message.text.begins_with(title + "。"), "编辑器打开时显示当前关数")
		var duration: SpinBox = editor.editor_panel.turn_limit_spin
		duration.value = level.turn_limit + 1
		var changed: Resource = editor.capture_level()
		check(changed.level_number == level.level_number and changed.display_name == title and changed.turn_limit == level.turn_limit + 1, "修改总回合数时保留原关数")
		duration.value = level.turn_limit
		var snapshot: Resource = editor.capture_level()
		check(snapshot.mission.waves == level.mission.waves and snapshot.mission.quake_rounds == level.mission.quake_rounds, "编辑快照保留波次和断层")
		var save_path := "user://first_island_review_%d_%d.tres" % [OS.get_process_id(),level.level_number]
		check(editor.save_level_file(save_path), "编辑器可另存")
		var readback := Files.read(save_path)
		check(readback.level.display_name == title, "保存重开后仍只用关数")
		check(readback.level.reinforcement_waves == level.reinforcement_waves, "另存保留每波兵种与出生点")
		check(readback.errors.is_empty() and readback.level.mission.reward_runes == level.mission.reward_runes and readback.level.mission.bonus_goals == level.mission.bonus_goals, "关卡回读保留奖励与目标")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
		editor.playtest()
		var battle = editor.playtest_scene
		var ui = battle.get_node("AttackInteraction")
		var reserves: Dictionary = ui.deployment.reserves
		check(ui.deployment.units.size() + reserves.size() == level.enabled_party().size() and ui.goblin_phase.reinforcements.mission.waves == level.mission.waves, "同窗试玩运行该关")
		check(reserves.size() == (2 if level.level_number == 2 else 0), "只有第二关会留队员中途支援")
		if level.level_number > 1:
			var data: Dictionary = reserves.druid.data if reserves.has("druid") else ui.roster.records[ui.deployment.units[2]]
			check(data.forge_modifiers.sharp_full_hp_bonus == 0 and data.forge_modifiers.rune_badges.is_empty()
					and data.crest.begins_with("crest_common_") and data.starting_crest_experience == 0,
					"试玩以普通纹章、零经验和无符文武器开局")
		battle.view.get_child(0).state.set_cell(Vector2i(0,7), {"surface":"chasm"})
		editor.stop_playtest()
		await frames()
		check(editor.capture_level().create_board().get_cell(Vector2i(0,7)).get("surface") != "chasm", "试玩塌陷不回写地图")
	editor.free()
	await frames()

func terrain_and_return() -> void:
	var camp = Camp.instantiate()
	# 以正式关卡的副本缩短环境验证，将断层放在可部署格并隔离敌方随机攻击。
	var level: Resource = Campaign.LEVELS[3].duplicate(true)
	level.turn_limit = 3
	level.cells = {Vector2i(0,1):{"collector":true}, Vector2i(1,5):{"surface":"pit"}}
	level.units.assign([{"template":"goblin_raider","cell":Vector2i(7,7),"attack_power":0,"movement_power":0}])
	level.mission.waves = PackedInt32Array([0,0,0])
	level.reinforcement_waves.clear()
	level.mission.quake_rounds = {1:[Vector2i(2,2), Vector2i(3,2), Vector2i(4,4)]}
	camp.expedition_level = level
	root.add_child(camp)
	camp._meet_companions()
	var old_balance: int = camp.dust_balance_g
	camp.attempt_depart()
	await frames()
	camp.close_subscene()
	await frames()
	check(camp.dust_balance_g == old_balance and camp.campaign.index == 0 and camp.crest_progress.is_empty(), "取消部署没有奖励、经验或关序推进")
	camp.crest_progress["crest_sky_1"] = {"experience": 9, "upgrades": []}
	camp.attempt_depart()
	await frames()
	var ui = camp.active_subscene.get_node("AttackInteraction")
	var deployment = ui.deployment
	var phase = ui.goblin_phase
	var board: Resource = ui.host.view.get_child(0).state
	var white: Node2D = deployment.units[0]
	var elf: Node2D = deployment.units[1]
	var druid: Node2D = deployment.units[2]
	deployment.select(elf)
	await frames()
	check(not ui.unit_tooltip.experience.is_visible_in_tree() and ui.unit_tooltip.experience.meter.value == 9, "部署时收起头像，属性框保留天空纹章已有的经验")
	deployment.select(white)
	await frames()
	check(ui.unit_tooltip.experience.meter.value == 0, "切回白袍女显示她自己的纹章经验")
	for pos in [Vector2i(3,2), Vector2i(2,2), Vector2i(1,4)]: check(deployment.place(pos), "真实部署")
	await deployment.finish()
	check(phase.quake_warning == level.mission.quake_cells(1) and ui.host.view.get_child(0).attack_intent.visible, "无敌方攻击也能看到完整地震预告")
	check(board.surface_cells("chasm").is_empty(), "预告格仍有地面")
	await phase.end_turn()
	check(not is_instance_valid(white) or not ui.roster.records.has(white), "陆地角色在脚下塌陷时退场")
	check(ui.combat.fallen_party == ["ranger_1"] and ui.roster.unit_at(Vector2i(2,2)) == elf, "空中精灵安全停在断层上，坠落单独记账")
	check(board.surface_cells("chasm").size() == 3 and board.get_cell(Vector2i(1,5)).surface == "pit", "地震只改预告落点，原地洞保留")
	ui.roster.activate(elf)
	ui.refresh_moves()
	check(ui.reachable.has(Vector2i(3,2)) and ui.reachable.has(Vector2i(4,2)), "空中可以主动跨过和停在黑格")
	ui.roster.activate(druid)
	ui.refresh_moves()
	check(not ui.reachable.has(Vector2i(2,2)) and not ui.reachable.has(Vector2i(3,2)) and ui.reachable.has(Vector2i(1,5)), "陆地可进旧洞，无法走入断层")
	check(not Goblins.passable(Vector2i(3,2),board,{},false) and Goblins.passable(Vector2i(3,2),board,{},true), "地精与飞龙寻路分别处理断层")
	var raider = ui.roster.place("goblin_raider", Vector2i(3,3))
	var hit: Dictionary = ui.combat.resolve("weapon_sword",Vector2i(3,4),Vector2i(3,3),0)
	check(raider in hit.defeated and not ui.roster.records.has(raider) and hit.collisions.is_empty(), "满血地精被零伤害推动入黑格立即死亡")
	var dragon = ui.roster.place("dragon", Vector2i(3,3))
	ui.combat.resolve("weapon_sword",Vector2i(3,4),Vector2i(3,3),0)
	check(ui.roster.unit_at(Vector2i(3,2)) == dragon and ui.roster.records[dragon].health == 3, "飞行龙被推入黑格保持血量")
	var adjacent: Node2D = ui.roster.place("goblin_raider", Vector2i(2,3), {"health":1})
	hit = ui.combat.resolve("weapon_bow", Vector2i(2,2), Vector2i(2,3), 1)
	check(adjacent in hit.defeated and ui.combat.goblin_kills == {"ranger_2":1}, "攻击击败地精记到该出征成员")
	var blocker: Node2D = ui.roster.place("goblin_raider", Vector2i(6,6), {"health":1})
	await ui.combat.damage_spawn_blocker(blocker)
	check(ui.combat.blocked_goblin_kills == 1, "堵洞伤害击败地精时记一份全队经验")
	check(ui.combat.current_crest_experience(ui.roster.records[elf]) == 13 and ui.combat.current_crest_experience(ui.roster.records[druid]) == 1,
		"堵洞经验分给每枚出战纹章，原有经验和直接击杀只属于对应持有者")
	ui.move_actor_to_cell(Vector2i(4,3))
	hit = ui.combat.resolve("weapon_staff", Vector2i(2,4),Vector2i(4,4),0,{},{"pull_instead_of_push":true})
	check(druid in hit.defeated and not ui.roster.records.has(druid) and ui.combat.heal_block_reason(druid) == &"unavailable", "陆地队员被拉入断层后不能治疗或复活")
	check(ui.combat.fallen_party == ["ranger_1","ranger_3"] and not phase.is_finished(), "幸存同伴继续战斗")
	# 最后一台采集器被毁，走实际失败事件和回营结算。
	ui.combat.resolve("weapon_bow", Vector2i(0,2),Vector2i(0,1),1)
	check(phase.outcome == &"defeat" and camp._battle_receipt.runes.size() == 1 and camp._battle_receipt.coins == 0, "失败发一次符文，附加任务不计币")
	var original: Array = camp.owned_crests.duplicate()
	camp.close_subscene()
	await frames()
	check(camp.crest_progress.get("crest_sky_1", {}).get("experience") == 13, "回营只入账本场新增的 4 点")
	check(camp.crest_progress.get("crest_common_1", {}).get("experience") == 1 and camp.crest_progress.get("crest_common_druid", {}).get("experience") == 1, "坠落队员的纹章也保留本次全队经验")
	camp.open_modal("squad", "ranger_2")
	await frames()
	check(camp.battle_prep._character_experience.is_visible_in_tree() and camp.battle_prep._character_experience.text == "13", "战备角色页直接显示回营后的纹章经验")
	camp._close_modal()
	check(camp.recruited_character_ids.size() == 3 and camp.expedition.loadout("ranger_1").crest == null and camp.expedition.loadout("ranger_3").crest == null, "两人已回营，原纹章离开装备")
	check(camp.owned_crests.size() == original.size() - 2 and camp.expedition.loadout("ranger_2").crest == "crest_sky_1", "只消耗坠落角色各自的一枚")
	var before: int = camp.dust_balance_g
	check(camp.redeem_crest("crest_common_druid") and camp.dust_balance_g == before-6 and camp.expedition.loadout("ranger_3").crest == "crest_common_druid", "原价收取 6 g 并还给原佩戴者")
	check(not camp.redeem_crest("crest_common_druid") and camp.redeem_crest("crest_common_1") and camp.dust_balance_g == before-12, "重复赎回无效，两枚可分别找回")
	check(camp.crest_progress.get("crest_common_1", {}).get("experience") == 1, "赎回使用原实例经验")
	var after: int = camp.dust_balance_g
	camp.close_subscene()
	check(camp.dust_balance_g == after and camp.attempt_depart() == OK, "重返营地不会重复结算；赎回后正常再出征")
	await frames()
	ui = camp.active_subscene.get_node("AttackInteraction")
	ui.deployment.select(ui.deployment.units[1])
	await frames()
	check(ui.unit_tooltip.experience.meter.value == 13, "下次出征从同一枚天空纹章的累计值开始")
	ui.deployment.select(ui.deployment.units[0])
	await frames()
	check(ui.unit_tooltip.experience.meter.value == 1, "赎回的纹章在战场保留原有经验")
	camp.close_subscene()
	camp.free()
	await frames()

func defeat_progress() -> void:
	var camp = Camp.instantiate()
	camp.dust_balance_g = 0
	root.add_child(camp)
	camp.attempt_depart()
	await frames()
	var ui = camp.active_subscene.get_node("AttackInteraction")
	ui.deployment.place(Vector2i(3,2))
	await ui.deployment.finish()
	for pos in ui.goblin_phase.initial_collectors:
		ui.combat.resolve("weapon_bow", pos + Vector2i.UP, pos, 1)
	check(ui.goblin_phase.outcome == &"defeat", "真实首关可提前失败")
	camp.close_subscene()
	await frames()
	check(camp._destination().level_number == 2 and camp.recruited_party() == ["ranger_1"], "完成首趟后即使战败也进入第二关，仍只有艾琳入营")
	check(camp.unpaid_tax_g == 8 and camp.dust_balance_g == 0 and camp.attempt_depart() == ERR_UNAVAILABLE, "全毁、零储备时明确显示 8 g 税差")
	while camp.unpaid_tax_g > 0:
		var buttons: Array = camp.modal_host.find_children("*", "Button", true, false).filter(func(b): return b.text.begins_with("出售"))
		if not check(not buttons.is_empty(), "可以从已有物品中选择补缴"): break
		buttons[0].pressed.emit()
		await frames()
	check(camp.unpaid_tax_g == 0 and camp.dust_balance_g >= 0, "出售所得按实际差额补缴")
	camp.free()
	await frames()

func run() -> void:
	await editors()
	await terrain_and_return()
	await defeat_progress()
	print("First island rules checks=", checks, " failures=", failures)
	quit(1 if failures else 0)
