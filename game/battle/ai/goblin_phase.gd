extends Node
## 评分试跑的两阶段入口；完整回合／波次／燃烧结算／胜负另行接入。
const Board = preload("res://battle/board/board_state.gd")
const Planner = preload("res://battle/ai/goblin_planner.gd")
const Rules = preload("res://battle/ai/goblin_rules.gd")
signal changed
var interaction: Control
var busy := false
var advancing := false
var phase := "ready"
var round_index := 0
var intentions: Dictionary = {}
var last_plans: Array[Dictionary] = []
var weights: Resource = preload("res://battle/ai/default_goblin_weights.tres")

func can_end_turn() -> bool:
	if busy or advancing or interaction.combat.busy or interaction.input_suspended: return false
	for unit in interaction.roster.records:
		if unit.anim_state == "walk": return false
	return phase in ["ready", "telegraph", "round_complete"]

func end_turn() -> void:
	if not can_end_turn(): return
	advancing = true
	interaction.deselect_actor()
	changed.emit()
	# 攻击结算与下一轮移动是两个明确操作，不能同一次点击连续执行。
	if phase == "telegraph": await resolve_attacks()
	else: await start_next_round()
	advancing = false
	changed.emit()

func start_next_round() -> void:
	if busy or interaction.combat.busy or phase not in ["ready", "round_complete"]: return
	_begin_enemy_turn()
	phase = "ready"
	await plan()

func _begin_enemy_turn() -> void:
	# 只在显式回合边界刷新；攻击后的 plan() 不能清掉本回合移动锁。
	for unit in _goblins():
		var data: Dictionary = interaction.roster.records[unit]
		data.movement_locked_after_attack = false
		data.moves_left = 1
		data.history.clear()
		interaction.roster.push_legacy(unit)

func _process(_delta: float) -> void:
	if phase == "telegraph": refresh_intents()

func _goblins() -> Array:
	var units: Array = []
	for unit in interaction.roster.records:
		var data: Dictionary = interaction.roster.records[unit]
		if data.kind == "goblin" and not Rules.profile(data).is_empty() and data.health > 0: units.append(unit)
	units.sort_custom(func(a, b): return interaction.roster.records[a].id < interaction.roster.records[b].id)
	return units

func _occupants() -> Dictionary:
	var result := {}
	for cell in interaction.roster.occupied():
		result[cell] = interaction.roster.records[interaction.roster.unit_at(cell)].duplicate(true)
	return result

func _coordination_for(current: Node2D, occupants: Dictionary) -> Dictionary:
	var state = interaction.host.view.get_child(0).state
	var committed := {}
	for unit in intentions:
		var intent: Dictionary = intentions[unit]
		var data: Dictionary = interaction.roster.records[unit]
		if data.id >= interaction.roster.records[current].id: continue
		var origin := Board.from_world(unit.position)
		if intent.cancelled or Rules.cannot_attack(data,state,origin): continue
		var aim: Vector2i = origin+intent.direction*intent.distance
		committed[aim] = committed.get(aim,0)+maxi(0,data.attack_power)
	var allies: Array[Dictionary] = []
	for unit in _goblins():
		var data: Dictionary = interaction.roster.records[unit]
		if data.id <= interaction.roster.records[current].id: continue
		var origin := Board.from_world(unit.position)
		allies.append({"origin":origin,"data":data,"paths":Planner.reachable(origin,data,state,occupants)})
	return {"committed":committed,"allies":allies}

func plan() -> void:
	if busy or interaction.combat.busy or phase != "ready": return
	interaction.roster.pull_legacy()
	busy = true
	phase = "planning"
	round_index += 1
	intentions.clear()
	last_plans.clear()
	interaction.deselect_actor()
	changed.emit()
	for unit in interaction.roster.records:
		var data: Dictionary = interaction.roster.records[unit]
		if data.kind == "player" and data.health > 0:
			data.moves_left = 1
			data.movement_locked_after_attack = false
			data.history.clear()
			interaction.roster.push_legacy(unit)
	var world = interaction.host.view.get_child(0)
	for unit in _goblins():
		var data: Dictionary = interaction.roster.records[unit]
		var origin := Board.from_world(unit.position)
		var occupants := _occupants()
		var choice := Planner.choose(origin,data,world.state,occupants,weights,_coordination_for(unit,occupants))
		if choice.is_empty(): continue
		choice.unit_id = data.id
		last_plans.append(choice.duplicate(true))
		if choice.cell != origin:
			var path: Array[Vector2i] = []
			path.assign(choice.path)
			unit.position = Board.to_world(Vector2(choice.cell))
			unit.walk_along_cells(path)
			if unit == interaction.enemy: interaction.target_cell = choice.cell
			while unit.anim_state == "walk": await get_tree().process_frame
		if not choice.attack.is_empty() and not Rules.cannot_attack(data,world.state,choice.cell):
			unit.set_facing_dir(choice.direction)
			intentions[unit] = {"direction":choice.direction,"distance":choice.distance,"attack":choice.attack.duplicate(true),"cancelled":false}
		interaction.roster.refresh()
	busy = false
	phase = "telegraph"
	refresh_intents()
	changed.emit()

func refresh_intents() -> void:
	var world = interaction.host.view.get_child(0)
	var cells: Array[Vector2i] = []
	for unit in intentions.keys():
		if not is_instance_valid(unit) or not interaction.roster.records.has(unit):
			intentions.erase(unit)
			continue
		var intent: Dictionary = intentions[unit]
		var origin := Board.from_world(unit.position)
		if Rules.cannot_attack(interaction.roster.records[unit],world.state,origin): intent.cancelled = true
		var aim: Vector2i = origin+intent.direction*intent.distance
		if not intent.cancelled and Board.inside(aim) and aim not in cells: cells.append(aim)
	world.attack_intent.set_runtime_cells(cells)

func resolve_attacks() -> void:
	if busy or interaction.combat.busy or phase != "telegraph": return
	refresh_intents()
	busy = true
	phase = "resolving"
	interaction.deselect_actor()
	changed.emit()
	for unit in _goblins():
		if not intentions.has(unit): continue
		refresh_intents()
		var intent: Dictionary = intentions[unit]
		intentions.erase(unit) # 本次意图只消费一次；不会重新选择目标。
		if intent.cancelled: continue
		if interaction.combat.start_enemy(unit,intent.direction,intent.distance,intent.attack):
			while interaction.combat.busy: await get_tree().process_frame
	intentions.clear()
	busy = false
	phase = "round_complete"
	interaction.hint.text = "本回合已结束 · 点击开始下一回合"
	refresh_intents()
	interaction.roster.refresh()
	changed.emit()
