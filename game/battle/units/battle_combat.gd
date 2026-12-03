extends RefCounted
## 命中时提交伤害和位移；预览与结算共用武器范围和推动阻挡判断。
const Board = preload("res://battle/board/board_state.gd")
const Weapons = preload("res://battle/targeting/weapon_targeting.gd")
const Push = preload("res://battle/targeting/push_prediction.gd")
const GoblinRules = preload("res://battle/ai/goblin_rules.gd")
var interaction
var busy := false
var pending := {}
var last_result := {}

func can_attack(unit: Node2D) -> bool:
	if not interaction.roster.records.has(unit): return false
	return not GoblinRules.cannot_attack(interaction.roster.records[unit],interaction.host.view.get_child(0).state,Board.from_world(unit.position))

func start(attacker: Node2D, aim: Vector2i) -> bool:
	var roster = interaction.roster
	if busy or not roster.records.has(attacker): return false
	roster.pull_legacy()
	var data: Dictionary = roster.records[attacker]
	if not can_attack(attacker) or interaction.is_deploying() or interaction.goblin_phase.phase == "round_complete": return false
	var origin := Board.from_world(attacker.position)
	var occupied: Array[Vector2i] = []
	occupied.assign(roster.occupied().keys())
	var state = interaction.host.view.get_child(0).state
	if aim not in Weapons.selection_cells(data.weapon,origin,state,occupied): return false
	busy = true
	pending = {"attacker":attacker,"origin":origin,"aim":aim,"weapon":data.weapon,"power":data.attack_power,"modifiers":data.get("forge_modifiers",{}).duplicate(true),"resolved":false}
	pending.prediction = Push.predict(data.weapon,origin,aim,state,roster.occupied(),roster.fixed_cells(),bool(pending.modifiers.get("pull_instead_of_push",false)))
	interaction.update_push_preview(aim,true)
	attacker.play_attack(data.weapon,aim,origin,_impact,_finish)
	return true

func start_enemy(attacker: Node2D, direction: Vector2i, distance: int, attack: Dictionary) -> bool:
	var roster = interaction.roster
	if busy or interaction.is_deploying() or not roster.records.has(attacker) or attack.is_empty(): return false
	roster.pull_legacy()
	var data: Dictionary = roster.records[attacker]
	var origin := Board.from_world(attacker.position)
	var aim := origin+direction*distance
	if data.kind != "goblin" or GoblinRules.cannot_attack(data,interaction.host.view.get_child(0).state,origin): return false
	if absi(direction.x)+absi(direction.y) != 1 or distance < attack.min or distance > attack.max or not Board.inside(aim): return false
	data.movement_locked_after_attack = true
	data.moves_left = 0
	data.history.clear()
	roster.push_legacy(attacker)
	busy = true
	pending = {"attacker":attacker,"origin":origin,"aim":aim,"weapon":"","rules":attack.duplicate(true),"power":data.attack_power,"resolved":false}
	attacker.play_attack(attack.animation,aim,origin,_impact,_finish)
	return true

func _impact() -> void:
	if pending.is_empty() or pending.resolved or not is_instance_valid(interaction): return
	pending.resolved = true
	last_result = resolve(pending.weapon,pending.origin,pending.aim,pending.power,pending.get("rules",{}),pending.get("modifiers",{}))
	interaction.update_push_preview(pending.aim,true)

func _finish() -> void:
	if not is_instance_valid(interaction): return
	# 保持受击／倒地动画的输入隔离，防止在位移途中连续提交下一次攻击。
	var wait_time := 0.0
	for unit in interaction.roster.records:
		wait_time = maxf(wait_time,unit.reaction_remaining())
	if wait_time > 0.0:
		interaction.get_tree().create_timer(wait_time).timeout.connect(_complete)
	else: _complete()

func _complete() -> void:
	if not is_instance_valid(interaction): return
	for unit in interaction.roster.records.keys():
		var data: Dictionary = interaction.roster.records[unit]
		if data.kind == "goblin" and data.health <= 0: interaction.roster.remove(unit,false)
	busy = false
	pending.clear()
	interaction.roster.refresh()

