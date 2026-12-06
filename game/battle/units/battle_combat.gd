extends RefCounted
## 命中时提交伤害和位移；预览与结算共用武器范围和推动阻挡判断。
const Board = preload("res://battle/board/board_state.gd")
const Weapons = preload("res://battle/targeting/weapon_targeting.gd")
const Push = preload("res://battle/targeting/push_prediction.gd")
const GoblinRules = preload("res://battle/ai/goblin_rules.gd")
const SHARED_KILL_EXP := 1
const SELF_HEAL_HP := 1
## 纹章的两次升级取累计经验，来自主策划「纹章升级」。
const CREST_LEVEL_1_EXP := 25
const CREST_LEVEL_2_EXP := 75
signal kill_experience_awarded(cell: Vector2i, amount: int, shared: bool)
var interaction
var busy := false
var pending := {}
var last_result := {}
var goblin_kills := {}
var blocked_goblin_kills := 0
var party_damage_taken := 0
## 坠落者立即离开棋盘。本次出征保存其身份，供关后归队、纹章赎回及附加目标结算。
var fallen_party: Array[String] = []
var _reaction_timer: SceneTreeTimer

func has_acted_this_round(unit: Node2D) -> bool:
	if not interaction.roster.records.has(unit): return false
	var data: Dictionary = interaction.roster.records[unit]
	return data.kind == "player" and data.last_attack_round == interaction.goblin_phase.round_index

func attack_block_reason(unit: Node2D) -> StringName:
	if not interaction.roster.records.has(unit): return &"unavailable"
	var data: Dictionary = interaction.roster.records[unit]
	var reason := GoblinRules.attack_block_reason(data, interaction.host.view.get_child(0).state, Board.from_world(unit.position))
	if reason != &"" or data.kind != "player": return reason
	if data.weapon.is_empty(): return &"unarmed"
	return _player_action_block_reason(unit, data)

func _player_action_block_reason(unit: Node2D, data: Dictionary) -> StringName:
	var phase = interaction.goblin_phase
	if has_acted_this_round(unit): return &"spent"
	if busy or interaction.input_suspended or interaction.is_deploying() or not data.get("deployed", true): return &"unavailable"
	if phase.busy or phase.advancing or phase.phase not in ["ready", "telegraph"]: return &"unavailable"
	return &""

func can_attack(unit: Node2D) -> bool:
	return attack_block_reason(unit) == &""

func heal_block_reason(unit: Node2D) -> StringName:
	if not interaction.roster.records.has(unit): return &"unavailable"
	var data: Dictionary = interaction.roster.records[unit]
	if data.kind != "player": return &"unavailable"
	if data.health <= 0 or "dying" in data.statuses: return &"dying"
	var reason := _player_action_block_reason(unit, data)
	if reason != &"": return reason
	var ground: Dictionary = interaction.host.view.get_child(0).state.get_cell(Board.from_world(unit.position))
	if "dust" in data.statuses or ground.get("sand_dust", false): return &"dust"
	if data.health >= data.max_health: return &"full"
	return &""

func heal_self(unit: Node2D) -> int:
	var roster = interaction.roster
	roster.pull_legacy()
	if heal_block_reason(unit) != &"": return 0
	interaction.turn_history.record_combat(interaction, "治疗")
	var data: Dictionary = roster.records[unit]
	var healed := mini(SELF_HEAL_HP, data.max_health - data.health)
	data.last_attack_round = interaction.goblin_phase.round_index
	data.health += healed
	# 治疗消费出手机会，保留剩余移动。整队撤回由 turn_history 记录。
	data.history.clear()
	roster.push_legacy(unit)
	roster.refresh()
	return healed

