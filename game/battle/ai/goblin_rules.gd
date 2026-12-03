extends RefCounted
## 当前仅接入作者确认的基础地精：相邻单格普通攻击，不推动、不附加技能。
const Board = preload("res://battle/board/board_state.gd")
static func profile(data: Dictionary) -> Dictionary:
	if data.template == "dragon":
		return {"id":"roar","min":1,"max":1,"push":false,"animation":"weapon_roar"}
	if data.template == "goblin_raider":
		return {"id":"strike","min":1,"max":1,"push":false,"animation":"weapon_sword"}
	return {}
static func cannot_attack(data: Dictionary, state: Resource, cell: Vector2i) -> bool:
	return data.health <= 0 or "dust" in data.statuses or state.get_cell(cell).get("sand_dust",false)
static func passable(cell: Vector2i, state: Resource, _occupants: Dictionary, airborne: bool) -> bool:
	if not Board.inside(cell): return false
	var ground: Dictionary = state.get_cell(cell)
	if ground.get("collector",false) or ground.get("obstacle","") == "rock" or ground.get("surface","plain") == "stone": return false
	if not airborne and ground.get("surface","") == "pit": return false
	# 作者确认：怪物可穿过角色／怪物；只能在未占用格结束移动。
	return true
