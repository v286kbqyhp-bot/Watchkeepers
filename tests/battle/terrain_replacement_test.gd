extends SceneTree
const Board = preload("res://battle/board/board_state.gd")
const Level = preload("res://levels/level_data.gd")
const Files = preload("res://level_editor/level_files.gd")
const CELL := Vector2i(3,3)
var failures := 0
func _initialize() -> void: run.call_deferred()
func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)
func patch(kind: String) -> Dictionary:
	if kind == "rock": return {"obstacle":"rock"}
	if kind == "collector": return {"collector":true}
	return {"surface":kind}
func run() -> void:
	var kinds := Board.SURFACES + ["rock","collector"]
	for before in kinds:
		for after in kinds:
			var board := Board.new()
			board.set_cell(CELL,patch(before))
			check(board.set_cell(CELL,patch(after)),"Replacement accepted: %s → %s" % [before,after])
			var data := board.get_cell(CELL)
			check(data.get("collector",false) == (after == "collector"),"Collector exclusivity: %s → %s" % [before,after])
			check((data.get("obstacle","") == "rock") == (after == "rock"),"Rock exclusivity: %s → %s" % [before,after])
			check(data.get("surface","plain") == ("plain" if after in ["rock","collector"] else after),"Surface replaced: %s → %s" % [before,after])
			check(board.terrain_health(CELL) == {"rock":2,"stone":2,"collector":1}.get(after,0),"Health follows terrain: %s → %s" % [before,after])
	var board := Board.new()
	board.set_cell(CELL,{"surface":"stone","stone_coverage":0.6})
	board.set_cell(CELL,{"terrain_health":1})
	check(board.get_cell(CELL).get("stone_coverage") == 0.6,"Legacy stone retains its ground texture after damage")
	board.set_cell(CELL,{"obstacle":"rock"})
	check(not board.get_cell(CELL).has("stone_coverage"),"Modern obstacle uses plain ground after replacing legacy stone")
	for saved_rock in [{"obstacle":"rock"}, {"surface":"stone","stone_coverage":0.6}]:
		var level := Level.new()
		level.cells = {CELL:saved_rock.merged({"terrain_health":0})}
		var cleared = level.create_board()
		check(cleared.terrain_allows_entry(CELL) and cleared.terrain_kind(CELL).is_empty() and not cleared.get_cell(CELL).has("stone_coverage"), "Authored zero-health rock loads as clear ground")
	board.set_cell(CELL,{"surface":"grass","burning":true,"sand_dust":true,"pit_ground":"grass","stone_coverage":0.5})
	board.set_cell(CELL,{"collector":true})
	check(not board.get_cell(CELL).burning and not board.get_cell(CELL).sand_dust,"Collector clears old ground effects")
	check(not board.get_cell(CELL).has("pit_ground") and not board.get_cell(CELL).has("stone_coverage"),"Collector clears old rendering metadata")
	board.set_cell(CELL,{"terrain_health":0,"collector_state":"damaged"})
	board.set_cell(CELL,{"threatened":true})
	check(board.terrain_kind(CELL) == "collector" and board.terrain_health(CELL) == 0 and board.get_cell(CELL).collector_state == "damaged","Health/state/intent edits preserve terrain and damage")
	var previous := board.get_cell(CELL)
	check(not board.set_cell(CELL,{"collector":true,"obstacle":"rock"}) and board.get_cell(CELL) == previous,"Conflicting kinds rejected atomically")
	check(not board.set_cell(CELL,{"terrain_health":2}) and board.get_cell(CELL) == previous,"Invalid collector health rejected atomically")
	board.set_cell(CELL,{"surface":"water"})
	check(board.terrain_kind(CELL).is_empty() and not board.get_cell(CELL).has("terrain_health") and not board.get_cell(CELL).has("collector_state"),"Replacing collector removes its health/state")
	var legacy := Level.new()
	legacy.cells = {CELL:{"surface":"water","collector":true,"collector_state":"damaged","terrain_health":0},Vector2i(4,4):{"surface":"grass","burning":true,"obstacle":"rock"},Vector2i(5,5):{"surface":"water"}}
	legacy.units.assign([{"template":"collector","cell":Vector2i(5,5)}])
	check(legacy.validation_errors().is_empty(),"Legacy stacked level migrates")
	var runtime = legacy.create_board()
	check(runtime.surface_cells("water").is_empty() and runtime.surface_cells("grass").is_empty(),"All legacy object terrain replaces old surface")
	check(runtime.terrain_health(CELL) == 0 and runtime.get_cell(CELL).collector_state == "damaged","Migration preserves damaged collector")
	check(legacy.cells[CELL].surface == "water","Migration does not mutate source resource")
	var saved := Level.new()
	saved.cells = runtime.cells.duplicate(true)
	var path := "user://terrain-replacement-test.tres"
	check(Files.write(saved,path).is_empty(),"Save canonical terrain")
	var loaded := Files.read(path)
	check(loaded.errors.is_empty() and loaded.level.create_board().cells == runtime.cells,"Exclusive terrain survives save and reload")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Terrain replacement failures=%d" % failures)
	quit(1 if failures else 0)
