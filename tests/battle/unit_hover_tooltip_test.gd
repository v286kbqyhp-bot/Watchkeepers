extends SceneTree
var failures := 0
var ui
var scene

func _initialize() -> void: run.call_deferred()
func check(ok: bool, text: String) -> void:
	if not ok:
		failures += 1
		push_error(text)
func move_mouse(point: Vector2) -> void:
	Input.warp_mouse(point)
	var event := InputEventMouseMotion.new()
	event.position = point
	event.global_position = point
	Input.parse_input_event(event)
func actor_point() -> Vector2:
	return ui._screen_point(ui.actor.get_ui_head_position()+Vector2(0,16))
func shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var folder := ProjectSettings.globalize_path("res://../docs/art/battle/unit-hover")
	DirAccess.make_dir_recursive_absolute(folder)
	root.get_texture().get_image().save_png(folder.path_join(name+".png"))
func run() -> void:
	root.size = Vector2i(1280,720)
	scene = load("res://battle/battle_scene.tscn").instantiate()
	root.add_child(scene)
	root.grab_focus()
	await create_timer(.4).timeout
	ui = scene.get_node("AttackInteraction")
	ui.panel.hide()
	move_mouse(Vector2(80,80))
	await process_frame
	move_mouse(actor_point())
	await create_timer(.13).timeout
	check(not ui.unit_tooltip.visible, "Brief pass does not show details")
	await create_timer(.24).timeout
	check(ui.unit_tooltip.visible and not ui.selected, "Hover shows details without click or selection")
	check(ui.unit_tooltip.heading.text == "精灵", "Player name")
	check(ui.unit_tooltip.values.size() == 3, "Only name plus three requested rows")
	check(not ui.unit_tooltip.values.has("生命值"), "Health is omitted from tooltip")
	check(ui.unit_tooltip.position.x > actor_point().x, "Tooltip opens to unit right")
	await shot("player")
	ui.actor_health = 2
	ui.moves_left = 0
	await process_frame
	await process_frame
	check(ui.unit_tooltip.values["剩余移动次数"].text == "0 次" and ui.actor_status_row.current_health == 2, "Movement refreshes in tooltip; health remains in overhead bar")
	# 浮框所有控件都忽略鼠标；移到浮框自身即离开单位，不驻留。
	move_mouse(ui.unit_tooltip.get_global_rect().get_center())
	await process_frame
	check(not ui.unit_tooltip.visible, "Moving to tooltip itself hides immediately")
	move_mouse(actor_point())
	await create_timer(.12).timeout
	move_mouse(ui._screen_point(ui.enemy.position+Vector2(0,-9)))
	await create_timer(.22).timeout
	check(not ui.unit_tooltip.visible, "Changing units restarts delay")
	await create_timer(.15).timeout
	check(ui.unit_tooltip.visible and ui.unit_tooltip.heading.text == "地精", "Enemy gets its own detail data")
	check(ui.unit_tooltip.values["移动力"].text == "3", "Enemy movement reads the GM raider trial template")
	await shot("enemy")
	move_mouse(actor_point())
	await create_timer(.35).timeout
	for pressed in [true,false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = actor_point()
		click.pressed = pressed
		Input.parse_input_event(click)
		await process_frame
	check(ui.selected, "Tooltip does not block character selection")
	await create_timer(.3).timeout
	move_mouse(ui.attack_button.get_global_rect().get_center())
	await process_frame
	check(not ui.unit_tooltip.visible, "Action button hover clears unit tooltip")
	ui.deselect_actor()
	for dimensions in [Vector2i(800,600),Vector2i(1600,1000),Vector2i(1280,720)]:
		root.size = dimensions
		await create_timer(.35).timeout
		move_mouse(Vector2(80,80))
		await process_frame
		move_mouse(actor_point())
		await create_timer(.35).timeout
		check(ui.unit_tooltip.visible, "Tooltip works after resize")
		check(Rect2(Vector2.ZERO,Vector2(dimensions)).encloses(ui.unit_tooltip.get_global_rect()), "Tooltip stays inside viewport")
		await shot("size-%d" % dimensions.x)
	ui.move_actor_to_cell(Vector2i(7,0))
	await create_timer(.1).timeout
	move_mouse(actor_point())
	await create_timer(.35).timeout
	check(ui.unit_tooltip.visible and Rect2(Vector2.ZERO,Vector2(root.size)).encloses(ui.unit_tooltip.get_global_rect()), "Screen-edge unit tooltip remains readable")
	ui.get_window().mouse_exited.emit()
	await create_timer(.4).timeout
	check(not ui.unit_tooltip.visible, "Window mouse exit cannot reopen on stale cursor position")
	ui.get_window().mouse_entered.emit()
	# 运动命中跟随视觉角色，不提前移到终点。
	ui.move_actor_to_cell(Vector2i(3,3))
	var start: Vector2i = ui.source_cell
	ui.actor.position = ui.Board.to_world(Vector2(3,4))
	var path: Array[Vector2i] = [start,Vector2i(3,4)]
	ui.actor.walk_along_cells(path)
	check(ui.actor.contains(ui.actor.get_ui_head_position()+Vector2(0,16)), "Moving body hit area tracks rendered position")
	ui._clear_unit_hover()
	check(not ui.unit_tooltip.visible and ui.unit_hover_time == 0, "Window leave resets hover")
	print("Unit hover tooltip failures=",failures)
	quit(failures)
