extends SceneTree

const Fourth := preload("res://levels/first_island/04.tres")
const Camp := preload("res://camp/camp_scene.tscn")
const Economy := preload("res://economy/prototype.tres")
const Board := preload("res://battle/board/board_state.gd")
var failures := 0

func _initialize() -> void: run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func thresholds() -> void:
	var board = Fourth.create_board()
	var collectors: Array[Vector2i] = board.flag_cells("collector")
	for blocks in [2, 3, 4]:
		for damage in [3, 4, 5]:
			var goals := Fourth.mission.completed_goals(board, collectors, true, [], damage, blocks)
			var expected := {}
			if blocks >= 3: expected.crystal = 3
			if damage <= 4: expected.crest_veteran = 1
			var result := Economy.battle_receipt({}, &"victory", goals, 0, {}, ["crest_sky_7"])
			check(result.mission_rewards == expected, "独立判定堵洞 %d 次、全队受伤 %d 点" % [blocks, damage])
	var both := Fourth.mission.completed_goals(board, collectors, true, [], 4, 3)
	var chest := {"crystal": 5, "crest_sky": 1}
	var fresh := Economy.battle_receipt({}, &"victory", both, 0, chest)
	check(fresh.mission_rewards == {"crystal": 3, "crest_veteran": 1} and fresh.rewards.crystal == 8, "任务与宝箱水晶相加，同场宝箱的纹章排除")
	var full := Economy.battle_receipt({}, &"victory", both, 0, chest, ["crest_veteran_2"])
	check(full.mission_rewards == {"crystal": 3} and full.goals.size() == 2, "传奇已集齐时仍记任务达成")
	check(Economy.battle_receipt({}, &"defeat", both).mission_rewards.is_empty(), "战败不发任务奖励")

func run() -> void:
	thresholds()
	var level: Resource = Fourth.duplicate(true)
	var old_mission: Resource = level.mission.duplicate(true)
	old_mission.bonus_goals = PackedStringArray(["no_falls"])
	level.mission = old_mission
	check(level.mission.bonus_goals == Fourth.mission.bonus_goals and old_mission.bonus_goals.size() == 1, "旧第四关草稿只迁移对应任务")
	var hero_cell := Vector2i(1, 2)
	var rock_cell := Vector2i(4, 3)
	var dragon_cell := Vector2i(5, 3)
	var cancelled_cell := Vector2i(6, 3)
	level.cells = {Vector2i(7, 7): {"collector": true}}
	level.units.clear()
	level.treasure_chests.clear()
	level.auto_fill_opening = false
	level.reinforcement_waves.clear()
	level.reinforcement_waves[2] = [
		{"cell": hero_cell, "template": "goblin_raider"}, {"cell": rock_cell, "template": "goblin_archer"},
		{"cell": dragon_cell, "template": "dragon"}, {"cell": cancelled_cell, "template": "goblin_archer"}]
	var camp = Camp.instantiate()
	camp.expedition_level = level
	root.add_child(camp)
	camp.owned_crests.erase("crest_sky_1") # 曾经持有的类型仍在营地实例名册中。
	camp._rebuild_expedition_preserving_loadouts()
	check(camp.attempt_depart() == OK, "加载第四关独立出征副本")
	var ui = camp.active_subscene.get_node("AttackInteraction")
	var panels: GridContainer = ui.turn_hud.mission_panel.rows
	check(panels.get_child_count() == 4 and panels.get_child(1).accessibility_name == "水晶 ×3" and panels.get_child(3).accessibility_name == "未获得的传奇纹章 ×1", "HUD 与实际奖励一致")
	check(ui.deployment.place(hero_cell), "测试队员部署在告警位置")
	await ui.deployment.finish()
	var waves = ui.goblin_phase.reinforcements
	var board: Resource = waves.state
	board.set_cell(rock_cell, {"obstacle":"rock"})
	board.set_cell(dragon_cell, {"obstacle":"rock"})
	board.set_cell(cancelled_cell, {"surface":"water"})
	check(waves.blocked_goblins == 0 and not waves.pending.has(cancelled_cell), "预告、站上裂缝和取消洞口均不计次数")
	await waves.emerge()
	check(waves.blocked_goblins == 2 and ui.combat.party_damage_taken == 1, "实际堵住近战和射手各记一次，飞龙不计数")
	var hero: Node2D = ui.roster.unit_at(hero_cell)
	hero.position = Board.to_world(Vector2i(1, 3))
	hero.snap_to_cell()
	await waves.emerge()
	await process_frame
	check(waves.blocked_goblins == 3 and ui.roster.unit_at(hero_cell) != null, "旧洞再次被堵计第三次，成功钻出的地精不计")
	var wallet: int = camp.dust_balance_g
	ui.goblin_phase._finish_battle(&"victory", "结算")
	var result: Dictionary = camp._expedition_receipt(ui)
	check(result.mission_rewards == {"crystal":3, "crest_veteran":1} and camp._expedition_receipt(ui) == result, "两项奖励同时达成且重复读取账单不重抽")
	camp.close_subscene()
	check(camp.dust_balance_g == maxi(0, wallet + Economy.net_crystals(result)), "三水晶计入营地钱包")
	check(camp.owned_crests.any(func(id): return id.begins_with("crest_veteran_")), "获得的传奇纹章实物进入营地库存")
	camp.queue_free()
	root.get_node("BackgroundMusic/MenuMusic").stop()
	for frame in 5: await process_frame
	print("Fourth level objectives failures=", failures)
	quit(1 if failures else 0)
