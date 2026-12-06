extends SceneTree
## 在独立真实渲染视口复现嵌入窗口，不移动系统鼠标。
var failures := 0
var ui
var scene
var capture: SubViewport
var folder := "res://../docs/art/battle/action-ui-boundary"

func _initialize() -> void: run.call_deferred()
func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)

func verify() -> void:
	ui._layout_action_balls()
	var safe := Rect2(Vector2(7,7),Vector2(capture.size)-Vector2(14,14))
	var arc = ui.action_arc
	check(arc.visible and arc.slots.size() == ui.action_balls.size(), "Only visible commands occupy slots on the arc")
	var inner: Vector2 = arc.slots[-2]
	check(inner.y > arc.slots[0].y and inner.y > arc.slots[-1].y, "The middle of the menu sits below both ends")
	check(safe.encloses(arc.transform * arc.bounds), "The whole connecting arc fits inside the viewport")
	check(arc.points[0].is_equal_approx(arc.slots[0]) and arc.points[-1].is_equal_approx(arc.slots[-1]), "The line terminates in the two outer button centers")
	for i in ui.action_balls.size():
		var left: Vector2 = arc.transform * arc.slots[i]
		var right: Vector2 = arc.transform * arc.slots[-1 - i]
		check(absf(left.x + right.x - 2.0 * arc.position.x) < 0.01 and absf(left.y - right.y) < 0.01, "Opposite commands mirror each other about the foot axis")
	for i in range(ui.action_balls.size()):
		var ball: Button = ui.action_balls[i]
		var rect := Rect2(ball.position,ball.size*ball.scale)
		check(rect.get_center().is_equal_approx(arc.transform * arc.slots[i]), "Each button is centered on the curved line")
		check(safe.encloses(rect),"Action button fully inside viewport: %s %s" % [capture.size,rect])
		check(rect.end.y <= ui.panel.get_global_rect().position.y-7,"Action buttons avoid bottom hint")
		if ui.action_visibility == 1.0:
			var expected_diameter := maxf(34.0, 40.0 * minf(capture.size.x / 1280.0, capture.size.y / 720.0))
			check(rect.size.is_equal_approx(Vector2.ONE * expected_diameter), "The command disc keeps its reference diameter at %s" % capture.size)
			check(ui._ball_at(rect.get_center()) == i,"Translated button retains circle hit target")
			check(ui._ball_at(rect.get_center() + Vector2.RIGHT * (rect.size.x * 0.5 - 2)) == i, "The visible disc is clickable up to its rim")

func verify_body_wrap() -> void:
	var arc = ui.action_arc
	var foot: Vector2 = ui._screen_point(ui.actor.visual_root.global_position)
	var diameter: float = ui.attack_button.get_global_rect().size.x
	check(arc.position.distance_to(foot) < 1.0, "The menu follows the foot in the rendered frame at %s" % capture.size)
	var left: Vector2 = ui.action_balls[0].get_global_rect().get_center()
	var right: Vector2 = ui.action_balls[-1].get_global_rect().get_center()
	check(left.y > foot.y and absf(left.y - right.y) < 0.01 and absf((left.x + right.x) * 0.5 - foot.x) < 1.0, "The two outer discs sit equally far from the foot and at the same height")
	for i in range(1, ui.action_balls.size()):
		var prev: Vector2 = ui.action_balls[i - 1].get_global_rect().get_center()
		var current: Vector2 = ui.action_balls[i].get_global_rect().get_center()
		check(current.x > prev.x and prev.distance_to(current) > diameter, "Both three and four commands have separate circular hit areas")
	if ui.action_balls.size() == 3:
		check(absf(ui.heal_button.get_global_rect().get_center().x - foot.x) < 1.0, "Healing is directly below the feet")

func verify_adjacent_board_input() -> void:
	for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var point: Vector2 = ui._screen_point(ui.Board.to_world(ui.source_cell + offset))
		check(ui._ball_at(point.round()) == -1, "Adjacent cell %s stays clickable with %d commands at %s" % [offset, ui.action_balls.size(), capture.size])

func verify_walking_anchor() -> void:
	var path: Array[Vector2i] = [Vector2i(3,3), Vector2i(4,3), Vector2i(5,3)]
	ui.move_actor_to_cell(path[-1])
	ui.actor.walk_along_cells(path)
	await create_timer(0.08).timeout
	ui._layout_action_balls()
	check(ui.actor.visual_root.global_position.distance_to(ui.actor.global_position) > 5, "The walking body has not reached the committed tile yet")
	verify_body_wrap()
	ui.move_actor_to_cell(path[-1])

