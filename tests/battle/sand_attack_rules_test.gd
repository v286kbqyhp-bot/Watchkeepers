extends SceneTree
const Level = preload("res://levels/level_data.gd")
const Board = preload("res://battle/board/board_state.gd")
const Catalog = preload("res://battle/units/unit_catalog.gd")
const Planner = preload("res://battle/ai/goblin_planner.gd")
var failures := 0
func _initialize() -> void: run.call_deferred()
func check(ok: bool, message: String) -> void:
	if not ok: failures += 1; push_error(message)
func run() -> void:
	var level := Level.new()
	level.units.assign([{"template":"elf","cell":Vector2i(2,2)}, {"template":"goblin_raider","cell":Vector2i(5,2)}])
	for cell in [Vector2i(3,2),Vector2i(4,2),Vector2i(5,2),Vector2i(6,2)]: level.cells[cell] = {"surface":"sand"}
	var battle = load("res://battle/battle_scene.tscn").instantiate(); battle.level = level
	root.add_child(battle)
	for i in range(5): await process_frame
	var ui = battle.get_node("AttackInteraction")
	var world = battle.view.get_child(0)
	ui.set_process(false)
	ui.selected = true; ui.refresh_moves()
	var click := InputEventMouseButton.new(); click.button_index = MOUSE_BUTTON_LEFT; click.pressed = true
	click.position = ui._screen_point(Board.to_world(Vector2(3,2))); ui._input(click)
	ui.actor._process(2.0)
	check(Board.from_world(ui.actor.position) == Vector2i(3,2),"Actual player movement enters sand")
	check(not world.state.get_cell(Vector2i(3,2)).get("sand_dust",false),"Walking onto sand never triggers dust")
	check(ui.combat.can_attack(ui.actor),"Clean sand permits player attack")
	ui.begin_attack(); check(ui.targeting,"Clean sand allows targeting UI"); ui.cancel_attack()
	ui.combat.resolve("weapon_sword",Vector2i(4,2),Vector2i(5,2),1)
	check(world.state.get_cell(Vector2i(5,2)).get("sand_dust",false),"Weapon hit activates sand at actual damage cell")
	check(not world.state.get_cell(Vector2i(6,2)).get("sand_dust",false),"Push destination never triggers dust")
	check(ui.enemy_health == 2,"Sand does not replace direct attack damage")
	ui.combat.resolve("weapon_staff",Vector2i(3,2),Vector2i(4,2),0)
	check(world.state.get_cell(Vector2i(4,2)).get("sand_dust",false),"An attack hitting empty sand triggers dust even with zero damage")
	check(not world.state.get_cell(Vector2i(3,2)).get("sand_dust",false),"Staff side push does not turn untouched sand dusty")
	ui.move_actor_to_cell(Vector2i(4,2))
	check(not ui.combat.can_attack(ui.actor),"Standing in dust blocks player")
	ui.selected = true; ui.begin_attack(); ui.refresh_attack_range()
	check(not ui.targeting and ui.attack_cells.is_empty(),"Dust blocks targeting and attack preview")
	check(not ui.combat.start(ui.actor,Vector2i(5,2)),"Combat API cannot bypass dust restriction")
	ui.move_actor_to_cell(Vector2i(2,2)); check(ui.combat.can_attack(ui.actor),"Leaving dust restores attack eligibility")
	world.sandstorm.advance(600)
	check(world.state.get_cell(Vector2i(4,2)).sand_dust,"Dust remains after time passes and unit leaves")
	# 干净沙地可作为敌人攻击站位；旧代码直接排除该站位。
	var data := Catalog.defaults("goblin_raider"); data.movement_power = 1
	var board := Board.new(); board.set_cell(Vector2i(1,0),{"surface":"sand"})
	var choice := Planner.choose(Vector2i.ZERO,data,board,{Vector2i(2,0):Catalog.defaults("elf")})
	check(choice.cell == Vector2i(1,0) and not choice.attack.is_empty(),"AI may move onto clean sand and announce attack")
	board.set_cell(Vector2i(1,0),{"sand_dust":true})
	check(Planner.choose(Vector2i.ZERO,data,board,{Vector2i(2,0):Catalog.defaults("elf")}).attack.is_empty(),"AI excludes dusty attack position")
	print("Sand attack rules failures=",failures)
	quit(1 if failures else 0)
