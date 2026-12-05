extends SceneTree
const Level = preload("res://levels/level_data.gd")
const Board = preload("res://battle/board/board_state.gd")
const Files = preload("res://level_editor/level_files.gd")
var failures := 0
var folder := "res://../docs/art/battle/editor-party-20261204"
var editor
var stage: SubViewport
func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)
func settle() -> void:
	for i in range(5): await process_frame
func click_at(p: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = p
	stage.push_input(motion,true)
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = p
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		stage.push_input(event,true)
		await settle()
func click(button: Control) -> void: await click_at(button.get_global_rect().get_center())
func shot(name: String) -> void:
	await settle()
	RenderingServer.force_draw(false)
	stage.get_texture().get_image().save_png(folder.path_join(name+".png"))
func drain(ui: Control) -> void:
	var deadline := Time.get_ticks_msec()+10000
	while editor._battle_is_animating(ui) and Time.get_ticks_msec()<deadline: await process_frame
	check(not editor._battle_is_animating(ui),"Enemy phase completes")
func check_editor() -> void:
	var ui = editor.interaction
	check(ui.editor_only and ui.input_suspended,"Editor remains authoring only")
	check(not ui.panel.is_visible_in_tree() and not ui.turn_hud.is_visible_in_tree(),"No turn controls or movement hint in editor")
	check(ui.actor == null and ui.roster.records.values().all(func(data): return data.kind != "player"),"No player instance or deployment on edited map")
	check(ui.action_balls.all(func(ball): return not ball.is_visible_in_tree()),"No attack/skill buttons")
	check(not ui.move_overlay.visible and not ui.attack_overlay.visible,"No battle range overlays")
func run() -> void:
	Engine.time_scale = 4
	root.size = Vector2i(1280,900)
	stage = SubViewport.new()
	stage.size = root.size
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	stage.notify_mouse_entered()
	var display := TextureRect.new()
	display.texture = stage.get_texture()
	display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(display)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var legacy := Level.new()
	legacy.units.assign([{"template":"elf","cell":Vector2i(2,3),"health":4,"max_health":5,"weapon":"weapon_staff"},
		{"template":"goblin_raider","cell":Vector2i(7,7),"movement_power":0}])
	legacy.cells = {Vector2i(4,4):{"surface":"water"}}
	editor = load("res://level_editor/level_editor.tscn").instantiate()
	editor.level = legacy
	stage.add_child(editor)
	await settle()
	var gm = editor.editor_panel
	check_editor()
	check(legacy.format_version == 1 and legacy.units.size() == 2,"Migration leaves original resource untouched")
	check(editor.party_config.size() == 3 and gm._party_data("elf").health == 4,"Legacy player's attributes migrate to three-character list")
	await click(gm.party_buttons.elf)
	check(gm.inspected_party == "elf" and gm.unit_form.visible,"Player icon selects configuration, not a map brush")
	await click_at(editor.interaction._screen_point(Board.to_world(Vector2(2,3))))
	check(editor.interaction.roster.records.size() == 1,"Clicking ground after player icon does not place a player")
	check(editor.interaction.roster.place("elf",Vector2i(2,3)) == null,"Editor placement API also refuses player placement")
	for template in ["eirvanna","druid"]: await click(gm.party_checks[template])
	check(editor.capture_level().enabled_party().size() == 3,"Checkboxes choose all three available characters")
	await click(gm.party_buttons.eirvanna)
	gm.spin_max_hp.value = 6
	gm.spin_hp.value = 5
	gm.weapon_picker.select(1)
	gm.weapon_picker.item_selected.emit(1)
	check(gm._party_data("eirvanna").health == 5 and gm._party_data("eirvanna").weapon == "weapon_bow","Same property form edits health and weapon on unplaced player")
	check(not gm.facing_buttons.visible and not gm.delete_button.visible and not gm.spin_moves_left.get_parent().visible,"No placement or current-turn controls on player properties")
	await shot("editor-party")
	gm.name_edit.grab_focus()
	gm.name_edit.text = "出战白袍女"
	var draft = editor.capture_level()
	check(draft.enabled_party()[0].name == "出战白袍女","Saving commits unsubmitted name input before snapshot")
	check(draft.units.size() == 1 and draft.player_party.size() == 3 and draft.player_party.all(func(entry): return not entry.has("cell")),"Save schema separates map enemies and coordinate-free player configuration")
	check(draft.validation_errors().is_empty(),"New level schema validates")
	var path := "user://editor_party_test.tres"
	check(editor.save_level_file(path),"Save player roster and terrain")
	check(Files.read(path).level.player_party == draft.player_party,"Party attributes survive save/read")
	# Esc, panel hide and former debug hotkeys can never enter battle on the draft.
	for code in [KEY_ESCAPE,KEY_R,KEY_Z,KEY_1,KEY_S,KEY_C,KEY_F1,KEY_F1]:
		var key := InputEventKey.new(); key.keycode = code; key.pressed = true
		stage.push_input(key,true)
		await settle()
	check_editor()
	check(editor.capture_level().cells == draft.cells and editor.capture_level().units == draft.units,"Former battle shortcuts cannot mutate editor data")
	gm.set_editing(false)
	check_editor()
	# Enemy/terrain brushes remain available while player placement is removed.
	await click(gm.unit_buttons.goblin_archer)
	await click_at(editor.interaction._screen_point(Board.to_world(Vector2(6,7))))
	check(editor.interaction.roster.records.size() == 2,"Enemy icon still places enemy")
	gm.set_tool("delete")
	gm.board_click(Vector2i(6,7),Board.to_world(Vector2(6,7)))
	gm.select_terrain_brush("sand")
	gm.board_click(Vector2i(4,4),Board.to_world(Vector2(4,4)))
	check(editor.view.get_child(0).state.get_cell(Vector2i(4,4)).surface == "sand","Terrain still replaces in one click")
	draft = editor.capture_level()
	for attempt in range(2):
		await click(editor.playtest_button)
		check(is_instance_valid(editor.playtest_scene),"Play button creates separate runtime")
		if not is_instance_valid(editor.playtest_scene): quit(1); return
		var ui = editor.playtest_scene.get_node("AttackInteraction")
		await settle()
		check(not ui.editor_only and ui.is_deploying() and ui.deployment.units.size() == 3,"Runtime starts with exactly selected party awaiting deployment")
		check(ui.deployment.units.all(func(unit): return not unit.visible),"Party is not already deployed")
		check(ui.roster.records[ui.deployment.units[0]].health == 5 and ui.roster.records[ui.deployment.units[0]].weapon == "weapon_bow","Configured health and weapon enter runtime unchanged")
		check(not ui.has_node("LevelEditorPanel") and not editor.interaction.can_process(),"Editing UI is absent and draft is paused while playing")
		await shot("deployment-"+str(attempt))
		for cell in [Vector2i(1,1),Vector2i(1,2),Vector2i(1,3)]:
			await click_at(ui._screen_point(Board.to_world(Vector2(cell))))
		check(ui.deployment.ready_to_finish(),"Actual map clicks deploy three characters")
		await click(ui.end_turn_button)
		await drain(ui)
		check(not ui.is_deploying() and ui.goblin_phase.phase == "telegraph","Finish deployment enters enemy preview then player turn")
		await click(ui.end_turn_button)
		await drain(ui)
		check(ui.goblin_phase.round_index == 2,"End turn exists and works only in runtime")
		ui.roster.edit(ui.actor,"health",1)
		check(editor.capture_level().player_party == draft.player_party,"Runtime injury does not change configured party")
		await click(editor.return_to_editor_button)
		check_editor()
		check(editor.capture_level().player_party == draft.player_party and editor.capture_level().cells == draft.cells,"Return restores complete independent draft")
	check(editor.load_level_file(path),"Reload saved v2 level")
	await settle()
	check_editor()
	gm = editor.editor_panel
	await click(gm.party_buttons.eirvanna)
	check(gm.spin_hp.value == 5 and gm.weapon_picker.selected == 1,"Reloaded attributes appear in inspector")
	root.size = Vector2i(800,600)
	stage.size = root.size
	await settle()
	await shot("editor-800")
	check(Rect2(Vector2.ZERO,Vector2(root.size)).encloses(gm.get_global_rect()),"Editor panel fits small window")
	for entry in editor.party_config: entry.enabled = false
	check(editor.create_playtest() == null and editor.last_file_errors[0].contains("勾选"),"Empty party refuses play with explanation")
	check(editor.save_level_file(path),"Empty party draft can still be saved")
	for entry in editor.party_config: entry.enabled = entry.template == "druid"
	await click(editor.playtest_button)
	var only = editor.playtest_scene.get_node("AttackInteraction")
	check(only.deployment.units.size() == 1 and only.roster.records[only.deployment.units[0]].template == "druid","Disabled heroes do not appear in deployment")
	editor.stop_playtest()
	await settle()
	gm.clear_scene()
	check(editor.capture_level().units.is_empty() and editor.capture_level().cells.is_empty() and editor.capture_level().enabled_party().size() == 1,"Clear scene clears map but retains party configuration")
	editor.free()
	var bad := Level.new(); bad.format_version = 2
	bad.player_party.assign([{"template":"eirvanna","enabled":true,"cell":Vector2i.ZERO}])
	check(not bad.validation_errors().is_empty(),"Party coordinates rejected")
	bad.player_party.assign([{"template":"goblin_raider","enabled":true}])
	check(not bad.validation_errors().is_empty(),"Enemy cannot enter player list")
	bad.player_party.assign([{"template":"eirvanna","enabled":true},{"template":"eirvanna","enabled":false}])
	check(not bad.validation_errors().is_empty(),"Duplicate player rejected")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Editor party failures=",failures)
	quit(1 if failures else 0)
