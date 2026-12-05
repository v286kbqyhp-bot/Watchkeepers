extends Resource
## 一场出征的波次、环境和附加目标。各次试玩从同一份配置开始。
const Board = preload("res://battle/board/board_state.gd")
const Rewards = preload("res://levels/mission_rewards.gd")
const ENEMIES := ["goblin_raider", "goblin_archer", "dragon"]
const GOALS := {"protect_all":"保住全部采集器", "all_standing":"全体出战者站着归队", "no_falls":"全队无人坠入断层"}

@export var opening_tip := ""
@export var enemy_pool: Array[String] = []
## 每轮预告的增援名额。未配置的轮次为零，实际末轮统一撤洞。
@export var waves := PackedInt32Array()
## 回合数 → 本轮结束时塌陷的棋盘坐标。预告与地形变化读取同一组格子。
@export var quake_rounds: Dictionary = {}
@export var bonus_goals := PackedStringArray()
@export var defended_cell := Vector2i(-1, -1)
@export var reward_runes := PackedStringArray()
## 可选混合奖池。每次仍抽一件。支持 coin、crystal（1 g）、crest_common、符文 ID、blueprint:武器ID。
## 留空时沿用原关卡的 reward_runes。
@export var reward_pool := PackedStringArray()

func available_rewards(known_weapons: Array = []) -> PackedStringArray:
	var pool := PackedStringArray()
	for id in (reward_pool if not reward_pool.is_empty() else reward_runes):
		if Rewards.title(id).is_empty(): continue
		if Rewards.blueprint_weapon(id) in known_weapons: continue
		pool.append(id)
	return pool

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

func briefing() -> String:
	var goals := PackedStringArray()
	for goal in bonus_goals: goals.append(goal_text(goal))
	return "%s\n附加目标（每项一枚强化硬币）　%s" % [opening_tip, "、".join(goals)]

func completed_goals(board: Resource, collectors: Array[Vector2i], party_standing: bool, fallen: Array) -> PackedStringArray:
	var achieved := PackedStringArray()
	for goal in bonus_goals:
		var met := false
		match goal:
			"protect_all": met = not collectors.is_empty() and collectors.all(func(cell): return board.terrain_health(cell) > 0)
			"protect_cell": met = board.terrain_kind(defended_cell) == "collector" and board.terrain_health(defended_cell) > 0
			"all_standing": met = party_standing and fallen.is_empty()
			"no_falls": met = fallen.is_empty()
		if met: achieved.append(goal_text(goal))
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
	var pool := reward_pool if not reward_pool.is_empty() else reward_runes
	if pool.is_empty(): errors.append("缺少关卡奖池。")
	for id in pool:
		if Rewards.title(id).is_empty(): errors.append("关卡奖池中有未知奖励：" + id)
	if board.flag_cells("collector").is_empty(): errors.append("护采任务至少需要一台采集器。")
	return errors
