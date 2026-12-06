extends SceneTree
const Level = preload("res://levels/level_data.gd")
const Files = preload("res://level_editor/level_files.gd")
const Battle = preload("res://battle/battle_scene.tscn")
const Editor = preload("res://level_editor/level_editor.tscn")
var failures := 0
var folder := ""
func _initialize() -> void: run.call_deferred()
func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)
func settle() -> void:
	for i in range(4): await process_frame
func shot(name: String) -> void:
	await settle()
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png(folder.path_join(name+".png"))
func run() -> void:
	root.size = Vector2i(1280,720)
	folder = OS.get_environment("LEVEL_PIPELINE_CAPTURE_DIR")
	if folder.is_empty(): folder = ProjectSettings.globalize_path("res://../docs/art/battle/level-separation")
	DirAccess.make_dir_recursive_absolute(folder)
	var definition := Level.new()
	definition.level_id = "pipeline_test"
	definition.display_name = "关卡读写检查"
	definition.cells = {Vector2i(4,4):{"surface":"water"},Vector2i(3,4):{"surface":"grass","burning":true}}
	definition.units.assign([
		{"template":"elf","cell":Vector2i(2,3),"name":"关卡角色","max_health":7,"health":6,"movement_power":5,"weapon":"weapon_bow","attack_power":4,"statuses":["dust"]},
		{"template":"goblin_slinger","cell":Vector2i(4,3),"skill_cooldown":2},
		{"template":"collector","cell":Vector2i(5,5)}])
	check(definition.validation_errors().is_empty(),"Custom level validates")
	var legacy := Level.new()
	legacy.cells = {Vector2i(3,3):{"collector":true,"collector_state":"damaged","surface":"grass"}}
	check(legacy.validation_errors().is_empty(),"Windows collector flags accepted for migration")
	check(legacy.initial_units().is_empty() and legacy.create_board().get_cell(Vector2i(3,3)).collector_state == "damaged","Legacy collector remains terrain data")
	check(legacy.create_board().get_cell(Vector2i(3,3)).collector,"Runtime board owns collector")
	legacy.units.assign([{"template":"collector","cell":Vector2i(3,3)}])
	check(legacy.initial_units().is_empty(),"Explicit unit takes precedence over old flag without duplicate")
	var initial_cells: Dictionary = definition.cells.duplicate(true)
	var initial_units: Array = definition.units.duplicate(true)
	var battle = Battle.instantiate()
	battle.level = definition
	root.add_child(battle)
	await settle()
	var ui = battle.get_node("AttackInteraction")
	check(ui.roster.records.size() == 2 and ui.source_cell == Vector2i(2,3),"Battle spawns from level, not default coordinates")
	check(ui.actor_health == 6 and ui.actor_max_health == 7 and ui.movement_power == 5 and ui.weapon_id == "weapon_bow","Initial attributes and equipment loaded")
	check(ui.attack_description().contains("伤害：4。"),"Saved attack override loaded")
	check(ui.enemy_display_name == "投石地精" and ui.roster.records[ui.enemy].skill_cooldown == 2,"Different enemy prototype restored")
	check(not ui.has_node("LevelEditorPanel") and not ui.input_filter.is_valid(),"Production battle has no GM or editor input filter")
	var key := InputEventKey.new()
	key.pressed = true
	for code in [KEY_F1,KEY_1,KEY_S,KEY_C]:
		key.keycode = code
		ui._input(key)
	check(ui.actor_statuses == ["dust"] and ui.actor_health == 6,"Editor-only shortcuts do nothing in battle")
	await shot("battle-without-editor")
	battle.view.get_child(0).state.set_cell(Vector2i(4,4),{"surface":"sand"})
	ui.move_actor_to_cell(Vector2i(2,4))
	ui.actor_health = 1
	check(definition.cells == initial_cells and definition.units == initial_units,"Gameplay cannot mutate level resource")
	battle.free()
	await settle()
	var editor = Editor.instantiate()
	editor.level = definition
	root.add_child(editor)
	await settle()
	check(editor.interaction.roster.records.size() == 1 and editor.editor_panel._party_data("elf").health == 6,"Editor loads untouched authored data")
	check(editor.view.get_child_count() == 1,"Editor reuses one world, no copied preview world")
	editor.interaction.set_process(false)
	var extra: Node2D = editor.interaction.roster.place("goblin_brute",Vector2i(6,4))
	editor.interaction.roster.edit(extra,"health",4)
	editor.interaction.roster.paint(Vector2i(6,5),"sand",false,true)
	editor.editor_panel.inspect(extra)
	var path := "user://level_pipeline_test.tres"
	check(editor.save_level_file(path),"Editor saves complete .tres level")
	var saved := Files.read(path)
	check(saved.errors.is_empty() and saved.level.units.size() == 2 and saved.level.enabled_party().size() == 1,"Saved units reload")
	check(saved.level.cells[Vector2i(6,5)].sand_dust,"Terrain flags saved with units")
	check(saved.level.units[1].health == 4,"Per-instance values saved")
	check(saved.level.units[1].keys().all(func(k): return k in Level.FIELDS or k in ["template","cell"]),"No nodes, UI rows or history in file")
	var before: Resource = editor.capture_level()
	check(not editor.load_level_file("res://battle/board/default_board.tres"),"Reject non-level resource")
	check(editor.capture_level().units == before.units and editor.capture_level().player_party == before.player_party,"Failed open preserves unsaved editor contents")
	check(editor.load_level_file(path),"Editor reloads saved level without stale cache")
	await settle()
	editor.interaction.set_process(false)
	check(editor.interaction.roster.records.size() == 2,"Reload replaces rather than duplicates units")
	await shot("editor-with-level-files")
	var playtest: Control = editor.create_playtest()
	check(playtest != null,"Editor produces a production battle instance")
	editor.hide()
	root.add_child(playtest)
	await settle()
	var play_ui = playtest.get_node("AttackInteraction")
	check(not play_ui.has_node("LevelEditorPanel") and play_ui.roster.records.size() == 3,"Playtest is normal battle with editor snapshot")
	play_ui.actor_health = 0
	playtest.view.get_child(0).state.set_cell(Vector2i(6,5),{"sand_dust":false})
	check(editor.editor_panel._party_data("elf").health == 6 and editor.view.get_child(0).state.get_cell(Vector2i(6,5)).sand_dust,"Playtest leaves editor draft intact")
	await shot("independent-playtest")
	playtest.free()
	editor.show()
	editor.playtest()
	await settle()
	var windows := editor.get_children().filter(func(node): return node is Window and not node is FileDialog)
	check(windows.is_empty(),"Playtest uses the existing window")
	check(is_instance_valid(editor.playtest_scene) and editor.playtest_scene.has_node("AttackInteraction"),"Same-window playtest hosts the production battle")
	editor.stop_playtest()
	await settle()
	check(editor.is_inside_tree() and editor.interaction.roster.records.size() == 2,"Returning from playtest preserves the editor")
	editor.free()
	await settle()
	# 无玩家／空关卡合法；无效格式、类型、坐标、占位必须明确拒绝。
	var empty := Level.new()
	battle = Battle.instantiate()
	battle.level = empty
	root.add_child(battle)
	await settle()
	check(battle.get_node("AttackInteraction").actor == null,"Empty level is supported without null dereferences")
	battle.free()
	for patch in [{"cell":Vector2i(9,0)},{"template":"missing"},{"health":20},{"max_health":0},{"movement_power":"bad"},{"statuses":["unknown"]}]:
		var invalid: Resource = definition.duplicate(true)
		invalid.units[0].merge(patch,true)
		check(not invalid.validation_errors().is_empty(),"Invalid unit data rejected")
	var overlapping: Resource = definition.duplicate(true)
	overlapping.units[1].cell = overlapping.units[0].cell
	check(not overlapping.validation_errors().is_empty(),"Overlapping units rejected")
	var invalid_collector: Resource = definition.duplicate(true)
	invalid_collector.units[2].weapon = "weapon_bow"
	check(not invalid_collector.validation_errors().is_empty(),"Collector cannot gain a weapon via save file")
	var invalid_board := Level.new()
	invalid_board.cells = {Vector2i(-1,0):{"surface":"plain"}}
	check(not invalid_board.validation_errors().is_empty(),"Invalid board rejected")
	battle = Battle.instantiate()
	battle.level = invalid_board
	root.add_child(battle)
	await settle()
	check(battle.has_node("LevelLoadError") and not battle.has_node("PixelWorld"),"Invalid level shows load error without partial battle")
	battle.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Level pipeline failures=",failures)
	quit(1 if failures else 0)
