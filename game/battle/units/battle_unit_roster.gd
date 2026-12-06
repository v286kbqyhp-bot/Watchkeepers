extends RefCounted
## 战场运行时单位实例表；初始内容来自 LevelData，节点与运行状态不写回关卡。
const Board = preload("res://battle/board/board_state.gd")
const Elf = preload("res://battle/presentation/elf_staff_unit.gd")
const AnimatedUnit = preload("res://battle/presentation/animated_battle_unit.gd")
const Placeholder = preload("res://battle/presentation/attack_placeholder.gd")
const StatusRow = preload("res://battle/presentation/status_icon_row.gd")
const Ghost = preload("res://battle/presentation/unit_preview_ghost.gd")
const Catalog = preload("res://battle/units/unit_catalog.gd")
const Level = preload("res://levels/level_data.gd")
const IDS = Catalog.IDS
const LABELS = Catalog.LABELS
var interaction: Control
var records: Dictionary = {}
var next_id := 1
var last_error := ""

static func defaults(template: String) -> Dictionary:
	return Catalog.defaults(template)

func load_entries(entries: Array[Dictionary], party: Array[Dictionary] = [], gear_by_template: Dictionary = {}) -> void:
	# 初始关卡在 UI 基础节点创建后加载；不借用硬编码玩家／敌人坐标。
	var all_entries: Array[Dictionary] = entries.duplicate(true)
	all_entries.append_array(party)
	for entry in all_entries:
		var unit := _instantiate(entry.template,entry.get("cell",Vector2i.ZERO))
		var data: Dictionary = records[unit]
		if not entry.has("cell"):
			data.deployed = false
			unit.hide()
		_apply_entry(unit, entry, gear_by_template.get(entry.template, {}))
		if data.kind == "player" and interaction.actor == null:
			interaction.actor = unit
			interaction.actor_status_row = data.row
		if data.kind == "goblin" and interaction.enemy == null:
			interaction.enemy = unit
			interaction.enemy_status_row = data.row
	if interaction.actor != null:
		var actor: Node2D = interaction.actor
		push_legacy(actor)
		interaction.source_cell = Board.from_world(actor.position)
		interaction.initial_source_cell = interaction.source_cell
		interaction.action_history = records[actor].history
		interaction.move_ghost = Ghost.create(actor,interaction.host.view.get_child(0).world_objects)
	elif not is_instance_valid(interaction.move_ghost):
		interaction.move_ghost = Node2D.new()
		interaction.host.view.get_child(0).world_objects.add_child(interaction.move_ghost)
		interaction.move_ghost.hide()
	if interaction.enemy != null:
		interaction.target_cell = Board.from_world(interaction.enemy.position)
		push_legacy(interaction.enemy)
	refresh()

func _apply_entry(unit: Node2D, entry: Dictionary, gear: Dictionary = {}) -> void:
	var data: Dictionary = records[unit]
	for key in Level.FIELDS:
		if entry.has(key): data[key] = entry[key].duplicate(true) if entry[key] is Array else entry[key]
	data.merge(gear.duplicate(true), true)
	unit.set_weapon_visual(data.weapon)
	unit.set_unit_type_visual(data.unit_type)

func _instantiate(template: String, cell: Vector2i) -> Node2D:
	var world = interaction.host.view.get_child(0)
	var unit: Node2D = AnimatedUnit.new()
	unit.character_id = Catalog.character_id(template)
	unit.equipped_weapon = defaults(template).weapon
	unit.airborne = defaults(template).unit_type == "空中"
	unit.position = Board.to_world(Vector2(cell))
	if not interaction.editor_only and defaults(template).kind == "player":
		unit.walk_finished.connect(interaction.collect_chest)
	if unit is Placeholder: unit.tint = Color(.22,.75,.30)
	world.world_objects.add_child(unit)
	if unit is Elf: unit.bind_battle_water(world.state,world.ground_material)
	elif unit is Placeholder: world.attach_water_contact(unit)
	register(unit,template)
	return unit