func resolve(weapon: String, origin: Vector2i, aim: Vector2i, power: int, rules: Dictionary = {}, modifiers: Dictionary = {}) -> Dictionary:
	var roster = interaction.roster
	var world = interaction.host.view.get_child(0)
	var state = world.state
	var units: Dictionary = roster.occupied()
	var pull := bool(modifiers.get("pull_instead_of_push", false))
	var safe_collector := bool(modifiers.get("safe_collector", false))
	var sharp_full_hp_bonus := int(modifiers.get("sharp_full_hp_bonus", 0))
	var pushes := Push.predict(weapon,origin,aim,state,units,roster.fixed_cells(),pull)
	var damage_cells := Weapons.damage_cells(weapon,origin,aim)
	if not rules.is_empty():
		damage_cells.assign([aim])
		pushes = Push.predict_effects({aim:(aim-origin).sign()} if rules.push else {},state,units)
	var result := {"damage":{},"moves":[],"collisions":[],"defeated":[],"reaction_from":{}}
	for cell in damage_cells:
		if units.has(cell):
			var target_unit: Node2D = units[cell]
			var target_rec: Dictionary = roster.records[target_unit]
			var hit_power := power + (sharp_full_hp_bonus if target_rec.health >= target_rec.max_health else 0)
			_hurt(target_unit,hit_power,result,origin)
		else:
			if not (safe_collector and state.terrain_kind(cell) == "collector"):
				_hurt_terrain(cell,power,state)
		world.trigger_sand_dust(cell)
	if weapon == "weapon_staff" and state.get_cell(aim).get("surface","") == "grass":
		state.set_cell(aim,{"burning":true})
	for entry in pushes:
		var unit: Node2D = entry.unit
		if entry.blocked == "edge": continue # 边界只阻挡，不是碰撞，也不触发推动受击。
		# 本次命中前已确定的推动必须结算完，再处理死亡移除。
		# 直接伤害致死不能吞掉后方单位／地形的碰撞伤害。
		result.reaction_from[unit] = entry.cell-entry.direction
		if entry.blocked != "":
			result.collisions.append(entry)
			# 边界只阻挡；策划未规定边界扣血，不额外增加伤害；逆转强化免疫自身碰撞伤害。
			if entry.blocked != "edge":
				if not bool(roster.records[unit].get("forge_modifiers", {}).get("collision_immune", false)):
					_hurt(unit,1,result,entry.cell-entry.direction)
				if entry.blocked == "unit":
					var other_u: Node2D = units[entry.destination]
					if not bool(roster.records[other_u].get("forge_modifiers", {}).get("collision_immune", false)):
						_hurt(other_u,1,result,entry.cell)
				else:
					if not (safe_collector and state.terrain_kind(entry.destination) == "collector"):
						_hurt_terrain(entry.destination,1,state)
		else:
			var old := unit.position
			unit.position = Board.to_world(Vector2(entry.destination))
			unit.slide_from(old)
			roster.records[unit].history.clear()
			if unit == interaction.actor: interaction.source_cell = entry.destination
			if unit == interaction.enemy: interaction.target_cell = entry.destination
			result.moves.append(entry)
			if state.get_cell(entry.destination).get("surface","") == "pit" and roster.records[unit].unit_type != "空中":
				_hurt(unit,roster.records[unit].health,result,entry.cell-entry.direction)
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
		var data: Dictionary = roster.records[unit]
		# 被动推动（包括被阻挡）保持原朝向，不用转身代替位移。
		if not pushes.any(func(entry): return entry.unit == unit):
			unit.set_facing_dir(result.reaction_from[unit]-Board.from_world(unit.position))
		if data.health <= 0:
			result.defeated.append(unit)
			if data.kind == "player" and "dying" not in data.statuses: data.statuses.append("dying")
			unit.play_reaction(true)
		else: unit.play_reaction(false)
		roster.push_legacy(unit)
	roster.refresh()
	return result

func _hurt(unit: Node2D, amount: int, result: Dictionary, from_cell: Vector2i) -> void:
	var data: Dictionary = interaction.roster.records[unit]
	var actual := mini(data.health,maxi(0,amount))
	data.health -= actual
	result.damage[unit] = result.damage.get(unit,0)+actual
	result.reaction_from[unit] = from_cell

func _hurt_terrain(cell: Vector2i, amount: int, state: Resource) -> void:
	var kind: String = state.terrain_kind(cell)
	if kind.is_empty() or amount <= 0: return
	var health := maxi(0,state.terrain_health(cell)-amount)
	if kind == "rock" and health == 0:
		state.set_cell(cell,{"surface":"plain"})
	else:
		var patch := {"terrain_health":health}
		if kind == "collector" and health == 0: patch.collector_state = "destroyed"
		state.set_cell(cell,patch)
