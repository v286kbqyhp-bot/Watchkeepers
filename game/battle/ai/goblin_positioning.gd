extends RefCounted
## 在试站后的棋盘上评价位置；攻击分与位置分分别进入选招器。

static func is_edge(cell: Vector2i) -> bool:
	return cell.x == 0 or cell.x == 7 or cell.y == 0 or cell.y == 7

static func score(cell: Vector2i, data: Dictionary, ground: Dictionary, occupants: Dictionary, buildings: Array[Vector2i], targeted: bool, ranged: bool, spawning: bool = false) -> int:
	if data.movement_power == 0:
		return 0
	var flying: bool = data.unit_type == "空中"
	var surface: String = ground.get("surface", "plain")
	if surface == "pit" and not flying:
		return -10
	if targeted:
		return -10
	if ground.get("sand_dust", false):
		return -2
	if ground.get("burning", false) and "burning" not in data.statuses:
		return -10
	if spawning:
		return -10
	if surface == "water" and not flying:
		return -5
	if is_edge(cell):
		return -2 if (cell.x == 0 or cell.x == 7) and (cell.y == 0 or cell.y == 7) else 0
	if ranged:
		return 5
	var nearest := 10
	for other: Vector2i in occupants:
		if occupants[other].kind != "player":
			continue
		var distance := absi(other.x - cell.x) + absi(other.y - cell.y)
		# 原作玩家单位查询最多搜索六步，仍占格的濒死玩家也在此查询内。
		if distance <= 6:
			nearest = mini(nearest, distance)
	for other in buildings:
		nearest = mini(nearest, absi(other.x - cell.x) + absi(other.y - cell.y))
	if nearest == 1:
		return 5
	return floori((10 - nearest) * 0.5)

static func _compare(candidate: Dictionary, best: Dictionary) -> int:
	var a: int = candidate.breakdown.position
	var b: int = best.breakdown.position
	if (a > 0 and b < 0) or (a < 0 and b > 0):
		return signi(a - b)
	if candidate.score != best.score:
		return signi(int(candidate.score) - int(best.score))
	return signi(a - b)

static func is_interior_attack(plan: Dictionary) -> bool:
	return plan.score > 0 and plan.breakdown.position >= 0 and not is_edge(plan.cell)

static func select(plans: Array[Dictionary], has_interior_attack: bool, rng: RandomNumberGenerator) -> Dictionary:
	var best: Array[Dictionary] = []
	var previous: Array[Dictionary] = []
	for plan in plans:
		if plan.breakdown.position < -10 or (has_interior_attack and is_edge(plan.cell)):
			continue
		var comparison := 1 if best.is_empty() else _compare(plan, best[0])
		if comparison > 0:
			previous = best
			best = [plan]
		elif comparison == 0:
			best.append(plan)
	if best.is_empty():
		return {}
	var winner: Dictionary = best[rng.randi_range(0, best.size() - 1)]
	# 仅最近一次被替换的优胜组有候补机会。抽到不合格的位置后继续不放回抽取。
	if not previous.is_empty() and rng.randi_range(0, 3) == 0:
		while not previous.is_empty():
			var alternate: Dictionary = previous.pop_at(rng.randi_range(0, previous.size() - 1))
			if is_interior_attack(alternate):
				return alternate
	return winner