func start(attacker: Node2D, aim: Vector2i) -> bool:
	var roster = interaction.roster
	if busy or not roster.records.has(attacker): return false
	roster.pull_legacy()
	var data: Dictionary = roster.records[attacker]
	if data.kind != "player" or not can_attack(attacker): return false
	var origin := Board.from_world(attacker.position)
	var occupied: Array[Vector2i] = []
	occupied.assign(roster.occupied().keys())
	var state = interaction.host.view.get_child(0).state
	if aim not in Weapons.selection_cells(data.weapon,origin,state,occupied): return false
	interaction.turn_history.record_combat(interaction, "攻击")
	busy = true
	data.last_attack_round = interaction.goblin_phase.round_index
	_lock_movement_after_attack(attacker)
	pending = {"attacker":attacker,"origin":origin,"aim":aim,"weapon":data.weapon,"power":data.attack_power,"modifiers":data.get("forge_modifiers",{}).duplicate(true),"resolved":false}
	interaction._update_end_turn_button()
	interaction.cancel_attack()
	interaction.unit_state_changed.emit()
	attacker.play_attack(data.weapon,aim,origin,_impact,_finish)
	return true

func start_enemy(attacker: Node2D, direction: Vector2i, distance: int, attack: Dictionary) -> bool:
	var roster = interaction.roster
	if busy or interaction.is_deploying() or not roster.records.has(attacker) or attack.is_empty(): return false
	roster.pull_legacy()
	var data: Dictionary = roster.records[attacker]
	var origin := Board.from_world(attacker.position)
	var state = interaction.host.view.get_child(0).state
	var aim := GoblinRules.attack_aim(origin,direction,distance,attack,state,roster.occupied())
	if data.kind != "goblin" or GoblinRules.cannot_attack(data,interaction.host.view.get_child(0).state,origin): return false
	if absi(direction.x)+absi(direction.y) != 1 or distance < attack.min or distance > attack.max or aim == origin or not Board.inside(aim): return false
	_lock_movement_after_attack(attacker)
	busy = true
	pending = {"attacker":attacker,"origin":origin,"aim":aim,"weapon":"","direction":direction,"distance":distance,"rules":attack.duplicate(true),"power":data.attack_power,"resolved":false}
	attacker.play_attack(attack.animation,aim,origin,_impact,_finish)
	return true

func _lock_movement_after_attack(unit: Node2D) -> void:
	var data: Dictionary = interaction.roster.records[unit]
	data.movement_locked_after_attack = true
	data.moves_left = 0
	data.history.clear()
	interaction.roster.push_legacy(unit)
	if unit == interaction.actor:
		interaction.refresh_moves()
		interaction.move_overlay.hide()
		interaction.move_ghost.hide()

func _impact() -> void:
	if pending.is_empty() or pending.resolved or not is_instance_valid(interaction): return
	pending.resolved = true
	if pending.has("rules"):
		pending.origin = Board.from_world(pending.attacker.position)
		pending.aim = GoblinRules.attack_aim(pending.origin,pending.direction,pending.distance,pending.rules,interaction.host.view.get_child(0).state,interaction.roster.occupied())
		if pending.aim == pending.origin or not Board.inside(pending.aim):
			last_result = {"damage":{},"moves":[],"collisions":[],"defeated":[],"reaction_from":{}}
			return
	last_result = resolve(pending.weapon,pending.origin,pending.aim,pending.power,pending.get("rules",{}),pending.get("modifiers",{}))
	if not interaction.roster.records.has(pending.attacker):
		_finish()
		return
	if last_result.damage.get(pending.attacker, 0) == 0 and last_result.damage.values().any(func(amount: int) -> bool: return amount > 0):
		pending.attacker.start_hit_feedback(false)

func accepts_end_turn() -> bool:
	return not busy or (not pending.has("rules") and pending.get("resolved", false) and pending.get("actor_finished", false))

