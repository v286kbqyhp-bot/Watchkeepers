extends SceneTree
const Third := preload("res://levels/first_island/03.tres")
const Editor := preload("res://level_editor/level_editor.tscn")
const Camp := preload("res://camp/camp_scene.tscn")
const Board := preload("res://battle/board/board_state.gd")
const Economy := preload("res://economy/prototype.tres")
const Crests := preload("res://art/crests/crest_art.gd")
const F4 := Vector2i(5, 3)
const SITES: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0)]
var checks := 0
var failures := 0

func _initialize() -> void: run.call_deferred()

func check(ok: bool, description: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		push_error(description)
	return ok

func frames(count := 5) -> void:
	for i in count: await process_frame

func click(button: Button) -> void:
	var point := button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = point
	root.push_input(motion, true)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.pressed = down
		root.push_input(event, true)
		await frames()

func reward_thresholds() -> void:
	var mission = Third.mission
	for surviving in [3, 4, 5]:
		var board := Board.new()
		for i in SITES.size():
			board.set_cell(SITES[i], {"collector": true, "terrain_health": 1 if i < surviving else 0})
		for damage in [0, 2, 3, 4, 5]:
			var goals: Dictionary = mission.completed_goals(board, SITES, true, [], damage)
			var expected := {}
			if surviving >= 4: expected["coin"] = 1
			if damage < 4: expected["crest_common"] = 1
			var victory := Economy.battle_receipt({}, &"victory", goals, 0, {"coin": 2})
			check(victory.mission_rewards == expected and victory.coins == 2 + int(expected.get("coin", 0)),
				"%d 台存活、%d 点伤害时匹配两项独立奖励" % [surviving, damage])
			var defeat := Economy.battle_receipt({}, &"defeat", goals, 0, {"coin": 2})
			check(defeat.mission_rewards.is_empty() and defeat.goals.is_empty() and defeat.chest == {"coin": 2},
				"战败只保留本次已取得的宝箱")

func damage_history(ui: Control) -> void:
	var positions := [Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2)]
	for unit in ui.deployment.units:
		ui.deployment.select(unit)
		check(ui.deployment.place(positions.pop_front()), "部署三名队员以核对累计受伤")
	await ui.deployment.finish()
	var white: Node2D = ui.deployment.units[0]
	var elf: Node2D = ui.deployment.units[1]
	var target := Board.from_world(white.position)
	ui.combat.resolve("", target + Vector2i.UP, target, 1, {"push": false})
	await ui.combat.damage_spawn_blocker(elf)
	check(ui.combat.party_damage_taken == 2, "不同队员的直接受伤和堵洞伤害累计")
	check(ui.combat.heal_self(white) == 1 and ui.combat.party_damage_taken == 2, "自疗不抵消历史伤害")
	ui.turn_history.record_combat(ui, "攻击")
	var elf_cell := Board.from_world(elf.position)
	var remaining: int = ui.roster.records[elf].health
	ui.combat.resolve("", elf_cell + Vector2i.UP, elf_cell, 9, {"push": false})
	check(ui.combat.party_damage_taken == 2 + remaining, "过量伤害只记实际扣除的生命")
	ui.turn_history.undo(ui)
	check(ui.combat.party_damage_taken == 2 and ui.roster.records[elf].health == remaining, "撤回误伤也恢复任务计数")
	ui.goblin_phase._finish_battle(&"victory", "回归验证")
	var goals: Dictionary = ui.goblin_phase.mission_goals()
	check(Economy.battle_receipt({}, &"victory", goals).mission_rewards == {"crest_common": 1}, "三台存活、全队受伤两点时仅获得纹章")