func verify_arc_pixels() -> void:
	var arc = ui.action_arc
	await RenderingServer.frame_post_draw
	var shown := capture.get_texture().get_image()
	arc.hide()
	RenderingServer.force_draw(false)
	var hidden := capture.get_texture().get_image()
	arc.show()
	var color: Color = arc.default_color
	var ink: Color = ui.command_skin.outline
	var line_rgb := Vector3(color.r, color.g, color.b)
	var old_edge_rgb := Vector3(ink.r, ink.g, ink.b)
	for i in ui.action_balls.size() - 1:
		var left: Vector2 = ui.action_balls[i].get_global_rect().get_center()
		var right: Vector2 = ui.action_balls[i + 1].get_global_rect().get_center()
		var middle := Vector2i(left.lerp(right, 0.5))
		var radius := ceili(12.0 * arc.scale.x)
		var has_line := false
		var has_edge := false
		for y in range(middle.y - radius, middle.y + radius + 1):
			for x in range(middle.x - radius, middle.x + radius + 1):
				if ui._ball_at(Vector2(x + 0.5, y + 0.5)) >= 0: continue
				var pixel := shown.get_pixel(x, y)
				if pixel == hidden.get_pixel(x, y): continue
				var rgb := Vector3(pixel.r, pixel.g, pixel.b)
				has_line = has_line or rgb.distance_to(line_rgb) < 0.055
				has_edge = has_edge or rgb.distance_to(old_edge_rgb) < 0.025
		check(has_line and not has_edge, "The gap at %s for %d buttons shows the shared stroke (%s) without a second outline (%s) at %s" % [middle, ui.action_balls.size(), has_line, has_edge, capture.size])

func shot(name: String) -> void:
	ui.update_status_icons()
	await process_frame
	RenderingServer.force_draw(false)
	check(capture.get_texture().get_image().save_png(folder.path_join(name+".png")) == OK,"Save GPU screenshot")

func verify_info_bounds() -> void:
	ui.unit_tooltip.set_expanded(true)
	ui.update_info_panel(Vector2.ZERO)
	ui._place_dossiers()
	ui._layout_action_balls()
	for button: Button in ui.action_balls:
		if button == ui.cancel_button: continue
		var point := button.get_global_rect().get_center()
		ui.update_info_panel(point)
		await process_frame
		ui.update_info_panel(point)
		ui._place_dossiers()
		await RenderingServer.frame_post_draw
		var plays_attack: bool = button == ui.attack_button and ui.combat.attack_block_reason(ui.actor) == &""
		var rect: Rect2 = ui.info_panel.get_global_rect()
		check(ui.info_panel.visible and Rect2(Vector2.ZERO, Vector2(capture.size)).encloses(rect), "Whole action description fits in the viewport")
		check(not rect.intersects(ui.panel.get_global_rect()), "Action description clears the bottom bar")
		check(ui.unit_tooltip.get_global_rect().position.y >= ui.turn_hud.settings_button.get_global_rect().end.y,
			"The fixed %s profile %s clears top bar %s at %s, cell %s" % [ui.info_panel.heading.caption, ui.unit_tooltip.get_global_rect(), ui.turn_hud.settings_button.get_global_rect(), capture.size, ui.source_cell])
		for action in ui.action_balls:
			check(not rect.intersects(action.get_global_rect()), "Action remains clickable at %s, cell %s, button %s" % [capture.size, ui.source_cell, action.text])
		check((not ui.info_panel.description.visible or rect.encloses(ui.info_panel.description.get_global_rect())) and (not ui.info_panel.preview_slot.visible or rect.encloses(ui.info_panel.preview_slot.get_global_rect())),
			"The wrapped description and preview fit inside the panel")
		check(ui.info_panel.preview_slot.visible == plays_attack, "Only a ready attack displays the recording")
	ui._close_unit_dossier()

