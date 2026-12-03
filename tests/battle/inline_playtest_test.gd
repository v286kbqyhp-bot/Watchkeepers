extends SceneTree
const Level = preload("res://levels/level_data.gd")
const Board = preload("res://battle/board/board_state.gd")
var failures := 0
var editor
var folder := "res://../docs/art/battle/inline-playtest"
func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
	if not ok: failures += 1; push_error(label)
func settle() -> void:
	for i in range(5): await process_frame
func click(button: Button) -> void:
	var p := button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new(); motion.position = p
	root.push_input(motion,true)
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT; event.position = p; event.pressed = pressed
		root.push_input(event,true)
		await settle()
func shot(name: String) -> void:
	await settle()
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png(folder.path_join(name+".png"))
func drain(ui: Control) -> void:
	var deadline := Time.get_ticks_msec()+10000
	while editor._battle_is_animating(ui) and Time.get_ticks_msec() < deadline: await process_frame
	await settle()
	check(not editor._battle_is_animating(ui),"Combat transition completes")
func run() -> void:
	Engine.time_scale = 8
	root.size = Vector2i(1280,720)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var level := Level.new()
	level.units.assign([{"template":"elf","cell":Vector2i(2,3)}, {"template":"goblin_raider","cell":Vector2i(4,3)}])
	level.cells = {Vector2i(5,5):{"surface":"sand"}}
	editor = load("res://level_editor/level_editor.tscn").instantiate()
	editor.level = level
	root.add_child(editor)
	await settle()
	editor.editor_panel.set_editing(true)
	editor.interaction.roster.paint(Vector2i(5,4),"water")
	var draft: Resource = editor.capture_level()
	var original_actor: Node2D = editor.interaction.actor
	var original_panel: Control = editor.editor_panel
	await shot("editing")
	await click(editor.playtest_button)
	await settle()
	check(is_instance_valid(editor.playtest_scene),"Actual play button starts same-window battle from edit mode")
	var battle: Control = editor.playtest_scene
	var ui: Control = battle.get_node("AttackInteraction")
	var world = battle.view.get_child(0)
	check(world.state.deploying and ui.is_deploying(),"Playtest starts with deployment")
	check(world.ground.get_node("LaserBoundaryFront").is_visible_in_tree() and world.ground.get_node("LaserBoundaryRear").is_visible_in_tree(),"Both boundary curtains rise in playtest")
	check(editor.view.get_child(0).state.deploying,"Playtest does not change draft deployment phase")
	check(battle.get_window() == editor.get_window(),"No separate window")
	check(battle.size == editor.size and battle.position == Vector2.ZERO,"Battle fills current editor viewport")
	check(not editor.interaction.is_visible_in_tree() and not editor.interaction.can_process(),"Draft UI and input are paused")
	check(editor.view.render_target_update_mode == SubViewport.UPDATE_DISABLED,"Hidden editor viewport stops rendering")
	check(not ui.has_node("LevelEditorPanel") and ui.input_filter.is_null(),"Playtest has no GM shortcuts or placement tool")
	check(battle.view.get_child(0).state.get_cell(Vector2i(5,4)).surface == "water","Unsaved terrain edit is immediately playable")
	editor.playtest()
	check(editor.playtest_scene == battle,"Cannot launch a second active playtest")
	var key := InputEventKey.new(); key.keycode = KEY_F1; key.pressed = true
	root.push_input(key,true)
	check(not original_panel.is_visible_in_tree(),"Editor shortcut cannot reopen paused GM")
	check(ui.deployment.place(Vector2i(2,3)),"Place draft hero before first enemy phase")
	await click(ui.end_turn_button)
	await settle()
	if editor._battle_is_animating(ui): check(editor.return_to_editor_button.disabled,"Return waits for active animation")
	await drain(ui)
	check(ui.goblin_phase.phase == "telegraph","Enemy actions work in current-window playtest")
	await click(ui.end_turn_button)
	await drain(ui)
	check(ui.actor_health == 2,"Real enemy attack affects playable copy")
	battle.view.get_child(0).state.set_cell(Vector2i(5,4),{"surface":"sand"})
	check(editor.capture_level().units == draft.units and editor.capture_level().cells == draft.cells,"Combat and terrain edits never alter frozen draft")
	await shot("playing")
	root.size = Vector2i(1600,900)
	await settle()
	check(battle.size == Vector2(1600,900),"Playtest follows host resize")
	check(Rect2(Vector2.ZERO,battle.size).encloses(editor.return_to_editor_button.get_global_rect()),"Return control remains in viewport")
	await click(editor.return_to_editor_button)
	await settle()
	check(not is_instance_valid(editor.playtest_scene),"Actual return button exits playtest")
	check(editor.interaction.actor == original_actor and editor.editor_panel == original_panel,"Original draft nodes restored without recreation")
	check(editor.interaction.is_visible_in_tree() and editor.interaction.can_process() and editor.editor_panel.editing,"Original editing mode and input restored")
	check(editor.capture_level().units == draft.units and editor.capture_level().cells == draft.cells,"Returning preserves complete unsaved snapshot")
	await shot("returned")
	root.size = Vector2i(800,600)
	await settle()
	await click(editor.playtest_button)
	await settle()
	ui = editor.playtest_scene.get_node("AttackInteraction")
	check(ui.actor_health == 3 and ui.goblin_phase.phase == "deployment","Next play starts fresh deployment from draft")
	check(Rect2(Vector2.ZERO,Vector2(root.size)).encloses(editor.return_to_editor_button.get_global_rect()),"Return button fits small viewport")
	check(not editor.return_to_editor_button.get_global_rect().intersects(ui.end_turn_button.get_global_rect()),"Return and end-turn buttons do not overlap")
	await shot("playing-800")
	await click(editor.return_to_editor_button)
	await settle()
	check(editor.capture_level().units == draft.units,"Repeated play/return has no accumulated mutations")
	print("Inline playtest failures=",failures)
	quit(1 if failures else 0)