func serialize_entries() -> Array[Dictionary]:
	pull_legacy()
	var entries: Array[Dictionary] = []
	for unit: Node2D in records:
		var data: Dictionary = records[unit]
		var entry := {"template":data.template,"cell":Board.from_world(unit.position)}
		for key in preload("res://levels/level_data.gd").FIELDS:
			entry[key] = data[key].duplicate(true) if data[key] is Array else data[key]
		entries.append(entry)
	return entries

func register(unit: Node2D, template: String, row: Node2D = null) -> Dictionary:
	var data := defaults(template)
	data.id = next_id
	next_id += 1
	data.spawn_cell = Board.from_world(unit.position)
	var history: Array[Dictionary] = []
	data.history = history
	data.last_attack_round = -1 # 本场实例的攻击记录，不写入关卡或出征配装。
	data.movement_locked_after_attack = false # 运行态，不写入关卡。
	if row == null:
		row = StatusRow.new()
		interaction.add_child(row)
	data.row = row
	records[unit] = data
	return data

func pull_legacy() -> void:
	# 保留原交互入口的调试字段，让已有测试与 Inspector 注入继续有效。
	var ui = interaction
	if records.has(ui.actor):
		var data: Dictionary = records[ui.actor]
		data.merge({"name":ui.actor_display_name,"health":ui.actor_health,"max_health":ui.actor_max_health,
			"movement_power":ui.movement_power,"moves_left":ui.moves_left,"unit_type":ui.actor_unit_type,
			"statuses":ui.actor_statuses.duplicate()},true)
	if records.has(ui.enemy):
		var data: Dictionary = records[ui.enemy]
		data.merge({"name":ui.enemy_display_name,"health":ui.enemy_health,"max_health":ui.enemy_max_health,
			"movement_power":ui.enemy_movement_power,"moves_left":ui.enemy_moves_left,
			"unit_type":ui.enemy_unit_type,"statuses":ui.enemy_statuses.duplicate()},true)

func push_legacy(unit: Node2D) -> void:
	if not records.has(unit): return
	var data: Dictionary = records[unit]
	var ui = interaction
	if unit == ui.actor:
		ui.actor_display_name = data.name
		ui.actor_health = data.health
		ui.actor_max_health = data.max_health
		ui.movement_power = data.movement_power
		ui.moves_left = data.moves_left
		ui.actor_unit_type = data.unit_type
		ui.actor_statuses.assign(data.statuses)
	if unit == ui.enemy:
		ui.enemy_display_name = data.name
		ui.enemy_health = data.health
		ui.enemy_max_health = data.max_health
		ui.enemy_movement_power = data.movement_power
		ui.enemy_moves_left = data.moves_left
		ui.enemy_unit_type = data.unit_type
		ui.enemy_statuses.assign(data.statuses)

func occupied() -> Dictionary:
	var cells := {}
	for unit: Node2D in records:
		if records[unit].get("deployed",true): cells[Board.from_world(unit.position)] = unit
	return cells

func unit_at(cell: Vector2i) -> Node2D:
	return occupied().get(cell)

func unit_by_id(id: int) -> Node2D:
	for unit: Node2D in records:
		if records[unit].id == id: return unit
	return null

func pick(point: Vector2) -> Node2D:
	var result: Node2D
	var highest := -INF
	for unit: Node2D in records:
		if not unit.is_visible_in_tree() or not unit.contains(point): continue
		var foot_y: float = unit.visual_root.global_position.y if unit is Elf else unit.global_position.y
		if foot_y >= highest:
			result = unit
			highest = foot_y
	return result

func fixed_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for unit: Node2D in records:
		if records[unit].kind == "collector": cells.append(Board.from_world(unit.position))
	return cells

