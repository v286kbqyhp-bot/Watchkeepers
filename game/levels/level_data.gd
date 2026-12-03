extends Resource
## 可保存的关卡定义；只有数据，不包含场景节点、GM 控件或运行时引用。
const Board = preload("res://battle/board/board_state.gd")
const Catalog = preload("res://battle/units/unit_catalog.gd")
const FIELDS := ["name","health","max_health","movement_power","moves_left","unit_type","weapon","attack_power","skill_cooldown","statuses","collector_state"]
@export var format_version := 1
@export var level_id := "untitled"
@export var display_name := "未命名关卡"
@export var cells: Dictionary = {}
@export var units: Array[Dictionary] = []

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
		if entry.get("template") != "collector": entries.append(entry.duplicate(true))
	return entries

func validation_errors() -> PackedStringArray:
	var errors := PackedStringArray()
	if format_version != 1: errors.append("不支持的关卡格式版本。")
	if level_id.strip_edges().is_empty(): errors.append("关卡 ID 不能为空。")
	var board := Board.new()
	for cell in cells:
		if not cell is Vector2i or not cells[cell] is Dictionary:
			errors.append("地形必须是格子坐标到属性字典的映射。")
			continue
		if not board.set_cell(cell,cells[cell]): errors.append("地形格 %s 的坐标或属性无效。" % str(cell))
	var occupied := {}
	var entries := units
	for i in range(entries.size()):
		var entry: Dictionary = entries[i]
		var prefix := "单位 %d：" % (i+1)
		if entry.get("template","") not in Catalog.IDS:
			errors.append(prefix+"未知单位模板。")
			continue
		var cell = entry.get("cell")
		if not cell is Vector2i or not Board.inside(cell):
			errors.append(prefix+"坐标不在棋盘内。")
			continue
		if occupied.has(cell): errors.append(prefix+"单位重叠。")
		occupied[cell] = true
		for key in entry:
			if key not in FIELDS and key not in ["template","cell"]: errors.append(prefix+"不支持的字段 "+str(key))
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
		var terrain: Dictionary = board.get_cell(cell)
		if terrain.get("obstacle","") == "rock": errors.append(prefix+"单位与岩石重叠。")
		if terrain.get("collector",false) and entry.template != "collector": errors.append(prefix+"单位与水晶采集器重叠。")
	return errors
