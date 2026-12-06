extends Resource
## 可保存的关卡定义；只有数据，不包含场景节点、GM 控件或运行时引用。
const Board = preload("res://battle/board/board_state.gd")
const Catalog = preload("res://battle/units/unit_catalog.gd")
const IslandMission = preload("res://levels/island_mission.gd")
const FIELDS := ["name","health","max_health","movement_power","moves_left","unit_type","weapon","attack_power","skill_cooldown","statuses","collector_state"]
const PLAYER_IDS := ["eirvanna", "elf", "druid"]
@export var format_version := 1
@export var level_id := "untitled"
## 首岛关名从编号读取，旧自定义关卡仍可保存编辑名称。
@export var display_name := "未命名关卡":
	get:
		return numbered_title(level_number) if mission != null else display_name
## 关卡在出征序列中的编号，与文件 ID 相互独立。
@export_range(1, 99, 1, "or_greater") var level_number: int = 1
## 守住本关所需的完整回合数。最后一轮攻击结算完毕后判定战果。
@export_range(1, 99, 1, "or_greater") var turn_limit: int = 4
## 每次结算的税额（克）。-1 沿用经济配表，0 免税。
@export_range(-1, 999, 1, "or_greater") var tax_override_g: int = -1
@export var cells: Dictionary = {}
## 以棋盘中心对齐的外围布景，随关卡及其试玩副本载入。
@export var backdrop: Texture2D
## 盘外河的岸距与流向数据，由本关布景指定。
@export var exterior_river: Texture2D
@export var units: Array[Dictionary] = []
## 每关最多一只。键为宝箱坐标，值为物品 ID → 数量（水晶按克）。空表表示本关没有宝箱。
@export var treasure_chests: Dictionary[Vector2i, Dictionary] = {}
## 旧地图的空开场会自动补敌。手摆关卡也可以明确选择空的第一波。
@export var auto_fill_opening := true
## 第一波由 units 给出。第 N 波在第 N−1 回合末出土，空数组表示本波无怪。
## 没有编排过的旧关卡保留自动增援。
@export var reinforcement_waves: Dictionary[int, Array] = {}
## v2 的试玩名单与属性。正式出征的玩家来自营地存档。
@export var player_party: Array[Dictionary] = []
## 随本关保存的试玩战备。只有关卡编辑器将其传给战斗。
@export_storage var playtest_inventory: Dictionary = {}
@export var mission: IslandMission:
	get:
		# 已打开的编辑草稿和早期另存的第三关也要迁移，只替换旧任务。
		if level_id == "island_03" and mission != null and ("protect_cell" in mission.bonus_goals or "party_damage_under_three" in mission.bonus_goals):
			mission = mission.duplicate(true)
			mission.bonus_goals = PackedStringArray(["protect_four", "limit_party_damage"])
			mission.defended_cell = Vector2i(-1, -1)
			mission.opening_tip = mission.opening_tip.trim_prefix("护住最右侧的 F4 采集器。")
		if level_id == "island_04" and mission != null and mission.bonus_goals == PackedStringArray(["no_falls"]):
			mission = mission.duplicate(true)
			mission.bonus_goals = PackedStringArray(["block_three_goblins", "party_damage_at_most_four"])
		if level_id == "island_04" and mission != null and mission.opening_tip == "金色叹号标记本回合将塌的地块。先移开队友，也可以把地精推到标记上。":
			mission = mission.duplicate(true)
			mission.opening_tip = ""
			mission.quake_rounds.clear()
		return mission

func tax_g(economy: Resource = preload("res://economy/prototype.tres")) -> int:
	return tax_override_g if tax_override_g >= 0 else economy.tax_g(level_number)

## 关卡牌、战果与营地共用序号。超过两位沿用编辑器支持的数字编号。
static func numbered_title(number: int, suffix := "关") -> String:
	return "第%s%s" % [number_text(number), suffix]

static func number_text(number: int) -> String:
	const DIGITS := "零一二三四五六七八九"
	if number < 1 or number >= 100:
		return str(number)
	if number < 10:
		return DIGITS[number]
	var tens := floori(number / 10.0)
	var ones := number % 10
	var label := "十" if tens == 1 else DIGITS[tens] + "十"
	if ones > 0:
		label += DIGITS[ones]
	return label

## 早期编辑器把角色的外观俗称保存进 name；同模板的自定义姓名继续沿用。
static func _restore_party_name(entry: Dictionary) -> void:
	if entry.get("template") in PLAYER_IDS and entry.has("name"):
		entry.name = Catalog.player_display_name(entry.template, str(entry.name))

