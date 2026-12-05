extends RefCounted
## 为一名敌人试算可达格，再选站位与武器方向。试算只替换占位表，不移动真实单位。
const Board = preload("res://battle/board/board_state.gd")
const Rules = preload("res://battle/ai/goblin_rules.gd")
const Positioning = preload("res://battle/ai/goblin_positioning.gd")
const DEFAULT_WEIGHTS = preload("res://battle/ai/default_goblin_weights.tres")
const DIRECTIONS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const PATH_DIRECTIONS := [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]
const NO_TARGET := Vector2i(-1, -1)

static func reachable(origin: Vector2i, data: Dictionary, state: Resource, occupants: Dictionary) -> Dictionary:
	var paths := {origin: [origin]}
	if data.get("movement_locked_after_attack", false):
		return paths
	var frontier: Array[Vector2i] = [origin]
	var index := 0
	while index < frontier.size():
		var cell := frontier[index]
		index += 1
		if paths[cell].size() - 1 >= data.movement_power:
			continue
		for direction in PATH_DIRECTIONS:
			var next: Vector2i = cell + direction
			if paths.has(next) or not Rules.passable(next, state, occupants, data.unit_type == "空中"):
				continue
			paths[next] = paths[cell] + [next]
			frontier.append(next)
	return paths

static func _score_list(hits: Array, state: Resource, occupants: Dictionary, weights: Resource) -> int:
	var total := 0
	for hit in hits:
		var cell: Vector2i = hit.cell
		if not Board.inside(cell):
			continue
		var victim: Dictionary = occupants.get(cell, {})
		match victim.get("kind", ""):
			"player":
				if victim.health <= 0:
					total = weights.nothing_score
				else:
					total += weights.enemy_score
			"goblin":
				total += weights.friendly_damage if hit.damage > 0 else weights.nothing_score
			_:
				if hit.damage > 0 and state.terrain_kind(cell) == "collector" and state.terrain_health(cell) > 0:
					total += weights.building_score
				else:
					total += weights.nothing_score
	return total

static func score_effects(instant: Array, queued: Array, state: Resource, occupants: Dictionary, weights: Resource = DEFAULT_WEIGHTS) -> int:
	var immediate := _score_list(instant, state, occupants, weights)
	if immediate < -20:
		return -100
	return immediate if queued.is_empty() else _score_list(queued, state, occupants, weights)

static func attack_score(aim: Vector2i, origin: Vector2i, data: Dictionary, state: Resource, occupants: Dictionary, weights: Resource = DEFAULT_WEIGHTS) -> int:
	if aim == origin:
		return weights.nothing_score
	return score_effects([], Rules.queued_hits(aim, data.attack_power), state, occupants, weights)

static func _target_modifier(p2: Vector2i, data: Dictionary) -> int:
	if p2 == data.get("priority_target", NO_TARGET):
		return 10
	if p2 == data.get("target_history", NO_TARGET):
		return -5
	return 0

static func _attack_from(cell: Vector2i, data: Dictionary, attack: Dictionary, state: Resource, occupants: Dictionary, weights: Resource, rng: RandomNumberGenerator) -> Dictionary:
	var best := 0
	var ties: Array[Dictionary] = []
	for direction: Vector2i in DIRECTIONS:
		var p2 := cell + direction
		if not Board.inside(p2):
			continue
		var aim := Rules.attack_aim(cell, direction, 1, attack, state, occupants)
		var raw := attack_score(aim, cell, data, state, occupants, weights)
		var modifier := _target_modifier(p2, data)
		var score := raw + modifier
		if raw > 0 and score <= 0:
			score = 1
		if score <= 0 or score < best:
			continue
		if score > best:
			ties.clear()
			best = score
		ties.append({"direction": direction, "p2": p2, "aim": aim, "distance": absi(aim.x - cell.x) + absi(aim.y - cell.y),
			"attack": attack, "score": score, "breakdown": {"attack": score, "effect": raw, "target_modifier": modifier}})
	if ties.is_empty():
		return {}
	return ties[rng.randi_range(0, ties.size() - 1)]

static func choose(origin: Vector2i, data: Dictionary, state: Resource, occupants: Dictionary, weights: Resource = DEFAULT_WEIGHTS, shots: Array = [], rng: RandomNumberGenerator = null, spawning: Dictionary = {}) -> Dictionary:
	var attack := Rules.profile(data)
	if attack.is_empty() or data.health <= 0:
		return {}
	if rng == null:
		rng = RandomNumberGenerator.new()
	var paths := reachable(origin, data, state, occupants)
	var cells := paths.keys()
	cells.erase(origin)
	cells.sort() # 原作按 x、y 升序枚举空落点，再单独检查原站位。
	cells.append(origin)
	var buildings: Array[Vector2i] = state.flag_cells("collector").filter(func(c): return state.terrain_health(c) > 0)
	var simulated := occupants.duplicate()
	simulated.erase(origin)
	var plans: Array[Dictionary] = []
	var opening_moves: Array[Dictionary] = []
	var has_interior_attack := false
	for cell: Vector2i in cells:
		if simulated.has(cell) or (has_interior_attack and Positioning.is_edge(cell)):
			continue
		simulated[cell] = data
		var targeted := Rules.is_targeted(cell, shots, state, simulated)
		var ground: Dictionary = state.get_cell(cell)
		var position := Positioning.score(cell, data, ground, simulated, buildings, targeted, attack.get("ray", false), spawning.has(cell))
		var plan := {"cell": cell, "path": paths[cell], "steps": paths[cell].size() - 1, "score": 0, "aim": NO_TARGET,
			"p2": NO_TARGET, "attack": {}, "breakdown": {"attack": 0, "effect": 0, "target_modifier": 0}}
		if not Rules.cannot_attack(data, state, cell):
			var strike := _attack_from(cell, data, attack, state, simulated, weights, rng)
			if not strike.is_empty():
				plan.merge(strike, true)
		plan.breakdown.position = position
		simulated.erase(cell)
		plans.append(plan)
		# 空角格的位置分为 −2；沙尘也可能得 −2，但不能把新怪引入沙尘或其他险格。
		if data.get("just_emerged", false) and cell != origin and (position >= 0 or (position == -2 and not ground.get("sand_dust", false))):
			opening_moves.append(plan)
		if Positioning.is_interior_attack(plan):
			has_interior_attack = true
	var choice := Positioning.select(plans, has_interior_attack, rng)
	if not opening_moves.is_empty() and choice.get("cell", origin) == origin and choice.get("attack", {}).is_empty():
		return Positioning.select(opening_moves, has_interior_attack, rng)
	return choice