func _finish() -> void:
	if not is_instance_valid(interaction) or not busy: return
	pending.actor_finished = true
	interaction._update_end_turn_button()
	# 保持受击／倒地动画的输入隔离，防止在位移途中连续提交下一次攻击。
	var wait_time := 0.0
	for unit in interaction.roster.records:
		wait_time = maxf(wait_time,unit.reaction_remaining())
	if _reaction_timer != null:
		_reaction_timer.time_left = wait_time
	elif wait_time > 0.0:
		_reaction_timer = interaction.get_tree().create_timer(wait_time)
		_reaction_timer.timeout.connect(_on_reaction_timeout, CONNECT_ONE_SHOT)
	else: _complete()

func _on_reaction_timeout() -> void:
	_reaction_timer = null
	# 计时器在帧尾触发，接收者可能这一帧才显示命中姿势。按实际动作进度收尾。
	_finish()

func _complete() -> void:
	if _reaction_timer != null:
		_reaction_timer.timeout.disconnect(_on_reaction_timeout)
		_reaction_timer = null
	if not is_instance_valid(interaction): return
	for unit in interaction.roster.records.keys():
		var data: Dictionary = interaction.roster.records[unit]
		if data.kind == "goblin" and data.health <= 0: _remove_defeated(unit)
	busy = false
	pending.clear()
	interaction.roster.refresh()

func resolve(weapon: String, origin: Vector2i, aim: Vector2i, power: int, rules: Dictionary = {}, modifiers: Dictionary = {}) -> Dictionary:
	var roster = interaction.roster
	var world = interaction.host.view.get_child(0)
	var state = world.state
	var units: Dictionary = roster.occupied()
	var attacker: Dictionary = roster.records.get(units.get(origin), {}) if rules.is_empty() else {}
	var pull := bool(modifiers.get("pull_instead_of_push", false))
	var safe_collector := bool(modifiers.get("safe_collector", false))
	var pushes := Push.predict(weapon,origin,aim,state,units,roster.fixed_cells(),pull)
	var hits: Array[Dictionary] = []
	if not rules.is_empty():
		hits = GoblinRules.queued_hits(aim, power)
		pushes = Push.predict_effects({aim:(aim-origin).sign()} if rules.push else {},state,units)
	else:
		for cell in Weapons.damage_cells(weapon,origin,aim):
			hits.append({"cell": cell, "damage": power})
	var result := {"damage":{},"moves":[],"collisions":[],"defeated":[],"reaction_from":{}}
	var fallen: Array[Node2D] = []
	for hit in hits:
		var cell: Vector2i = hit.cell
		var damage: int = hit.damage
		if units.has(cell):
			var target_unit: Node2D = units[cell]
			var target_rec: Dictionary = roster.records[target_unit]
			var hit_power := ForgeCatalog.direct_power(damage, modifiers, ForgeCatalog.full_health_unit(target_rec))
			_hurt(target_unit,hit_power,result,origin)
		else:
			if not (safe_collector and state.terrain_kind(cell) == "collector"):
				_hurt_terrain(cell,damage,state)
		world.trigger_sand_dust(cell)
	if weapon == "weapon_staff" and state.get_cell(aim).get("surface","") == "grass":
		state.set_cell(aim,{"burning":true})
	for entry in pushes:
		var unit: Node2D = entry.unit
		# 本次命中前已确定的推动必须结算完，再处理死亡移除。
		# 直接伤害致死不能吞掉后方单位／地形的碰撞伤害。
		if entry.blocked != "":
			if entry.blocked == "edge":
				unit.rebound_from_contact(entry.contact)
				continue
			unit.rebound_from_contact(entry.contact, interaction.push_overlay.show_impact)
			result.collisions.append(entry)
			if not bool(roster.records[unit].get("forge_modifiers", {}).get("collision_immune", false)):
				_hurt(unit,1,result,entry.cell-entry.direction)
			if entry.blocked == "unit":
				var other_u: Node2D = units[entry.destination]
				if not bool(roster.records[other_u].get("forge_modifiers", {}).get("collision_immune", false)):
					_hurt(other_u,1,result,entry.cell)
			elif not (safe_collector and state.terrain_kind(entry.destination) == "collector"):
				_hurt_terrain(entry.destination,1,state)
		else:
			var old := unit.position
			unit.position = Board.to_world(Vector2(entry.destination))
			unit.slide_from(old)
			roster.records[unit].history.clear()
			if unit == interaction.actor: interaction.source_cell = entry.destination
			if unit == interaction.enemy: interaction.target_cell = entry.destination
			result.moves.append(entry)
			var ground: Dictionary = state.get_cell(entry.destination)
			if _falls_in_chasm(roster.records[unit], ground):
				_hurt(unit,roster.records[unit].health,result,entry.cell-entry.direction)
				fallen.append(unit)
			elif _falls_in_pit(roster.records[unit], ground):
				_hurt(unit,roster.records[unit].health,result,entry.cell-entry.direction)
		result.reaction_from[unit] = entry.cell-entry.direction
		# 推动本身也播放已有受击，不切成行走动画。
		if not result.damage.has(unit): result.damage[unit] = 0
	# 烈焰符文强化光环：上下左右相邻敌方单位附加燃烧状态
	var now_occ: Dictionary = roster.occupied()
	for p_unit: Node2D in roster.records:
		var p_data: Dictionary = roster.records[p_unit]
		if p_data.kind != "player" or p_data.health <= 0: continue
		if not bool(p_data.get("forge_modifiers", {}).get("flame_aura", false)): continue
		var p_cell := Board.from_world(p_unit.position)
		for dir in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var adj: Vector2i = p_cell + dir
			if now_occ.has(adj):
				var adj_u: Node2D = now_occ[adj]
				var adj_d: Dictionary = roster.records[adj_u]
				if adj_d.kind == "goblin" and adj_d.health > 0 and "burning" not in adj_d.statuses:
					adj_d.statuses.append("burning")
	for unit in result.damage:
		# 受击和倒地使用命中前的朝向，伤害来源仍保留在结算记录里。
		if unit in fallen or _play_hit_reaction(unit, result.damage[unit]):
			result.defeated.append(unit)
			if result.damage[unit] > 0:
				_credit_goblin_kill(unit, attacker)
	for unit in fallen: _remove_fallen(unit)
	roster.refresh()
	return result

