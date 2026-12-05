extends SceneTree
const Level = preload("res://levels/level_data.gd")
const Board = preload("res://battle/board/board_state.gd")
var scene
var ui
var failures := 0
var folder := "res://../docs/art/battle/end-turn-button"
func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
	if not ok: failures += 1; push_error(label)
func settle() -> void:
	for i in range(4): await process_frame
func setup(editor := false, empty := false) -> void:
	if is_instance_valid(scene): scene.queue_free(); await process_frame
	var level := Level.new()
	if not empty: level.units.assign([{"template":"elf","cell":Vector2i(6,3)},{"template":"goblin_raider","cell":Vector2i(2,3)}])
	scene = load("res://level_editor/level_editor.tscn" if editor else "res://battle/battle_scene.tscn").instantiate()
	scene.level = level
	root.add_child(scene)
	await settle()
	ui = scene.get_node("AttackInteraction")
func click_button() -> void:
	var p: Vector2 = ui.end_turn_button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new(); motion.position = p
	root.push_input(motion,true)
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT; event.pressed = pressed; event.position = p
		root.push_input(event,true)
func drain() -> void:
	var deadline := Time.get_ticks_msec()+10000
	while (ui.goblin_phase.advancing or ui.goblin_phase.busy or ui.combat.busy) and Time.get_ticks_msec() < deadline:
		await process_frame
	await settle()
	check(not ui.goblin_phase.advancing and not ui.goblin_phase.busy and not ui.combat.busy,"Turn finishes")
func shot(name: String) -> void:
	await settle()
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png(folder.path_join(name+".png"))
func run() -> void:
	Engine.time_scale = 8
	root.size = Vector2i(1280,720)
	if OS.has_environment("END_TURN_CAPTURE_DIR"): folder = OS.get_environment("END_TURN_CAPTURE_DIR")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	await setup()
	check(not ui.end_turn_button.disabled,"Button available without selecting actor")
	await shot("battle-1280")
	click_button()
	check(ui.goblin_phase.advancing and ui.enemy.anim_state == "walk","Actual button starts goblin movement")
	check(ui.end_turn_button.disabled,"Button disables during enemy movement")
	click_button()
	ui.goblin_phase.end_turn()
	await drain()
	check(ui.goblin_phase.round_index == 1,"Repeated clicks cannot skip initial telegraph")
	check(Board.from_world(ui.enemy.position) == Vector2i(5,3),"Goblin moves three tiles")
	check(ui.actor_health == 3 and ui.goblin_phase.phase == "telegraph","First click gives player a telegraph before damage")
	check(not ui.selected and not ui.end_turn_button.disabled,"Returns to player operation")
	ui.roster.records[ui.actor].moves_left = 0
	ui.roster.records[ui.actor].movement_locked_after_attack = true
	ui.roster.records[ui.actor].last_attack_round = ui.goblin_phase.round_index
	ui.roster.push_legacy(ui.actor)
	var round_boundaries: Array[Dictionary] = []
	ui.goblin_phase.changed.connect(func():
		if ui.goblin_phase.phase == "round_complete":
			round_boundaries.append({"round":ui.goblin_phase.round_index,"enemy_locked":ui.roster.records[ui.enemy].movement_locked_after_attack,"player_moves":ui.roster.records[ui.actor].moves_left})
	)
	click_button()
	check(ui.enemy.clip_name == "sword" and ui.combat.busy,"Next click starts existing attack animation")
	check(ui.actor_health == 3,"Windup does not apply damage early")
	click_button()
	await drain()
	check(ui.actor_health == 2 and Board.from_world(ui.actor.position) == Vector2i(6,3),"One normal attack damages without pushing")
	check(round_boundaries.size() == 1 and round_boundaries[0].round == 1 and round_boundaries[0].enemy_locked and round_boundaries[0].player_moves == 0,"Old round finishes before any action reset")
	check(ui.goblin_phase.round_index == 2 and ui.goblin_phase.phase == "telegraph","Same end-turn click automatically prepares next-round telegraph")
	check(ui.end_turn_button.text == "结束回合" and not ui.roster.records[ui.enemy].movement_locked_after_attack,"No extra next-round button; enemy action reset occurs at new round")
	check(ui.roster.records[ui.actor].moves_left == 1 and not ui.roster.records[ui.actor].movement_locked_after_attack,"Restores next player movement")
	check(ui.combat.can_attack(ui.actor), "The next player phase restores the previous round's spent attack")
	await shot("after-enemy-attack")
	# 玩家离开旧预告格；一次结束回合必须先打旧格，再自动追到新位置并预告。
	var old_enemy_cell := Board.from_world(ui.enemy.position)
	ui.actor.position = Board.to_world(Vector2(6,6))
	ui.actor.snap_to_cell()
	ui.roster.refresh()
	click_button()
	await drain()
	check(ui.actor_health == 2,"Old locked attack misses moved player before new planning")
	check(ui.goblin_phase.round_index == 3 and ui.goblin_phase.phase == "telegraph","Automatic transition reaches third player phase")
	check(Board.from_world(ui.enemy.position) != old_enemy_cell,"Next-round enemy movement runs automatically")
	var next_intent: Dictionary = ui.goblin_phase.intentions.get(ui.enemy,{})
	check(not next_intent.is_empty() and Board.from_world(ui.enemy.position)+next_intent.direction*next_intent.distance == Vector2i(6,6),"New preview targets player after next-round movement")
	check(ui.enemy.visual_root.global_position.is_equal_approx(ui.enemy.position),"Player operation resumes after enemy finishes walking")
	await shot("automatic-next-round-movement")
	var walk_path: Array[Vector2i] = [Vector2i(5,3),Vector2i(6,3)]
	ui.actor.walk_along_cells(walk_path)
	ui._update_end_turn_button()
	check(ui.end_turn_button.disabled,"Cannot end turn halfway through player movement")
	ui.goblin_phase.end_turn()
	check(ui.goblin_phase.round_index == 3,"Direct call also guards moving units")
	await setup(true)
	root.size = Vector2i(800,600)
	await settle()
	check(not ui.end_turn_button.is_visible_in_tree() and not ui.turn_hud.visible,"Editor has no turn controls")
	await shot("editor-800")
	scene.editor_panel.set_editing(false)
	scene.editor_panel.hide()
	await settle()
	check(ui.end_turn_button.disabled and not ui.panel.is_visible_in_tree() and ui.input_suspended,"Ending brush or hiding editor never enables battle")
	await setup(false,true)
	click_button()
	await drain()
	check(ui.goblin_phase.is_finished() and ui.goblin_phase.outcome == &"defeat" and ui.end_turn_button.disabled, "A battle with no living players finishes without reopening a player turn")
	print("End turn button failures=",failures)
	quit(1 if failures else 0)