func editor_draft() -> bool:
	var editor = Editor.instantiate()
	var level: Resource = Third.duplicate(true)
	# 使用独立草稿复现作者把 F4 改放射手的情况。故意只放三台，以验证任务不会拦住试玩。
	level.cells.clear()
	for cell in SITES.slice(0, 3): level.cells[cell] = {"collector": true}
	level.units.assign([{"template": "goblin_archer", "cell": F4, "movement_power": 0}])
	level.reinforcement_waves.clear()
	level.reinforcement_waves[2] = []
	editor.level = level
	root.add_child(editor)
	await frames()
	var legacy: Resource = editor.level.mission.duplicate(true)
	legacy.bonus_goals = PackedStringArray(["protect_cell"])
	legacy.defended_cell = F4
	legacy.opening_tip = "护住最右侧的 F4 采集器。" + Third.mission.opening_tip
	editor.level.mission = legacy
	await click(editor.playtest_button)
	if check(is_instance_valid(editor.playtest_scene), "点击试运行可从旧任务和新布局的草稿进入第三关"):
		var ui: Control = editor.playtest_scene.get_node("AttackInteraction")
		check(ui.is_deploying() and ui.roster.unit_at(F4) != null, "部署时 F4 保留作者摆的射手")
		var rows: GridContainer = ui.turn_hud.mission_panel.rows
		if check(rows.get_child_count() == 4, "HUD 显示两行任务"):
			check(rows.get_child(0).text == "至少保住 4 台水晶采集器" and rows.get_child(1).accessibility_name == "强化硬币 ×1", "采集器任务显示硬币")
			check(rows.get_child(2).text == "全队累计受伤少于 4 点" and rows.get_child(3).get_child(0).texture == Crests.COMMON, "累计受伤任务使用普通纹章原图")
		check(not ui.host.level.mission.briefing().contains("F4"), "开场说明同步移除固定坐标")
		await damage_history(ui)
		var sheet: Control = ui.turn_hud.result_panel
		for i in 600:
			if sheet.visible and not sheet.running: break
			await process_frame
		check(sheet.visible and not sheet.running and sheet.get_node("%Rewards").find_child("crest_common", true, false) != null,
			"实际结算显示已取得的纹章")
		editor.stop_playtest()
		await frames()
	var path := "user://third_objectives_%d.tres" % OS.get_process_id()
	check(editor.save_level_file(path) and editor.load_level_file(path), "旧草稿可保存并重新打开")
	var reopened: Resource = editor.capture_level()
	check(reopened.mission.bonus_goals == Third.mission.bonus_goals and reopened.initial_units()[0].cell == F4
		and reopened.create_board().flag_cells("collector").size() == 3, "重开保留布局和新任务")
	check(legacy.bonus_goals == PackedStringArray(["protect_cell"]), "升级草稿不修改其共享的旧任务资源")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	editor.free()
	await frames()
	return true

func camp_rewards() -> void:
	var camp = Camp.instantiate()
	var level: Resource = Third.duplicate(true)
	level.cells.clear()
	for cell in SITES.slice(0, 4): level.cells[cell] = {"collector": true}
	level.units.clear()
	level.reinforcement_waves.clear()
	level.reinforcement_waves[2] = []
	camp.expedition_level = level
	root.add_child(camp)
	var coins: int = camp.upgrade_coins
	var crests: Array = camp.owned_crests.duplicate()
	check(camp.attempt_depart() == OK, "使用营地名单进入独立的第三关副本")
	var ui = camp.active_subscene.get_node("AttackInteraction")
	check(ui.deployment.place(Vector2i(1, 2)), "正式出征完成开局部署")
	await ui.deployment.finish()
	ui.goblin_phase._finish_battle(&"victory", "回归验证")
	check(camp._battle_receipt.mission_rewards == {"coin": 1, "crest_common": 1} and camp._battle_receipt.chest.is_empty(),
		"两项都达成时，硬币和纹章都列入任务奖励")
	camp.close_subscene()
	check(camp.upgrade_coins == coins + 1 and camp.owned_crests.size() == crests.size() + 1
		and Crests.texture_for(camp.owned_crests.back()) == Crests.COMMON, "回营后钱包与纹章库存各增加一枚")
	camp.free()
	await frames()

func run() -> void:
	reward_thresholds()
	check(await editor_draft(), "编辑器验证完成")
	await camp_rewards()
	root.get_node("BackgroundMusic/MenuMusic").stop()
	var audio_deadline := Time.get_ticks_msec() + 150
	while Time.get_ticks_msec() < audio_deadline: await process_frame
	print("Third level objectives checks=", checks, " failures=", failures)
	quit(1 if failures else 0)
