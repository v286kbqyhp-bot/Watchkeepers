extends Node
## 按入场顺序移动并锁定攻击，玩家行动后按同一顺序兑现仍有效的预告。
const Board = preload("res://battle/board/board_state.gd")
const Planner = preload("res://battle/ai/goblin_planner.gd")
const Rules = preload("res://battle/ai/goblin_rules.gd")
const Reinforcements = preload("res://battle/ai/goblin_reinforcements.gd")
signal changed
signal battle_finished(outcome: StringName)
signal ground_collapsed
var interaction: Control
var busy := false
var advancing := false
var phase := "ready"
var round_index := 0
var completed_rounds := 0
var outcome: StringName = &""
var turn_limit: int:
	get: return interaction.host.level.turn_limit
var intentions: Dictionary = {}
var last_plans: Array[Dictionary] = []
var weights: Resource = preload("res://battle/ai/default_goblin_weights.tres")
var rng := RandomNumberGenerator.new()
var reinforcements: Reinforcements
var quake_warning: Array[Vector2i] = []
var initial_collectors: Array[Vector2i] = []

func _ready() -> void:
	interaction.unit_state_changed.connect(_on_units_changed)

func enable_reinforcements() -> void:
	if reinforcements != null: return
	var world = interaction.host.view.get_child(0)
	reinforcements = Reinforcements.new()
	reinforcements.name = "GoblinReinforcements"
	reinforcements.interaction = interaction
	reinforcements.state = world.state
	reinforcements.mission = interaction.host.level.mission
	reinforcements.rng = rng
	world.add_child(reinforcements)
	reinforcements.populate_opening()

func is_final_round() -> bool:
	return round_index >= turn_limit

func is_finished() -> bool:
	return not outcome.is_empty()

func _on_units_changed() -> void:
	if phase == "telegraph" and not interaction.combat.busy and check_defeat(): return
	_refresh_telegraph()

func check_defeat() -> bool:
	if is_finished(): return true
	var mission: Resource = interaction.host.level.mission
	var survival_required: bool = mission != null and mission.require_party_survival
	if survival_required and not interaction.combat.fallen_party.is_empty():
		_finish_battle(&"defeat", "有队员坠入断层")
		return true
	var has_survivor: bool = interaction.roster.records.values().any(func(data): return data.kind == "player" and data.health > 0)
	if not has_survivor:
		_finish_battle(&"defeat", "全队濒死" if interaction.combat.fallen_party.is_empty() else "无人能继续作战")
		return true
	if survival_required: return false
	var state: Resource = interaction.host.view.get_child(0).state
	var collectors: Array[Vector2i] = state.flag_cells("collector")
	if (not collectors.is_empty() or not initial_collectors.is_empty()) and collectors.all(func(cell): return state.terrain_health(cell) == 0):
		_finish_battle(&"defeat", "采集器全部被摧毁")
		return true
	return false

func _party_standing() -> bool:
	return interaction.roster.records.values().all(func(data): return data.kind != "player" or data.health > 0)

func mission_goals() -> Dictionary:
	var level: Resource = interaction.host.level
	if outcome != &"victory" or level.mission == null: return {}
	return level.mission.completed_goals(interaction.host.view.get_child(0).state, initial_collectors,
		_party_standing(), interaction.combat.fallen_party, interaction.combat.party_damage_taken,
		reinforcements.blocked_goblins if reinforcements != null else 0)

func _finish_battle(result: StringName, reason: String) -> void:
	if is_finished(): return
	# 回合结算中提前战败也先收箱，再生成账单；行动中退出／战败不提前收取。
	if phase == "resolving": interaction.collect_round_chest()
	outcome = result
	phase = "round_complete"
	intentions.clear()
	_set_quake_warning([])
	refresh_intents()
	interaction.deselect_actor()
	if reinforcements != null: reinforcements.clear_pending()
	interaction.hint.text = reason
	changed.emit()
	battle_finished.emit(outcome)