func run() -> void:
	if OS.has_environment("ACTION_BOUNDARY_CAPTURE_DIR"): folder = OS.get_environment("ACTION_BOUNDARY_CAPTURE_DIR")
	folder = ProjectSettings.globalize_path(folder)
	DirAccess.make_dir_recursive_absolute(folder)
	capture = SubViewport.new()
	capture.size = Vector2i(2700,1519)
	capture.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(capture)
	scene = load("res://battle/battle_scene.tscn").instantiate()
	capture.add_child(scene)
	for i in range(4): await process_frame
	ui = scene.get_node("AttackInteraction")
	ui.set_process(false)
	ui.selected = true
	ui.pop_time = 1.0
	ui.action_visibility = 1.0
	ui.move_actor_to_cell(Vector2i(1,1))
	verify()
	await shot("screenshot-position-2700x1519")
	# 三种窗口与边缘格子，正式战斗布局验证。
	for dimensions in [Vector2i(2700,1519),Vector2i(1280,720),Vector2i(800,600)]:
		capture.size = dimensions
		for i in range(3): await process_frame
		for _runtime in [true]:
			for cell in [Vector2i(0,0),Vector2i(0,7),Vector2i(7,0),Vector2i(7,7),Vector2i(1,1),Vector2i(6,6)]:
				ui.move_actor_to_cell(cell)
				check(ui.source_cell == cell, "Position the unit on the requested board tile")
				verify()
				var center: Vector2 = ui.action_balls[1].position + ui.action_balls[1].size*ui.action_balls[1].scale*.5
				ui.action_visibility = .5
				verify()
				check(center.is_equal_approx(ui.action_balls[1].position+ui.action_balls[1].size*ui.action_balls[1].scale*.5),"Shrinking keeps group center stable")
				ui.action_visibility = 1.0
		ui.move_actor_to_cell(Vector2i(1,1))
		verify()
		verify_body_wrap()
		verify_adjacent_board_input()
		await verify_arc_pixels()
		await shot("top-%dx%d" % [dimensions.x,dimensions.y])
	await verify_walking_anchor()
	# 在安全区，攻击收起与恢复沿正式处理链。
	ui.move_actor_to_cell(Vector2i(3,3))
	verify()
	var middle: Button = ui.heal_button
	var midpoint := middle.get_global_rect().get_center()
	check(ui._ball_at(midpoint) == ui.action_balls.find(middle),"The heal button below the feet remains clickable")
	ui.begin_attack()
	ui._process(.09)
	check(ui.action_visibility > 0.0 and ui.action_visibility < 1.0,"Attack animates shrinking")
	check(ui.action_arc.visible and ui.action_arc.modulate.a > 0.0 and ui.action_arc.modulate.a < 1.0, "The line fades while the buttons close")
	check(ui._ball_at(middle.position+middle.size*middle.scale*.5) == -1,"Shrinking buttons cannot be clicked during attack")
	ui._process(.10)
	check(not middle.visible and not ui.action_arc.visible,"Attack hides buttons and their line")
	ui.cancel_attack()
	ui._process(.20)
	check(middle.visible and ui.action_arc.visible and ui.action_visibility == 1.0,"Cancel restores the connected buttons")
	verify()
	# 带满血增伤、反向拉动与采集器保护的法杖说明最长，逐格复核窄窗折行。
	ui.set_weapon("weapon_staff")
	ui.roster.records[ui.actor].forge_modifiers = {"slime_pull_skill":true, "pull_instead_of_push":true, "sharp_full_hp_bonus":1, "safe_collector":true}
	ui._refresh_attack_button()
	ui.refresh_attack_range()
	for dimensions in [Vector2i(640,360), Vector2i(800,600), Vector2i(1280,720), Vector2i(2700,1519)]:
		capture.size = dimensions
		for i in range(3): await process_frame
		ui.terrain_panel.hide()
		ui.move_actor_to_cell(Vector2i(7,0))
		ui._layout_action_balls()
		var right_foot: Vector2 = ui._screen_point(ui._unit_foot_position(ui.actor))
		check(absf(ui.action_arc.position.x - right_foot.x) < 1, "The exposed rightmost actor keeps its foot menu at %s" % capture.size)
		ui.move_actor_to_cell(Vector2i(3,3))
		verify()
		verify_body_wrap()
		verify_adjacent_board_input()
		await verify_arc_pixels()
		for _runtime in [true]:
			ui._update_end_turn_button()
			for y in range(8):
				for x in range(8):
					ui.move_actor_to_cell(Vector2i(x, y))
					await verify_info_bounds()
	scene.free()
	capture.free()
	await process_frame
	print("Action UI boundary failures=",failures)
	quit(1 if failures else 0)
