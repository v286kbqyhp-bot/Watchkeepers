extends Node2D
## 普通难度首岛的增援。地下预告属于本场运行副本，末轮由关卡指定。
const GroundCrack = preload("res://battle/terrain/cracks/ground_crack_effect.gd")
const Board = preload("res://battle/board/board_state.gd")
const Field = preload("res://battle/presentation/field_skin.gd")
const Level = preload("res://levels/level_data.gd")
const TEMPLATES: Array[String] = ["goblin_raider", "goblin_archer", "dragon"]
const MAJOR_LIMIT := 6
const OPENING_COUNT := 3
const PER_TURN := [2, 3]
const ENEMY_ZONE := Rect2i(5, 2, 3, 4)
const NO_CELL := Vector2i(-1, -1)
const EMERGE_INTERVAL := 1.0
const MARK_OFFSET := Vector2(-Field.EXCLAMATION_SIZE.x * 0.5, -Field.EXCLAMATION_SIZE.y - Board.HALF_TILE.y + 2.0)
const MARK_YELLOW := Color(1.0, 0.84, 0.32)

var interaction: Control
var state: Resource
var rng: RandomNumberGenerator
var pending: Dictionary[Vector2i, String] = {}
var _pending_entries: Dictionary[Vector2i, Dictionary] = {}
var _source_waves: Dictionary[Vector2i, int] = {}
var effects: Dictionary[Vector2i, GroundCrack] = {}
@onready var _marks := Node2D.new()
var _weak_left := 0
var _draws_left := 0
var _drawn: Dictionary[String, int] = {}
var mission: Resource
var blocked_goblins := 0

func _ready() -> void:
	z_index = -1
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# 洞口可能被单位踩住或被前排岩石遮挡，提示符仍要可见。
	_marks.name = "EmergenceMarks"
	_marks.z_index = 4
	_marks.draw.connect(_draw_marks)
	add_child(_marks)
	state.cell_changed.connect(_on_cell_changed)

func _draw_marks() -> void:
	for cell in pending:
		if not warns_at(cell): continue
		var origin := Board.to_world(cell) + MARK_OFFSET
		Field.draw_exclamation(_marks, origin + Vector2.ONE, Field.INK)
		Field.draw_exclamation(_marks, origin, MARK_YELLOW)

func warns_at(cell: Vector2i) -> bool:
	# 已堵的旧洞有可能赶上地震，这轮会先塌陷。
	return pending.has(cell) and cell not in interaction.goblin_phase.quake_warning

func marker_cell_at(world_point: Vector2) -> Vector2i:
	# 图标在裂纹上方。先从图标中心反推洞口，再检查实际鼠标命中范围。
	var cell := Board.from_world(world_point - MARK_OFFSET - Field.EXCLAMATION_SIZE * 0.5)
	var face := Rect2(Board.to_world(cell) + MARK_OFFSET, Field.EXCLAMATION_SIZE)
	return cell if warns_at(cell) and face.grow(2).has_point(world_point) else NO_CELL

func _living_count() -> int:
	var count := 0
	for data: Dictionary in interaction.roster.records.values():
		if data.kind == "goblin" and data.health > 0:
			count += 1
	return count

func _next_template() -> String:
	# 首岛每五次抽选四次弱敌。三个现有原型均映射到弱敌，强敌签走原作备用池。
	if _draws_left == 0:
		_weak_left = 4
		_draws_left = 5
	var choices: Array[String] = []
	var pool: Array[String] = TEMPLATES if mission == null else mission.enemy_pool
	if rng.randi_range(0, _draws_left - 1) < _weak_left:
		_weak_left -= 1
		for template in pool:
			if _drawn.get(template, 0) < 3:
				choices.append(template)
	_draws_left -= 1
	if choices.is_empty():
		choices = pool
	var template := choices[rng.randi_range(0, choices.size() - 1)]
	# 原作在抽取时累计该兵种，已出土、死亡或洞口消失都不会退还次数。
	_drawn[template] = _drawn.get(template, 0) + 1
	return template

func _site_allowed(cell: Vector2i, occupied: Dictionary, allow_grass: bool) -> bool:
	if occupied.has(cell) or pending.has(cell) or cell in interaction.goblin_phase.quake_warning:
		return false
	var ground: Dictionary = state.cells.get(cell, {})
	var surface: String = ground.get("surface", "plain")
	return (surface in ["plain", "sand"] or (allow_grass and surface == "grass")) \
		and not ground.get("collector", false) and ground.get("obstacle", "") != "rock"

func _sites(area: Rect2i, occupied: Dictionary, allow_grass: bool = false) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for x in range(area.position.x, area.end.x):
		for y in range(area.position.y, area.end.y):
			var cell := Vector2i(x, y)
			if _site_allowed(cell, occupied, allow_grass):
				cells.append(cell)
	return cells

func _next_site(occupied: Dictionary, turn_zero: bool) -> Vector2i:
	var cells := _sites(ENEMY_ZONE, occupied)
	if cells.is_empty() and turn_zero:
		cells = _sites(ENEMY_ZONE, occupied, true)
	if cells.is_empty():
		for x in range(7, -1, -1):
			cells = _sites(Rect2i(x, 0, 1, 8), occupied)
			if not cells.is_empty():
				break
	if cells.is_empty():
		return NO_CELL
	var cell := cells[rng.randi_range(0, cells.size() - 1)]
	if state.get_cell(cell).get("surface", "plain") == "grass":
		state.set_cell(cell, {"surface": "plain"})
	return cell