func placement_error(template: String, cell: Vector2i) -> String:
	# 画笔高亮与提交共用校验，不修改单位或选择状态。
	if interaction.editor_only and template in Catalog.IDS and Catalog.defaults(template).kind == "player":
		return "玩家在出战名单中配置，试运行后再部署。"
	if template == "collector": return "水晶采集器属于可破坏地形，请使用地形页放置。"
	if template not in IDS or not Board.inside(cell): return "请选择棋盘内的格子。"
	if unit_at(cell) != null: return "该格已有单位，请先删除或选择其他格子。"
	var ground: Dictionary = interaction.host.view.get_child(0).state.get_cell(cell)
	if ground.get("surface") == "chasm" and defaults(template).unit_type != "空中": return "陆地单位无法进入塌陷格。"
	if ground.get("surface", "plain") in ["pit", "stone"] or ground.get("obstacle", "") == "rock" or ground.get("collector",false):
		return "地洞或石地不能直接放置陆地单位。"
	return ""

func place(template: String, cell: Vector2i, entry: Dictionary = {}) -> Node2D:
	last_error = placement_error(template,cell)
	if not last_error.is_empty(): return null
	var unit := _instantiate(template,cell)
	if not entry.is_empty(): _apply_entry(unit,entry)
	if interaction.actor == null and records[unit].kind == "player": activate(unit)
	if interaction.enemy == null and records[unit].kind == "goblin":
		interaction.enemy = unit
		interaction.enemy_status_row = records[unit].row
		push_legacy(unit)
	refresh()
	return unit

func activate(unit: Node2D) -> void:
	if not records.has(unit) or records[unit].kind != "player": return
	pull_legacy()
	var ui = interaction
	if records.has(ui.actor): records[ui.actor].history = ui.action_history
	ui.deselect_actor()
	ui.actor = unit
	ui.actor_status_row = records[unit].row
	ui.source_cell = Board.from_world(unit.position)
	ui.initial_source_cell = records[unit].spawn_cell
	ui.action_history = records[unit].history
	push_legacy(unit)
	if is_instance_valid(ui.move_ghost): ui.move_ghost.queue_free()
	ui.move_ghost = Ghost.create(unit,ui.host.view.get_child(0).world_objects)
	refresh()

func edit(unit: Node2D, key: String, value: Variant) -> bool:
	if not records.has(unit): return false
	pull_legacy()
	var data: Dictionary = records[unit]
	if key not in ["name","health","max_health","movement_power","moves_left","unit_type","weapon","attack_power","skill_cooldown","statuses","collector_state"]: return false
	if data.kind == "collector" and key not in ["name","health","statuses","collector_state"]: return false
	match key:
		"name": value = str(value).strip_edges().left(24)
		"health": value = clampi(int(value),0,data.max_health)
		"max_health": value = clampi(int(value),1,12) # 沿用原 GM 上限，与头顶分段血条适配。
		"movement_power": value = clampi(int(value),0,14)
		"moves_left", "attack_power", "skill_cooldown": value = clampi(int(value),0,99)
		"unit_type":
			if value not in ["陆地","空中"]: return false
		"weapon":
			if value not in interaction.WeaponTargeting.IDS: return false
		"statuses":
			for status in value:
				if status not in StatusRow.ORDER: return false
	if key == "moves_left" and data.movement_locked_after_attack: value = 0
	data[key] = value
	if key == "unit_type": unit.set_unit_type_visual(value)
	if key == "weapon":
		data.attack_power = 2 if value == "weapon_sword" else 1
		unit.set_weapon_visual(value)
	data.health = mini(data.health,data.max_health)
	if key == "health" and data.health > 0:
		data.statuses.erase("dying")
		if "clip_hold" in unit and unit.clip_hold: unit._set_idle_clip()
	push_legacy(unit)
	refresh()
	return true

func remove(unit: Node2D, deselect: bool = true) -> bool:
	if not records.has(unit): return false
	pull_legacy()
	var ui = interaction
	if deselect or ui.actor == unit: ui.deselect_actor()
	ui._clear_unit_hover()
	ui.push_overlay.forget_unit(unit)
	var row: Node2D = records[unit].row
	records.erase(unit)
	if ui.actor == unit:
		ui.actor = null
		ui.actor_status_row = null
		ui.move_ghost.hide()
		ui.moves_left = 0
	if ui.enemy == unit:
		ui.enemy = null
		ui.enemy_status_row = null
	for other: Node2D in records:
		if ui.actor == null and records[other].kind == "player": activate(other)
		if ui.enemy == null and records[other].kind == "goblin":
			ui.enemy = other
			ui.enemy_status_row = records[other].row
			push_legacy(other)
	row.queue_free()
	unit.queue_free()
	refresh()
	return true

