extends SceneTree
## 一条固定种子、原装备的完整通关录像输入。每项为合法移动终点/攻击格，横线为保留攻击。
## 三人关按德鲁伊、精灵、白袍女行动。部署、移动、瞄准确认、结束回合和回营均走游戏入口。
const Camp = preload("res://camp/camp_scene.tscn")
const Board = preload("res://battle/board/board_state.gd")
const Crests = preload("res://art/crests/crest_art.gd")
const Economy = preload("res://economy/prototype.tres")
const Tutorials = preload("res://battle/presentation/tutorial_catalog.gd")
const DEPLOY := [["D4"], ["D3"], ["D3","B4","D5"], ["D3","B4","D5"], ["D6","D3","B4"]]
const TURNS := [
	[
		["C4/E4"],
		["B4/E4"],
		["A4/C4"],
	],
	[
		["E3/E6"],
		["D6/C6", "B3/B4", "D3/B3"],
		["D6/C6", "C2/D2", "C4/C6"],
		["D7/E7", "B3/C3", "C4/F4"],
		["D7/D6", "B3/B4", "D3/D5"],
	],
	[
		["D5/D4", "C2/F2", "D3/G3"],
		["E3/F3", "D4/-", "C5/E5"],
		["E6/F6", "D5/F5", "C5/G5"],
		["G5/G4", "D4/D2", "E4/E1"],
		["D5/-", "E2/D2", "C5/C2"],
	],
	[
		["D5/E5", "B4/-", "D4/F4"],
		["E5/E6", "D5/-", "D3/F3"],
		["E4/E3", "E3/G3", "D3/H3"],
		["F4/G4", "E4/E6", "E5/E7"],
	],
	[
		["B7/C7", "E2/E3", "D5/G5"],
		["C5/C4", "D2/D3", "E5/E3"],
		["D4/D5", "E3/D3", "D6/D3"],
		["E3/E4", "G4/G5", "D5/G5"],
		["D4/-", "F5/D5", "C4/-"],
	],
]
var camp
## 相同第五关种子，白袍女、精灵、德鲁伊改在 D2、D5、D3 部署。
const FULL_DEFENSE := [
	["D3/E3", "E5/C5", "E3/E5"],
	["G3/G4", "D5/D6", "D3/D7"],
	["E3/E4", "F5/C5", "D3/D6"],
	["G3/G4", "D5/G5", "D3/-"],
	["G5/F5", "D5/-", "D2/F2"],
]
var ui
var phase
var failures := 0
var capture_dir := OS.get_environment("ISLAND_CAPTURE_DIR")
var full_defense := "--full-defense" in OS.get_cmdline_user_args()

func _initialize() -> void: run.call_deferred()

func check(value: bool, label: String) -> bool:
	if not value:
		failures += 1
		push_error(label)
	return value

func frames(count: int) -> void:
	for i in count: await process_frame

func cell(name: String) -> Vector2i:
	return Vector2i(name.unicode_at(0) - 65, int(name.substr(1)) - 1)

func click(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	root.push_input(motion, true)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.global_position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)
		await frames(5)

func capture(name: String) -> void:
	if capture_dir.is_empty() or (full_defense and name != "05-both-goals"): return
	DirAccess.make_dir_recursive_absolute(capture_dir)
	await frames(4)
	RenderingServer.force_draw(false)
	var pixels := root.get_texture().get_image()
	check(pixels != null and pixels.save_png(capture_dir.path_join(name + ".png")) == OK, "截图可保存 " + name)

func idle() -> void:
	for frame in 2500:
		var walking: bool = ui.roster.records.keys().any(func(unit): return unit.anim_state == "walk")
		if not (walking or ui.combat.busy or phase.busy or phase.advancing or ui.host.transfer_fx.running):
			await frames(2) # 让真实底栏在下一次鼠标按下前刷新可用状态。
			return
		await process_frame
	check(false, "回合或动作未在 2500 帧内结束。")

func point_for(target: Vector2i, aiming: bool) -> Vector2:
	# 大型角色和采集器会遮住格子中心，使用实际命中测试寻找仍露出的地面或该角色的像素。
	var at: Vector2 = Board.to_world(Vector2(target))
	for dy in [6, 0, 12, -5, -11, 15]:
		for dx in [0, -5, 5, -10, 10, -15, 15]:
			var world := at + Vector2(dx, dy)
			if Board.from_world(world) != target: continue
			var point: Vector2 = ui._screen_point(world)
			if not ui._over_board(point) or ui._ball_at(point) >= 0: continue
			if aiming:
				if ui._attack_cell_at(point) != target: continue
			else:
				var picked: Node2D = ui.roster.pick(world)
				if picked != null and Board.from_world(picked.position) != target: continue
			return ui.get_global_transform() * point
	return Vector2(-1,-1)

