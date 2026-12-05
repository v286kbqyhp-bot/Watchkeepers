extends RefCounted
## 已接入基础近战、飞行近战和直线首阻挡射击；均不推动。
const Board = preload("res://battle/board/board_state.gd")
static func profile(data: Dictionary) -> Dictionary:
	if data.template == "dragon":
		return {"id":"roar","min":1,"max":1,"push":false,"animation":"weapon_roar"}
	if data.template == "goblin_raider":
		return {"id":"strike","min":1,"max":1,"push":false,"animation":"weapon_sword"}
	if data.template == "goblin_archer":
		return {"id":"arrow","min":1,"max":7,"push":false,"animation":"weapon_bow","ray":true}
	return {}

static func attack_aim(origin: Vector2i, direction: Vector2i, distance: int, attack: Dictionary, state: Resource, occupants: Dictionary) -> Vector2i:
	if not attack.get("ray",false): return origin+direction*distance
	var aim := origin
	for step in range(1,8):
		var cell := origin+direction*step
		if not Board.inside(cell): break
		aim = cell
		var ground: Dictionary = state.get_cell(cell)
		if occupants.has(cell) or ground.get("collector",false) or ground.get("obstacle","") == "rock" or ground.get("surface","") == "stone": break
	return aim # 没有阻挡时射向该方向边缘，不追踪原目标，也不穿透。

## 三种基础武器的排队效果都是一次单格命中。传入按当时占位求得的终点。
static func queued_hits(aim: Vector2i, power: int) -> Array[Dictionary]:
	var hits: Array[Dictionary] = []
	if Board.inside(aim):
		hits.append({"cell": aim, "damage": power})
	return hits

static func is_targeted(cell: Vector2i, shots: Array, state: Resource, occupants: Dictionary) -> bool:
	for shot in shots:
		var aim := attack_aim(shot.origin, shot.direction, shot.distance, shot.attack, state, occupants)
		if aim != shot.origin and aim == cell:
			return true
	return false

static func grounded_in_pit(data: Dictionary, ground: Dictionary) -> bool:
	return ground.get("surface") == "pit" and data.get("unit_type", "陆地") != "空中"

static func attack_block_reason(data: Dictionary, state: Resource, cell: Vector2i) -> StringName:
	if data.health <= 0: return &"dying"
	var ground: Dictionary = state.get_cell(cell)
	if grounded_in_pit(data, ground): return &"pit"
	if "dust" in data.statuses or ground.get("sand_dust", false): return &"dust"
	return &""

static func cannot_attack(data: Dictionary, state: Resource, cell: Vector2i) -> bool:
	return attack_block_reason(data, state, cell) != &""

static func passable(cell: Vector2i, state: Resource, _occupants: Dictionary, airborne: bool) -> bool:
	# 作者确认：怪物可穿过角色／怪物；只能在未占用格结束移动。
	return state.terrain_allows_entry(cell, airborne, airborne)
