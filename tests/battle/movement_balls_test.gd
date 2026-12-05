extends SceneTree
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)
func settle() -> void:
	for i in range(4): await process_frame
func click_at(point: Vector2) -> void:
	Input.warp_mouse(point)
	await settle()
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.global_position = point
		event.pressed = pressed
		Input.parse_input_event(event)
		await process_frame
func run() -> void:
	root.size = Vector2i(1280,720)
	var scene = load("res://battle/battle_scene.tscn").instantiate()
	root.add_child(scene)
	root.grab_focus()
	await create_timer(.4).timeout
	await settle()
	var ui = scene.get_node("AttackInteraction")
	ui.set_weapon("weapon_bow")
	await click_at(ui._screen_point(ui.actor.position+Vector2(0,-9)))
	await create_timer(.3).timeout
	check(ui.selected and ui.action_balls == [ui.attack_button, ui.heal_button, ui.cancel_button] and not ui.skill_button.visible,"A player without an equipped skill has attack, heal and cancel")
	check(ui.move_overlay.visible and not ui.reachable.is_empty(),"Movement range shown")
	for window_size in [Vector2i(800,600),Vector2i(1600,1000),Vector2i(1280,720)]:
		root.size = window_size
		await create_timer(.35).timeout
		await settle()
		var world_scale: float = scene.display.size.x / float(scene.view.size.x)
		var ball = ui.action_balls[0]
		check(is_equal_approx(ball.scale.x, maxf(world_scale/3.0, 2.0/3.0)),"Action crest follows board scale with room for a legible caption")
		check(ball.get_global_rect().size.x >= 29 and ball.text.is_empty(), "The player can see a full weapon icon at every supported window size")
		var center: Vector2 = ball.position+ball.size*ball.scale*.5
		check(ui._ball_at(center)==0,"Scaled circle center clickable")
		check(ui._ball_at(ball.position+Vector2.ONE)==-1,"Outside scaled circle passes to ground")

	for cell in ui.reachable:
		check(ui.reachable[cell] <= 3,"Movement costs within three")
	check(ui.reachable.has(Vector2i(2,3)),"Water is a legal reachable destination")
	await click_at(ui._screen_point(ui.Board.to_world(Vector2(3,4))))
	check(ui.source_cell == Vector2i(3,4) and ui.moves_left == 0,"Can move into water, consuming one move")
	ui.undo_last_action()
	await settle()
	var origin: Vector2i = ui.source_cell
	var next := origin+Vector2i(1,0)
	check(ui.reachable.has(next),"Adjacent test cell reachable")
	await click_at(ui._screen_point(ui.Board.to_world(Vector2(next))))
	check(ui.source_cell == next and ui.moves_left == 0 and ui.movement_power == 3,"One step spends the single move, not movement power")
	await settle()
	check(ui.reachable.is_empty() and not ui.move_overlay.visible,"Move range clears after one move")
	await click_at(ui._screen_point(ui.Board.to_world(Vector2(origin))))
	check(ui.source_cell == next,"Second movement blocked")
	ui.deselect_actor()
	await click_at(ui._screen_point(ui.actor.position+Vector2(0,-9)))
	await create_timer(.3).timeout
	check(ui.moves_left == 0 and ui.reachable.is_empty(),"Reselect does not restore move count")
	var undo := InputEventKey.new()
	undo.keycode = KEY_Z
	undo.pressed = true
	Input.parse_input_event(undo)
	await settle()
	check(ui.source_cell == origin and ui.moves_left == 1 and not ui.reachable.is_empty(),"Z restores location and single move")
	ui.undo_last_action()
	check(ui.moves_left == 1,"Empty undo cannot grant extra moves")
	await click_at(ui._screen_point(ui.Board.to_world(Vector2(next))))
	# 按钮随脚底行走。让角色走完这一格，再把鼠标停到实际钮心上按下。
	var arrival_deadline := Time.get_ticks_msec() + 3000
	while ui.actor.anim_state == "walk" and Time.get_ticks_msec() < arrival_deadline:
		await process_frame
	check(ui.actor.visual_root.global_position.is_equal_approx(ui.actor.global_position), "Walk finishes at the clicked tile before pressing Attack")
	await settle()
	await click_at(ui.attack_button.get_global_rect().get_center())
	check(ui.targeting and ui.source_cell == next,"Attack button does not move actor")
	Input.warp_mouse(ui._screen_point(ui.enemy.position+Vector2(0,-9)))
	await settle()
	check(ui.over_enemy,"Attack still targets enemy")
	# 瞄准后操作球收起，先通过 Esc 恢复操作菜单。
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	Input.parse_input_event(escape)
	await create_timer(.3).timeout
	await click_at(ui.cancel_button.get_global_rect().get_center())
	await settle()
	check(not ui.selected and not ui.targeting and not ui.move_overlay.visible,"Cancel closes actions")
	var reset := InputEventKey.new()
	reset.keycode = KEY_R
	reset.pressed = true
	Input.parse_input_event(reset)
	await settle()
	check(ui.source_cell == next and ui.moves_left == 0,"Former editor reset key does not reset formal battle")
	ui.reset_actions()
	check(ui.source_cell == origin and ui.moves_left == 1 and ui.action_history.is_empty(),"Test fixture resets initial position, move count and history")
	ui.undo_last_action()
	check(ui.source_cell == origin and ui.moves_left == 1,"Undo after reset does nothing")
	await click_at(ui._screen_point(ui.actor.position+Vector2(0,-9)))
	await create_timer(.3).timeout
	ui.move_overlay.clock = .9
	ui.move_overlay.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var folder := ProjectSettings.globalize_path("res://../docs/art/battle/attack-interaction")
	root.get_texture().get_image().save_png(folder+"/movement-balls.png")
	print("Movement balls failures=",failures)
	if "--review" in OS.get_cmdline_user_args() and failures == 0: return
	quit(failures)
