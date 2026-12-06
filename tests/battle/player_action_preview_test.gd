extends SceneTree
## 用正式战斗场景、角色图集和视口输入核对移动落点与攻击说明。
const Board = preload("res://battle/board/board_state.gd")
const Level = preload("res://levels/level_data.gd")
const Forge = preload("res://forge/forge_state.gd")
const ORIGIN := Vector2i(1, 3)
const ALLY := Vector2i(2, 3)
const DESTINATION := Vector2i(3, 3)
const STONE := ORIGIN + Vector2i.UP
const ROCK := ORIGIN + Vector2i.LEFT
const COLLECTOR := ORIGIN + Vector2i.DOWN

var failures := 0
var viewport := SubViewport.new()
var ui
var board

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func settle(frames := 5) -> void:
	for i in range(frames):
		await process_frame

func hover(point: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	event.global_position = point
	viewport.push_input(event, true)

func click(point: Vector2) -> void:
	hover(point)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.global_position = point
		event.pressed = pressed
		viewport.push_input(event, true)
		await settle()

func capture(filename: String) -> void:
	var folder := OS.get_environment("BATTLE_PREVIEW_CAPTURE_DIR")
	if folder.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(folder)
	RenderingServer.force_draw(false)
	check(viewport.get_texture().get_image().save_png(folder.path_join(filename + ".png")) == OK, "Save " + filename)

func run() -> void:
	viewport.size = Vector2i(1280, 720)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var level := Level.new()
	level.units.assign([
		{"template":"elf", "cell":ORIGIN, "weapon":"weapon_staff", "attack_power":2},
		{"template":"druid", "cell":ALLY, "weapon":"weapon_staff", "attack_power":4}
	])
	level.cells = {STONE:{"surface":"stone"}, ROCK:{"obstacle":"rock"}, COLLECTOR:{"collector":true}}
	var scene = preload("res://battle/battle_scene.tscn").instantiate()
	scene.level = level
	viewport.add_child(scene)
	await settle()
	ui = scene.get_node("AttackInteraction")
	board = scene.view.get_child(0).state
	check(not ui.selection_tile.visible, "A battle opens without a selected tile")
	await click(ui._screen_point(Board.to_world(ORIGIN)))
	await create_timer(0.25).timeout
	check(ui.selected, "Real board click selects the first player")
	var tile: Polygon2D = ui.selection_tile
	check(tile.visible and tile.position == Board.to_world(ORIGIN) and tile.polygon == Board.diamond(Vector2.ZERO),
		"Selection fills exactly one projected board cell under the player")
	check(tile.color.b > tile.color.g and tile.color.g > tile.color.r and is_equal_approx(tile.color.a, ui.MoveOverlay.ACTIVE_FILL_ALPHA)
		and tile.z_index < ui.actor.z_index, "Blue fill uses the active movement tile's opacity and sits beneath units")
	check(ui.move_overlay.z_index == tile.z_index and ui.enemy_move_overlay.z_index == tile.z_index,
		"Green movement cells share the ground layer and cannot tint a unit standing in front")
	await verify_info()
	await verify_movement()
	print("Player action preview failures=", failures)
	quit(1 if failures else 0)

func verify_info() -> void:
	await click(ui.unit_tooltip.portrait_button.get_global_rect().get_center())
	hover(ui.attack_button.get_global_rect().get_center())
	await settle()
	var panel = ui.info_panel
	var first_recording: VideoStreamPlayer = panel.preview_content
	check(panel.is_visible_in_tree() and first_recording != null and first_recording.is_playing()
		and first_recording.stream.resource_path.ends_with("/elf-ground-staff.ogv") and ui.unit_tooltip.attributes.text == "2",
		"Hover plays the selected elf's staff recording alongside her attack power")
	await capture("elf-staff")
	await click(ui._screen_point(Board.to_world(ALLY)))
	await create_timer(.25).timeout
	await click(ui.unit_tooltip.portrait_button.get_global_rect().get_center())
	hover(ui.attack_button.get_global_rect().get_center())
	await settle()
	check(ui.source_cell==ALLY and ui.unit_tooltip.attributes.text=="4","The second player's card shows that player's damage")
	check(ui.selection_tile.visible and ui.selection_tile.position==Board.to_world(ALLY),"Selection follows the new actor")
	ui.roster.edit(ui.actor,"attack_power",5)
	await settle()
	check(ui.unit_tooltip.attributes.text=="5" and panel.preview_content.stream.resource_path.ends_with("/druid-ground-staff.ogv"),
		"Live power edits preserve the new character's recorded attack")
	var forge := Forge.new()
	forge.get_slots("weapon_staff")[0] = {"rune_id":"rune_tough", "upgraded":false}
	forge.get_slots("weapon_staff")[1] = {"rune_id":"rune_sharp", "upgraded":false}
	forge.weapon_upgrades["weapon_staff"] = {"staff_safe_collector":true}
	ui.roster.records[ui.actor].forge_modifiers = forge.compute_weapon_combat_profile("weapon_staff")
	var detail: String = ui.attack_description()
	check(detail.contains("拉") and detail.contains("+1") and detail.contains("采集器"),"Pull, damage and collector protection follow the equipped rules")
	for dimensions in [Vector2i(1280,720),Vector2i(800,600)]:
		viewport.size = dimensions
		await settle()
		hover(ui.attack_button.get_global_rect().get_center())
		await settle()
		check(not ui.unit_tooltip.description.visible and panel.preview_content.is_playing() and
			ui.unit_tooltip.attributes.text == "5（+1）" and panel.description.text.contains("满血"), "Conditional damage accompanies the playing clip")
	for weapon in ui.WeaponTargeting.IDS:
		ui.set_weapon(weapon)
		await settle()
		hover(ui.attack_button.get_global_rect().get_center())
		await settle()
		check(panel.preview_slot.is_visible_in_tree() and panel.preview_content.stream.resource_path.ends_with("druid-ground-%s-pull.ogv" % weapon.trim_prefix("weapon_")),
			"Switching weapons plays the matching recording for " + weapon)
	var supplied := PackedScene.new()
	var custom := TextureRect.new()
	custom.texture = preload("res://forge/art/sprites/Weapon_hammer.png")
	custom.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	custom.set_meta("supplied_weapon_preview", true)
	supplied.pack(custom)
	custom.free()
	ui.attack_previews["weapon_hammer"] = supplied
	ui.set_weapon("weapon_hammer")
	await settle()
	hover(ui.attack_button.get_global_rect().get_center())
	await settle()
	check(is_instance_valid(panel.preview_content) and panel.preview_content.has_meta("supplied_weapon_preview"), "An explicitly supplied weapon scene takes precedence over the default depiction")
	ui.attack_previews.erase("weapon_hammer")
	ui.set_weapon("weapon_staff")
	await verify_staff_cast()
	viewport.size = Vector2i(1280, 720)
	await settle()
	await click(ui._screen_point(Board.to_world(ORIGIN)))
	await create_timer(0.25).timeout
	await click(ui.unit_tooltip.portrait_button.get_global_rect().get_center())
	hover(ui.attack_button.get_global_rect().get_center())
	await settle()
	check(ui.attack_description().contains("向外推") and not ui.attack_description().contains("+1") and panel.preview_content.stream.resource_path.ends_with("elf-ground-staff.ogv"),
		"Switching back restores the unmodified staff")

func verify_staff_cast() -> void:
	var aim := ALLY + Vector2i.RIGHT * 5
	var outer := aim + Vector2i.DOWN
	var target: Node2D = ui.roster.place("goblin_raider", outer)
	board.set_cell(aim, {"collector":true})
	ui.begin_attack()
	for forbidden: Vector2i in [ALLY, ALLY + Vector2i.UP, ALLY + Vector2i(1, -1)]:
		var cursor: Vector2 = ui._screen_point(Board.to_world(forbidden))
		hover(cursor)
		await settle()
		check(not ui.attack_overlay.show_corners and ui._attack_curve_points(cursor).is_empty(), "Staff shows no target or attack arrow on %s" % forbidden)
	var point: Vector2 = ui._screen_point(Board.to_world(aim) + Vector2(0, 4))
	hover(point)
	await settle()
	check(ui.aimed_cell == aim and ui.attack_overlay.show_corners and not ui._attack_curve_points(point).is_empty(), "A target five tiles away shows both the target frame and attack arrow")
	var pulls: Array = ui.push_overlay.entries
	check(pulls.size() == 1 and pulls[0].unit == target and pulls[0].destination == aim,
		"The staff preview pulls the adjacent goblin toward the collector")
	await click(point)
	var deadline := Time.get_ticks_msec() + 10000
	while ui.combat.busy and Time.get_ticks_msec() < deadline:
		await process_frame
	check(not ui.combat.busy and ui.last_attack_cell == aim and board.terrain_health(aim) == 1 and
		ui.roster.records[target].health == 2, "Actual cast pulls into the protected collector, only the goblin takes collision damage")
	check(ui.selected and ui.selection_tile.visible and not ui.unit_tooltip.expanded, "After an attack the actor stays selected with its portrait collapsed")
	ui.roster.remove(target)
	board.set_cell(aim, {"surface":"plain"})

func verify_movement() -> void:
	var actor: Node2D = ui.actor
	var ally: Node2D = ui.roster.unit_at(ALLY)
	var point: Vector2 = ui._screen_point(Board.to_world(DESTINATION))
	hover(point)
	await settle()
	check(ui.reachable.get(DESTINATION, -1) == 2 and DESTINATION in ui.move_overlay.cells,
		"Two steps through an ally appear in the green range")
	check(ALLY not in ui.move_overlay.cells and STONE not in ui.move_overlay.cells and
		ROCK not in ui.move_overlay.cells and COLLECTOR not in ui.move_overlay.cells,
		"Occupied and solid cells are never offered as destinations")
	check(ui.move_ghost.visible and ui.move_ghost.position == Board.to_world(DESTINATION), "Reachable empty cell shows the walking preview")
	check(ui.selection_tile.position == Board.to_world(ORIGIN), "Hovering a destination keeps the blue tile on the player")
	capture("move-through-ally")
	hover(ui._screen_point(Board.to_world(ALLY)))
	await settle()
	check(not ui.move_ghost.visible, "The ally tile has no destination ghost")
	await click(point)
	check(ui.source_cell == DESTINATION and ui.moves_left == 0 and ui.roster.unit_at(ALLY) == ally,
		"One real movement passes the ally without displacing it")
	if ui.source_cell == DESTINATION:
		check(actor.walk_path == [Board.to_world(ORIGIN), Board.to_world(ALLY), Board.to_world(DESTINATION)],
			"Animated walk uses the same two steps as the range")
		var deadline := Time.get_ticks_msec() + 3000
		var crossed_ally := false
		var tracked_feet := true
		while actor.anim_state == "walk" and Time.get_ticks_msec() < deadline:
			var foot_cell := Board.from_world(actor.visual_root.global_position)
			crossed_ally = crossed_ally or foot_cell == ALLY
			tracked_feet = tracked_feet and ui.selection_tile.visible and ui.selection_tile.position == Board.to_world(foot_cell)
			await process_frame
		check(tracked_feet and crossed_ally and ui.selection_tile.position == Board.to_world(DESTINATION),
			"The blue tile follows each cell under the walking feet and stays visible after the move")
		check(actor.visual_root.global_position.is_equal_approx(Board.to_world(DESTINATION)), "Feet arrive at the previewed cell")
		board.set_cell(ORIGIN, {"collector":true})
		ui.undo_last_action()
		check(ui.source_cell == DESTINATION and ui.moves_left == 0, "Undo cannot enter a collector placed on the original tile")
		board.set_cell(ORIGIN, {"surface":"plain"})
		ui.undo_last_action()
		check(ui.source_cell == ORIGIN and ui.moves_left == 1, "Undo succeeds once the origin is free")
		await settle()
		check(ui.selection_tile.position == Board.to_world(ORIGIN), "Undo returns the selection tile to the player")
	ui.roster.remove(ally)
	var monster: Node2D = ui.roster.place("goblin_raider", ALLY)
	check(DESTINATION not in ui.reachable, "Enemy blocks the only route through the corridor")
	await click(ui._screen_point(Board.to_world(ALLY)))
	check(ui.observed_enemy == monster and ui.selection_tile.visible and ui.selection_tile.position == Board.to_world(ALLY),
		"Inspecting an enemy highlights only that enemy's cell")
	ui.roster.remove(monster)
	check(not ui.selection_tile.visible, "Removing the inspected enemy clears its tile")
	board.set_cell(ALLY, {"surface":"pit"})
	check(ui.reachable.get(ALLY) == 1 and ui.reachable.get(DESTINATION) == 2, "A ground player can enter and cross a pit")
	await click(ui._screen_point(actor.position + Vector2(0,-8)))
	var hp: int = ui.roster.records[actor].health
	await click(ui._screen_point(Board.to_world(ALLY)))
	await create_timer(.5).timeout
	check(ui.source_cell == ALLY and actor.visual_root.global_position.is_equal_approx(Board.to_world(ALLY)), "A normal move lands on the pit")
	check(ui.roster.records[actor].health == hp and not "dying" in ui.actor_status_row.statuses, "The pit does not down the player")
	check(ui.hint.text.contains("地洞") and ui.attack_button.disabled and ui.attack_button.gray and ui.attack_cells.is_empty(), "The tile shows a disabled attack and explains why")
	capture("standing-in-pit")
	await click(ui.attack_button.get_global_rect().get_center())
	check(ui.action_notice.visible and ui.action_notice.text == "地洞中无法攻击" and ui.attack_button.gray, "Pressing a gray attack in a pit explains the restriction above this player")
	check(not ui.targeting and not ui.combat.start(actor, ALLY + Vector2i.RIGHT * 2), "Both the attack button and combat entry reject a cast from the pit")
	await click(ui.end_turn_button.get_global_rect().get_center())
	await click(ui._screen_point(actor.position + Vector2(0,-8)))
	check(ui.attack_button.disabled, "The next turn does not remove the pit restriction")
	await click(ui._screen_point(Board.to_world(DESTINATION)))
	await create_timer(.5).timeout
	check(ui.source_cell == DESTINATION and not ui.attack_button.disabled and not ui.attack_button.gray and ui.combat.can_attack(actor), "Walking back onto plain ground restores attacking")
	ui.begin_attack()
	check(ui.targeting and not ui.attack_cells.is_empty(), "The player can aim again immediately after leaving")
	ui.cancel_attack()
	await click(ui.undo_move_button.get_global_rect().get_center())
	check(ui.source_cell == ALLY and not ui.combat.can_attack(actor), "Undo can return to the pit and reapplies its restriction")
	ui.roster.edit(actor, "unit_type", "空中")
	check(ui.combat.can_attack(actor) and ui.reachable.get(DESTINATION) == 1 and STONE not in ui.reachable and COLLECTOR not in ui.reachable,
		"A flying player can attack above the pit and still respects solid terrain")
