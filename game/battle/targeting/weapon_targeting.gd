extends RefCounted
## 按武器设计文档计算可选择格，不执行伤害或推动。
const Board = preload("res://battle/board/board_state.gd")
const IDS := ["weapon_sword","weapon_bow","weapon_staff","weapon_hammer"]
const NAMES := ["长剑","长弓","法杖","战锤"]
const DIRECTIONS := [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]
static func selection_cells(weapon: String, origin: Vector2i, state: Resource, occupied: Array[Vector2i]) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for direction in DIRECTIONS:
		if weapon in ["weapon_sword","weapon_hammer"]:
			var cell: Vector2i = origin+direction
			if Board.inside(cell): result.append(cell)
		elif weapon == "weapon_staff":
			for distance in range(2,5):
				var cell: Vector2i = origin+direction*distance
				if Board.inside(cell): result.append(cell)
		elif weapon == "weapon_bow":
			for distance in range(1,8):
				var cell: Vector2i = origin+direction*distance
				if not Board.inside(cell): break
				result.append(cell)
				var data: Dictionary = state.get_cell(cell)
				if cell in occupied or data.get("surface", "plain") == "stone" or data.get("obstacle", "") == "rock" or data.get("collector",false):
					break
	return result