func can_end_turn() -> bool:
	if busy or advancing or not interaction.combat.accepts_end_turn() or interaction.input_suspended or is_finished(): return false
	for unit in interaction.roster.records:
		if unit.anim_state == "walk": return false
	return phase in ["ready", "telegraph", "round_complete"]

func end_turn() -> void:
	if not can_end_turn(): return
	advancing = true
	interaction.deselect_actor()
	changed.emit()
	# 玩家收招时即可确认；已确认的回合只推进一次，倒地和碰撞按原顺序收尾。
	while interaction.combat.busy: await get_tree().process_frame
	# 攻击结算结束本轮；下一轮自动刷新行动，再移动和预告。
	if phase == "telegraph": await resolve_attacks()
	await start_next_round()
	advancing = false
	changed.emit()

func start_next_round() -> void:
	if busy or interaction.combat.busy or phase not in ["ready", "round_complete"] or is_finished(): return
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
	_refresh_telegraph()

func _refresh_telegraph() -> void:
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
	var occupied: Dictionary = interaction.roster.occupied()
	for cell in occupied:
		result[cell] = interaction.roster.records[occupied[cell]]
	return result

func _queued_shots(state: Resource) -> Array[Dictionary]:
	var shots: Array[Dictionary] = []
	for unit in intentions:
		if not is_instance_valid(unit) or not interaction.roster.records.has(unit): continue
		var intent: Dictionary = intentions[unit]
		var origin := Board.from_world(unit.position)
		if not _intent_can_fire(unit, intent, state): continue
		shots.append({"origin": origin, "direction": intent.direction, "distance": intent.distance, "attack": intent.attack})
	return shots

## 任务可指定相邻瞄准参数所在的世界格。传入 NO_TARGET 取消；跨回合与推动保留。
func set_priority_target(unit: Node2D, cell: Vector2i) -> bool:
	if not interaction.roster.records.has(unit) or (cell != Planner.NO_TARGET and not Board.inside(cell)):
		return false
	var data: Dictionary = interaction.roster.records[unit]
	if Rules.profile(data).is_empty():
		return false
	data.priority_target = cell
	return true

func plan() -> void:
	if busy or interaction.combat.busy or phase != "ready" or is_finished(): return
	interaction.roster.pull_legacy()
	var world = interaction.host.view.get_child(0)
	if round_index == 0: initial_collectors = world.state.flag_cells("collector")
	if check_defeat(): return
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
	var spawning: Dictionary = reinforcements.pending if reinforcements != null else {}
	for unit in _goblins():
		var data: Dictionary = interaction.roster.records[unit]
		var origin := Board.from_world(unit.position)
		var occupants := _occupants()
		var choice := Planner.choose(origin, data, world.state, occupants, weights, _queued_shots(world.state), rng, spawning)
		data.erase("just_emerged")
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
			data.target_history = choice.p2
		interaction.roster.refresh()
	var mission: Resource = interaction.host.level.mission
	if mission != null: _set_quake_warning(mission.quake_cells(round_index))
	if reinforcements != null:
		reinforcements.plan(round_index)
		interaction.hint.text = "地精已预告 · 选择角色移动和攻击"
	if mission != null:
		if not quake_warning.is_empty():
			interaction.hint.text = "地震将至 · 金色格将在敌方出手前塌陷"
		elif round_index == 1 and not mission.opening_tip.is_empty():
			interaction.hint.text = mission.opening_tip
	busy = false
	phase = "telegraph"
	refresh_intents()
	changed.emit()

func intent_aim(unit: Node2D, intent: Dictionary) -> Vector2i:
	var world = interaction.host.view.get_child(0)
	return Rules.attack_aim(Board.from_world(unit.position),intent.direction,intent.distance,intent.attack,world.state,interaction.roster.occupied())

