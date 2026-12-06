extends RefCounted
## 正式战役胜利回营后推进关序，战败回营后重新挑战本关。关卡编辑器直接打开单张地图。
const LEVELS := [
	preload("res://levels/first_island/01.tres"),
	preload("res://levels/first_island/02.tres"),
	preload("res://levels/first_island/03.tres"),
	preload("res://levels/first_island/04.tres"),
	preload("res://levels/first_island/05.tres"),
]
const Economy = preload("res://economy/prototype.tres")
const Forge = preload("res://forge/forge_catalog.gd")
const Rewards = preload("res://levels/mission_rewards.gd")

var index := 0
var rng := RandomNumberGenerator.new()

func destination() -> Resource:
	return LEVELS[index] if index < LEVELS.size() else null

func receipt(ui: Control, balance_at_departure: int, obtained_crests: Array = []) -> Dictionary:
	var phase = ui.goblin_phase
	return Economy.battle_receipt(ui.harvest_projection(), phase.outcome, phase.mission_goals(),
		balance_at_departure, ui.collected_chest, obtained_crests, rng)

static func receipt_text(result: Dictionary) -> String:
	var message := "采集器 %d/%d　采集 %d g　税 −%d g　利息 +%d g" % [
		result.surviving, result.deployed, result.harvest, result.tax, result.interest]
	return message + _reward_line("任务奖励", result.mission_rewards) + _reward_line("宝箱奖励", result.chest)

static func _reward_line(title: String, items: Dictionary) -> String:
	if items.is_empty(): return ""
	var names := PackedStringArray()
	for id: String in items: names.append("%s ×%d" % [Rewards.title(id), items[id]])
	return "\n%s　%s" % [title, "、".join(names)]
