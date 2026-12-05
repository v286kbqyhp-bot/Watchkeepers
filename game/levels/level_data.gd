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
@export var cells: Dictionary = {}
@export var units: Array[Dictionary] = []
## 旧地图的空开场会自动补敌。手摆关卡也可以明确选择空的第一波。
@export var auto_fill_opening := true
## 第一波由 units 给出。第 N 波在第 N−1 回合末出土，空数组表示本波无怪。
## 没有编排过的旧关卡保留自动增援。
@export var reinforcement_waves: Dictionary[int, Array] = {}
## v2：玩家只保存出战资格与属性，不保存棋盘坐标；units 仅放敌人与兼容采集器。
@export var player_party: Array[Dictionary] = []
@export var mission: IslandMission

## 关卡牌、战果与营地共用序号。超过两位沿用编辑器支持的数字编号。
static func numbered_title(number: int, suffix := "关") -> String:
	const DIGITS := "零一二三四五六七八九"
	if number < 1 or number >= 100:
		return "第%d%s" % [number, suffix]
	if number < 10:
		return "第%s%s" % [DIGITS[number], suffix]
	var tens := floori(number / 10.0)
	var ones := number % 10
	var label := "十" if tens == 1 else DIGITS[tens] + "十"
	if ones > 0:
		label += DIGITS[ones]
	return "第%s%s" % [label, suffix]

## 早期编辑器把角色的外观俗称保存进 name；同模板的自定义姓名继续沿用。
static func _restore_party_name(entry: Dictionary) -> void:
	if entry.get("template") in PLAYER_IDS and entry.has("name"):
		entry.name = str(entry.name).trim_prefix("守望者·")
	if entry.get("template") == "eirvanna" and entry.get("name") == "白袍女":
		entry.name = Catalog.EIRVANNA_NAME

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
	return board

func initial_units() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for entry in units:
		if entry.get("template") == "collector" or (format_version == 2 and entry.get("template") in PLAYER_IDS): continue
		var copy := entry.duplicate(true)
		_restore_party_name(copy)
		entries.append(copy)
	return entries

func validation_errors() -> PackedStringArray:
	var errors := PackedStringArray()
	if format_version not in [1,2]: errors.append("不支持的关卡格式版本。")
	if level_id.strip_edges().is_empty(): errors.append("关卡 ID 不能为空。")
	if level_number < 1: errors.append("关卡编号至少为 1。")
	if turn_limit < 1: errors.append("关卡回合数至少为 1。")
	var board := Board.new()
	for cell in cells:
		if not cell is Vector2i or not cells[cell] is Dictionary:
			errors.append("地形必须是格子坐标到属性字典的映射。")
			continue
		if not board.set_cell(cell,cells[cell]): errors.append("地形格 %s 的坐标或属性无效。" % str(cell))
	errors.append_array(_entry_errors(units, board, false))
	if format_version == 2:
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
