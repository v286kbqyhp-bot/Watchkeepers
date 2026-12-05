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
		var number_field: SpinBox = editor.editor_panel.level_number_spin
		number_field.get_line_edit().text = "12"
		number_field.apply()
		var renumbered: Resource = editor.capture_level()
		renumbered.display_name = "测试标题"
		check(renumbered.display_name == "第十二关" and editor.editor_panel.message.text == "第十二关", "改关数后快照和编辑器即时更新")
		number_field.get_line_edit().text = str(level.level_number)
		number_field.apply()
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
		check(ui.deployment.units.size() == level.enabled_party().size() and ui.goblin_phase.reinforcements.mission.waves == level.mission.waves, "同窗试玩运行该关")
		if level.level_number > 1:
			var druid: Node2D = ui.deployment.units[2]
			check(ui.roster.records[druid].forge_modifiers.sharp_full_hp_bonus == 1, "试玩沿用开局长剑的锋锐")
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
	check(camp.dust_balance_g == old_balance and camp.campaign.index == 0, "取消部署没有奖励或关序推进")
	camp.attempt_depart()
	await frames()
	var ui = camp.active_subscene.get_node("AttackInteraction")
	var deployment = ui.deployment
	var phase = ui.goblin_phase
	var board: Resource = ui.host.view.get_child(0).state
	var white: Node2D = deployment.units[0]
	var elf: Node2D = deployment.units[1]
	var druid: Node2D = deployment.units[2]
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
	check(camp.recruited_character_ids.size() == 3 and camp.expedition.loadout("ranger_1").crest == null and camp.expedition.loadout("ranger_3").crest == null, "两人已回营，原纹章离开装备")
	check(camp.owned_crests.size() == original.size() - 2 and camp.expedition.loadout("ranger_2").crest == "crest_sky_1", "只消耗坠落角色各自的一枚")
	var before: int = camp.dust_balance_g
	check(camp.redeem_crest("crest_common_druid") and camp.dust_balance_g == before-7 and camp.expedition.loadout("ranger_3").crest == "crest_common_druid", "原价规则收取 7 g 并还给原佩戴者")
	check(not camp.redeem_crest("crest_common_druid") and camp.redeem_crest("crest_common_1") and camp.dust_balance_g == before-14, "重复赎回无效，两枚可分别找回")
	var after: int = camp.dust_balance_g
	camp.close_subscene()
	check(camp.dust_balance_g == after and camp.attempt_depart() == OK, "重返营地不会重复结算；赎回后正常再出征")
	await frames()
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
	check(camp._destination().level_number == 2 and camp._selected_depart_ids().size() == 3, "完成首趟后即使战败也进入第二关")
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
