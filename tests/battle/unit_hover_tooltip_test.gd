extends SceneTree
## 真实 SubViewport 指针事件：选人、改指地块、检查敌人、行动圆钮及固定资料的排版。
const Battle = preload("res://battle/battle_scene.tscn")
const Dossier = preload("res://battle/presentation/unit_hover_tooltip.gd")
const Board = preload("res://battle/board/board_state.gd")
var stage := SubViewport.new()
var failures := 0
var ui

func _initialize() -> void: run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func frames(count := 5) -> void:
	for i in count: await process_frame

func hover(point: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	event.global_position = point
	stage.push_input(event, true)

func click(point: Vector2) -> void:
	hover(point)
	await frames(2)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.global_position = point
		event.pressed = pressed
		stage.push_input(event, true)
		await frames()

func body(unit: Node2D) -> Vector2:
	return ui._screen_point(unit.get_ui_head_position() + Vector2(0, 14))

func exposed_cell() -> Vector2:
	for cell in [Vector2i(4,2),Vector2i(5,3),Vector2i(2,2),Vector2i(5,5)]:
		var point: Vector2 = ui._screen_point(Board.to_world(cell))
		if ui._hover_target_at(point).get("kind") == "cell": return point
	for y in Board.SIDE:
		for x in Board.SIDE:
			var point: Vector2 = ui._screen_point(Board.to_world(Vector2(x, y)))
			if ui._hover_target_at(point).get("kind") == "cell": return point
	check(false, "No exposed terrain at this viewport size")
	return Vector2.ZERO

func inspect_ground() -> void:
	var deadline := Time.get_ticks_msec() + 2000
	while Time.get_ticks_msec() < deadline:
		hover(exposed_cell())
		await frames(2)
		if ui.terrain_panel.visible and ui.hover_key.begins_with("cell:"): return

func shot(name: String) -> void:
	if not OS.has_environment("BATTLE_DOSSIER_CAPTURE_DIR"): return
	var path := OS.get_environment("BATTLE_DOSSIER_CAPTURE_DIR")
	DirAccess.make_dir_recursive_absolute(path)
	await RenderingServer.frame_post_draw
	check(stage.get_texture().get_image().save_png(path.path_join(name + ".png")) == OK, "Save " + name)

func check_acted_portrait(left: Dossier) -> void:
	hover(body(ui.actor))
	ui.roster.edit(ui.actor, "health", 2)
	await frames()
	var rect := Rect2i(left.portrait.get_global_rect())
	RenderingServer.force_draw(false)
	var original := stage.get_texture().get_image().get_region(rect)
	ui.begin_heal()
	await click(body(ui.actor))
	check(left.acted_label.is_visible_in_tree() and left.health.text == "3/3" and left._movement.text == "%d格" % ui.roster.records[ui.actor].movement_power, "Spent portrait keeps health and movement power without remaining moves")
	check(Rect2i(left.portrait.get_global_rect()) == rect and left.portrait.size.x >= left.acted_label.get_combined_minimum_size().x and left.portrait.size.y >= left.acted_label.get_combined_minimum_size().y, "The caption fits inside the existing portrait at %s" % stage.size)
	RenderingServer.force_draw(false)
	var spent := stage.get_texture().get_image().get_region(rect)
	await shot("acted-player-%dx%d" % [stage.size.x, stage.size.y])
	ui.undo_last_action()
	await frames()
	RenderingServer.force_draw(false)
	var restored := stage.get_texture().get_image().get_region(rect)
	var grayed_pixels := 0
	var restored_pixels := 0
	var caption_pixels := 0
	for y in rect.size.y:
		for x in rect.size.x:
			var before := original.get_pixel(x, y)
			var after := spent.get_pixel(x, y)
			if before.s > 0.2 and before.v > 0.2 and after.s < 0.03 and after.v > 0.12:
				grayed_pixels += 1
				if restored.get_pixel(x, y).is_equal_approx(before):
					restored_pixels += 1
			if after.is_equal_approx(Dossier.Field.WHITE) and not before.is_equal_approx(after):
				caption_pixels += 1
	check(grayed_pixels > 40 and caption_pixels > 15, "Rendered portrait is gray and the caption is legible at %s" % stage.size)
	check(not left.acted_label.visible and ui.selected and restored_pixels == grayed_pixels, "Undo restores the selected player's original portrait pixels")
	ui.roster.edit(ui.actor, "health", 3)

func run() -> void:
	stage.size = Vector2i(1280,720)
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	var display := TextureRect.new()
	display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	display.texture = stage.get_texture()
	root.add_child(display)
	var battle = Battle.instantiate()
	stage.add_child(battle)
	stage.notify_mouse_entered()
	await frames()
	ui = battle.get_node("AttackInteraction")
	var left: Dossier = ui.unit_tooltip
	var right: Dossier = ui.terrain_panel
	for id in ["eirvanna","elf","druid","goblin","goblin_archer","dragon"]:
		check(ResourceLoader.exists("res://battle/art/units/portraits/%s.png" % id), "Imported Blender portrait " + id)
	for dimensions in [Vector2i(640,360),Vector2i(800,600),Vector2i(1280,720)]:
		stage.size = dimensions
		await frames()
		hover(body(ui.actor))
		await create_timer(ui.unit_hover_delay + .1).timeout
		check(left.portrait_button.is_visible_in_tree() and not left.experience.is_visible_in_tree()
			and not left.identity.is_visible_in_tree() and not ui.info_panel.is_visible_in_tree(), "The initial dock shows only the portrait")
		var portrait_rect := left.portrait_button.get_global_rect()
		if not ui.selected: await click(body(ui.actor))
		check(ui.selected, "The dossier allows selecting the actor")
		check(left.column.is_visible_in_tree() and left.portrait.texture.resource_path.ends_with("elf.png"), "Selecting reveals the player's own portrait")
		await create_timer(.3).timeout
		check(ui.action_arc.visible and ui.attack_button.visible, "Selection retains the foot action arc")
		var unit_rect: Rect2 = left.get_global_rect()
		check(not ui.info_panel.preview_slot.is_visible_in_tree() and not left.description.visible, "Unit card reserves the attack demonstration")
		hover(exposed_cell())
		await create_timer(ui.terrain_hover_delay * .3).timeout
		check(left.is_visible_in_tree() and not right.visible, "Passing over a tile preserves the selected dossier")
		await inspect_ground()
		check(left.visible and not left.expanded and right.visible and ui.selected, "Ground can be inspected beside the pinned portrait")
		var tile_rect: Rect2 = right.get_global_rect()
		check(is_equal_approx(unit_rect.end.y,tile_rect.end.y) and unit_rect.end.x <= tile_rect.position.x, "Ground information clears the pinned portrait on the same baseline")
		for bounds in [unit_rect,tile_rect]:
			check(Rect2(Vector2.ZERO, Vector2(dimensions)).encloses(bounds) and not bounds.intersects(ui.end_turn_button.get_global_rect()), "Dossier %s clears phase button %s at %s" % [bounds, ui.end_turn_button.get_global_rect(), dimensions])
			check(not bounds.intersects(ui.turn_hud.mission_panel.get_global_rect()), "Mission and dossier have separate space")
		for card in [left,right]:
			check(card.mouse_filter == Control.MOUSE_FILTER_IGNORE, "Fixed dossier does not consume board input")
			check(card.description.get_theme_color("font_color") == card.Field.FADED, "The dossier uses the field type colors")
		check(left.health.text == "3/3" and left._movement.text == "%d格" % ui.roster.records[ui.actor].movement_power and left.status_box.visible and left._status_icons.get_child_count()==0, "Unit profile uses health, movement power and live status")
		check(left.equipment.text.contains("长剑") and not left.description.visible, "Equipment name appears without range prose")
		await shot("terrain-%dx%d" % [dimensions.x, dimensions.y])
		hover(body(ui.enemy))
		await create_timer(ui.unit_hover_delay + .1).timeout
		check(left.visible and not right.visible and left.heading.text == ui.roster.records[ui.actor].name, "Hovering another unit preserves the selected member")
		check(ui.selected and is_equal_approx(left.get_global_rect().position.x, unit_rect.position.x), "Hover inspection retains the selected actor and dock edge")
		await click(body(ui.enemy))
		check(not ui.selected and ui.observed_enemy == ui.enemy and left.heading.text == ui.roster.records[ui.enemy].name, "Clicking an enemy explicitly switches the left profile")
		check(left.portrait.texture != null and left.portrait.texture.resource_path.ends_with("goblin.png"), "The selected enemy uses its own portrait")
		check(not left.experience.is_visible_in_tree(), "Enemy portraits do not inherit the previous player's experience")
		var face_rect := left.portrait_button.get_global_rect()
		var rim := Vector2i(face_rect.position.x + 1, face_rect.get_center().y)
		await RenderingServer.frame_post_draw
		var idle_rim := stage.get_texture().get_image().get_pixelv(rim)
		hover(face_rect.get_center())
		await frames()
		check(left.portrait_button.is_hovered() and not left.expanded, "Hover highlights the portrait without opening the card")
		await RenderingServer.frame_post_draw
		check(stage.get_texture().get_image().get_pixelv(rim) != idle_rim, "Hover changes the rendered portrait border at %s" % dimensions)
		await click(face_rect.get_center())
		await frames(10)
		check(left.unit_type_label.is_visible_in_tree() and left.unit_type_label.text == "陆地", "The goblin dossier shows its own ground movement type")
		check(ui.info_panel.is_visible_in_tree() and ui.info_panel.preview_content is VideoStreamPlayer
			and ui.info_panel.preview_content.stream.resource_path.ends_with("/goblin-ground-sword.ogv"), "Pressing an enemy portrait plays the goblin's own attack")
		check(not left.experience.is_visible_in_tree(), "Enemies have no experience bar in the expanded dossier")
		check(left.expanded and left.identity.is_visible_in_tree() and face_rect.is_equal_approx(left.portrait_button.get_global_rect()), "The open sheet keeps the portrait anchored")
		hover(exposed_cell())
		await create_timer(ui.terrain_hover_delay + .1).timeout
		check(left.expanded and not right.visible, "Hovering over the battlefield keeps the open dossier")
		await click(ui.turn_hud.settings_button.get_global_rect().get_center())
		await frames()
		check(ui.turn_hud.settings_overlay.visible and left.expanded, "Clicking settings preserves the open sheet")
		ui.turn_hud.close_settings()
		await frames()
		await click(exposed_cell())
		check(not left.expanded and not ui.info_panel.is_visible_in_tree(), "A board click collapses the attack recording")
		await inspect_ground()
		check(right.visible and left.visible and left.portrait.texture.resource_path.ends_with("/goblin.png"), "Reading terrain retains the last inspected portrait")
		await click(body(ui.actor))
		await create_timer(.3).timeout
		hover(ui.attack_button.get_global_rect().get_center())
		await frames(8)
		check(not left.expanded and not ui.info_panel.is_visible_in_tree(), "Hovering an attack button cannot open the dossier")
		await shot("portrait-only-%dx%d" % [dimensions.x, dimensions.y])
		await click(left.portrait_button.get_global_rect().get_center())
		await frames()
		check(left.expanded and ui.info_panel.preview_content is VideoStreamPlayer and ui.info_panel.preview_content.is_playing(), "Clicking the player's portrait plays the recording")
		check(left.experience.is_visible_in_tree() and left.experience.meter.value == 0
			and left.portrait_button.get_global_rect().is_equal_approx(portrait_rect), "Opening the dossier reveals XP and keeps the portrait anchored")
		var experience_rect := left.experience.get_global_rect()
		check(experience_rect.position.y >= left.stats_grid.get_global_rect().end.y and experience_rect.position.x >= portrait_rect.end.x and left.get_global_rect().encloses(experience_rect), "XP stays inside the attributes column beneath all stats")
		check(not left.experience.meter.show_percentage and left.experience._labels[0].text == "LV1" and left.experience._labels[1].text == "LV2", "The bar shows only the two level marks")
		var meter_width := left.experience.meter.size.x
		check(absf(left.experience._ticks[0].position.x - meter_width / 3) <= 1 and left.experience._ticks[1].position.x == meter_width - 1, "The two ticks correspond to 25 and 75 total XP")

		check(is_equal_approx(left.health.global_position.y,left.attributes.global_position.y) and is_equal_approx(left.health.global_position.y,left._movement.global_position.y) and left.health.global_position.x < left.attributes.global_position.x and left.attributes.global_position.x < left._movement.global_position.x, "All three numbers align in a horizontal row")
		await shot("fixed-action-%dx%d" % [dimensions.x, dimensions.y])
		check(left.unit_type_label.is_visible_in_tree() and left.unit_type_label.text == "陆地", "The ground player's dossier shows land")
		ui.roster.edit(ui.actor, "unit_type", "空中")
		await frames()
		check(left.unit_type_label.is_visible_in_tree() and left.unit_type_label.text == "飞行" and ui.actor.airborne, "The open dossier follows the player's actual flight state")
		var type_rect := left.unit_type_label.get_global_rect()
		check(left.get_global_rect().encloses(type_rect) and not type_rect.intersects(left.heading.get_global_rect()) and not type_rect.intersects(left.equipment.get_global_rect()), "Movement type fits between the name and weapon at %s" % dimensions)
		await shot("flying-%dx%d" % [dimensions.x, dimensions.y])
		ui.roster.edit(ui.actor, "unit_type", "陆地")
		await frames()
		check(left.unit_type_label.text == "陆地", "Returning to ground updates the same dossier")
		var footage = ui.info_panel.preview_content
		check(footage.size == Vector2(176,152) and footage.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "Recordings occupy their native pixel dimensions")
		await click(ui.attack_button.get_global_rect().get_center())
		check(ui.targeting and not left.expanded and not footage.is_playing(), "The attack button aims and closes the sheet on the same click")
		check(not left.unit_type_label.is_visible_in_tree(), "Collapsed portraits do not show a movement type label")
		ui.cancel_attack()
		await check_acted_portrait(left)
		ui.deselect_actor()
		hover(Vector2.ZERO)
		await frames()
		check(left.portrait.is_visible_in_tree() and not left.identity.is_visible_in_tree() and not right.visible, "Deselecting keeps only the portrait")
	await click(body(ui.actor))
	await click(left.portrait_button.get_global_rect().get_center())
	await click(body(ui.enemy))
	check(not left.expanded and ui.observed_enemy == ui.enemy and left.portrait.texture.resource_path.ends_with("/goblin.png"), "One battlefield click closes a player's sheet and selects the enemy")
	await click(body(ui.actor))
	await click(left.portrait_button.get_global_rect().get_center())
	var destination := Vector2i(2,4)
	await click(ui._screen_point(Board.to_world(destination)))
	check(not left.expanded and ui.source_cell == destination, "One battlefield click closes the sheet and moves to the chosen cell")
	await create_timer(.5).timeout
	ui.undo_last_action()
	await frames()
	await inspect_ground()
	ui.roster.edit(ui.actor, "health", 2)
	hover(Vector2.ZERO)
	await frames()
	check(left.health.text == "2/3", "Pinned living stats update in place")
	ui.turn_hud.open_settings()
	await frames()
	check(not left.visible and not right.visible, "Settings temporarily clears battlefield dossiers")
	ui.turn_hud.close_settings()
	await frames()
	check(left.visible, "Closing settings restores the current character")
	battle.queue_free()
	await frames()
	await verify_deployment_docks()
	print("Unit hover tooltip failures=", failures)
	quit(failures)

func verify_deployment_docks() -> void:
	var camp = preload("res://camp/camp_scene.tscn").instantiate()
	stage.add_child(camp)
	await frames()
	check(camp.attempt_depart() == OK, "Camp dispatch opens the first expedition")
	await frames()
	ui = camp.active_subscene.get_node("AttackInteraction")
	await check_party_dock(1)
	camp.queue_free()
	await frames()
	var level = preload("res://levels/level_data.gd").new()
	level.units.assign([{"template":"eirvanna","cell":Vector2i(1,1)}, {"template":"elf","cell":Vector2i(1,3)}, {"template":"druid","cell":Vector2i(1,5)}, {"template":"goblin_archer","cell":Vector2i(5,3)}])
	var editor = preload("res://level_editor/level_editor.tscn").instantiate()
	editor.level = level
	stage.add_child(editor)
	await frames()
	editor.playtest()
	await frames()
	ui = editor.playtest_scene.get_node("AttackInteraction")
	await check_party_dock(3)
	editor.queue_free()
	await frames()

func check_party_dock(party_size: int) -> void:
	check(ui.is_deploying() and ui.deployment.units.size() == party_size, "Real deployment roster size %d" % party_size)
	for dimensions in [Vector2i(640,360),Vector2i(800,600),Vector2i(1280,720)]:
		stage.size = dimensions
		await frames(8)
		await inspect_ground()
		check(ui.terrain_panel.visible and ui.unit_tooltip.portrait_button.is_visible_in_tree(), "Terrain inspection leaves the deployment portrait available")
		await click(ui.deployment.buttons[ui.deployment.selected_unit].get_global_rect().get_center())
		await create_timer(ui.unit_hover_delay + .1).timeout
		await click(ui.unit_tooltip.portrait_button.get_global_rect().get_center())
		await frames()
		var left: Rect2 = ui.unit_tooltip.get_global_rect()
		check(ui.unit_tooltip.expanded and ui.unit_tooltip.visible and ui.unit_tooltip.portrait.texture != null, "Selected deployment member has a portrait")
		check(left.position.y >= ui.turn_hud.settings_button.get_global_rect().end.y and not left.intersects(ui.deployment.palette.get_global_rect()) and not left.intersects(ui.panel.get_global_rect()), "Deployment information clears the top commands, whole party roster and footer")
		for button in ui.deployment.palette.get_children():
			if button is Button and button.visible:
				check(not left.intersects(button.get_global_rect()), "Dossier leaves player and redeploy buttons exposed")
		await shot("deployment-%d-%dx%d" % [party_size, dimensions.x, dimensions.y])
		var last: Node2D = ui.deployment.units.back()
		await click(ui.deployment.buttons[last].get_global_rect().get_center())
		check(ui.deployment.selected_unit == last and ui.unit_tooltip.heading.text == ui.roster.records[last].name, "Roster click changes the visible person")
		await click(ui.unit_tooltip.portrait_button.get_global_rect().get_center())
