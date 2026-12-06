extends RefCounted
## 顺序只在一场战斗有正式战果并回营后推进。关卡编辑器直接打开单张地图。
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

func receipt(ui: Control, balance_at_departure: int, known_weapons: Array = []) -> Dictionary:
	var phase = ui.goblin_phase
	return Economy.battle_receipt(ui.harvest_projection(), phase.outcome, ui.host.level.mission,
		phase.mission_goals(), rng, balance_at_departure, known_weapons, ui.collected_chest)

static func receipt_text(result: Dictionary) -> String:
	var names := PackedStringArray()
	for id: String in result.rewards: names.append("%s ×%d" % [Rewards.title(id), result.rewards[id]])
	var message := "采集器 %d/%d　采集 %d g　税 −%d g　利息 +%d g" % [
		result.surviving, result.deployed, result.harvest, result.tax, result.interest]
	if not names.is_empty(): message += "\n关卡奖励　" + "、".join(names)
	return message
