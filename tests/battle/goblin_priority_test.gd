extends SceneTree
const Board = preload("res://battle/board/board_state.gd")
const Catalog = preload("res://battle/units/unit_catalog.gd")
const Planner = preload("res://battle/ai/goblin_planner.gd")
const Level = preload("res://levels/level_data.gd")
var failures := 0
func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
	if not ok: failures += 1; push_error(label)
func run() -> void:
	var board := Board.new()
	var enemy := Catalog.defaults("goblin_raider")
	var player := Catalog.defaults("elf")
	var aim := Vector2i(3,3)
	var origin := Vector2i(3,2)
	var occupied := {aim:player,origin:enemy}
	for case in [[3,3,5],[2,3,6],[1,3,7],[1,1,7],[4,5,6],[0,3,0]]:
		player.health = case[0]; player.max_health = case[1]
		check(Planner.attack_score(aim,origin,enemy,board,occupied) == case[2],"Player health %d/%d scores %d" % case)
	player.health = 3; player.max_health = 3
	var support_origin := Vector2i(2,3)
	var ally := enemy.duplicate(true)
	var shared := {"origin":Vector2i(0,3),"data":ally,"paths":{support_origin:[]}}
	var context := {"committed":{},"allies":[shared,shared.duplicate(true)]}
	check(Planner.support_damage(aim,origin,origin,board,occupied,context) == 1,"Two allies cannot share one melee position")
	check(Planner.attack_score(aim,origin,enemy,board,occupied,Planner.DEFAULT_WEIGHTS,context) == 5,"Impossible shared-slot kill gets no bonus")
	context.allies[1].paths = {Vector2i(4,3):[]}
	check(Planner.attack_score(aim,origin,enemy,board,occupied,Planner.DEFAULT_WEIGHTS,context) == 7,"Distinct available melee positions enable cooperative kill")
	board.set_cell(Vector2i(4,3),{"surface":"sand","sand_dust":true})
	check(Planner.attack_score(aim,origin,enemy,board,occupied,Planner.DEFAULT_WEIGHTS,context) == 5,"Dust-bound support cannot supply damage")
	board.set_cell(Vector2i(4,3),{"surface":"plain"})
	context.allies[1].data.health = 0
	check(Planner.attack_score(aim,origin,enemy,board,occupied,Planner.DEFAULT_WEIGHTS,context) == 5,"Dead ally cannot supply damage")
	context = {"committed":{aim:2},"allies":[]}
	check(Planner.attack_score(aim,origin,enemy,board,occupied,Planner.DEFAULT_WEIGHTS,context) == 7,"Previously locked damage can complete lethal total")
	context.committed[aim] = 1
	check(Planner.attack_score(aim,origin,enemy,board,occupied,Planner.DEFAULT_WEIGHTS,context) == 5,"Nonlethal accumulation does not boost full-health priority")
	context.committed[aim] = 3
	check(Planner.attack_score(aim,origin,enemy,board,occupied,Planner.DEFAULT_WEIGHTS,context) == 5,"Already-lethal committed attacks do not give another cooperative bonus")
	board.set_cell(Vector2i(4,2),{"collector":true})
	enemy.movement_power = 0
	var choice := Planner.choose(origin,enemy,board,occupied)
	check(choice.aim == Vector2i(4,2) and choice.score == 6,"Collector outranks full-health player")
	player.health = 1
	choice = Planner.choose(origin,enemy,board,occupied)
	check(choice.aim == aim and choice.score == 7,"One-HP player outranks collector")
	# 实际计划：每只都有更高于普通满血攻击的采集器候选；前瞻让第一只也能识别合击。
	var level := Level.new()
	level.units.assign([{"template":"elf","cell":aim},
		{"template":"goblin_raider","cell":Vector2i(3,2),"movement_power":0},
		{"template":"goblin_raider","cell":Vector2i(2,3),"movement_power":0},
		{"template":"goblin_raider","cell":Vector2i(3,4),"movement_power":0}])
	level.cells = {Vector2i(4,2):{"collector":true},Vector2i(1,3):{"collector":true},Vector2i(4,4):{"collector":true}}
	var scene = load("res://battle/battle_scene.tscn").instantiate(); scene.level = level; root.add_child(scene)
	for i in range(3): await process_frame
	var ui = scene.get_node("AttackInteraction")
	await ui.goblin_phase.plan()
	check(ui.goblin_phase.last_plans.size() == 3,"Every living enemy plans once")
	var previous_id := -1
	for plan in ui.goblin_phase.last_plans:
		check(plan.unit_id > previous_id,"Action order remains ascending instance ID")
		previous_id = plan.unit_id
		check(plan.aim == aim and plan.score == 7,"All three recognize achievable combined lethal attack")
	check(ui.actor_health == 3 and ui.goblin_phase.intentions.size() == 3,"Scoring never applies speculative damage")
	var first: Node2D = ui.goblin_phase._goblins()[0]
	ui.goblin_phase.intentions[first].cancelled = true
	var last: Node2D = ui.goblin_phase._goblins()[2]
	var reduced: Dictionary = ui.goblin_phase._coordination_for(last,ui.goblin_phase._occupants())
	check(reduced.committed.get(aim,0) == 1,"Cancelled intention is excluded from committed damage")
	print("Goblin priority failures=",failures)
	quit(1 if failures else 0)
