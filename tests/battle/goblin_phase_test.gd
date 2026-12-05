extends SceneTree
const Level = preload("res://levels/level_data.gd")
const Board = preload("res://battle/board/board_state.gd")
var failures := 0
var scene
var ui
var ai
var state
func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
	if not ok: failures += 1; push_error(label)
func setup(entries: Array[Dictionary], cells: Dictionary = {}) -> void:
	if is_instance_valid(scene): scene.queue_free(); await process_frame
	var level := Level.new()
	level.units.assign(entries)
	level.cells = cells
	scene = load("res://battle/battle_scene.tscn").instantiate()
	scene.level = level
	root.add_child(scene)
	for i in range(3): await process_frame
	ui = scene.get_node("AttackInteraction")
	ai = ui.goblin_phase
	state = scene.view.get_child(0).state
	ui.set_process(false)
	ai.set_process(false)
	for unit in ui.roster.records: unit.set_process(false)
func drain() -> void:
	var timeout := Time.get_ticks_msec()+10000
	while (ai.busy or ui.combat.busy) and Time.get_ticks_msec() < timeout:
		for unit in ui.roster.records.keys(): unit._process(0.1)
		await process_frame
	check(not ai.busy and not ui.combat.busy,"Phase completes without deadlock")
func plan() -> void:
	ai.plan()
	await drain()
func resolve() -> void:
	ai.resolve_attacks()
	await drain()