func _intent_can_fire(unit: Node2D, intent: Dictionary, state: Resource) -> bool:
	var origin := Board.from_world(unit.position)
	return not intent.cancelled and Board.inside(origin + Vector2i(intent.direction)) \
		and not Rules.cannot_attack(interaction.roster.records[unit], state, origin)

## 悬停序号与回合结算共用这份待出手顺序。前一击造成的死亡或取消仍在逐击结算时复核。
func attack_order() -> Array:
	var ordered: Array = []
	if phase != "telegraph": return ordered
	var state: Resource = interaction.host.view.get_child(0).state
	for unit in _goblins():
		if intentions.has(unit) and _intent_can_fire(unit, intentions[unit], state):
			ordered.append(unit)
	return ordered

func refresh_intents() -> void:
	var world = interaction.host.view.get_child(0)
	var cells: Array[Vector2i] = []
	for unit in intentions.keys():
		if not is_instance_valid(unit) or not interaction.roster.records.has(unit):
			intentions.erase(unit)
			continue
		var intent: Dictionary = intentions[unit]
		var origin := Board.from_world(unit.position)
		# 推动使相邻瞄准格越界时，该预告失效；再把射手拉回也不会复活旧攻击。
		if not _intent_can_fire(unit, intent, world.state):
			intent.cancelled = true
			continue
		var aim := intent_aim(unit,intent)
		if aim != origin and Board.inside(aim) and aim not in cells: cells.append(aim)
	world.attack_intent.set_runtime_cells(cells)

func _set_quake_warning(cells: Array[Vector2i]) -> void:
	quake_warning = cells
	interaction.host.view.get_child(0).attack_intent.set_quake_cells(cells)

func resolve_attacks() -> void:
	if busy or interaction.combat.busy or phase != "telegraph": return
	var attackers := attack_order()
	busy = true
	phase = "resolving"
	interaction.deselect_actor()
	changed.emit()
	# 落点在玩家操作前已经公开。先整批塌陷，再按幸存者的预告顺序出手。
	var state: Resource = interaction.host.view.get_child(0).state
	var collapsing := quake_warning
	_set_quake_warning([])
	var ground_changed := false
	for cell in collapsing:
		if state.get_cell(cell).get("surface") == "chasm": continue
		if state.set_cell(cell, {"surface":"chasm"}):
			ground_changed = true
	if ground_changed:
		ground_collapsed.emit()
		check_defeat()
	for unit in attackers:
		if is_finished(): break
		refresh_intents()
		# 前一击可能已击杀并移除本只敌人；清理过期预告后再取这一手。
		if not is_instance_valid(unit) or not intentions.has(unit): continue
		var intent: Dictionary = intentions[unit]
		intentions.erase(unit) # 本次意图只消费一次；不会重新选择目标。
		if intent.cancelled: continue
		if interaction.combat.start_enemy(unit,intent.direction,intent.distance,intent.attack):
			while interaction.combat.busy: await get_tree().process_frame
			if check_defeat(): break
	intentions.clear()
	refresh_intents()
	# 敌方攻击结束后收取，必须早于援军部署和最终胜利账单。
	if not is_finished(): interaction.collect_round_chest()
	if not check_defeat() and reinforcements != null and not is_final_round():
		var emerged_waves: PackedInt32Array = await reinforcements.emerge()
		if not is_finished() and interaction.deployment != null:
			if await interaction.deployment.begin_support(emerged_waves):
				completed_rounds = round_index
				busy = false
				changed.emit()
				return
	busy = false
	if not is_finished():
		completed_rounds = round_index
		phase = "round_complete"
		if is_final_round():
			var mission: Resource = interaction.host.level.mission
			if mission != null and mission.require_party_survival and not _party_standing():
				_finish_battle(&"defeat", "最后一回合结束时仍有队员濒死")
			else:
				_finish_battle(&"victory", "已守完全部 %d 回合" % turn_limit)
		else:
			interaction.hint.text = "本回合已结束"
	interaction.roster.refresh()
	changed.emit()
