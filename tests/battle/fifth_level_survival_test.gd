extends SceneTree

const Campaign = preload("res://camp/island_campaign.gd")
const Battle = preload("res://battle/battle_scene.tscn")
const Board = preload("res://battle/board/board_state.gd")
const Fifth = preload("res://levels/first_island/05.tres")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func deploy(first_cell := Vector2i(1, 2)) -> Control:
	var battle = Battle.instantiate()
	var level: Resource = Fifth.duplicate(true)
	# 隔离敌方伤害，走正式的部署、预警、地形结算和撤离。
	level.units.clear()
	level.reinforcement_waves.clear()
	battle.level = level
	root.add_child(battle)
	battle.start_deployment(true)
	var ui = battle.get_node("AttackInteraction")
	for cell in [first_cell, Vector2i(1, 3), Vector2i(1, 5)]:
		check(ui.deployment.place(cell), "队员可以部署在 %s" % cell)
	await ui.deployment.finish()
	return ui

func check_shaken_pixels(host: Control) -> void:
	if DisplayServer.get_name() == "headless": return
	var view: SubViewport = host.view
	var moved := view.canvas_transform
	var delta := Vector2i(moved.origin - host._resting_view.origin)
	RenderingServer.force_draw(false)
	var shaken := view.get_texture().get_image()
	view.canvas_transform = host._resting_view
	RenderingServer.force_draw(false)
	var still := view.get_texture().get_image()
	view.canvas_transform = moved
	var center := Vector2i(host._resting_view * Board.to_world(Vector2(2, 2)))
	var matches := 0
	var changed := 0
	for x in range(-12, 12):
		for y in range(-20, 0):
			var at := center + Vector2i(x, y)
			var original := still.get_pixelv(at)
			if original == shaken.get_pixelv(at + delta): matches += 1
			if original != shaken.get_pixelv(at): changed += 1
	check(matches >= 440 and changed > 30, "岩石的实际渲染像素随震屏位移")

func close_result(ui: Control) -> void:
	var panel = ui.turn_hud.result_panel
	for i in 300:
		if panel.visible: break
		await process_frame
	check(panel.visible and not panel.get_node("%Rewards").visible and not panel.get_node("%RewardRule").visible, "结算隐藏空的奖励栏")
	panel.finish_tally()
	ui.host.free()
	await process_frame

func survive_quakes() -> void:
	var ui = await deploy()
	var phase = ui.goblin_phase
	var board = ui.host.view.get_child(0).state
	var rows: GridContainer = ui.turn_hud.mission_panel.rows
	check(rows.get_child_count() == 2 and rows.get_child(0).text == "全员存活"
		and rows.get_child(1).get_child_count() == 0, "只显示全员存活，没有奖励图标和数量")
	for cell in phase.initial_collectors:
		board.set_cell(cell, {"collector": true, "terrain_health": 0, "collector_state": "destroyed"})
	check(not phase.check_defeat(), "第五关全毁采集器仍可保全队员")
	var rounds: Array[int] = []
	phase.ground_collapsed.connect(func():
		rounds.append(phase.round_index)
		check(Fifth.mission.quake_cells(phase.round_index).all(func(cell): return board.get_cell(cell).get("surface") == "chasm"), "震屏与整批地块塌陷同帧")
		if not DisplayServer.accessibility_should_reduce_animation():
			check(ui.host.view.canvas_transform != ui.host._resting_view, "塌陷当帧相机开始抖动")
			if rounds.size() == 1: check_shaken_pixels(ui.host)
	)
	for turn in range(1, 5):
		var warning: Array = Fifth.mission.quake_cells(turn)
		check(phase.round_index == turn and phase.quake_warning == warning, "本轮公布原第四关的预警")
		check(ui.host.view.canvas_transform == ui.host._resting_view, "读预警时相机静止")
		await phase.end_turn()
		for i in 20: await process_frame
		check(ui.host.view.canvas_transform == ui.host._resting_view, "地震结束后相机归位")
	check(rounds == [2, 3, 4] and board.surface_cells("chasm").size() == 11, "三批十一格各塌一次，每批只震一次")
	var receipt := Campaign.new().receipt(ui, 0)
	check(phase.outcome == &"victory" and receipt.tax == 10 and receipt.surviving == 0, "全员活过四回合获胜，照常收税")
	check(receipt.chest.is_empty() and receipt.goals.is_empty() and receipt.rewards.is_empty(), "胜利没有宝箱或任务奖励")
	await close_result(ui)

func run() -> void:
	var fourth: Resource = Campaign.LEVELS[3]
	check(fourth.mission.quake_rounds.is_empty() and not fourth.mission.opening_tip.contains("塌"), "第四关没有塌陷与过期预警")
	check(fourth.mission.bonus_goals == PackedStringArray(["block_three_goblins", "party_damage_at_most_four"]), "第四关原有任务保留")
	check(Campaign.LEVELS[4] == Fifth and Fifth.treasure_chests.is_empty() and Fifth.mission.bonus_goals.is_empty(), "正式第五关无宝箱和额外奖励任务")
	await survive_quakes()
	var ui = await deploy(Vector2i(2, 1))
	for i in 3: await ui.goblin_phase.end_turn()
	check(ui.goblin_phase.outcome == &"defeat" and ui.combat.fallen_party.size() == 1, "一名地面队员随第三回合的断层坠落即失败")
	await close_result(ui)
	ui = await deploy()
	var unit: Node2D = ui.deployment.units[0]
	ui.roster.records[unit].health = 0
	ui.roster.push_legacy(unit)
	check(not ui.goblin_phase.check_defeat(), "仍在棋盘的濒死队员有救援时间")
	for i in 4: await ui.goblin_phase.end_turn()
	check(ui.goblin_phase.outcome == &"defeat", "最终结算仍有濒死队员就失败")
	await close_result(ui)
	root.get_node("BackgroundMusic/MenuMusic").stop()
	var audio_deadline := Time.get_ticks_msec() + 150
	while Time.get_ticks_msec() < audio_deadline: await process_frame
	print("Fifth level survival failures=", failures)
	quit(1 if failures else 0)