func run() -> void:
	Engine.time_scale = 20
	await setup([{"template":"elf","cell":Vector2i(5,5)},{"template":"goblin_raider","cell":Vector2i(0,0)}],{Vector2i(4,0):{"collector":true},Vector2i(0,7):{"collector":true},Vector2i(3,0):{"surface":"sand"}})
	await plan()
	check(Board.from_world(ui.enemy.position) == Vector2i(3,0),"Raider moves then telegraphs collector")
	check(not state.get_cell(Vector2i(3,0)).get("sand_dust",false),"Enemy movement onto clean sand does not create dust")
	check(state.terrain_health(Vector2i(4,0)) == 1 and ai.phase == "telegraph","Preview does not apply damage")
	check(scene.view.get_child(0).attack_intent.runtime_cells == [Vector2i(4,0)],"Existing red intent overlay displays runtime target")
	ai.plan()
	check(ai.round_index == 1,"Repeated plan cannot reroll a locked intention")
	await resolve()
	check(state.terrain_health(Vector2i(4,0)) == 0 and ai.phase == "round_complete","Enemy resolution damages terrain and stops at round boundary")
	var stopped: Vector2 = ui.enemy.position
	check(ui.roster.records[ui.enemy].movement_locked_after_attack and ui.enemy_moves_left == 0,"Enemy attack consumes movement")
	check(ai.Planner.reachable(Vector2i(3,0),ui.roster.records[ui.enemy],state,{}).size() == 1,"Attacked enemy has no movement range")
	ai.plan()
	await drain()
	check(ui.enemy.position == stopped and ai.round_index == 1,"Planning cannot silently start next round after a destroyed target")
	ai.resolve_attacks()
	check(not ai.busy,"Cannot resolve same phase twice")
	ai.start_next_round()
	await drain()
	check(ui.enemy.position != stopped and ai.round_index == 2,"Explicit next round unlocks movement toward remaining target")
	await setup([{"template":"elf","cell":Vector2i(3,2)},{"template":"goblin_raider","cell":Vector2i(3,3),"movement_power":0},{"template":"goblin_raider","cell":Vector2i(4,2),"movement_power":0}])
	var raider: Node2D = ui.roster.unit_at(Vector2i(3,3))
	var other: Node2D = ui.roster.unit_at(Vector2i(4,2))
	await plan()
	check(ai.intentions[raider].direction == Vector2i.UP,"Raider locks direction toward player")
	ui.combat.resolve("weapon_sword",Vector2i(2,3),Vector2i(3,3),0)
	ai.refresh_intents()
	check(Vector2i(4,2) in scene.view.get_child(0).attack_intent.runtime_cells,"Pushed goblin's intent translates with its current cell")
	check(ai.intentions[raider].direction == Vector2i.UP and raider.facing_dir == Vector2i.UP,"Pushing preserves facing and locked direction")
	# The other goblin's own intention is removed to isolate this locked friendly-fire attack.
	ai.intentions.erase(other)
	await resolve()
	check(ui.roster.records[other].health == 2 and Board.from_world(other.position) == Vector2i(4,2),"Locked raider hits new goblin occupant without sword push")
	check(ui.actor_health == 3,"Original player target is not tracked after displacement")
	await setup([{"template":"elf","cell":Vector2i(3,2)},{"template":"goblin_raider","cell":Vector2i(3,3),"movement_power":0}])
	await plan()
	ui.move_actor_to_cell(Vector2i(5,5))
	await resolve()
	check(ui.actor_health == 3,"Player leaving the tile makes locked attack miss")
	await setup([{"template":"elf","cell":Vector2i(3,2)},{"template":"goblin_raider","cell":Vector2i(3,3),"movement_power":0}])
	await plan()
	state.set_cell(Vector2i(3,3),{"surface":"sand","sand_dust":true})
	ai.refresh_intents()
	check(ai.intentions[ui.enemy].cancelled and not scene.view.get_child(0).attack_intent.visible,"Dust cancels and hides intent")
	state.set_cell(Vector2i(3,3),{"surface":"plain"})
	await resolve()
	check(ui.actor_health == 3,"Cancelled attack stays cancelled even when dust removed")
	await setup([{"template":"elf","cell":Vector2i(3,2)},{"template":"goblin_raider","cell":Vector2i(3,3),"movement_power":0}])
	await plan()
	ui.roster.edit(ui.enemy,"health",0)
	ai.refresh_intents()
	await resolve()
	check(ui.actor_health == 3,"Dead goblin cannot execute intention")
	await setup([{"template":"elf","cell":Vector2i(3,5)},
		{"template":"goblin_archer","cell":Vector2i(1,3),"movement_power":0,"attack_power":3},
		{"template":"goblin_raider","cell":Vector2i(3,4),"movement_power":0,"health":1},
		{"template":"goblin_raider","cell":Vector2i(4,5),"movement_power":0}],{Vector2i(6,3):{"collector":true}})
	await plan()
	check(ai.intentions.size() == 3, "All three living enemies start with an attack")
	ui.combat.resolve("weapon_sword", Vector2i(3,5), Vector2i(3,4), 0)
	await resolve()
	check(ui.roster.unit_at(Vector2i(3,3)) == null and state.terrain_health(Vector2i(6,3)) == 1, "First arrow kills the interceptor")
	check(ui.actor_health == 2 and ai.phase == "round_complete" and ai.intentions.is_empty(), "Dead queued attacker is skipped and the third one completes the turn")
	await setup([{"template":"elf","cell":Vector2i(7,3)}, {"template":"druid","cell":Vector2i(6,5)},
		{"template":"goblin_archer","cell":Vector2i(6,3),"movement_power":0}])
	ai.set_priority_target(ui.enemy, Vector2i(7,3))
	await plan()
	ui.move_actor_to_cell(Vector2i(5,3))
	ui.combat.resolve("weapon_sword", Vector2i(5,3), Vector2i(6,3), 0)
	check(Board.from_world(ui.enemy.position) == Vector2i(7,3) and ai.intentions[ui.enemy].cancelled, "Push that moves the direction input off-board cancels immediately")
	ui.combat.resolve("weapon_staff", Vector2i(6,5), Vector2i(6,3), 0, {}, {"pull_instead_of_push":true})
	check(Board.from_world(ui.enemy.position) == Vector2i(6,3) and ui.enemy_attack_previews().is_empty(), "Pulling the shooter back does not restore an invalidated order")
	check(ui.roster.records[ui.enemy].target_history == Vector2i(7,3), "Off-board cancellation retains shot history")
	await resolve()
	check(not ui.roster.records[ui.enemy].movement_locked_after_attack and ai.phase == "round_complete", "Cancelled off-board order never fires")
	print("Goblin phase failures=%d" % failures)
	quit(1 if failures else 0)