func action(unit: Node2D, entry: String) -> void:
	var fields := entry.split("/")
	var origin := Board.from_world(unit.position)
	var dest := cell(fields[0])
	ui.deselect_actor()
	var at := point_for(origin, false)
	if not check(at.x >= 0, "角色可点选 %s" % origin): return
	await click(at)
	if not check(ui.selected and ui.actor == unit, "实际选中 %s" % ui.roster.records[unit].template): return
	if dest != origin:
		if not check(ui.reachable.has(dest), "移动终点可达 " + entry): return
		at = point_for(dest, false)
		if not check(at.x >= 0, "移动格可点击 " + entry): return
		await click(at)
		await idle()
		if not check(Board.from_world(unit.position) == dest and ui.moves_left == 0, "移动一次后扣除次数 " + entry): return
	if fields[1] == "-": return
	ui.begin_attack()
	var aim := cell(fields[1])
	at = point_for(aim, true)
	if not check(ui.targeting and aim in ui.attack_cells and at.x >= 0, "武器和鼠标可瞄准 " + entry): return
	await click(at)
	await idle()
	check(ui.combat.has_acted_this_round(unit) and ui.last_attack_cell == aim, "攻击正确格并结算 " + entry)

func run() -> void:
	root.size = Vector2i(1280,720)
	camp = Camp.instantiate()
	root.add_child(camp)
	await frames(5)
	camp.campaign.rng.seed = 1305
	for index in TURNS.size():
		var n := index + 1
		var title := "第%s关" % "一二三四五"[index]
		var second_route := n == 5 and full_defense
		var starting_cells: Array = ["D2","D5","D3"] if second_route else DEPLOY[index]
		var inputs: Array = FULL_DEFENSE if second_route else TURNS[index]
		var destination: Resource = camp._destination()
		if not check(destination.level_number == n and destination.validation_errors().is_empty(), "可加载第 %d 关" % n): break
		check(camp.deploy_btn.tooltip_text.begins_with(title), "营地开始键提示当前关数")
		var wallet: int = camp.dust_balance_g
		var coins: int = camp.upgrade_coins
		var runes: int = camp.forge_state.rune_inventory.size()
		var prior_crests: Array = camp.owned_crests.duplicate()
		await click(camp.deploy_btn.get_global_rect().get_center())
		if not check(camp.active_subscene != null and camp.active_subscene.level == destination, "实际出征进入指定地图"): break
		ui = camp.active_subscene.get_node("AttackInteraction")
		phase = ui.goblin_phase
		phase.rng.seed = 5032 if n == 1 else 5031 + index
		check(ui.is_deploying() and ui.deployment.units.size() == starting_cells.size(), "出战人数随剧情变化")
		for pos: String in starting_cells:
			await click(ui.get_global_transform() * ui._screen_point(Board.to_world(Vector2(cell(pos)))))
		check(ui.deployment.ready_to_finish(), "全部部署完成")
		await click(ui.end_turn_button.get_global_rect().get_center())
		await idle()
		check(ui.turn_hud.stage_label.text == title, "实战关卡牌使用同一序号")
		if n == 3:
			var topics := Tutorials.subjects(ui)
			check(topics.has("grass") and topics.has("wet"), "第三关实战有草地和潮湿的引导对象")
		await capture("0%d-opening" % n)
		var squad: Array = ui.deployment.units.duplicate()
		squad.reverse()
		for round_index in inputs.size():
			if not check(phase.round_index == round_index + 1 and not phase.is_finished(), "第%d关第%d轮可操作（实际 %d / %s / %s）" % [n,round_index+1,phase.round_index,phase.phase,phase.outcome]): break
			var expected: Array[Vector2i] = destination.mission.quake_cells(phase.round_index)
			check(phase.quake_warning == expected, "预告与本轮关卡坐标相同")
			for site in phase.reinforcements.pending:
				var wave: int = phase.reinforcements._source_waves[site]
				var kind: String = phase.reinforcements.pending[site]
				var allowed: bool = kind in destination.mission.enemy_pool
				if destination.reinforcement_waves.has(wave):
					allowed = destination.reinforcement_waves[wave].any(func(entry): return entry.cell == site and entry.template == kind)
				check(allowed and site not in expected, "洞口与关卡编排的兵种、位置及预警区一致")
			if n == 4 and round_index in [1,2,3]:
				await capture(["04-warning", "04-chasm", "04-wider-chasm"][round_index - 1])
			if n == 5 and round_index == 4:
				await capture("05-chasm")
			for j in squad.size():
				await action(squad[j], inputs[round_index][j])
				if failures > 0: quit(1); return
			if n == 1 and round_index == 0:
				check(phase.reinforcements.pending.has(cell("G5")), "首关预告当前第二波的洞口")
			await click(ui.end_turn_button.get_global_rect().get_center())
			await idle()
			if n == 2 and round_index == 0:
				check(ui.deployment.support_deployment, "第二波已出土，等待玩家部署援军")
				for pos in ["C4", "D6"]:
					await click(ui.get_global_transform() * ui._screen_point(Board.to_world(cell(pos))))
				check(ui.deployment.ready_to_finish(), "两名援军已选好落点")
				await click(ui.end_turn_button.get_global_rect().get_center())
				await idle()
				squad = [ui.deployment.units[1], ui.deployment.units[0], squad[0]]
			if n == 1 and round_index == 0:
				check(phase._goblins().size() == 2, "这条路线留空洞口，第二只地精如期出土")
			var board: Resource = ui.host.view.get_child(0).state
			for pos in expected:
				check(board.get_cell(pos).surface == "chasm", "预警格确实塌陷")
		if not check(phase.outcome == &"victory" and phase.completed_rounds == destination.turn_limit, "实际守完第%d关" % n): break
		check(ui.turn_hud.result_detail.text.begins_with(title + " · "), "战果与关卡牌序号一致")
		if ui.turn_hud.result_panel.running: await ui.turn_hud.result_panel.tally_finished
		await frames(3)
		var result: Dictionary = camp._battle_receipt.duplicate(true)
		var expected: Dictionary = result.chest.duplicate()
		var task_coins := 0
		for goal in destination.mission.bonus_goals:
			if destination.mission.goal_text(goal) not in result.goals: continue
			var item: String = destination.mission.reward_item(goal)
			var amount: int = Economy.objective_items(destination.mission.reward_for(goal))[item]
			if item == Economy.Rewards.NEW_LEGENDARY:
				var received: Array = result.mission_rewards.keys().filter(func(id): return Crests.DEFINITIONS.has(id) and Crests.DEFINITIONS[id].price_key == "legendary_crest")
				var known: Array = camp.crest_names.keys() + result.chest.keys()
				var possible := Economy.Rewards.new_legendary_crest(known, RandomNumberGenerator.new())
				check(received.size() == (0 if possible.is_empty() else 1), "传奇纹章从未获得的类型中发放一枚")
				if received.is_empty(): continue
				item = received[0]
				check(not known.any(func(id: String): return id == item or id.begins_with(item + "_")), "奖励不重复已获得的传奇纹章")
			expected[item] = int(expected.get(item, 0)) + amount
			if item == "coin": task_coins += amount
		check(result.rewards == expected and result.coins == int(expected.get("coin", 0)), "整张账单只发已完成的任务和拾取的宝箱")
		if second_route: check(task_coins == 2 and result.surviving == 3, "同种子双目标路线全保并领取两枚任务硬币")
		if n == 5: await capture("05-both-goals" if second_route else "05-result")
		await click(camp.subscene_host.find_child("ReturnToCampButton", true, false).get_global_rect().get_center())
		check(camp.campaign.index == n and camp.upgrade_coins == coins + result.coins, "只推进一次，发放实际硬币")
		check(camp.dust_balance_g == wallet + Economy.net_crystals(result), "按实际采集、宝箱水晶、利息和税额入账")
		check(camp.forge_state.rune_inventory.size() == runes + result.runes.size(), "结算中的符文进入正式锻造库存")
		print("首岛 ",n," 守住 ",result.surviving,"/",result.deployed," · ",result.goals," · 硬币 ",result.coins)
		if n == 1:
			check(camp.recruited_party() == ["ranger_1"], "首战回营只有艾琳")
			await capture("02-camp")
		if n == 2:
			check(camp.recruited_party().size() == 3, "第二关结束后，两位同伴带可用装备入营")
			var awarded: Array = camp.owned_crests.filter(func(id): return id not in prior_crests and id != "crest_common_druid")
			for kind: String in Crests.DEFINITIONS:
				var of_kind := awarded.filter(func(id): return Crests.texture_for(id) == Crests.texture_for(kind))
				check(of_kind.size() == result.chest.get(kind, 0), "第二关只按拾取宝箱的实际数量发放%s" % Crests.DEFINITIONS[kind].name)
	check(camp.attempt_depart() == ERR_UNAVAILABLE and camp.deploy_btn.disabled, "五关结算后停止出征")
	print("First island playtest failures=",failures)
	quit(1 if failures else 0)