static func direct_kill_experience(crest: String) -> int:
	return 5 if crest == "crest_veteran" or crest.begins_with("crest_veteran_") else 3

func crest_experience_earned(member: String, crest: String) -> int:
	return direct_kill_experience(crest) * int(goblin_kills.get(member, 0)) + SHARED_KILL_EXP * blocked_goblin_kills

static func _experience_member(data: Dictionary) -> String:
	var member := str(data.get("party_id", ""))
	# 独立战斗和编辑器试玩以本场稳定的单位编号记账。
	return str(data.id) if member.is_empty() else member

func current_crest_experience(data: Dictionary) -> int:
	return int(data.get("starting_crest_experience", 0)) + crest_experience_earned(
		_experience_member(data), str(data.get("crest", "")))

func _credit_goblin_kill(unit: Node2D, attacker: Dictionary, shared := false) -> void:
	var victim: Dictionary = interaction.roster.records[unit]
	if victim.kind != "goblin" or victim.has("kill_experience"): return
	var amount := SHARED_KILL_EXP
	if shared:
		blocked_goblin_kills += 1
	elif attacker.get("kind") == "player":
		var member := _experience_member(attacker)
		goblin_kills[member] = int(goblin_kills.get(member, 0)) + 1
		amount = direct_kill_experience(str(attacker.get("crest", "")))
	else:
		return
	victim.kill_experience = {"amount":amount, "shared":shared}

func _remove_defeated(unit: Node2D) -> void:
	var cell := Board.from_world(unit.position)
	var reward: Dictionary = interaction.roster.records[unit].get("kill_experience", {})
	if interaction.roster.remove(unit, false) and not reward.is_empty():
		kill_experience_awarded.emit(cell, reward.amount, reward.shared)

