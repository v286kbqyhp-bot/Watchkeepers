extends SceneTree
## 对比敌方选位时主动遮挡队友，与预告后玩家制造的误伤。
const BattleScene = preload("res://battle/battle_scene.tscn")
const Level = preload("res://levels/level_data.gd")

var scene
var ui
var phase
var board
var failures := 0
var completed_battles := 0

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)

func setup(units: Array[Dictionary], terrain: Dictionary) -> void:
	if is_instance_valid(scene):
		scene.queue_free()
		await process_frame
	var level := Level.new()
	level.units.assign(units)
	level.cells = terrain
	scene = BattleScene.instantiate()
	scene.level = level
	root.add_child(scene)
	await process_frame
	ui = scene.get_node("AttackInteraction")
	phase = ui.goblin_phase
	board = scene.view.get_child(0).state

func preview_aim(unit: Node2D) -> Vector2i:
	for preview in ui.enemy_attack_previews():
		if preview.unit == unit:
			return preview.aim
	return Vector2i(-1,-1)

func plan_for(unit: Node2D) -> Dictionary:
	for plan in phase.last_plans:
		if plan.unit_id == ui.roster.records[unit].id:
			return plan
	return {}

func safe_attack(start: Vector2i, movement: int, collector: Vector2i) -> void:
	await setup([
		{"template":"elf","cell":Vector2i(0,7)},
		{"template":"goblin_archer","cell":Vector2i(1,3),"movement_power":0},
		{"template":"goblin_archer","cell":start,"movement_power":movement},
	],{collector:{"collector":true}})
	var rear: Node2D = ui.roster.unit_at(Vector2i(1,3))
	var later: Node2D = ui.roster.unit_at(start)
	await phase.plan()
	check(plan_for(rear).get("score") == 5 and plan_for(later).get("score") == 5,
		"Each archer scores the collector as a five-point building attack")
	check(preview_aim(rear) == collector, "Safe position leaves the earlier archer's shot to %s clear" % str(collector))
	check(preview_aim(later) == collector, "Later archer still has a clear shot to %s" % str(collector))
	await phase.resolve_attacks()
	check(ui.roster.records[later].health == 3 and board.terrain_health(collector) == 0,
		"Two shots aimed at the collector cause no friendly damage")
	completed_battles += 1

func safe_move_without_attacking(start: Vector2i, collector: Vector2i, terrain: Dictionary) -> void:
	terrain[collector] = {"collector":true}
	await setup([
		{"template":"elf","cell":Vector2i(0,7)},
		{"template":"goblin_archer","cell":Vector2i(1,3),"movement_power":0},
		{"template":"goblin_raider","cell":start,"movement_power":1},
	],terrain)
	var rear: Node2D = ui.roster.unit_at(Vector2i(1,3))
	var raider: Node2D = ui.roster.unit_at(start)
	await phase.plan()
	var plan := plan_for(raider)
	check(plan.get("breakdown",{}).get("position",0) > 0, "Raider selects a positive safe position near %s" % str(collector))
	check(not phase.intentions.has(raider), "Safe raider has no attack near %s" % str(collector))
	check(preview_aim(rear) == collector, "Waiting or approaching keeps the existing shot clear near %s" % str(collector))
	await phase.resolve_attacks()
	check(ui.roster.records[raider].health == 3 and board.terrain_health(collector) == 0,
		"Earlier arrow reaches the collector past the safe raider")
	completed_battles += 1

func already_blocked() -> void:
	var collector := Vector2i(5,3)
	await setup([
		{"template":"elf","cell":Vector2i(0,7)},
		{"template":"goblin_archer","cell":Vector2i(1,3),"movement_power":0},
		{"template":"goblin_archer","cell":Vector2i(3,3),"movement_power":0},
	],{collector:{"collector":true}})
	var rear: Node2D = ui.roster.unit_at(Vector2i(1,3))
	var blocker: Node2D = ui.roster.unit_at(Vector2i(3,3))
	await phase.plan()
	check(not phase.intentions.has(rear), "Archer cannot select the friendly blocker as a positive attack")
	check(preview_aim(blocker) == collector, "The archer with line of sight still attacks")
	await phase.resolve_attacks()
	check(ui.roster.records[blocker].health == 3, "No shot was taken at a teammate already blocking at selection")
	completed_battles += 1

