extends SceneTree
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
func settle() -> void:
	await process_frame
	await process_frame
	await process_frame
func click_at(point: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	Input.warp_mouse(point)
	await settle()
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.position = point
		event.global_position = point
		event.pressed = pressed
		Input.parse_input_event(event)
		await process_frame
func run() -> void:
	root.size = Vector2i(1280,720)
	var scene = load("res://battle/battle_scene.tscn").instantiate()
	root.add_child(scene)
	await settle()
	var ui = scene.get_node("AttackInteraction")
	var world = scene.view.get_child(0)
	ui.set_weapon("weapon_bow")
	check(not world.deployment.visible and not world.attack_intent.visible,"Previous overlays hidden")
	check(ui.attack_button.disabled,"Attack needs selected actor")
	await click_at(ui._screen_point(ui.actor.position+Vector2(0,-9)))
	check(ui.selected and not ui.attack_button.disabled,"Click selects player")
	await create_timer(.3).timeout
	await click_at(ui.attack_button.get_global_rect().get_center())
	check(ui.targeting,"Attack button begins targeting")
	# 鼠标绕角色近距离移动，覆盖短箭头、垂直方向与高曲率方向。
	var origin: Vector2 = ui._screen_point(ui.actor.position+Vector2(0,-12))
	for radius in [5.0, 12.0, 25.0, 45.0, 70.0]:
		for direction in range(12):
			Input.warp_mouse(origin+Vector2.from_angle(direction*TAU/12.0)*radius)
			await settle()
			await RenderingServer.frame_post_draw
	Input.warp_mouse(origin+Vector2(45,0))
	await settle()
	await RenderingServer.frame_post_draw
	var close_folder := ProjectSettings.globalize_path("res://../docs/art/battle/attack-interaction")
	DirAccess.make_dir_recursive_absolute(close_folder)
	root.get_texture().get_image().save_png(close_folder+"/close-arrow.png")
	Input.warp_mouse(ui._screen_point(ui.enemy.position+Vector2(0,-9)))
	await settle()
	check(ui.over_enemy and ui.enemy.flashing,"Enemy hover flashes without changing system cursor")
	check(ui.attack_overlay.show_corners and ui.attack_overlay.z_index < 0,"Corner frame below target")
	ui.set_process(false)
	ui.lock_clock = .2
	ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var folder := ProjectSettings.globalize_path("res://../docs/art/battle/attack-interaction")
	DirAccess.make_dir_recursive_absolute(folder)
	root.get_texture().get_image().save_png(folder+"/aiming.png")
	if "--review" in OS.get_cmdline_user_args():
		# 截图后恢复每帧更新，预览继续响应鼠标、锁定和箭头动画。
		ui.set_process(true)
		print("Attack review processing=", ui.is_processing())
		return
	ui.lock_clock = ui.RIBBON_GROW_START + .225
	var moving: Vector3 = ui.ribbon_span()
	check(moving.x == 0 and moving.y > 0 and moving.y < 1,"Arrow grows with tail fixed to actor")
	ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder+"/traveling.png")
	ui.lock_clock = .8
	check(ui.ribbon_span().z == 0.,"Loop fades completely")
	for sample in range(48):
		ui.lock_clock = sample * ui.RIBBON_LOOP_SECONDS / 48.
		check(ui.ribbon_span().x == 0.,"Tail stays anchored throughout cycle")
		ui.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
	ui.lock_clock = .65
	check(ui.ribbon_span().y == 1. and ui.ribbon_span().z > 0. and ui.ribbon_span().z < 1.,"Whole full-length arrow fades")
	ui.over_enemy = false
	check(ui.ribbon_span() == Vector3(0,1,1),"Unhovered arrow remains complete")
	ui.set_process(true)
	var hp: int = ui.enemy_health
	await click_at(ui._screen_point(ui.enemy.position+Vector2(0,-9)))
	check(not ui.targeting and not ui.enemy.flashing and not ui.attack_overlay.visible,"Confirm clears targeting feedback")
	await create_timer(.3).timeout
	check(ui.combat.busy and ui.actor.clip_name == "bow" and ui.actor.sprite.frame > 0 and ui.enemy_health == hp, "The real click advances the bow windup before it deals damage")
	var deadline := Time.get_ticks_msec() + 12000
	while ui.combat.busy and Time.get_ticks_msec() < deadline: await process_frame
	check(not ui.combat.busy and ui.enemy_health == hp - 1, "Bow release deals damage and the completed animation returns control")
	check(ui.selected and ui.actor.selected and not ui.attack_button.is_visible_in_tree(), "The archer stays selected with commands closed after shooting")
	await click_at(ui._screen_point(ui.actor.position + Vector2(0,-9)))
	Input.warp_mouse(ui._screen_point(ui.enemy.position+Vector2(0,-9)))
	await settle()
	check(ui.action_notice.visible and ui.selected and ui.unit_tooltip.acted_label.is_visible_in_tree() and not ui.targeting and not ui.attack_overlay.visible,"Clicking the archer shows the spent portrait and feedback without reopening the attack")
	await click_at(ui.end_turn_button.get_global_rect().get_center())
	while ui.goblin_phase.busy or ui.goblin_phase.advancing: await process_frame
	await click_at(ui._screen_point(ui.actor.position+Vector2(0,-9)))
	await create_timer(.3).timeout
	await click_at(ui.attack_button.get_global_rect().get_center())
	check(ui.targeting and ui.attack_overlay.visible,"The next turn allows aiming again")
	await click_at(ui._screen_point(ui.actor.position), MOUSE_BUTTON_RIGHT)
	await settle()
	check(not ui.targeting,"Right click cancels targeting")
	print("Attack interaction failures=",failures)
	quit(failures)