func _play_hit_reaction(unit: Node2D, damage: int) -> bool:
	var data: Dictionary = interaction.roster.records[unit]
	var defeated: bool = data.health <= 0
	if defeated and data.kind == "player" and "dying" not in data.statuses:
		data.statuses.append("dying")
	unit.play_reaction(defeated)
	if damage > 0: unit.start_hit_feedback(true)
	interaction.roster.push_legacy(unit)
	return defeated

static func _falls_in_pit(data: Dictionary, ground: Dictionary) -> bool:
	return data.kind == "goblin" and GoblinRules.grounded_in_pit(data, ground)

static func _falls_in_chasm(data: Dictionary, ground: Dictionary) -> bool:
	return ground.get("surface") == "chasm" and data.unit_type != "空中"

func _remove_fallen(unit: Node2D) -> void:
	var data: Dictionary = interaction.roster.records[unit]
	if data.kind == "player":
		_apply_health_loss(data, data.health)
		fallen_party.append(str(data.get("party_id", data.template)))
	unit.hide()
	data.row.hide()
	_remove_defeated(unit)

## 也处理关卡已有的坑，及地形在站立单位脚下变成坑的情况。
func settle_pit_occupant(cell: Vector2i) -> void:
	var ground: Dictionary = interaction.host.view.get_child(0).state.get_cell(cell)
	if ground.get("surface") not in ["pit", "chasm"]: return
	var unit: Node2D = interaction.roster.unit_at(cell)
	if unit == null: return
	var data: Dictionary = interaction.roster.records[unit]
	if _falls_in_chasm(data, ground):
		_remove_fallen(unit)
	elif _falls_in_pit(data, ground):
		_apply_environment_damage(unit, data.health)

func damage_spawn_blocker(unit: Node2D) -> void:
	await _apply_environment_damage(unit, 1, true)

func _apply_environment_damage(unit: Node2D, amount: int, spawn_block := false) -> void:
	var data: Dictionary = interaction.roster.records[unit]
	if data.health <= 0 or amount <= 0: return
	var actual := _apply_health_loss(data, amount)
	var defeated := _play_hit_reaction(unit, actual)
	if defeated and spawn_block: _credit_goblin_kill(unit, {}, true)
	interaction.roster.refresh()
	if defeated and pending.get("attacker") == unit:
		# 坠落打断出手动画，其原有命中和结束回调不再负责这次攻击。
		pending.resolved = true
		_finish()
		return
	while is_instance_valid(interaction) and is_instance_valid(unit):
		var wait_time: float = unit.reaction_remaining()
		if wait_time <= 0.0: break
		await interaction.get_tree().create_timer(wait_time).timeout
	if defeated and data.kind == "goblin" and is_instance_valid(interaction) and is_instance_valid(unit) and interaction.roster.records.has(unit):
		_remove_defeated(unit)

func damage_spawn_obstacle(cell: Vector2i) -> void:
	_hurt_terrain(cell, 1, interaction.host.view.get_child(0).state)

func _apply_health_loss(data: Dictionary, amount: int) -> int:
	var actual := mini(data.health,maxi(0,amount))
	data.health -= actual
	if data.kind == "player": party_damage_taken += actual
	return actual

func _hurt(unit: Node2D, amount: int, result: Dictionary, from_cell: Vector2i) -> void:
	var actual := _apply_health_loss(interaction.roster.records[unit], amount)
	result.damage[unit] = result.damage.get(unit,0)+actual
	result.reaction_from[unit] = from_cell

func _hurt_terrain(cell: Vector2i, amount: int, state: Resource) -> void:
	var kind: String = state.terrain_kind(cell)
	if kind.is_empty() or amount <= 0: return
	# 岩石按实际命中次数消耗耐久。重击、单次推撞和堵洞各算一下。
	var damage := 1 if kind == "rock" else amount
	var health := maxi(0, state.terrain_health(cell) - damage)
	var patch := {"terrain_health":health}
	if kind == "collector" and health == 0: patch.collector_state = "destroyed"
	state.set_cell(cell, patch)
