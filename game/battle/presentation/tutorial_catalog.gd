extends RefCounted
## 只从实际战场找首次讲解对象；不生成单位、地形或演示资产。
const Board := preload("res://battle/board/board_state.gd")
const Hints := preload("res://battle/presentation/hover_descriptions.gd")
const ENEMIES := {
	"goblin_raider": ["基础地精", "攻击上下左右相邻一格。\n\n可以通过移动或推动，让它的攻击落空。"],
	"goblin_archer": ["射箭地精", "沿锁定的方向直线射击，命中第一个单位或障碍。\n\n注意它的射击通路。"],
	"dragon": ["飞行龙", "飞行龙会飞越地洞和断层，并攻击上下左右相邻一格。"],
}
const TERRAIN := {
	"rock": ["岩石", "岩石有 2 点耐久，阻挡通行和射击。\n\n攻击、碰撞或堵洞会损耗耐久；耐久耗尽后碎裂。"],
	"grass": ["草地与燃烧", "法杖命中草地会将它点燃。\n\n陆地单位停在火上会燃烧，回合结束受到 1 点伤害。进入水地或沙地可灭火。"],
	"wet": ["潮湿", "陆地单位停在水地时会获得潮湿，并熄灭身上的火焰。"],
	"sand": ["沙地与沙尘", "攻击命中沙地会扬起沙尘。\n\n沙尘中的单位无法攻击，沙尘会持续到本场战斗结束。"],
	"pit": ["地洞", "陆地角色可以走过或停在地洞，洞内无法攻击，离开后恢复。\n\n陆地怪物落入地洞会死亡；空中单位可正常行动。"],
	"quake": ["地震与断层", "预警格会在本轮敌方攻击前塌陷。\n\n陆地单位脚下塌陷或被推入断层时会退场；空中单位可飞越和停留。"],
}

static func subjects(ui: Control) -> Dictionary:
	var found := {}
	var world = ui.host.view.get_child(0)
	var state = world.state
	var waves = ui.goblin_phase.reinforcements
	if waves != null:
		for cell: Vector2i in waves.pending:
			if waves.warns_at(cell):
				found["emergence"] = {"title":"出怪洞与堵洞", "body":"敌人会在回合结束时从裂纹处钻出。\n\n用单位或岩石堵住洞口，可阻止这次出土，但堵洞者会受到 1 点伤害。洞口会保留到下次尝试。", "cell":cell}
				break
	for unit: Node2D in ui.roster.records:
		if not unit.is_visible_in_tree() or unit.anim_state == "emerging": continue
		var data: Dictionary = ui.roster.records[unit]
		if data.kind == "goblin" and data.health > 0 and ENEMIES.has(data.template):
			var enemy: Array = ENEMIES[data.template]
			var id := "enemy_" + str(data.template)
			if not found.has(id): found[id] = {"title":enemy[0], "body":enemy[1], "unit":unit}
		if data.unit_type == "空中" and data.health > 0 and not found.has("air"):
			found["air"] = {"title":"空中单位", "body":"空中单位可以飞越和停在地洞、断层上，也能在地洞上攻击。", "unit":unit}
		if data.kind == "player" and (data.health <= 0 or "dying" in data.statuses) and not found.has("dying"):
			found["dying"] = {"title":"濒死", "body":Hints.STATUSES.dying.body, "unit":unit}
		if "wet" in data.statuses and not found.has("wet"):
			found["wet"] = {"title":TERRAIN.wet[0], "body":TERRAIN.wet[1], "unit":unit}
		if "burning" in data.statuses and not found.has("grass"):
			found["grass"] = {"title":TERRAIN.grass[0], "body":TERRAIN.grass[1], "unit":unit}
	for cell: Vector2i in ui.goblin_phase.quake_warning:
		found["quake"] = {"title":TERRAIN.quake[0], "body":TERRAIN.quake[1], "cell":cell}
		break
	for cell: Vector2i in state.cells:
		var data: Dictionary = state.get_cell(cell)
		var surface: String = str(data.get("surface", "plain"))
		var id := "rock" if state.terrain_kind(cell) == "rock" else {"grass":"grass", "water":"wet", "sand":"sand", "pit":"pit", "chasm":"quake"}.get(surface, "") as String
		if data.get("burning", false) and id.is_empty(): id = "grass"
		if id.is_empty() or found.has(id): continue
		found[id] = {"title":TERRAIN[id][0], "body":TERRAIN[id][1], "cell":cell}
	return found

static func available(ui: Control) -> Array:
	var ids: Array = ["harvest", "round", "portrait", "restart"]
	if ui.can_undo_last_action(): ids.append("undo")
	if ui.has_unclaimed_chest(): ids.append("chest")
	var found := subjects(ui)
	for id in ["emergence", "enemy_goblin_raider", "enemy_goblin_archer", "enemy_dragon", "rock", "grass", "wet", "sand", "pit", "quake", "air", "dying"]:
		if found.has(id): ids.append(id)
	return ids