func populate_opening() -> void:
	for data: Dictionary in interaction.roster.records.values():
		if data.kind == "goblin":
			_drawn[data.template] = _drawn.get(data.template, 0) + 1
	if not _drawn.is_empty() or not interaction.host.level.auto_fill_opening:
		return
	# 初始阵容供玩家部署时观察。首批增援洞口在敌方移完、公布攻击预告时才创建。
	var opening := _draw_batch(OPENING_COUNT, true)
	for cell in opening:
		_place_new_enemy(opening[cell], cell)

func _place_new_enemy(template: String, cell: Vector2i, entry: Dictionary = {}) -> Node2D:
	var unit: Node2D = interaction.roster.place(template, cell, entry)
	if unit != null:
		interaction.roster.records[unit].just_emerged = true
	return unit

func plan(round_index: int) -> void:
	_marks.queue_redraw()
	if round_index >= interaction.goblin_phase.turn_limit:
		clear_pending()
	else:
		var living := _living_count()
		var major := living + pending.size()
		var layout: Dictionary = interaction.host.level.reinforcement_waves
		if layout.has(round_index + 1):
			for entry: Dictionary in layout[round_index + 1]:
				if living + pending.size() >= MAJOR_LIMIT: break
				var cell: Vector2i = entry.cell
				if pending.has(cell) or not Level.can_emerge(state, cell) or cell in interaction.goblin_phase.quake_warning: continue
				# 已有单位也照常显示固定裂纹，结束回合时结算堵洞。
				_pending_entries[cell] = entry
				_source_waves[cell] = round_index + 1
				pending[cell] = entry.template
				_show_warning(cell)
			return
		var quota: int = PER_TURN[(round_index - 1) % PER_TURN.size()]
		if mission != null:
			quota = mission.wave_quota(round_index)
		elif major <= 2 and living <= 3 and quota < 3:
			quota += 1
		var batch := _draw_batch(mini(quota, maxi(0, MAJOR_LIMIT - major)), round_index == 1)
		for cell in batch:
			pending[cell] = batch[cell]
			_source_waves[cell] = round_index + 1
			_show_warning(cell)

func _draw_batch(amount: int, turn_zero: bool) -> Dictionary[Vector2i, String]:
	var occupied: Dictionary = interaction.roster.occupied()
	var batch: Dictionary[Vector2i, String] = {}
	for i in range(amount):
		var template := _next_template()
		var cell := _next_site(occupied, turn_zero)
		if cell == NO_CELL:
			break
		batch[cell] = template
		occupied[cell] = true
	return batch

func _show_warning(cell: Vector2i) -> void:
	var effect := effects.get(cell) as GroundCrack
	if effect == null:
		effect = GroundCrack.new()
		add_child(effect)
		effect.z_index = 0 # 裂纹随预告层贴地，内部现有 DustOverlay 在其上方。
		effects[cell] = effect
		effect.finished.connect(_clear_effect.bind(cell, effect))
	effect.play(cell, GroundCrack.seed_for_cell(cell), true)

func _clear_effect(cell: Vector2i, effect: GroundCrack) -> void:
	if effects.get(cell) == effect:
		effects.erase(cell)
		effect.hide()
		effect.queue_free()

func _remove_pending(cell: Vector2i) -> void:
	pending.erase(cell)
	_pending_entries.erase(cell)
	_source_waves.erase(cell)
	_marks.queue_redraw()

func _cancel_site(cell: Vector2i) -> void:
	_remove_pending(cell)
	if effects.has(cell):
		_clear_effect(cell, effects[cell])

func clear_pending() -> void:
	for cell: Vector2i in pending.keys():
		_cancel_site(cell)

func emerge() -> PackedInt32Array:
	var sites := pending.keys()
	var emerging: Array[Node2D] = []
	var emerged_waves := PackedInt32Array()
	for i in sites.size():
		var cell: Vector2i = sites[i]
		if not pending.has(cell): continue
		var effect := effects[cell]
		# 即使玩家立即结束回合，也完整展示裂纹伸展和第一缕烟。
		if effect.clock < GroundCrack.FULLY_OPEN:
			await get_tree().create_timer(GroundCrack.FULLY_OPEN - effect.clock).timeout
			if not pending.has(cell): continue
		effect.disturb()
		var unit: Node2D = interaction.roster.unit_at(cell)
		var kind: String = state.terrain_kind(cell)
		if unit != null or not kind.is_empty() or state.get_cell(cell).get("surface", "plain") == "stone":
			if pending[cell].begins_with("goblin_"): blocked_goblins += 1
			if unit != null: await interaction.combat.damage_spawn_blocker(unit)
			else: interaction.combat.damage_spawn_obstacle(cell)
			if interaction.goblin_phase.check_defeat(): break
			continue
		var newborn := _place_new_enemy(pending[cell], cell, _pending_entries.get(cell, {}))
		if newborn == null: continue
		var wave := _source_waves.get(cell, 0) as int
		if wave not in emerged_waves: emerged_waves.append(wave)
		_remove_pending(cell)
		emerging.append(newborn)
		newborn.emergence_finished.connect(effect.finish_emergence, CONNECT_ONE_SHOT)
		newborn.begin_emergence()
		if i + 1 < sites.size():
			await get_tree().create_timer(EMERGE_INTERVAL).timeout
	for unit in emerging:
		if is_instance_valid(unit) and unit.anim_state == "emerging":
			await unit.emergence_finished
	return emerged_waves

func _on_cell_changed(cell: Vector2i) -> void:
	if effects.has(cell) and state.get_cell(cell).get("surface", "") in ["water", "pit", "chasm"]:
		_cancel_site(cell)
