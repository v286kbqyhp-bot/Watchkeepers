extends SceneTree
const Board = preload("res://battle/board/board_state.gd")
const Catalog = preload("res://battle/units/unit_catalog.gd")
const Planner = preload("res://battle/ai/goblin_planner.gd")
const Rules = preload("res://battle/ai/goblin_rules.gd")
const Positioning = Planner.Positioning
var failures := 0
func check(ok: bool, label: String) -> void:
	if not ok: failures += 1; push_error(label)

func position_scores() -> void:
	var data := Catalog.defaults("goblin_raider")
	var center := Vector2i(1,1)
	var far := Vector2i(5,4)
	var buildings: Array[Vector2i] = [far]
	var player := Catalog.defaults("elf")
	for case in [
		[center, {"surface":"water","burning":true,"sand_dust":true}, true, false, -10],
		[center, {"burning":true,"sand_dust":true}, false, true, -2],
		[center, {"burning":true}, false, true, -10],
		[center, {"surface":"water"}, false, true, -5],
		[Vector2i(0,0), {}, false, true, -2],
		[Vector2i(0,3), {}, false, true, 0],
		[center, {}, false, true, 5],
		[center, {}, false, false, 1],
	]:
		check(Positioning.score(case[0],data,case[1],{},buildings,case[2],case[3]) == case[4], "Position precedence %s" % [case])
	check(Positioning.score(center,data,{}, {far:player},[],false,false) == 0, "Pawn distance ends at six, building distance continues")
	check(Positioning.score(center,data,{}, {},buildings,false,false,true) == -10, "A pending emergence discourages a ground enemy")
	check(Positioning.score(center,data,{"sand_dust":true}, {},buildings,false,false,true) == -2, "Smoke is evaluated before a pending emergence")
	for distance in range(1,7):
		var expected: int = [5,4,3,3,2,2][distance-1]
		player.health = 0
		check(Positioning.score(center,data,{},{center+Vector2i.RIGHT*distance:player},[],false,false) == expected,
			"Pawn distance %d counts an occupied wreck and truncates fractional position scores" % distance)
	var archer := Catalog.defaults("goblin_archer")
	archer.statuses.append("burning")
	check(Positioning.score(center,archer,{"burning":true},{},[],false,true) == 5, "An already burning attacker accepts fire")
	var dragon := Catalog.defaults("dragon")
	check(Positioning.score(center,dragon,{}, {},buildings,false,false,true) == -10, "A flying enemy also avoids a pending emergence")
	check(Positioning.score(center,dragon,{"surface":"water"}, {},buildings,false,false) == 1, "Flying melee ignores water and still seeks nearby targets")
	data.movement_power = 0
	check(Positioning.score(center,data,{"burning":true},{},[],true,false) == 0, "Zero movement speed bypasses position scoring")

func candidate(cell: Vector2i, attack: int, position: int) -> Dictionary:
	return {"cell":cell,"score":attack,"breakdown":{"position":position}}

func select_cells(plans: Array[Dictionary], rng: RandomNumberGenerator) -> Dictionary:
	return Positioning.select(plans, plans.any(Positioning.is_interior_attack), rng)

func selector() -> void:
	var a := Vector2i(2,2)
	var b := Vector2i(3,3)
	var c := Vector2i(4,4)
	var rng := RandomNumberGenerator.new()
	rng.seed = 129
	check(select_cells([candidate(a,0,5),candidate(b,5,-10)],rng).cell == a, "Positive idle position beats a dangerous attack")
	check(select_cells([candidate(a,0,0),candidate(b,5,-10)],rng).cell == b, "Zero position does not override a dangerous attack")
	check(select_cells([candidate(a,15,-11)],rng).is_empty(), "Position cutoff is strictly below minus ten")
	check(select_cells([candidate(Vector2i(0,3),15,0),candidate(b,1,0)],rng).cell == b, "Nonnegative inner attack filters even a stronger edge attack")
	check(select_cells([candidate(Vector2i(0,3),5,0),candidate(b,0,5)],rng).cell == Vector2i(0,3), "Inner idle position alone does not filter the edge")
	var winners := {}
	for n in 256:
		var pick := select_cells([candidate(a,1,5), candidate(b,2,5), candidate(c,5,5)],rng)
		winners[pick.cell] = winners.get(pick.cell,0) + 1
	check(not winners.has(a) and winners.get(b,0) in range(32,97) and winners.has(c), "Only the last displaced best group supplies the one-in-four backup")
	for n in 32:
		check(select_cells([candidate(c,5,5),candidate(b,4,5)],rng).cell == c, "An inferior later candidate never becomes a backup")

