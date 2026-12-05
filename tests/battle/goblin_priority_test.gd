extends SceneTree
const Board = preload("res://battle/board/board_state.gd")
const Catalog = preload("res://battle/units/unit_catalog.gd")
const Planner = preload("res://battle/ai/goblin_planner.gd")
const Level = preload("res://levels/level_data.gd")
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func _initialize() -> void:
	run.call_deferred()

func check_effects() -> void:
	var board := Board.new()
	var origin := Vector2i(3,2)
	var aim := Vector2i(3,3)
	var enemy := Catalog.defaults("goblin_raider")
	var player := Catalog.defaults("elf")
	var occupied := {aim: player, origin: enemy}
	for health in [3,2,1,0]:
		player.health = health
		for power in [0,1,3]:
			enemy.attack_power = power
			var expected := 5 if health > 0 else 0
			check(Planner.attack_score(aim,origin,enemy,board,occupied) == expected,
				"Player at %d HP, attack power %d, effect score %d" % [health,power,expected])
	player.health = 1
	board.set_cell(aim, {"collector":true})
	for power in [0,1,3]:
		enemy.attack_power = power
		check(Planner.attack_score(aim,origin,enemy,board,{}) == (5 if power > 0 else 0), "Building needs positive damage")
		check(Planner.attack_score(aim,origin,enemy,board,{aim:enemy}) == (-2 if power > 0 else 0), "Friendly hit needs positive damage")
	board.set_cell(aim, {"terrain_health":0, "collector_state":"destroyed"})
	check(Planner.attack_score(aim,origin,enemy,board,{}) == 0, "Destroyed collector gives zero")
	var hostile := {"cell": aim, "damage": 1}
	var friendly := {"cell": origin, "damage": 1}
	check(Planner.score_effects([], [hostile,friendly], board, occupied) == 3, "Actual hostile and friendly effects add to three")
	var dead := Vector2i(5,5)
	occupied[dead] = Catalog.defaults("elf")
	occupied[dead].health = 0
	check(Planner.score_effects([], [hostile,{"cell":dead,"damage":3},friendly], board, occupied) == -2, "Dead player resets the accumulated list score")
	var instant: Array = []
	instant.resize(10)
	instant.fill(friendly)
	check(Planner.score_effects(instant, [hostile], board, occupied) == 5, "Instant minus twenty still uses queued score")
	check(Planner.score_effects(instant, [], board, occupied) == -20, "No queued effect uses immediate score")
	instant.append(friendly)
	check(Planner.score_effects(instant, [hostile], board, occupied) == -100, "Worse than minus twenty vetoes the attack")

func run() -> void:
	check_effects()
	Engine.time_scale = 8
	var origin := Vector2i(3,3)
	var east := Vector2i(6,3)
	var north := Vector2i(3,1)
	var east_direction_cell := origin + Vector2i.RIGHT
	var level := Level.new()
	level.units.assign([{"template":"elf","cell":east,"health":1}, {"template":"druid","cell":north},
		{"template":"goblin_archer","cell":origin,"movement_power":0}])
	var collector := Vector2i(6,4)
	level.cells = {collector: {"collector":true}, Vector2i(0,0): {"collector":true}}
	var scene = load("res://battle/battle_scene.tscn").instantiate()
	scene.level = level
	root.add_child(scene)
	for i in 3: await process_frame
	var ui = scene.get_node("AttackInteraction")
	var ai = ui.goblin_phase
	var board = scene.view.get_child(0).state
	var archer: Node2D = ui.enemy
	var data: Dictionary = ui.roster.records[archer]
	ai.rng.seed = 17
	check(ai.set_priority_target(archer, east_direction_cell), "Mission can give an enemy a priority world cell")
	await ai.plan()
	var first: Dictionary = ai.last_plans[0]
	check(first.score == 15 and first.p2 == east_direction_cell and first.aim == east, "Priority applies to adjacent input, including at one HP")
	check(data.target_history == east_direction_cell, "Queue commits the adjacent parameter as history")
	ui.combat.resolve("weapon_sword", origin + Vector2i.UP, origin, 0)
	ai.refresh_intents()
	check(ai.intent_aim(archer,ai.intentions[archer]) == collector, "Pushing the shooter translates its ray")
	check(data.target_history == east_direction_cell and data.priority_target == east_direction_cell, "Push preserves both recorded world cells")
	await ai.resolve_attacks()
	check(board.terrain_health(collector) == 0 and ui.actor_health == 1, "Shifted attack reaches collector")
	ui.combat.resolve("weapon_sword", Vector2i(3,5), Vector2i(3,4), 0)
	check(ai.set_priority_target(archer, Planner.NO_TARGET), "Explicit clear removes mission priority")
	await ai.start_next_round()
	var second: Dictionary = ai.last_plans[0]
	check(second.aim == north and second.score == 5, "New direction beats the previous direction after resolution")
	board.set_cell(origin, {"surface":"sand","sand_dust":true})
	ai.refresh_intents()
	await ai.resolve_attacks()
	await ai.start_next_round()
	check(ai.intentions.is_empty() and data.target_history == origin + Vector2i.UP, "Cancellation and a turn without attacking retain last queued direction cell")
	print("Goblin priority failures=", failures)
	quit(1 if failures else 0)
