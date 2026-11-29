extends SceneTree
var failures := 0
func _initialize() -> void: run.call_deferred()
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
func settle() -> void:
	for i in range(4): await process_frame
func run() -> void:
	root.size = Vector2i(1280,720)
	var scene = load("res://battle/terrain_scene.tscn").instantiate()
	root.add_child(scene)
	await settle()
	var ui = scene.get_node("AttackInteraction")
	var world = scene.view.get_child(0)
	ui.actor_health = 2
	ui.selected = true
	ui.actor.selected = true
	ui.attack_button.disabled = false
	ui.refresh_moves()
	await create_timer(.3).timeout
	var folder := ProjectSettings.globalize_path("res://../docs/art/battle/status-icons")
	DirAccess.make_dir_recursive_absolute(folder)
	for count in range(1,5):
		ui.actor_statuses.clear()
		for i in range(count): ui.actor_statuses.append(ui.StatusRow.ORDER[i])
		await settle()
		var row = ui.actor_status_row
		check(row.statuses.size()==count,"Status count")
		check(is_zero_approx(row.health_rect().get_center().x),"Health remains centered with status count "+str(count))
		if count > 1:
			check(is_equal_approx(row.icon_center(1).x-row.icon_center(0).x,14.0),"Status spacing tightened")
		check(row.health_rect().end.x < row.icon_center(0).x-row.ICON_SIZE*.5,"Health is left of status icons")
		check(row.position.is_equal_approx(ui._screen_point(ui.actor.position+Vector2(0,-29))),"Aligned above actor")
		for ball in ui.action_balls:
			check(ball.position.y+ball.size.y*ball.scale.y < row.position.y-8*row.scale.y,"Buttons clear status row")
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(folder+"/status-%d.png"%count)
	ui.actor_statuses.clear()
	ui.actor.position = ui.Board.to_world(Vector2(2,3))
	await settle()
	check(ui.actor_status_row.statuses == ["wet"],"Water automatically displays wet")
	ui.actor.position = ui.Board.to_world(Vector2(2,4))
	world.state.set_cell(Vector2i(2,4),{"sand_dust":true,"burning":true})
	await settle()
	check(ui.actor_status_row.statuses == ["dust","burning"],"Dust and burning coexist")
	world.state.set_cell(Vector2i(2,4),{"sand_dust":false,"burning":false})
	ui.actor.position = ui.Board.to_world(Vector2(2,6))
	await settle()
	check(ui.actor_status_row.statuses == ["dying"],"Player pit preview displays dying")
	ui.enemy.position = ui.actor.position
	await settle()
	check(not "dying" in ui.enemy_status_row.statuses,"Enemy never receives player pit dying icon")
	ui.enemy.position = ui.Board.to_world(Vector2(ui.target_cell))
	ui.reset_actions()
	await settle()
	check(ui.actor_status_row.statuses.is_empty(),"Reset clears injected statuses")
	check(is_zero_approx(ui.actor_status_row.health_rect().get_center().x),"Health alone centered")
	check(ui.actor_status_row.current_health==2 and ui.actor_status_row.maximum_health==3,"Health value is passed through independently of status")
	for i in range(3):
		var event := InputEventKey.new()
		event.keycode = KEY_1+i
		event.pressed = true
		Input.parse_input_event(event)
	await settle()
	check(ui.actor_status_row.statuses.size()==3,"Preview keys toggle three statuses")
	print("Status icons failures=",failures)
	if "--review" in OS.get_cmdline_user_args() and failures == 0: return
	quit(failures)