func first_move_after_emerging() -> void:
	var board := Board.new()
	var raider := Catalog.defaults("goblin_raider")
	raider.just_emerged = true
	raider.movement_power = 1
	var origin := Vector2i(5, 5)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 24:
		var move := Planner.choose(origin, raider, board, {origin:raider}, Planner.DEFAULT_WEIGHTS, [], rng)
		check(move.cell != origin and move.steps == 1, "A newborn takes a safe available step even when all tiles tie at zero")
	for offset in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
		board.set_cell(origin + offset, {"obstacle":"rock"})
	board.set_cell(origin + Vector2i.UP, {"surface":"sand","sand_dust":true})
	var hold := Planner.choose(origin, raider, board, {origin:raider}, Planner.DEFAULT_WEIGHTS, [], rng)
	check(hold.cell == origin and hold.attack.is_empty(), "A newborn is not forced into the only smoky exit")
	var player := Catalog.defaults("elf")
	var strike := Planner.choose(origin, raider, board, {origin:raider, origin+Vector2i.UP:player}, Planner.DEFAULT_WEIGHTS, [], rng)
	check(strike.cell == origin and strike.aim == origin + Vector2i.UP, "A newborn can telegraph a valid attack from its hole")

func _initialize() -> void:
	first_move_after_emerging()
	position_scores()
	selector()
	var board := Board.new()
	var origin := Vector2i(3,3)
	var player := Catalog.defaults("elf")
	var raider := Catalog.defaults("goblin_raider")
	check(raider.movement_power == 3,"Basic goblin default movement is three")
	check(not Rules.profile(raider).push,"Basic attack never pushes")
	check(Rules.profile(Catalog.defaults("goblin_brute")).is_empty() and Rules.profile(Catalog.defaults("goblin_slinger")).is_empty(),"Withdrawn draft types have no AI attack profile")
	check(Planner.attack_score(Vector2i(4,3),origin,raider,board,{Vector2i(4,3):player}) == 5,"New document enemy score +5")
	raider.attack_power = 3
	check(Planner.attack_score(Vector2i(4,3),origin,raider,board,{Vector2i(4,3):player}) == 5,"Damage and lethal hit do not multiply/add score")
	raider.attack_power = 1
	check(Planner.attack_score(Vector2i(4,3),origin,raider,board,{Vector2i(4,3):raider}) == -2,"Friendly damage -2")
	board.set_cell(Vector2i(4,3),{"collector":true})
	check(Planner.attack_score(Vector2i(4,3),origin,raider,board,{}) == 5,"Intact collector receives the same +5 as a live player")
	board = Board.new()
	var paths := Planner.reachable(Vector2i(0,0),raider,board,{Vector2i(1,0):player,Vector2i(0,1):raider})
	check(paths.has(Vector2i(2,0)) and paths[Vector2i(2,0)].has(Vector2i(1,0)),"Goblin paths through player")
	check(paths.has(Vector2i(0,2)),"Goblin paths through goblin")
	check(not paths.has(Vector2i(4,0)),"Movement budget is three steps")
	var occupants := {Vector2i(1,0):player,Vector2i(0,1):raider,Vector2i(3,0):player}
	var rng := RandomNumberGenerator.new()
	rng.seed = 43
	var result := Planner.choose(Vector2i(0,0),raider,board,occupants,Planner.DEFAULT_WEIGHTS,[],rng)
	check(not occupants.has(result.cell),"Cannot stop on another unit")
	rng.seed = 43
	check(result == Planner.choose(Vector2i(0,0),raider,board,occupants,Planner.DEFAULT_WEIGHTS,[],rng),"A fixed battle RNG seed reproduces the choice")
	for pair in [[Vector2i(1,0),{"obstacle":"rock"}],[Vector2i(0,1),{"surface":"pit"}]]: board.set_cell(pair[0],pair[1])
	check(Planner.reachable(Vector2i(0,0),raider,board,{}).size() == 1,"Rock and pit still block ground goblin")
	board = Board.new()
	var waiting := raider.duplicate(true)
	waiting.movement_power = 0
	for direction in Planner.DIRECTIONS:
		result = Planner.choose(origin,waiting,board,{origin+direction:player})
		check(result.direction == direction and result.distance == 1,"Ordinary adjacent attack supports all four directions")
	board.set_cell(origin,{"surface":"sand","sand_dust":true})
	check(Planner.choose(origin,waiting,board,{Vector2i(4,3):player}).attack.is_empty(),"Dust forbids attack")
	board = Board.new()
	result = Planner.choose(Vector2i(0,0),raider,board,{Vector2i(7,0):player})
	check(result.cell == Vector2i(2,1) and result.breakdown.position == 2 and result.attack.is_empty(),"Melee uses inner position score when it cannot attack")
	board.set_cell(Vector2i(7,0),{"collector":true})
	check(Planner.choose(Vector2i(0,0),raider,board,{}).cell == Vector2i(2,1),"Melee uses inner distance to an intact collector")
	var seen := {}
	var tie_board := Board.new()
	var targets := {origin+Vector2i.LEFT:player, origin+Vector2i.RIGHT:player}
	for n in 32:
		result = Planner.choose(origin,waiting,tie_board,targets,Planner.DEFAULT_WEIGHTS,[],rng)
		seen[result.direction] = true
	check(seen.size() == 2,"Both equal-score attack directions are chosen")
	waiting.target_history = origin+Vector2i.LEFT
	result = Planner.choose(origin,waiting,tie_board,{origin+Vector2i.LEFT:player})
	check(result.score == 1 and result.breakdown.effect == 5,"A repeated direction retains a minimum positive attack score")
	waiting.priority_target = waiting.target_history
	result = Planner.choose(origin,waiting,tie_board,{origin+Vector2i.LEFT:raider})
	check(result.score == 8 and result.breakdown.target_modifier == 10,"Explicit mission coordinate replaces the history modifier even on a friendly hit")
	check(Planner.choose(origin,waiting,tie_board,{}).score == 10,"Mission can explicitly aim at an empty tile")
	seen.clear()
	for n in 32:
		result = Planner.choose(origin,raider,tie_board,{},Planner.DEFAULT_WEIGHTS,[],rng)
		seen[result.cell] = true
		check(result.attack.is_empty() and result.breakdown.position == 0,"Empty board still evaluates legal positions")
	check(seen.size() > 1,"No-target plans are chosen among tied cells")
	var corridor := Board.new()
	corridor.set_cell(origin + Vector2i.UP, {"surface":"stone"})
	corridor.set_cell(origin + Vector2i.DOWN, {"surface":"stone"})
	var archer := Catalog.defaults("goblin_archer")
	archer.movement_power = 1
	var rear := Vector2i(1,3)
	var future_cell := origin + Vector2i.RIGHT
	var units := {origin:archer, rear:Catalog.defaults("goblin_archer"), Vector2i(4,5):player}
	var queued := [{"origin":rear,"direction":Vector2i.RIGHT,"distance":1,"attack":Rules.profile(archer)}]
	result = Planner.choose(origin,archer,corridor,units,Planner.DEFAULT_WEIGHTS,queued,rng)
	check(result.cell == future_cell and result.breakdown.position == -10, "A vacated origin no longer shields the new position from an old arrow")
	check(units.has(origin) and not units.has(future_cell) and queued[0].direction == Vector2i.RIGHT, "Candidate evaluation leaves real occupancy and stored aim untouched")
	print("Goblin planner failures=%d" % failures)
	quit(1 if failures else 0)