func party_configuration() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for template in PLAYER_IDS:
		var entry: Dictionary = {"template":template,"enabled":false}
		var defaults := Catalog.defaults(template)
		for key in FIELDS: entry[key] = defaults[key].duplicate(true) if defaults[key] is Array else defaults[key]
		var source := player_party if format_version == 2 else units
		for saved in source:
			if saved.get("template") != template: continue
			for key in FIELDS:
				if saved.has(key): entry[key] = saved[key].duplicate(true) if saved[key] is Array else saved[key]
			entry.enabled = saved.get("enabled",true) if format_version == 2 else true
			break
		# 每次试玩是全新部署，不继承旧运行数据的行动次数。
		entry.moves_left = 1
		_restore_party_name(entry)
		result.append(entry)
	return result

func enabled_party() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if format_version != 2: return result
	for entry in party_configuration():
		if entry.enabled: result.append(entry)
	return result

## 用关卡 ID 绑定剧情，作者改地形、波内敌人或另存试玩副本后仍走同一入口。
func party_reinforcements(wave: int) -> PackedStringArray:
	if level_id == "island_02" and wave == 2 and wave <= turn_limit:
		return PackedStringArray(["elf", "druid"])
	return PackedStringArray()

func create_board() -> Resource:
	var board := Board.new()
	# 经同一写入接口规范化旧叠层数据，不修改关卡源资源。
	for cell in cells:
		board.set_cell(cell,cells[cell])
	# 兼容之前保存在单位表里的采集器；新保存只写地形，不重复生成。
	for entry in units:
		if entry.get("template") != "collector": continue
		var cell: Vector2i = entry.cell
		if not board.get_cell(cell).get("collector",false):
			board.set_cell(cell,{"collector":true,"collector_state":entry.get("collector_state","working"),"terrain_health":int(entry.get("health",1))})
	if treasure_chests.size() == 1:
		var cell: Vector2i = treasure_chests.keys()[0]
		board.set_chest(cell, treasure_chests[cell])
	return board

func _opening_entries(include_preview_party: bool) -> Array[Dictionary]:
	if include_preview_party: return units
	# 旧地图把试玩角色和开场敌人一起保存在 units。
	return units.filter(func(entry: Dictionary): return entry.get("template") not in PLAYER_IDS)

func initial_units(include_preview_party := true) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for entry in _opening_entries(include_preview_party):
		if entry.get("template") == "collector" or (format_version == 2 and entry.get("template") in PLAYER_IDS): continue
		var copy := entry.duplicate(true)
		_restore_party_name(copy)
		entries.append(copy)
	return entries

func validation_errors(include_preview_party := true) -> PackedStringArray:
	var errors := PackedStringArray()
	if format_version not in [1,2]: errors.append("不支持的关卡格式版本。")
	if level_id.strip_edges().is_empty(): errors.append("关卡 ID 不能为空。")
	if level_number < 1: errors.append("关卡编号至少为 1。")
	if turn_limit < 1: errors.append("关卡回合数至少为 1。")
	if tax_override_g < -1: errors.append("本关税收必须是非负整数，或使用默认税额。")
	var board := Board.new()
	for cell in cells:
		if not cell is Vector2i or not cells[cell] is Dictionary:
			errors.append("地形必须是格子坐标到属性字典的映射。")
			continue
		if not board.set_cell(cell,cells[cell]): errors.append("地形格 %s 的坐标或属性无效。" % str(cell))
	var opening := _opening_entries(include_preview_party)
	errors.append_array(_entry_errors(opening, board, false))
	if treasure_chests.size() > 1: errors.append("每关最多放置一只宝箱。")
	var items := IslandMission.Rewards.chest_items()
	for cell: Vector2i in treasure_chests:
		var label := "宝箱 %s " % IslandMission.coordinate(cell)
		if not board.terrain_allows_entry(cell, false):
			errors.append(label + "需要可进入的格子。")
		if opening.any(func(unit): return unit.get("cell") == cell):
			errors.append(label + "与开场单位重叠。")
		var contents: Dictionary = treasure_chests[cell]
		if contents.is_empty(): errors.append(label + "至少需要一项奖励。")
		for id in contents:
			if not id in items or not contents[id] is int or contents[id] <= 0:
				errors.append(label + "需要有效物品和正整数数量。")
	if include_preview_party and format_version == 2:
		errors.append_array(_entry_errors(player_party, board, true))
	for wave: int in reinforcement_waves:
		var batch: Array = reinforcement_waves[wave]
		var title := numbered_title(wave, "波")
		if wave < 2 or (wave > turn_limit and not batch.is_empty()):
			errors.append("%s超出本关回合数。" % title)
		if batch.size() > 6: errors.append("%s最多可放置六只增援。" % title)
		errors.append_array(_entry_errors(batch, board, false, wave))
	if mission != null: errors.append_array(mission.validation_errors(board))
	return errors

