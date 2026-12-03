extends RefCounted
## 只读说明，来源 docs/design/游戏设计文档.md 的伤害、濒死与地形段落。
## 不执行伤害、持续回合、移动或禁攻规则；不虚构当前剩余回合数。
const STATUSES := {
	"wet": {"title":"潮湿", "body":"陆地单位停留在水地时获得。进入水地可消除燃烧。"},
	"dust": {"title":"沙尘", "body":"停留在沙尘中的单位无法攻击。沙尘在本场战斗中持续存在。"},
	"burning": {"title":"燃烧", "body":"行动回合结束时受到 1 点伤害，持续 2 回合。持续处于火焰上会刷新持续时间。进入水地或沙地可消除燃烧。"},
	"dying": {"title":"濒死", "body":"无法正常行动或使用基础治疗。需要特殊治疗恢复至至少 1 点生命值，才能解除濒死。"},
}
const TERRAIN_NAMES := {"plain":"普通地面", "grass":"草地", "water":"水地", "sand":"沙地", "stone":"石地", "pit":"地洞"}

static func status(key: String) -> Dictionary:
	return STATUSES.get(key, {}).duplicate()

static func terrain(data: Dictionary) -> Dictionary:
	var surface := str(data.get("surface", "plain"))
	var lines: Array[String] = []
	# 只展示该格当前实际标记，不把单位状态或尚未触发的效果当成地块状态。
	if data.get("burning", false):
		lines.append("燃烧：停留的陆地单位附上燃烧。")
	if data.get("sand_dust", false):
		lines.append("沙尘：无法攻击，本场战斗持续。")
	if data.get("obstacle", "") == "rock":
		lines.append("岩石阻挡：无法进入。")
	if data.get("collector",false):
		lines.append("水晶采集器：固定地形，无法进入或推动。")
	if lines.is_empty():
		return {}
	return {"title": TERRAIN_NAMES.get(surface,"普通地面"), "body": "\n".join(lines)}
