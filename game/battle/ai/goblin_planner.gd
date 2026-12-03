extends RefCounted
## 基础地精试跑。攻击分来自新版文档；移动/同分兜底为本作调试策略，不宣称还原原作选招器。
const Board = preload("res://battle/board/board_state.gd")
const Rules = preload("res://battle/ai/goblin_rules.gd")
const DEFAULT_WEIGHTS = preload("res://battle/ai/default_goblin_weights.tres")
const DIRECTIONS := [Vector2i.UP,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.DOWN]

static func reachable(origin: Vector2i, data: Dictionary, state: Resource, occupants: Dictionary) -> Dictionary:
	var paths := {origin:[origin]}
	if data.get("movement_locked_after_attack",false): return paths
	var frontier: Array[Vector2i] = [origin]
	while not frontier.is_empty():
		var cell: Vector2i = frontier.pop_front()
		if paths[cell].size()-1 >= data.movement_power: continue
		for direction in DIRECTIONS:
			var next: Vector2i = cell+direction
			if paths.has(next) or not Rules.passable(next,state,occupants,data.unit_type == "空中"): continue
			paths[next] = paths[cell].duplicate()
			paths[next].append(next)
			frontier.append(next)
	return paths

static func attack_score(aim: Vector2i, origin: Vector2i, data: Dictionary, state: Resource, occupants: Dictionary, weights: Resource = DEFAULT_WEIGHTS, coordination: Dictionary = {}, attack_cell: Vector2i = Vector2i(-1,-1)) -> int:
	var victim: Dictionary = occupants.get(aim,{}) if aim != origin else {}
	if not victim.is_empty():
		if victim.kind == "player":
			if victim.health <= 0: return weights.nothing_score
			if victim.health == 1: return weights.one_hp_player_score
			var support := support_damage(aim,origin if attack_cell == Vector2i(-1,-1) else attack_cell,origin,state,occupants,coordination)
			# 已足以致死的旧预告不让额外一击再次获得合击奖励。
			var committed: int = coordination.get("committed",{}).get(aim,0)
			if data.attack_power > 0 and support > 0 and committed < victim.health and support+data.attack_power >= victim.health:
				return weights.coordinated_lethal_score
			return weights.wounded_player_score if victim.health < victim.max_health else weights.enemy_score
		if victim.kind == "goblin" and data.attack_power > 0: return weights.friendly_damage
	if state.get_cell(aim).get("collector",false) and state.terrain_health(aim) > 0: return weights.building_score
	return weights.nothing_score

static func choose(origin: Vector2i, data: Dictionary, state: Resource, occupants: Dictionary, weights: Resource = DEFAULT_WEIGHTS, coordination: Dictionary = {}) -> Dictionary:
	var attack := Rules.profile(data)
	if attack.is_empty(): return {}
	var paths := reachable(origin,data,state,occupants)
	var best := {}
	for cell: Vector2i in paths:
		if cell != origin and occupants.has(cell): continue
		if Rules.cannot_attack(data,state,cell): continue
		for direction in DIRECTIONS:
			var aim: Vector2i = cell+direction
			if not Board.inside(aim): continue
			var score := attack_score(aim,origin,data,state,occupants,weights,coordination,cell)
			if score <= 0: continue
			var choice := {"cell":cell,"path":paths[cell],"steps":paths[cell].size()-1,"score":score,"attack":attack,"direction":direction,"distance":1,"aim":aim,"breakdown":{"attack":score}}
			if _better(choice,best): best = choice
	if not best.is_empty(): return best
	# 试跑兜底：不能命中时靠近最近活角色或采集器；无目标/无通路则原地等待。
	var distances := _target_distances(data,state,occupants)
	var approach := {"cell":origin,"path":[origin],"steps":0,"score":0,"attack":{},"breakdown":{},"remaining":distances.get(origin,999)}
	for cell: Vector2i in paths:
		if cell != origin and occupants.has(cell): continue
		var candidate := {"cell":cell,"path":paths[cell],"steps":paths[cell].size()-1,"score":0,"attack":{},"breakdown":{},"remaining":distances.get(cell,999)}
		if candidate.remaining < approach.remaining or (candidate.remaining == approach.remaining and _better(candidate,approach)):
			approach = candidate
	return approach

static func support_damage(aim: Vector2i, attack_cell: Vector2i, origin: Vector2i, state: Resource, occupants: Dictionary, coordination: Dictionary) -> int:
	# 相邻攻击最多四个站位；用位掩码匹配，每只后续怪物最多一次、每格最多一只。
	# 不提前移动或扣血，不把多个怪物抢同一站位算成可实现的合击。
	var assignments := {0:0}
	for ally in coordination.get("allies",[]):
		var data: Dictionary = ally.data
		if data.health <= 0 or data.attack_power <= 0: continue
		var profile := Rules.profile(data)
		if profile.is_empty() or profile.min != 1 or profile.max != 1: continue
		var next := assignments.duplicate()
		for i in range(DIRECTIONS.size()):
			var cell: Vector2i = aim+DIRECTIONS[i]
			if cell == attack_cell or not ally.paths.has(cell) or Rules.cannot_attack(data,state,cell): continue
			if occupants.has(cell) and cell != ally.origin and cell != origin: continue
			var bit := 1 << i
			for mask: int in assignments:
				if mask & bit: continue
				var merged := mask | bit
				next[merged] = maxi(next.get(merged,0),assignments[mask]+data.attack_power)
		assignments = next
	var best := 0
	for damage: int in assignments.values(): best = maxi(best,damage)
	return best+int(coordination.get("committed",{}).get(aim,0))

static func _better(a: Dictionary, b: Dictionary) -> bool:
	if b.is_empty(): return true
	if a.score != b.score: return a.score > b.score
	if a.steps != b.steps: return a.steps < b.steps
	if a.cell.y != b.cell.y: return a.cell.y < b.cell.y
	return a.cell.x < b.cell.x

static func _target_distances(data: Dictionary, state: Resource, occupants: Dictionary) -> Dictionary:
	var distances := {}
	var frontier: Array[Vector2i] = []
	for cell in state.flag_cells("collector"):
		if state.terrain_health(cell) > 0: distances[cell] = 0; frontier.append(cell)
	for cell in occupants:
		if occupants[cell].kind == "player" and occupants[cell].health > 0: distances[cell] = 0; frontier.append(cell)
	while not frontier.is_empty():
		var cell: Vector2i = frontier.pop_front()
		for direction in DIRECTIONS:
			var next: Vector2i = cell+direction
			if distances.has(next) or not Rules.passable(next,state,occupants,data.unit_type == "空中"): continue
			distances[next] = distances[cell]+1
			frontier.append(next)
	return distances