func player_forces_interception() -> void:
	var collector := Vector2i(5,3)
	var original_cell := Vector2i(3,4)
	var intercepted_cell := Vector2i(3,3)
	await setup([
		{"template":"elf","cell":Vector2i(3,5),"weapon":"weapon_sword","attack_power":1},
		{"template":"goblin_archer","cell":Vector2i(1,3),"movement_power":0},
		{"template":"goblin_raider","cell":original_cell,"movement_power":0},
	],{collector:{"collector":true}})
	var archer: Node2D = ui.roster.unit_at(Vector2i(1,3))
	var blocker: Node2D = ui.roster.unit_at(original_cell)
	await phase.plan()
	check(preview_aim(archer) == collector, "Archer locks a clear ray before the player acts")
	check(plan_for(blocker).get("score") == 5, "A full-health opposing player scores five")
	archer.set_facing_dir(Vector2i.UP)
	check(archer.facing_dir == Vector2i.UP, "Shooter now faces away from the locked ray")
	check(ui.combat.start(ui.actor, original_cell), "Player sword starts a normal push")
	while ui.combat.busy:
		await process_frame
	phase.refresh_intents()
	check(ui.roster.unit_at(intercepted_cell) == blocker and ui.roster.records[blocker].health == 2,
		"Sword moves the raider into the ray and deals one damage")
	check(phase.intentions.get(archer,{}).get("direction") == Vector2i.RIGHT and preview_aim(archer) == intercepted_cell,
		"The red arrow follows the locked direction after a turn and a forced interception")
	await phase.resolve_attacks()
	check(ui.roster.records[blocker].health == 1 and board.terrain_health(collector) == 1,
		"Locked arrow deals real friendly damage and stops before the collector")
	completed_battles += 1

func blocked_shot_cannot_complete_a_kill() -> void:
	var hero_cell := Vector2i(2,4)
	var water := Vector2i(4,5)
	var blocker_cell := Vector2i(4,4)
	# 后手只有两个合法落点。原地涉水没有攻击，进火线则能打残血玩家。
	# 两个位置分均为负，原作的比较允许选危格。残血和假想合击都不额外加分。
	await setup([
		{"template":"elf","cell":hero_cell,"health":2,"max_health":3},
		{"template":"goblin_archer","cell":Vector2i(5,4),"movement_power":0},
		{"template":"goblin_archer","cell":water,"movement_power":1},
	],{water:{"surface":"water"},Vector2i(3,5):{"surface":"stone"},
		Vector2i(5,5):{"surface":"stone"},Vector2i(4,6):{"surface":"stone"}})
	var rear: Node2D = ui.roster.unit_at(Vector2i(5,4))
	var later: Node2D = ui.roster.unit_at(water)
	await phase.plan()
	var choice := plan_for(later)
	check(plan_for(rear).get("aim") == hero_cell and choice.get("cell") == blocker_cell,
		"Later archer may enter the threatened position when it competes only with a negative idle position")
	check(plan_for(rear).get("score") == 5 and choice.get("score") == 5,
		"Both attacks on the wounded player score five even when a prior arrow was queued")
	check(choice.get("breakdown",{}).get("position") == -10, "Intercepting an existing arrow has the ordinary danger position score")
	check(preview_aim(rear) == blocker_cell and preview_aim(later) == hero_cell, "Only the front archer now has line of sight to the hero")
	await phase.resolve_attacks()
	check(ui.roster.records[later].health == 2 and ui.actor_health == 1, "Only one of the two arrows actually damages the wounded hero")
	completed_battles += 1

func run() -> void:
	root.size = Vector2i(1280,720)
	Engine.time_scale = 12
	create_timer(60.0, true, false, true).timeout.connect(func():
		push_error("Timed out while planning or resolving the fireline test")
		quit(1)
	)
	# 后手可以走一步挡箭，也可以走两步从侧面射同一目标。
	await safe_attack(Vector2i(3,4), 2, Vector2i(5,3))
	# 采集器先挡住旧箭。与旧箭共线但在采集器另一侧的射击位置仍安全。
	await safe_attack(Vector2i(5,4), 1, Vector2i(3,3))
	# 一处无可达攻击，另一处只有站进旧箭才能攻击采集器。
	await safe_move_without_attacking(Vector2i(2,4), Vector2i(6,3), {})
	await safe_move_without_attacking(Vector2i(3,4), Vector2i(4,3), {Vector2i(4,4):{"surface":"stone"}})
	await already_blocked()
	await player_forces_interception()
	await blocked_shot_cannot_complete_a_kill()
	check(completed_battles == 7, "All seven boards must reach their final damage checks")
	print("Goblin fireline failures=", failures)
	quit(1 if failures else 0)