func paint(cell: Vector2i, surface: String, burning: bool = false, dust: bool = false) -> bool:
	last_error = ""
	if not Board.inside(cell) or surface not in Board.SURFACES:
		last_error = "请选择棋盘内的格子。"
		return false
	if surface == "stone" and unit_at(cell) != null:
		last_error = "该格已有单位，不能在单位下方放置阻挡石地。"
		return false
	var patch := {"surface":surface,"burning":burning and surface == "grass","sand_dust":dust and surface == "sand",
		"stone_coverage":1.0,"pit_ground":"plain"}
	var ok: bool = interaction.host.view.get_child(0).state.set_cell(cell,patch)
	refresh()
	return ok

func set_terrain_object(cell: Vector2i, kind: String) -> bool:
	last_error = ""
	if not Board.inside(cell) or kind not in ["","rock","collector"]:
		last_error = "请选择棋盘内的格子。"
		return false
	if kind != "" and unit_at(cell) != null:
		last_error = "该格已有角色，请先移除角色。"
		return false
	var state = interaction.host.view.get_child(0).state
	if kind != "" and state.terrain_kind(cell) == kind: return true
	var ok: bool = state.set_cell(cell,{"surface":"plain","obstacle":"rock" if kind == "rock" else "","collector":kind == "collector",
		"terrain_health":2 if kind == "rock" else (1 if kind == "collector" else 0),"collector_state":"working"})
	refresh()
	return ok

func refresh() -> void:
	interaction.refresh_moves()
	interaction.update_status_icons()
	interaction.push_overlay.clear()
	interaction._clear_unit_hover()
	interaction.unit_state_changed.emit()

static func defines_party(party_profiles: Array) -> bool:
	return not party_profiles.is_empty() and party_profiles.all(func(profile): return profile.get("template") in Level.PLAYER_IDS)

func apply_party_loadout(party_profiles: Array) -> void:
	if party_profiles.is_empty():
		return
	pull_legacy()
	var player_units: Array[Node2D] = []
	for u: Node2D in records:
		if records[u].kind == "player":
			player_units.append(u)
	# 营地提供明确模板时，出征快照决定队伍人数和外观，不套默认关卡的单人样例。
	if defines_party(party_profiles):
		for unit in player_units: remove(unit)
		player_units.clear()
		for profile in party_profiles:
			var unit := _instantiate(profile.template,Vector2i.ZERO)
			records[unit].deployed = false
			unit.hide()
			player_units.append(unit)
		activate(player_units[0])
	for i in mini(player_units.size(), party_profiles.size()):
		var unit: Node2D = player_units[i]
		var prof: Dictionary = party_profiles[i]
		var data: Dictionary = records[unit]
		data.name = Catalog.player_display_name(data.template, prof.get("name", data.name))
		data.party_id = String(prof.get("id", data.get("party_id", "")))
		var crest := String(prof.get("crest", data.get("crest", "")))
		if prof.has("starting_crest_experience") or crest != data.get("crest", ""):
			data.starting_crest_experience = int(prof.get("starting_crest_experience", 0))
		data.crest = crest
		var wid := String(prof.get("weapon", data.weapon))
		if wid.is_empty() or wid in interaction.WeaponTargeting.IDS:
			data.weapon = wid
			unit.set_weapon_visual(wid)
		data.attack_power = int(prof.get("attack_power", data.attack_power))
		data.max_health = clampi(int(prof.get("max_health", data.max_health)), 1, 12)
		data.health = data.max_health
		data.movement_power = clampi(int(prof.get("movement_power", data.movement_power)), 1, 14)
		var utype := String(prof.get("unit_type", data.unit_type))
		if utype in ["陆地", "空中"]:
			data.unit_type = utype
			unit.set_unit_type_visual(utype)
		data.forge_modifiers = prof.get("forge_modifiers", {}).duplicate(true)
		push_legacy(unit)
	refresh()
