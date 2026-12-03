extends SceneTree
const Level = preload("res://levels/level_data.gd")
const Board = preload("res://battle/board/board_state.gd")
const Weapons = preload("res://battle/targeting/weapon_targeting.gd")
var failures := 0
var scene
var ui
var state
func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)
func setup(extra: Array[Dictionary] = [], cells: Dictionary = {}) -> void:
	if is_instance_valid(scene):
		scene.queue_free()
		await process_frame
	var level := Level.new()
	level.cells = cells
	level.units.assign([{"template":"elf","cell":Vector2i(2,2)}, {"template":"goblin_raider","cell":Vector2i(3,2),"health":5,"max_health":5}])
	level.units.append_array(extra)
	scene = load("res://battle/battle_scene.tscn").instantiate()
	scene.level = level
	root.add_child(scene)
	for i in range(3): await process_frame
	ui = scene.get_node("AttackInteraction")
	state = scene.view.get_child(0).state
	ui.set_process(false)
	for unit in ui.roster.records: unit.set_process(false)
func run() -> void:
	root.size = Vector2i(1280,720)
	await setup()
	var enemy: Node2D = ui.enemy
	var original_facing: Vector2i = enemy.facing_dir
	var prediction = ui.PushPrediction.predict("weapon_sword",Vector2i(2,2),Vector2i(3,2),state,ui.roster.occupied())
	ui.combat.resolve("weapon_sword",Vector2i(2,2),Vector2i(3,2),2)
	check(ui.roster.records[enemy].health == 3,"Sword commits 2 HP damage")
	check(Board.from_world(enemy.position) == prediction[0].destination,"Sword executes the previewed one-cell push")
	check(enemy.facing_dir == original_facing,"Pushed target retains its original facing")
	check(enemy.clip_name == "hit" and enemy.displacement_time == 0.0,"Pushed target uses hit animation, not walking")
	enemy._process(0.12)
	check(enemy.visual_root.global_position != enemy.global_position,"Push interpolates actual visual position")
	enemy._process(1.0)
	check(enemy.visual_root.global_position == enemy.global_position and not enemy.clip_playing,"Push and reaction settle")
	await setup([{"template":"elf","cell":Vector2i(4,2)}])
	var blocker: Node2D = ui.roster.unit_at(Vector2i(4,2))
	ui.combat.resolve("weapon_sword",Vector2i(2,2),Vector2i(3,2),2)
	check(ui.roster.records[ui.enemy].health == 2 and ui.roster.records[blocker].health == 2,"Collision damages both units by 1 after direct damage")
	check(Board.from_world(ui.enemy.position) == Vector2i(3,2),"Collision does not overlap units")
	# 致死的直接命中仍须兑现本次推动；以命中前占位计算，不吞碰撞。
	for weapon in ["weapon_sword","weapon_bow","weapon_hammer"]:
		for direction in Weapons.DIRECTIONS:
			await setup()
			var origin := Vector2i(3,3)
			var target: Vector2i = origin+direction
			var behind: Vector2i = target+direction
			ui.actor.position = Board.to_world(Vector2(origin))
			ui.enemy.position = Board.to_world(Vector2(target))
			var victim: Node2D = ui.roster.place("elf",behind)
			var outcome: Dictionary = ui.combat.resolve(weapon,origin,target,5)
			check(ui.roster.records[ui.enemy].health == 0,"Lethal direct damage stops at zero")
			check(ui.roster.records[victim].health == 2,"Lethal %s still damages blocker toward %s" % [weapon,direction])
			check(outcome.collisions.size() == 1 and outcome.defeated.has(ui.enemy),"Collision and death belong to same impact")
			check(Board.from_world(ui.enemy.position) == target,"Lethal collision does not overlap blocker")
			ui.combat._complete()
			check(ui.roster.unit_at(target) == null and ui.roster.unit_at(behind) == victim,"Death cleanup removes only killed unit")
	await setup([],{Vector2i(4,2):{"obstacle":"rock"}})
	ui.combat.resolve("weapon_sword",Vector2i(2,2),Vector2i(3,2),5)
	check(state.terrain_health(Vector2i(4,2)) == 1,"Lethal hit still collides with rock")
	await setup([],{Vector2i(4,2):{"collector":true}})
	ui.combat.resolve("weapon_sword",Vector2i(2,2),Vector2i(3,2),5)
	check(state.terrain_health(Vector2i(4,2)) == 0,"Lethal hit still destroys blocking collector")
	await setup()
	ui.combat.resolve("weapon_sword",Vector2i(2,2),Vector2i(3,2),5)
	check(Board.from_world(ui.enemy.position) == Vector2i(4,2) and ui.enemy.clip_name == "defeat","Unblocked lethal push plays death at destination")
	await setup([],{Vector2i(4,2):{"obstacle":"rock"}})
	ui.combat.resolve("weapon_sword",Vector2i(2,2),Vector2i(3,2),0)
	check(state.terrain_health(Vector2i(4,2)) == 1 and ui.enemy_health == 4,"First rock collision consumes 1 rock and unit HP")
	ui.combat.resolve("weapon_sword",Vector2i(2,2),Vector2i(3,2),0)
	check(state.terrain_kind(Vector2i(4,2)).is_empty() and Board.from_world(ui.enemy.position) == Vector2i(3,2),"Second collision breaks rock without tunnelling on same impact")
	await setup([],{Vector2i(4,2):{"collector":true}})
	ui.combat.resolve("weapon_sword",Vector2i(2,2),Vector2i(3,2),0)
	check(state.terrain_health(Vector2i(4,2)) == 0 and state.get_cell(Vector2i(4,2)).collector_state == "destroyed","Collector collision updates HP and existing destroyed visual state")
	await setup([],{Vector2i(4,2):{"surface":"pit"}})
	ui.combat.resolve("weapon_sword",Vector2i(2,2),Vector2i(3,2),0)
	check(ui.enemy_health == 0 and ui.enemy.clip_name == "defeat","Pushed land unit falls into pit and dies")
	ui.combat._complete()
	check(ui.roster.unit_at(Vector2i(4,2)) == null,"Dead goblin frees occupancy after reaction")
	await setup([],{Vector2i(4,2):{"surface":"pit"}})
	ui.roster.edit(ui.enemy,"unit_type","空中")
	ui.combat.resolve("weapon_bow",Vector2i(2,2),Vector2i(3,2),1)
	check(ui.enemy_health == 4 and Board.from_world(ui.enemy.position) == Vector2i(4,2),"Air unit survives pit; bow pushes once")
	await setup([{"template":"goblin_raider","cell":Vector2i(4,1)},{"template":"elf","cell":Vector2i(4,3)}],{Vector2i(4,2):{"surface":"grass"}})
	var friend: Node2D = ui.roster.unit_at(Vector2i(4,3))
	ui.combat.resolve("weapon_staff",Vector2i(2,2),Vector2i(4,2),1)
	check(state.get_cell(Vector2i(4,2)).burning,"Staff ignites centre grass")
	check(Board.from_world(friend.position) == Vector2i(4,4) and ui.roster.records[friend].health == 3,"Staff pushes adjacent friendly unit without centre damage")
	check(ui.actor_health == 2 and ui.enemy_health == 4,"Staff adjacent push collides with caster and hurts both")
	for direction in Weapons.DIRECTIONS:
		var origin := Vector2i(3,3)
		var aim: Vector2i = origin+direction
		var side := Vector2i(-direction.y,direction.x)
		var hits := Weapons.damage_cells("weapon_hammer",origin,aim)
		check(hits.size() == 3 and aim+side in hits and aim-side in hits,"Hammer perpendicular three-cell row for %s" % direction)
	await setup([{"template":"goblin_raider","cell":Vector2i(3,1)},{"template":"elf","cell":Vector2i(3,3)}])
	ui.combat.resolve("weapon_hammer",Vector2i(2,2),Vector2i(3,2),1)
	for y in [1,2,3]: check(ui.roster.unit_at(Vector2i(4,y)) != null,"Hammer pushes each of three targets")
	await setup()
	ui.selected = true
	ui.begin_attack()
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = ui._screen_point(Board.to_world(Vector2(3,2)))
	ui._input(event)
	check(ui.combat.busy and ui.actor.clip_name == "sword" and ui.enemy_health == 5,"Actual click starts sword and delays damage until contact")
	check(ui.moves_left == 0,"Confirmed attack still locks movement")
	ui.actor._process(1.19)
	check(ui.enemy_health == 5,"No early damage")
	ui.actor._process(0.02)
	check(ui.enemy_health == 3,"Sword contact frame commits damage")
	ui.actor._process(0.1)
	check(ui.enemy_health == 3,"Contact cannot apply damage twice")
	ui._input(event)
	check(ui.enemy_health == 3,"Busy input cannot queue duplicate attacks")
	ui.actor._process(3.0)
	ui.enemy._process(3.0)
	ui.combat._complete()
	check(not ui.combat.busy,"Attack finishes and input unlocks")
	await setup()
	ui.roster.edit(ui.actor,"health",1)
	ui.set_weapon("weapon_staff")
	ui.combat.start(ui.actor,Vector2i(4,2))
	ui.actor._process(2.1)
	check(ui.actor_health == 0 and ui.actor.clip_name == "defeat","Staff collision may down its own caster")
	ui.actor._process(4.0)
	ui.enemy._process(4.0)
	await create_timer(3.5).timeout
	check(not ui.combat.busy and ui.actor.clip_hold,"Downed caster finishes transaction without cancelling death pose")
	print("Combat resolution failures=%d" % failures)
	quit(1 if failures else 0)
