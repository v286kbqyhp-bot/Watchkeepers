extends RefCounted
## 只读的 1 格推动预览；不提交位移、伤害或地形变化。
const Board = preload("res://battle/board/board_state.gd")
const Weapons = preload("res://battle/targeting/weapon_targeting.gd")

static func predict(weapon: String, origin: Vector2i, aim: Vector2i, state: Resource, units: Dictionary, fixed: Array[Vector2i] = [], pull: bool = false) -> Array[Dictionary]:
	var occupied: Array[Vector2i] = []
	for cell: Vector2i in units: occupied.append(cell)
	if aim not in Weapons.selection_cells(weapon, origin, state, occupied): return []
	var effects := Weapons.push_directions(weapon,origin,aim)
	if pull:
		var pulled := {}
		for cell: Vector2i in effects:
			pulled[cell] = -effects[cell]
		effects = pulled
	return predict_effects(effects,state,units,fixed)

static func predict_effects(effects: Dictionary, state: Resource, units: Dictionary, fixed: Array[Vector2i] = []) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for cell: Vector2i in effects:
		if not units.has(cell) or cell in fixed: continue
		var direction: Vector2i = effects[cell]
		var destination := cell + direction
		var blocked := ""
		if not Board.inside(destination): blocked = "edge"
		elif units.has(destination): blocked = "unit"
		else:
			var data: Dictionary = state.get_cell(destination)
			if data.get("collector",false): blocked = "terrain"
			elif data.get("obstacle", "") == "rock" or data.get("surface", "plain") == "stone": blocked = "stone"
		result.append({"cell":cell, "direction":direction, "destination":destination,
			"unit":units[cell], "blocked":blocked,
			"contact":Board.to_world(Vector2(cell) + Vector2(direction) * 0.5)})
	return result