func _entry_errors(entries: Array, board: Resource, party_entry: bool, wave := 1) -> PackedStringArray:
	var errors := PackedStringArray()
	var occupied := {}
	var party_templates := {}
	for i in range(entries.size()):
		if not entries[i] is Dictionary:
			errors.append("单位配置必须为字典。")
			continue
		var entry: Dictionary = entries[i]
		var prefix := "%s单位 %d：" % [numbered_title(wave, "波"), i+1]
		if party_entry:
			prefix = "出战角色 %d：" % (i+1)
			if entry.get("template") not in PLAYER_IDS: errors.append(prefix+"只能选择艾琳、精灵或德鲁伊。")
			if party_templates.has(entry.get("template")): errors.append(prefix+"角色重复。")
			party_templates[entry.get("template")] = true
			if not entry.get("enabled") is bool: errors.append(prefix+"出战开关必须为布尔值。")
			if entry.has("cell"): errors.append(prefix+"角色在开战前部署，不保存坐标。")
		elif format_version == 2 and entry.get("template") in PLAYER_IDS:
			errors.append(prefix+"玩家角色应保存在出战名单。")
		if entry.get("template","") not in Catalog.IDS:
			errors.append(prefix+"未知单位模板。")
			continue
		var cell = entry.get("cell")
		if not party_entry and (not cell is Vector2i or not Board.inside(cell)):
			errors.append(prefix+"坐标不在棋盘内。")
			continue
		if not party_entry:
			if occupied.has(cell): errors.append(prefix+"单位重叠。")
			occupied[cell] = true
		if wave > 1:
			if entry.template not in IslandMission.ENEMIES: errors.append(prefix+"请选择可增援的敌人。")
			var site_error := wave_site_error(wave, board, cell)
			if not site_error.is_empty(): errors.append(prefix + IslandMission.coordinate(cell) + " " + site_error)
		for key in entry:
			if key not in FIELDS and key not in (["template","enabled"] if party_entry else ["template","cell"]): errors.append(prefix+"不支持的字段 "+str(key))
		var data := Catalog.defaults(entry.template)
		data.merge(entry,true)
		for key in ["health","max_health","movement_power","moves_left","attack_power","skill_cooldown"]:
			if not (data[key] is int or data[key] is float) or float(data[key]) != int(data[key]):
				errors.append(prefix+key+" 必须为整数。")
				continue
			if data[key] < 0 or data[key] > 99: errors.append(prefix+key+" 超出范围。")
		if (data.max_health is int or data.max_health is float) and (data.health is int or data.health is float):
			if data.max_health < 1 or data.max_health > 12 or data.health > data.max_health: errors.append(prefix+"生命值范围无效。")
		if not data.name is String or str(data.name).strip_edges().is_empty(): errors.append(prefix+"名称不能为空。")
		if data.unit_type not in ["陆地","空中"]: errors.append(prefix+"未知单位类型。")
		if data.weapon not in ["weapon_sword","weapon_bow","weapon_staff","weapon_hammer",""]: errors.append(prefix+"未知武器。")
		if not data.statuses is Array:
			errors.append(prefix+"状态必须为数组。")
		else:
			for status in data.statuses:
				if status not in ["wet","dust","burning","dying"]: errors.append(prefix+"未知状态。")
		if data.collector_state not in Board.COLLECTOR_STATES: errors.append(prefix+"未知采集器显示状态。")
		if entry.template == "collector":
			if data.max_health != 1 or data.movement_power != 0 or data.moves_left != 0 or data.weapon != "": errors.append(prefix+"采集器必须固定 1 点最大生命、无移动和武器。")
		elif data.weapon == "" and entry.template != "dragon": errors.append(prefix+"角色和地精需要攻击配置。")
		if party_entry: continue
		var terrain: Dictionary = board.get_cell(cell)
		if terrain.get("obstacle","") == "rock": errors.append(prefix+"单位与岩石重叠。")
		if terrain.get("surface") == "chasm" and data.unit_type != "空中": errors.append(prefix+"陆地单位初始格已塌陷。")
		if terrain.get("collector",false) and entry.template != "collector": errors.append(prefix+"单位与水晶采集器重叠。")
	return errors

static func can_emerge(board: Resource, cell: Vector2i) -> bool:
	return Board.inside(cell) and board.terrain_kind(cell).is_empty() \
		and board.get_cell(cell).get("surface", "plain") in ["plain", "sand", "grass"]

func wave_site_error(wave: int, board: Resource, cell: Vector2i) -> String:
	if not can_emerge(board, cell): return "出生格须在普通地、沙地或草地上。"
	if mission != null:
		for turn in mission.quake_rounds:
			var cells_at_turn = mission.quake_rounds[turn]
			if turn is int and turn < wave and cells_at_turn is Array and cell in cells_at_turn:
				return "出土前该格会塌陷。"
	return ""
