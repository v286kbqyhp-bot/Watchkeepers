extends SceneTree
var failures := 0
var ui
func _initialize() -> void: run.call_deferred()
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
func settle() -> void:
	for i in range(5): await process_frame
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
func select_actor() -> void:
	if not ui.selected:
		await click_at(ui._screen_point(ui.actor.position+Vector2(0,-9)))
		await create_timer(.3).timeout
func capture(name: String) -> void:
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("res://../docs/art/battle/action-feedback")
	DirAccess.make_dir_recursive_absolute(path)
	root.get_texture().get_image().save_png(path+"/"+name+".png")
func run() -> void:
	root.size = Vector2i(1280,720)
	var scene = load("res://battle/terrain_scene.tscn").instantiate()
	root.add_child(scene)
	await settle()
	ui = scene.get_node("AttackInteraction")
	await select_actor()
	var target: Vector2 = ui._screen_point(ui.Board.to_world(Vector2(2,4)))
	Input.warp_mouse(target)
	await settle()
	check(ui.move_ghost.visible and ui.move_ghost.position == ui.Board.to_world(Vector2(2,4)),"Valid move shows ghost at destination")
	check(ui.source_cell == Vector2i(1,4),"Hover does not move actor")
	await capture("move-ghost")
	Input.warp_mouse(ui.attack_button.get_global_rect().get_center())
	await settle()
	check(ui.info_panel.visible and ui.info_panel.heading.text.contains("攻击") and not ui.move_ghost.visible,"Attack hover shows description and hides ghost")
	await capture("attack-info")
	Input.warp_mouse(ui.action_balls[1].get_global_rect().get_center())
	await settle()
	check(ui.info_panel.visible and ui.info_panel.content_key == "skill","Skill hover shows separate description")
	Input.warp_mouse(ui.action_balls[2].get_global_rect().get_center())
	await settle()
	check(not ui.info_panel.visible,"Cancel has no tooltip")
	var invalid: Vector2 = ui._screen_point(ui.Board.to_world(Vector2(7,7)))
	await click_at(invalid)
	check(not ui.selected and not ui.move_ghost.visible and not ui.move_overlay.visible,"Invalid movement deselects")
	await select_actor()
	await click_at(ui.attack_button.get_global_rect().get_center())
	await click_at(invalid)
	check(not ui.selected and not ui.targeting and not ui.attack_overlay.visible,"Invalid attack deselects")
	await select_actor()
	await click_at(ui.action_balls[1].get_global_rect().get_center())
	check(ui.skill_targeting and not ui.move_overlay.visible,"Skill mode hides movement")
	await click_at(target)
	check(not ui.selected and not ui.skill_targeting,"Invalid skill deselects")
	await select_actor()
	ui.set_weapon("weapon_bow")
	ui.begin_attack()
	Input.warp_mouse(target)
	await settle()
	check(Vector2i(2,4) in ui.attack_cells and Vector2i(3,4) in ui.attack_cells and Vector2i(4,4) in ui.attack_cells and Vector2i(5,4) not in ui.attack_cells,"Bow range includes travel path and stops at enemy")
	await capture("purple-bow")
	print("Action feedback failures=",failures)
	if "--review" in OS.get_cmdline_user_args() and failures == 0: return
	quit(failures)

