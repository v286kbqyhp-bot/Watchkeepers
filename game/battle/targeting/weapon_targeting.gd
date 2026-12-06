extends RefCounted
## 按武器设计文档计算可选择格，不执行伤害或推动。
const Board = preload("res://battle/board/board_state.gd")
const IDS := ["weapon_sword","weapon_bow","weapon_staff","weapon_hammer"]
const NAMES := ["长剑","长弓","法杖","战锤"]
const DIRECTIONS := [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]
static func damage_cells(weapon: String, origin: Vector2i, aim: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = [aim]
	if weapon == "weapon_hammer":
		var direction := (aim-origin).sign()
		var side := Vector2i(-direction.y,direction.x)
		for cell in [aim+side,aim-side]:
			if Board.inside(cell): result.append(cell)
	return result

static func push_directions(weapon: String, origin: Vector2i, aim: Vector2i, pull := false) -> Dictionary:
	var effects := {}
	var multiplier := -1 if pull else 1
	if weapon == "weapon_staff":
		for direction: Vector2i in DIRECTIONS:
			if Board.inside(aim+direction): effects[aim+direction] = direction * multiplier
	else:
		for cell in damage_cells(weapon,origin,aim): effects[cell] = (aim-origin).sign() * multiplier
	return effects

static func selection_cells(weapon: String, origin: Vector2i, state: Resource, occupied: Array[Vector2i]) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for direction in DIRECTIONS:
		if weapon in ["weapon_sword","weapon_hammer"]:
			var cell: Vector2i = origin+direction
			if Board.inside(cell): result.append(cell)
		elif weapon == "weapon_staff":
			for distance in range(2, Board.SIDE):
				var cell: Vector2i = origin+direction*distance
				if not Board.inside(cell): break
				result.append(cell)
		elif weapon == "weapon_bow":
			for distance in range(1,8):
				var cell: Vector2i = origin+direction*distance
				if not Board.inside(cell): break
				result.append(cell)
				var data: Dictionary = state.get_cell(cell)
				if cell in occupied or data.get("surface", "plain") == "stone" or data.get("obstacle", "") == "rock" or data.get("collector",false):
					break
	return result
