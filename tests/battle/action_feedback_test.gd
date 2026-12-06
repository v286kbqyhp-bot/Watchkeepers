extends SceneTree
var failures := 0
var ui
var stage := SubViewport.new()
func _initialize() -> void: run.call_deferred()
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
func settle() -> void:
	for i in range(5): await process_frame
func hover(point: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	event.global_position = point
	stage.push_input(event, true)
func click_at(point: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	hover(point)
	await settle()
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.position = point
		event.global_position = point
		event.pressed = pressed
		stage.push_input(event, true)
		await process_frame
func select_actor() -> void:
	if not ui.selected:
		await click_at(ui._screen_point(ui.actor.position+Vector2(0,-9)))
		await create_timer(.3).timeout
func capture(name: String) -> void:
	await RenderingServer.frame_post_draw
	var path := OS.get_environment("ACTION_FEEDBACK_CAPTURE_DIR")
	if path.is_empty(): path = ProjectSettings.globalize_path("res://../docs/art/battle/action-feedback")
	DirAccess.make_dir_recursive_absolute(path)
	stage.get_texture().get_image().save_png(path+"/"+name+".png")
func run() -> void:
	root.size = Vector2i(1280,720)
	stage.size = Vector2i(1280,720)
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if "--review" in OS.get_cmdline_user_args():
		var display := SubViewportContainer.new()
		root.add_child(display)
		display.add_child(stage)
	else:
		root.add_child(stage)
	stage.notify_mouse_entered()
	var scene = load("res://battle/battle_scene.tscn").instantiate()
	stage.add_child(scene)
	await settle()
	ui = scene.get_node("AttackInteraction")
	await select_actor()
	var target: Vector2 = ui._screen_point(ui.Board.to_world(Vector2(2,4)))
	hover(target)
	await settle()
	check(ui.move_ghost.visible and ui.move_ghost.position == ui.Board.to_world(Vector2(2,4)),"Valid move shows ghost at destination")
	check(ui.source_cell == Vector2i(1,4),"Hover does not move actor")
	await capture("move-ghost")
	hover(ui.attack_button.get_global_rect().get_center())
	await settle()
	check(not ui.info_panel.visible and not ui.move_ghost.visible,"Attack hover hides the ghost and shows no generic weapon preview")
	await capture("attack-info")
	check(ui.action_balls == [ui.attack_button, ui.heal_button, ui.cancel_button] and not ui.skill_button.visible, "Basic heal is available without equipping a rune")
	var forge := ForgeState.new()
	forge.economy = preload("res://economy/prototype.tres")
	forge.setup_inventory(["weapon_sword"], [], ["rune_xi"])
	check(forge.install_rune("weapon_sword", 0, forge.rune_inventory[0].uid, true) == OK, "Install the pull rune through the forge")
	ui.roster.apply_party_loadout([{"weapon":"weapon_sword", "forge_modifiers":forge.compute_weapon_combat_profile("weapon_sword")}])
	await settle()
	check(ui.action_balls == [ui.attack_button, ui.heal_button, ui.skill_button, ui.cancel_button] and ui.skill_button.visible and ui.skill_button.disabled, "Only the equipped active rune contributes a fourth command")
	await click_at(ui.unit_tooltip.portrait_button.get_global_rect().get_center())
	hover(ui.skill_button.get_global_rect().get_center())
	await settle()
	check(ui.info_panel.visible and ui.info_panel.content_key == "skill" and ui.info_panel.heading.get_parsed_text().contains("牵引"),"The equipped skill uses its own forge description")
	hover(ui.cancel_button.get_global_rect().get_center())
	await settle()
	check(ui.info_panel.visible and ui.info_panel.preview_content is VideoStreamPlayer and ui.info_panel.content_key == "weapon_sword", "Moving off the skill returns the open card to the equipped attack")
	var invalid: Vector2 = ui._screen_point(ui.Board.to_world(Vector2(7,7)))
	await click_at(invalid)
	check(not ui.selected and not ui.move_ghost.visible and not ui.move_overlay.visible,"Invalid movement deselects")
	await select_actor()
	await click_at(ui.attack_button.get_global_rect().get_center())
	await click_at(invalid)
	check(not ui.selected and not ui.targeting and not ui.attack_overlay.visible,"Invalid attack deselects")
	await select_actor()
	await click_at(ui.skill_button.get_global_rect().get_center())
	check(ui.action_notice.visible and ui.selected and not ui.targeting and ui.combat.can_attack(ui.actor),"Inspecting a skill without a resolver does not spend the turn")
	ui.set_weapon("weapon_bow")
	check(not ui.skill_button.visible and not ui.action_balls.has(ui.skill_button), "Switching away from that weapon immediately removes the skill")
	ui.begin_attack()
	hover(target)
	await settle()
	check(Vector2i(2,4) in ui.attack_cells and Vector2i(3,4) in ui.attack_cells and Vector2i(4,4) in ui.attack_cells and Vector2i(5,4) not in ui.attack_cells,"Bow range includes travel path and stops at enemy")
	await capture("purple-bow")
	ui.cancel_attack()
	await create_timer(.3).timeout
	var center: Vector2 = ui.attack_button.get_global_rect().get_center()
	var full_scale: float = ui.attack_button.scale.x
	await click_at(center)
	await create_timer(ui.attack_button.RELEASE_RISE_SECONDS + ui.ACTION_HIDE_SECONDS * .4).timeout
	check(ui.attack_button.visible and ui.attack_button.scale.x < full_scale, "Action shrinks before hiding")
	check(ui._ball_at(center) == -1 and not ui.info_panel.visible, "Closing controls no longer intercept input")
	await capture("action-shrinking-0")
	await create_timer(.22).timeout
	check(not ui.attack_button.visible and ui.actor_status_row.visible, "Actions disappear while health stays visible")
	await capture("action-hidden-0")
	await click_at(ui._screen_point(ui.actor.position), MOUSE_BUTTON_RIGHT)
	await create_timer(.3).timeout
	check(ui.attack_button.visible and is_equal_approx(ui.attack_button.scale.x, full_scale), "Right click restores action buttons")
	ui.begin_attack()
	await create_timer(.06).timeout
	ui.cancel_attack()
	await create_timer(.3).timeout
	check(ui._ball_at(ui.attack_button.get_global_rect().get_center()) == 0, "Interrupted exit restores clickable button")
	hover(Vector2(700, 600))
	await capture("head-ui-selected")
	print("Action feedback failures=",failures)
	if "--review" in OS.get_cmdline_user_args() and failures == 0: return
	quit(failures)
