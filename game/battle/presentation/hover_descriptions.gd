extends RefCounted
## 棋盘资料取自本作的地形和原型规则，武器的修饰词由该单位的锻造记录供给。
const Rules = preload("res://battle/ai/goblin_rules.gd")
const Weapons = preload("res://battle/targeting/weapon_targeting.gd")
const STATUSES := {
	"wet": {"title":"潮湿", "body":"陆地单位停留在水地时获得。进入水地可消除燃烧。"},
	"dust": {"title":"沙尘", "body":"停留在沙尘中的单位无法攻击。沙尘在本场战斗中持续存在。"},
	"burning": {"title":"燃烧", "body":"行动回合结束时受到 1 点伤害，持续 2 回合。持续处于火焰上会刷新持续时间。进入水地或沙地可消除燃烧。"},
	"dying": {"title":"濒死", "body":"无法正常行动或使用基础治疗。需要特殊治疗恢复至至少 1 点生命值，才能解除濒死。"},
}
const SURFACES := {
	"plain":["普通地面", "单位可以通行和停留。"],
	"grass":["草地", "法杖命中可点燃此格。"],
	"water":["水地", "陆地单位停留时获得潮湿，熄灭身上的火焰。"],
	"sand":["沙地", "攻击命中会扬起沙尘。停留在沙尘中无法攻击。"],
	"pit":["地洞", "陆地角色在洞内无法攻击，陆地怪物落入会死亡。空中单位可正常行动。"],
	"chasm":["地震断层", "陆地单位无法走入，被推入后立即退场。空中单位可飞越和停留。"],
}

static func status(key: String) -> Dictionary:
	return STATUSES.get(key, {})

static func terrain(data: Dictionary) -> Dictionary:
	var surface := str(data.get("surface", "plain"))
	var base: Array = SURFACES.get(surface, SURFACES.plain)
	var title: String = base[0]
	var lines := PackedStringArray([base[1]])
	if data.get("obstacle", "") == "rock" or surface == "stone":
		title = "岩石"
		lines = PackedStringArray(["耐久 %d/2。阻挡通行和射击，耐久耗尽后碎裂。" % data.get("terrain_health", 2)])
	elif data.get("collector", false):
		title = "水晶采集器"
		var hp := int(data.get("terrain_health", 0 if data.get("collector_state") == "destroyed" else 1))
		lines = PackedStringArray(["耐久 %d/1。固定设施，阻挡通行。" % hp])
	if data.get("burning", false): lines.append("燃烧：停留的陆地单位附上燃烧。")
	if data.get("sand_dust", false): lines.append("沙尘：无法攻击，本场战斗持续。")
	return {"title":title, "body":"\n".join(lines)}

static func equipment(data: Dictionary) -> Dictionary:
	if data.kind == "goblin":
		match Rules.profile(data).get("id", ""):
			"strike": return {"title":"长剑", "body":"攻击上下左右相邻一格。"}
			"arrow": return {"title":"长弓", "body":"沿锁定方向射击，命中首个单位或障碍。"}
			"roar": return {"title":"咆哮", "body":"攻击上下左右相邻一格。"}
			_: return {}
	return weapon(str(data.weapon), data.get("forge_modifiers", {}))

static func weapon(weapon_id: String, modifiers: Dictionary) -> Dictionary:
	var index := Weapons.IDS.find(weapon_id)
	if index < 0: return {}
	var push := "拉近" if modifiers.get("pull_instead_of_push", false) else "推开"
	var body := ""
	match weapon_id:
		"weapon_sword": body = "攻击相邻一格，将目标%s 1 格。" % push
		"weapon_bow": body = "直线命中首个单位或障碍，将单位%s 1 格。" % push
		"weapon_staff": body = "沿行或列从第 2 格打到棋盘边缘。可越障，点燃落点草地，将落点四邻单位%s 1 格。" % push
		"weapon_hammer": body = "攻击面前三格，将命中单位%s 1 格。" % push
	return {"title":Weapons.NAMES[index], "body":body}

static func attack_recording(character: String, weapon_id: String, air: bool, pull: bool) -> String:
	var path := "res://battle/art/attack_demos/%s-%s-%s%s.ogv" % [
		character, "air" if air else "ground", weapon_id.trim_prefix("weapon_"), "-pull" if pull else ""]
	return path if ResourceLoader.exists(path) else ""
