extends Resource
## 一场出征的波次、环境和附加目标。各次试玩从同一份配置开始。
const Board = preload("res://battle/board/board_state.gd")
const Rewards = preload("res://levels/mission_rewards.gd")
const ENEMIES := ["goblin_raider", "goblin_archer", "dragon"]
const PARTY_DAMAGE_LIMIT := 4
const GOALS := {
	"protect_all": "保住全部水晶采集器",
	"protect_four": "至少保住 4 台水晶采集器",
	"limit_party_damage": "全队累计受伤少于 %d 点" % PARTY_DAMAGE_LIMIT,
	"block_three_goblins": "阻止地精钻出 3 次",
	"party_damage_at_most_four": "全队累计受伤不超过 4 点",
	"all_standing": "不要有角色死亡",
	"no_falls": "全队无人坠入断层",
}

@export var opening_tip := ""
## 全员生还关以队员存活判胜，采集器只影响收入。
@export var require_party_survival := false
@export var enemy_pool: Array[String] = []
## 每轮预告的增援名额。未配置的轮次为零，实际末轮统一撤洞。
@export var waves := PackedInt32Array()
## 回合数 → 本轮结束时塌陷的棋盘坐标。预告与地形变化读取同一组格子。
@export var quake_rounds: Dictionary = {}
@export var bonus_goals := PackedStringArray()
@export var defended_cell := Vector2i(-1, -1)

func quake_cells(round_number: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	cells.assign(quake_rounds.get(round_number, []))
	return cells

func wave_quota(round_number: int) -> int:
	return waves[round_number - 1] if round_number >= 1 and round_number <= waves.size() else 0

static func coordinate(cell: Vector2i) -> String:
	return "%s%d" % [String.chr(65 + cell.x), cell.y + 1]

func goal_text(goal: String) -> String:
	if goal == "protect_cell": return "保住 %s 采集器" % coordinate(defended_cell)
	return GOALS.get(goal, "")

func reward_item(goal: String) -> String:
	match goal:
		"block_three_goblins": return Rewards.CRYSTAL
		"party_damage_at_most_four": return Rewards.NEW_LEGENDARY
		"limit_party_damage": return Rewards.CREST
	return Rewards.COIN

func reward_for(goal: String) -> Variant:
	if goal == "block_three_goblins": return {Rewards.CRYSTAL: 3}
	return reward_item(goal)

func briefing() -> String:
	if bonus_goals.is_empty(): return opening_tip
	var goals := PackedStringArray()
	for goal in bonus_goals:
		var item := reward_item(goal)
		var reward: Variant = reward_for(goal)
		var amount := " ×%d" % int(reward[item]) if reward is Dictionary else ""
		goals.append("%s（%s%s）" % [goal_text(goal), Rewards.title(item), amount])
	return "%s\n附加目标　%s" % [opening_tip, "、".join(goals)]

## 结算使用达成任务的名称和对应物品，物品类型与 HUD 取自同一处。
func completed_goals(board: Resource, collectors: Array[Vector2i], party_standing: bool, fallen: Array, party_damage: int, blocked_goblins := 0) -> Dictionary:
	var achieved := {}
	var surviving := collectors.filter(func(cell): return board.terrain_kind(cell) == "collector" and board.terrain_health(cell) > 0).size()
	for goal in bonus_goals:
		var met := false
		match goal:
			"protect_all": met = surviving > 0 and surviving == collectors.size()
			"protect_four": met = surviving >= 4
			"limit_party_damage": met = party_damage < PARTY_DAMAGE_LIMIT
			"block_three_goblins": met = blocked_goblins >= 3
			"party_damage_at_most_four": met = party_damage <= 4
			"protect_cell": met = board.terrain_kind(defended_cell) == "collector" and board.terrain_health(defended_cell) > 0
			"all_standing": met = party_standing and fallen.is_empty()
			"no_falls": met = fallen.is_empty()
		if met: achieved[goal_text(goal)] = reward_for(goal)
	return achieved

func validation_errors(board: Resource) -> PackedStringArray:
	var errors := PackedStringArray()
	if enemy_pool.is_empty() or not enemy_pool.all(func(id): return id in ENEMIES):
		errors.append("增援必须从已接入的兵种中选择。")
	for n in waves:
		if n < 0 or n > 6: errors.append("每轮增援名额应在 0～6 之间。")
	var seen := {}
	for turn in quake_rounds:
		if not turn is int or turn < 1 or not quake_rounds[turn] is Array:
			errors.append("地震需要有效的回合和格子列表。")
			continue
		for cell in quake_rounds[turn]:
			if not cell is Vector2i or not Board.inside(cell) or seen.has(cell):
				errors.append("地震落点越界或重复。")
			seen[cell] = true
	for goal in bonus_goals:
		if goal == "protect_cell":
			if board.terrain_kind(defended_cell) != "collector": errors.append("指定保护格须有采集器。")
		elif not GOALS.has(goal): errors.append("未知的关卡附加目标。")
	if not require_party_survival and board.flag_cells("collector").is_empty(): errors.append("护采任务至少需要一台采集器。")
	return errors
