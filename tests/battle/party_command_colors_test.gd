extends SceneTree
## 第二关编辑器试玩，逐人点选。在原问题的双倍像素窗口检查实际绘制位置及盘面色。
const Editor = preload("res://level_editor/level_editor.tscn")
const SecondLevel = preload("res://levels/first_island/02.tres")
const Book = preload("res://forge/forge_book_skin.gd")
const FieldBadge = preload("res://battle/presentation/field_badge.gd")
var capture := SubViewport.new()
var ui
var failures := 0
var folder := OS.get_environment("PARTY_COMMAND_CAPTURE_DIR")
var motion_folder := OS.get_environment("COMMAND_MOTION_CAPTURE_DIR")
var motion_frame := 0

func _initialize() -> void: run.call_deferred()

func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)

func frames(count: int) -> void:
	for i in count: await process_frame

func move_pointer(point: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	event.global_position = point
	capture.push_input(event, true)

func click(point: Vector2) -> void:
	move_pointer(point)
	for down in [true, false]:
		left_at(point, down)
		await frames(4)

func left_at(point: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = point
	event.global_position = point
	event.pressed = down
	capture.push_input(event, true)

func rendered_face(button: Button) -> Rect2:
	var transform := button.get_global_transform_with_canvas()
	if capture.gui_snap_controls_to_pixels: transform.origin = transform.origin.round()
	return capture.get_final_transform() * (transform * button.face_rect())

func same_color(a: Color, b: Color) -> bool:
	return maxi(absi(a.r8-b.r8), maxi(absi(a.g8-b.g8), absi(a.b8-b.b8))) <= 2

func check_weapon(unit: Node2D, weapon: String, image: Image) -> void:
	check(ui.actor == unit and unit.equipped_weapon == weapon and ui.weapon_id == weapon and ui.attack_button.symbol_id == "weapon_sword", "Every equipped weapon uses the sword command while keeping its own attack")
	check(not ui.info_panel.is_visible_in_tree(), "The ready attack command has no stock preview")
	var glyph := Book.glyph(&"weapon_sword").get_image()
	var rect := rendered_face(ui.attack_button)
	var count := 0
	var matches := 0
	for y in glyph.get_height():
		for x in glyph.get_width():
			var pixel := glyph.get_pixel(x,y)
			if pixel.a < .99: continue
			# 锻造手册的 16×16 武器签在 48×48 按钮中居中放大两倍。
			var texel := Vector2(9 + 2*x, 9 + 2*y) / 48.0
			var rendered := image.get_pixelv(Vector2i(rect.position + rect.size * texel))
			if same_color(rendered, pixel.lightened(0.09)): matches += 1
			count += 1
	check(count > 60 and matches >= count * .90, "Actual GPU pixels reproduce the same forge sword with %s equipped (%s/%s)" % [weapon, matches, count])
	if unit.character_id == "eirvanna" and not folder.is_empty():
		image.get_region(Rect2i(rect.grow(3))).save_png(folder.path_join(weapon + ".png"))

func check_menu(unit: Node2D) -> void:
	await click(ui._screen_point(unit.position))
	await frames(20)
	check(ui.selected and ui.actor == unit, "Clicking the unit selects its commands")
	var role: String = unit.character_id
	check(ui.command_skin.character == role, "The selected character supplies the palette")
	var atlas: Image = ui.attack_button.ATLAS.get_image()
	var renderer := capture.get_final_transform()
	var buttons: Array = [ui.attack_button, ui.heal_button, ui.cancel_button]
	var slot: Rect2 = ui.attack_button.get_global_rect()
	var center := slot.get_center()
	var hovered_pixels := PackedByteArray()
	var idle_pixels := PackedByteArray()
	for offset in [Vector2(2,2), Vector2.ZERO, Vector2(-.27,-.08), Vector2(.29,.14)]:
		var point: Vector2 = center + slot.size * offset
		move_pointer(point)
		await frames(22)
		RenderingServer.force_draw(false)
		var image := capture.get_texture().get_image()
		check(ui.turn_hud.mission_panel.get_theme_stylebox("panel").texture == ui.turn_hud.Field.PAPER, "The mission keeps its paper independently of the selected character")
		for b: Button in buttons:
			var rect := rendered_face(b)
			var sample := Vector2i(rect.position + rect.size * Vector2(.135,.50))
			# 各武器和指令均对照当前图稿同一行的取消钮底盘。
			var row: int = b.TILE if b.gray else 0
			var hovered: bool = b == ui.attack_button and offset != Vector2(2,2)
			var base := atlas.get_pixel(5 * b.TILE + 6, row + 24)
			var tint := base.lightened(.09) if hovered else base
			check(same_color(image.get_pixelv(sample),tint), "All roles use one face and hover state: " + role)
			var edge := atlas.get_pixel(5 * b.TILE + 44, row + 24)
			if hovered: edge = edge.lightened(.09)
			for angle in 16:
				var direction := Vector2.from_angle(angle * TAU / 16.0)
				var on_rim := Vector2i(rect.get_center() + direction * rect.size.x * (21.0 / 48.0))
				check(same_color(image.get_pixelv(on_rim),edge), "Circular rim at angle %d on %s, %s" % [angle, b.symbol_id, role])
		var physical := renderer * slot
		var center_patch := Rect2i(physical.grow(-physical.size.x * .24))
		var pixels := image.get_region(center_patch).get_data()
		if offset == Vector2(2,2): idle_pixels = pixels
		else:
			check(ui._ball_at(point) == 0 and not ui.info_panel.visible, "The hovered icon and its hit area agree")
			check(slot == ui.attack_button.get_global_rect() and ui.attack_button.face_rect().get_center().is_equal_approx(ui.attack_button.size * .5), "Hover stays centered on the original fixed hit area")
			if hovered_pixels.is_empty():
				hovered_pixels = pixels
				check(pixels != idle_pixels, "Hover actually changes the rendered pixels")
			else: check(pixels == hovered_pixels, "Moving across one hovered button does not restart the pop or displace its glyph at 2×")
		if offset == Vector2.ZERO:
			check_weapon(unit, ui.roster.records[unit].weapon, image)
		if not folder.is_empty() and offset == Vector2.ZERO:
			image.save_png(folder.path_join(role + "-battle.png"))
			var group := Rect2()
			for b: Button in buttons:
				group = group.merge(renderer * b.get_global_rect()) if group.has_area() else renderer * b.get_global_rect()
			var crop := Rect2i(group.grow(20))
			var bottom := crop.end.y
			var head: Vector2 = renderer * ui._screen_point(unit.get_ui_head_position())
			crop.position.y = mini(bottom - 300, floori(head.y) - 20)
			crop.size.y = bottom - crop.position.y
			image.get_region(crop).save_png(folder.path_join(role + "-commands.png"))
	check(ui.heal_button.gray, "Full health dims the cross on the same color face")
	var before: Rect2i = ui.heal_button.atlas_region()
	var muted := atlas.get_pixelv(before.get_center())
	check(muted.r == muted.g and muted.g == muted.b, "Full-health heal shows a gray foreground")
	ui.roster.edit(unit, "health", ui.roster.records[unit].max_health - 1)
	check(not ui.heal_button.gray and atlas.get_pixelv(ui.heal_button.atlas_region().get_center()) == Color("#38eb70"), "An injured character sees the original green plus")
	ui.roster.edit(unit, "health", ui.roster.records[unit].max_health)
	check(ui.end_turn_button is FieldBadge, "The phase control uses the new seal independently of party discs")
	check(ui.info_panel.get_theme_stylebox("panel") is StyleBoxEmpty, "The inline description has no filled backdrop")

func record_motion(count: int, crop: Rect2i) -> void:
	for i in count:
		await process_frame
		if not motion_folder.is_empty() and motion_frame % 2 == 0:
			RenderingServer.force_draw(false)
			var frame := capture.get_texture().get_image().get_region(crop)
			frame.save_png(motion_folder.path_join("%03d.png" % motion_frame))
		motion_frame += 1

func press_sequence() -> void:
	var ball: Button = ui.attack_button
	var slot := ball.get_global_rect()
	var center := slot.get_center()
	var other: Vector2 = ui.cancel_button.get_global_rect().get_center()
	var away := center + Vector2(0, slot.size.y * 2)
	# 先测试从攻击拖到取消松开；不能误执行任一，也不能让棋盘收到一次点击。
	left_at(center, true)
	move_pointer(other)
	await frames(4)
	left_at(other, false)
	check(ui.selected and not ui.targeting and not ui.combat.has_acted_this_round(ui.actor), "Dragging from attack to cancel executes neither command")
	var renderer := capture.get_final_transform()
	var group: Rect2 = slot.merge(ui.cancel_button.get_global_rect()).merge(ui.heal_button.get_global_rect())
	group = group.expand(ui._screen_point(ui.actor.get_ui_head_position()))
	var crop := Rect2i((renderer * group).grow(20))
	move_pointer(away)
	await frames(20)
	await record_motion(18, crop)
	move_pointer(center)
	await record_motion(4, crop)
	var peak: float = ball.face_rect().size.x
	await record_motion(32, crop)
	check(DisplayServer.accessibility_should_reduce_animation() or peak > ball.face_rect().size.x, "Hover briefly grows beyond its settled scale")
	left_at(center, true)
	await record_motion(46, crop)
	check(not ui.targeting and ball.feedback == ball.Feedback.HELD and slot == ball.get_global_rect(), "Holding keeps the original circle armed with no action")
	check(ball.face_rect().get_center().y > ball.size.y * .5 and ball.face_rect().size.x < ball.size.x, "The held surface is visibly depressed")
	RenderingServer.force_draw(false)
	var box := rendered_face(ball)
	var held_pixel := capture.get_texture().get_image().get_pixelv(Vector2i(box.position + box.size * Vector2(.18,.5)))
	var held_source: Image = ball.ATLAS.get_image()
	check(same_color(held_pixel, held_source.get_pixel(5 * ball.TILE + 8, 2 * ball.TILE + 24)), "The held disc renders the shared recessed face")
	left_at(center, false)
	check(ui.targeting and ui._ball_at(center) < 0, "Release over the original attack immediately enters aiming")
	await record_motion(3, crop)
	check(ball.visible and ball.feedback == ball.Feedback.REST and ball.face_rect().get_center().y < ball.size.y * .5 + 2.0, "The released surface rises while the command closes")
	await record_motion(29, crop)
	check(not ball.visible, "The visual release finishes with the menu closed")
	ui.cancel_attack()
	await frames(20)
	move_pointer(other)
	left_at(other, true)
	await frames(12)
	check(ui.selected and ui.cancel_button.feedback == ball.Feedback.HELD, "Holding Cancel depresses the face and keeps the actor selected")
	left_at(other, false)
	check(not ui.selected and ui._ball_at(other) < 0, "Releasing Cancel deselects immediately")
	await create_timer(ui.ACTION_HIDE_SECONDS + ball.RELEASE_RISE_SECONDS + .05).timeout
	check(not ui.action_arc.visible and not ui.cancel_button.visible, "Cancel closes after the release animation")

func deploy(editor: Control) -> void:
	editor.playtest()
	await frames(4)
	ui = editor.playtest_scene.get_node("AttackInteraction")
	ui.goblin_phase.rng.seed = 5032
	for cell in [Vector2i(2,1), Vector2i(1,3), Vector2i(3,5)]:
		check(ui.deployment.place(cell), "The party deploys into the second mission")
	await ui.deployment.finish()

func run() -> void:
	if not folder.is_empty(): DirAccess.make_dir_recursive_absolute(folder)
	if not motion_folder.is_empty(): DirAccess.make_dir_recursive_absolute(motion_folder)
	root.size = Vector2i(1000,600)
	capture.size = Vector2i(2725,1533)
	capture.size_2d_override = Vector2i(1362,766)
	capture.size_2d_override_stretch = true
	capture.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(capture)
	capture.notify_mouse_entered()
	var editor := Editor.instantiate()
	editor.level = SecondLevel.duplicate(true)
	editor.level.level_id = "command_colors" # 三人同时部署，独立验收指令盘。
	capture.add_child(editor)
	await frames(6)
	await deploy(editor)
	for unit in ui.deployment.units:
		await check_menu(unit)
		if unit.character_id == "elf": await press_sequence()
	await check_menu(ui.deployment.units[0])
	# 依次在编辑器的武器选单给同一人换装，再从草稿进入下一次试玩。
	var form = editor.editor_panel
	for weapon in ["weapon_sword", "weapon_bow", "weapon_hammer"]:
		editor.stop_playtest()
		form.inspect_party("eirvanna")
		var index: int = editor.interaction.WeaponTargeting.IDS.find(weapon)
		form.weapon_picker.select(index)
		form.weapon_picker.item_selected.emit(index)
		await deploy(editor)
		var unit: Node2D = ui.deployment.units[0]
		await click(ui._screen_point(unit.position))
		await frames(20)
		move_pointer(ui.attack_button.get_global_rect().get_center())
		await frames(22)
		RenderingServer.force_draw(false)
		check(ui.command_skin.character == "eirvanna", "Changing weapons retains the silver character palette")
		check_weapon(unit, weapon, capture.get_texture().get_image())
	print("Party command colors failures=", failures)
	quit(1 if failures else 0)
