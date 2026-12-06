extends SceneTree
## 隔离渲染视口接收真实鼠标、按键事件，核对正式 HUD 的像素与游戏状态。
const Editor = preload("res://level_editor/level_editor.tscn")
const Level = preload("res://levels/level_data.gd")
const Board = preload("res://battle/board/board_state.gd")
const Digits = preload("res://battle/presentation/pixel_digits.gd")
const FIRST_HERO := Vector2i(1, 2)
const SECOND_HERO := Vector2i(1, 5)
const FIRST_MOVE := Vector2i(0, 2)
const SECOND_MOVE := Vector2i(0, 5)
const ENEMIES := [Vector2i(3, 2), Vector2i(2, 4), Vector2i(5, 3)]
var viewport := SubViewport.new()
var editor
var ui
var failures := 0
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func settle(frames := 5) -> void:
	for i in frames: await process_frame

func hover(point: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	event.global_position = point
	viewport.push_input(event, true)

func click(point: Vector2) -> void:
	hover(point)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.global_position = point
		event.pressed = down
		viewport.push_input(event, true)
		await settle()

func tap_key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		viewport.push_input(event, true)

func click_cell(cell: Vector2i) -> void:
	var occupant: Node2D = ui.roster.unit_at(cell)
	for offset in [Vector2.ZERO, Vector2(0, 5), Vector2(-8, 2), Vector2(8, 2)]:
		var point: Vector2 = ui._screen_point(Board.to_world(cell) + offset)
		var picked: Node2D = ui.roster.pick(ui._world_point(point))
		if ui._ball_at(point) < 0 and (picked == null or picked == occupant):
			await click(point)
			return
	check(false, "No exposed click point at %s" % cell)

func rendered(name: String) -> Image:
	await settle(2)
	RenderingServer.force_draw(false)
	var image := viewport.get_texture().get_image()
	var folder := OS.get_environment("BATTLE_TURN_HUD_CAPTURE_DIR")
	if not folder.is_empty() and not name.is_empty():
		DirAccess.make_dir_recursive_absolute(folder)
		check(image.save_png(folder.path_join(name + ".png")) == OK, "Save " + name)
	return image

func freeze_board_for_pixel_check() -> void:
	RenderingServer.force_draw(false)
	var board: Image = ui.host.view.get_texture().get_image()
	var colors := {}
	for y in range(0, board.get_height(), 16):
		for x in range(0, board.get_width(), 16):
			colors[board.get_pixel(x, y).to_rgba32()] = true
	check(colors.size() > 32, "The pixel comparison uses a rendered battlefield")
	ui.host.display.texture = ImageTexture.create_from_image(board)
	ui.set_process(false) # 把数字下方的敌方预告也定在同一帧。

func resume_board() -> void:
	ui.host.display.texture = ui.host.view.get_texture()
	ui.set_process(true)

func check_digits(entry: Dictionary, before: Image, shown: Image, after: Image) -> void:
	var marked := 0
	var appeared := 0
	var disappeared := 0
	var step: int = entry.pixel_size
	var glyph: Array = Digits.GLYPHS[entry.text]
	var area := Rect2i(Vector2i(entry.position), Vector2i(Digits.measure(entry.text, step))).grow(step)
	var expected := before.get_region(area)
	for y in Digits.HEIGHT:
		for x in Digits.WIDTH:
			var bit := 1 << (Digits.WIDTH - 1 - x)
			if not (glyph[y] & bit): continue
			var corner := Vector2i(entry.position) + Vector2i(x, y) * step
			expected.blit_rect(shown, Rect2i(corner, Vector2i.ONE * step), corner - area.position)
			var p := corner + Vector2i.ONE * floori(step / 2.0)
			marked += 1
			if order_red(shown.get_pixelv(p)):
				if not order_red(before.get_pixelv(p)): appeared += 1
				if not order_red(after.get_pixelv(p)): disappeared += 1
	check(appeared >= marked * .8 and disappeared >= marked * .8, "Red GPU glyph %s appears on hover and clears at %s (%d/%d/%d)" % [entry.text, viewport.size, appeared, disappeared, marked])
	check(shown.get_region(area).get_data() == expected.get_data(), "Glyph %s changes no pixels outside its strokes" % entry.text)

func order_red(color: Color) -> bool:
	return color.r > .85 and color.g < .18 and color.b < .20

func glyph_center(entry: Dictionary) -> Vector2:
	return entry.position + Digits.measure(entry.text, entry.pixel_size) * .5

func verify_hover() -> void:
	var phase = ui.goblin_phase
	await phase.plan()
	var ordered: Array = phase.attack_order()
	check(ordered.size() == 3, "Three same-template enemies actually commit attacks")
	var hud = ui.turn_hud
	for dimensions in [Vector2i(1280, 720), Vector2i(800, 600)]:
		viewport.size = dimensions
		for _runtime in [true]:
			await settle()
			var bounds := Rect2(Vector2.ZERO, Vector2(viewport.size))
			for control in [hud, ui.undo_move_button, ui.end_turn_button]:
				var rect: Rect2 = control.get_global_rect()
				check(bounds.encloses(rect), "Battle HUD stays within viewport")
			hover(hud.order_label.get_global_rect().get_center())
			check(hud.order_hovered and ui.attack_order_numbers().size() == ordered.size(), "Actual hover reaches the attack order beside GM")
			if dimensions.x == 800:
				await rendered("battle-800")
			await click(hud.order_label.get_global_rect().get_center())
			hover(hud.round_label.get_global_rect().get_center())
			check(not hud.order_hovered and ui.attack_order_numbers().is_empty(), "A click does not pin order, and mouse exit clears it immediately")
		# 固定世界底图，用同一帧逐像素比对字内空隙和字外轮廓。
		freeze_board_for_pixel_check()
		var before := await rendered("off-%d" % dimensions.x)
		hover(hud.order_label.get_global_rect().get_center())
		var numbers: Array = ui.attack_order_numbers()
		var shown := await rendered("on-%d" % dimensions.x)
		hover(hud.round_label.get_global_rect().get_center())
		var after := await rendered("exit-%d" % dimensions.x)
		resume_board()
		for index in numbers.size():
			var entry: Dictionary = numbers[index]
			var center := glyph_center(entry)
			var scale_factor: float = ui.host.display.size.x / ui.host.view.size.x
			check(entry.unit == ordered[index] and entry.text == str(index + 1), "Printed number matches the instance at that position in the attack queue")
			check(entry.unit.contains(ui._world_point(center)) and entry.position.y > ui.roster.records[entry.unit].row.position.y, "Glyph center hits the visible body below its health bar")
			check(Digits.HEIGHT * entry.pixel_size == 14 * scale_factor, "Number is 14 pixels tall at native scale in %s" % dimensions)
			check_digits(entry, before, shown, after)
	hover(hud.order_label.get_global_rect().get_center())
	if ordered.size() == 3:
		var first: Node2D = ordered[0]
		var hiding: Node2D = ordered[1]
		ui.host.view.get_child(0).state.set_cell(Board.from_world(first.position), {"surface":"sand", "sand_dust":true})
		var remaining: Array = ui.attack_order_numbers()
		check(remaining.size() == 2 and remaining[0].unit == hiding and remaining[0].text == "1", "A cancelled attack disappears and the next actor becomes #1")
		hiding.anim_state = "emerging"
		ui.update_status_icons()
		check(not ui.roster.records[hiding].row.visible and ui.attack_order_numbers().size() == 1, "No head UI or number appears on an emerging unit")
		hiding.anim_state = "idle"
		hiding.hide()
		ui.update_status_icons()
		check(not ui.roster.records[hiding].row.visible and ui.attack_order_numbers().size() == 1, "Hidden units also hide both overlays")
		hiding.show()
		ui.update_status_icons()
		check(ui.roster.records[hiding].row.visible, "The health bar returns when the unit is visible")
	hover(Vector2.ZERO)

func verify_enemy_bodies(level: Level) -> void:
	var mixed: Level = level.duplicate(true)
	mixed.units[3].template = "goblin_archer"
	mixed.units[4].template = "dragon"
	var battle = load("res://battle/battle_scene.tscn").instantiate()
	battle.level = mixed
	viewport.add_child(battle)
	await settle()
	ui = battle.get_node("AttackInteraction")
	ui.goblin_phase.rng.seed = 421
	await ui.goblin_phase.plan()
	await settle(2)
	var hud = ui.turn_hud
	freeze_board_for_pixel_check()
	hover(hud.round_label.get_global_rect().get_center())
	var before := await rendered("order-enemy-bodies-off")
	hover(hud.order_panel.get_global_rect().get_center())
	if hud._drop and hud._drop.is_running(): await hud._drop.finished
	var entries: Array = ui.attack_order_numbers()
	check(entries.size() == 3, "Raider, archer and dragon each have a committed attack")
	var shown := await rendered("")
	hover(hud.round_label.get_global_rect().get_center())
	var after := await rendered("order-enemy-bodies-exit")
	resume_board()
	hover(hud.order_panel.get_global_rect().get_center())
	if not OS.get_environment("BATTLE_TURN_HUD_CAPTURE_DIR").is_empty():
		if hud._drop and hud._drop.is_running(): await hud._drop.finished
		await rendered("order-enemy-bodies")
	for entry in entries:
		check_digits(entry, before, shown, after)
		var expected_height := 21.0 if entry.unit.character_id == "dragon" else 17.0
		var height: float = entry.unit.global_position.y - ui._world_point(glyph_center(entry)).y
		check(absf(height - expected_height) < .5, "Printed %s sits at the lower body anchor" % entry.text)
	var centers := {}
	for entry in entries: centers[entry.unit] = glyph_center(entry)
	for facing in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		for entry in entries: entry.unit.set_facing_dir(facing)
		for entry in ui.attack_order_numbers():
			var unit: Node2D = entry.unit
			var center: Vector2 = ui._world_point(glyph_center(entry))
			check(glyph_center(entry) == centers[unit], "Turning leaves the number fixed on its tile")
			var previous: int = unit.sprite.frame
			var opaque := true
			for frame in unit.clips[unit.clip_name].frames.size():
				unit.sprite.frame = frame
				opaque = opaque and unit.contains(center)
			unit.sprite.frame = previous
			check(opaque, "%s facing %s keeps the number on opaque body pixels throughout idle" % [unit.character_id, facing])
	if not entries.is_empty():
		var unit: Node2D = entries[0].unit
		var old := unit.position
		var origin := glyph_center(ui.attack_order_numbers()[0])
		unit.position = Board.to_world(Board.from_world(old) + Vector2i.RIGHT)
		unit.slide_from(old)
		var total_motion: Vector2 = ui._screen_point(unit.position) - ui._screen_point(old)
		var fixed := glyph_center(ui.attack_order_numbers()[0])
		check(fixed.distance_to(origin + total_motion) < 1.0, "A displaced unit's number uses its occupied tile")
		unit._process(unit.PUSH_SECONDS * .5)
		check(glyph_center(ui.attack_order_numbers()[0]) == fixed, "The slide animation leaves the tile number still")
	battle.free()

func verify_blocked_undo(reason: String) -> void:
	var history: Array = ui.action_history.duplicate(true)
	await settle()
	check(ui.undo_move_button.disabled and not ui.can_undo_last_action(), reason + " disables the button")
	await click(ui.undo_move_button.get_global_rect().get_center())
	tap_key(KEY_Z)
	ui.undo_last_action()
	check(ui.source_cell == FIRST_MOVE and ui.moves_left == 0 and ui.action_history == history, reason + " protects button, keyboard and programmatic undo")

func verify_undo() -> void:
	viewport.size = Vector2i(1280, 720)
	await settle()
	var phase = ui.goblin_phase
	var state = ui.host.view.get_child(0).state
	await click_cell(FIRST_HERO)
	check(ui.selected and ui.undo_move_button.disabled, "Selecting a player without history does not enable undo")
	var untouched: int = ui.turn_reminder._key.size()
	check(untouched > 0 and ui.end_turn_button.symbol == ui.FieldBadge.PENDING, "Untouched party members set the seal and populate its roster")
	check(not ui.turn_reminder.is_visible_in_tree(), "The exclamation leaves the battlefield clear while the pointer is on the hero")
	hover(ui.end_turn_button.get_global_rect().get_center())
	await settle()
	check(ui.turn_reminder.is_visible_in_tree() and ui.turn_reminder._names.get_child_count() == untouched + 1, "Hovering the pending button alone opens exactly the untouched party")
	hover(ui.turn_reminder.get_global_rect().get_center())
	await settle()
	check(not ui.turn_reminder.is_visible_in_tree(), "Leaving the exclamation for its own list closes the popover")
	Engine.time_scale = .1
	await click_cell(FIRST_MOVE)
	check(ui.source_cell == FIRST_MOVE and ui.actor.anim_state == "walk" and ui.can_undo_last_action(), "First movement immediately records the selected player's step")
	check(ui.turn_reminder._key.size() == untouched-1, "A committed walk removes only that unit from the reminder")
	tap_key(KEY_Z)
	check(ui.source_cell == FIRST_HERO and ui.actor.anim_state == "idle" and ui.moves_left == 1, "Z still cancels the selected player's committed walk in progress")
	await settle(2)
	check(ui.turn_reminder._key.size() == untouched, "Undo restores the unit to the untouched roster")
	Engine.time_scale = 10
	await click_cell(FIRST_MOVE)
	await click_cell(SECOND_HERO)
	check(ui.source_cell == SECOND_HERO and not ui.undo_move_button.disabled, "Team undo stays available after selecting another player")
	await click_cell(SECOND_MOVE)
	hover(ui.end_turn_button.get_global_rect().get_center())
	await settle()
	check(ui.end_turn_button.symbol == ui.FieldBadge.ADVANCE and not ui.turn_reminder.is_visible_in_tree(), "After both players move the normal advance button has no pending popup")
	await click(ui.undo_move_button.get_global_rect().get_center())
	check(ui.source_cell == SECOND_HERO and ui.moves_left == 1 and ui.roster.unit_at(FIRST_MOVE) != null, "The button undoes only the selected second player")
	await click_cell(FIRST_MOVE)
	check(ui.can_undo_last_action() and ui.moves_left == 0, "Reselecting the first player restores their own history")
	ui.deselect_actor()
	tap_key(KEY_Z)
	check(not ui.selected and ui.roster.unit_at(FIRST_HERO) != null and ui.moves_left == 1, "Z undoes the previous player's move without a selection")
	await click_cell(FIRST_HERO)
	await click_cell(FIRST_MOVE)
	ui.deselect_actor()
	await click_cell(FIRST_MOVE)
	ui.input_suspended = true
	await verify_blocked_undo("Editor suspension")
	ui.input_suspended = false
	ui.combat.busy = true
	await verify_blocked_undo("Attack animation")
	ui.combat.busy = false
	phase.advancing = true
	await verify_blocked_undo("Turn transition")
	phase.advancing = false
	phase.phase = "round_complete"
	await verify_blocked_undo("Finished player turn")
	phase.phase = "telegraph"
	state.set_cell(FIRST_HERO, {"obstacle":"rock"})
	await verify_blocked_undo("Blocked origin terrain")
	state.set_cell(FIRST_HERO, {"surface":"plain", "obstacle":""})
	var blocker: Node2D = ui.roster.place("druid", FIRST_HERO)
	await verify_blocked_undo("Occupied origin")
	ui.roster.remove(blocker, false)
	tap_key(KEY_Z)
	ui.undo_last_action()
	check(ui.source_cell == FIRST_HERO and ui.moves_left == 1 and ui.action_history.is_empty(), "Z restores the original cell and one move exactly once")
	await click_cell(FIRST_MOVE)
	while ui.actor.anim_state == "walk": await process_frame
	hover(ui.turn_hud.order_label.get_global_rect().get_center())
	var stages := {}
	phase.changed.connect(func():
		if phase.phase in ["resolving", "round_complete", "planning"]:
			stages[phase.phase] = ui.attack_order_numbers().is_empty()
	)
	await phase.end_turn()
	check(stages.get("resolving", false) and stages.get("round_complete", false) and stages.get("planning", false), "Holding hover through a turn clears prior-order numbers")
	check(ui.turn_hud.round_label.text == "回合 2/4" and ui.action_history.is_empty(), "The level displays round two of four and clears stale move history")
	await click_cell(FIRST_MOVE)
	check(ui.undo_move_button.disabled and ui.moves_left == 1, "Last round's move cannot be undone")

func run() -> void:
	Engine.time_scale = 10
	viewport.size = Vector2i(1280, 720)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var level := Level.new()
	level.units.assign([{"template":"elf","cell":FIRST_HERO,"health":12,"max_health":12}, {"template":"druid","cell":SECOND_HERO,"health":12,"max_health":12}])
	for cell in ENEMIES:
		level.units.append({"template":"goblin_raider","cell":cell,"movement_power":0})
	level.cells = {Vector2i(3,3):{"collector":true},Vector2i(3,4):{"collector":true},Vector2i(5,4):{"collector":true}, Vector2i(0,0):{"collector":true}, Vector2i(1,0):{"obstacle":"rock"}, Vector2i(0,1):{"obstacle":"rock"}}
	editor = load("res://battle/battle_scene.tscn").instantiate()
	editor.level = level
	viewport.add_child(editor)
	await settle()
	ui = editor.get_node("AttackInteraction")
	check(ui.turn_hud.round_label.text == "回合 0/4" and ui.turn_hud.order_label.text == "攻击顺序" and ui.undo_move_button.text.ends_with("Z") and ui.restart_button.text.ends_with("R"), "Pre-battle progress and controls show both working shortcuts")
	await verify_hover()
	await verify_undo()
	var old_world: int = ui.host.view.get_instance_id()
	tap_key(KEY_R)
	await settle()
	ui = editor.get_node("AttackInteraction")
	check(ui.host.view.get_instance_id() != old_world and ui.goblin_phase.round_index == 0 and ui.roster.unit_at(FIRST_HERO) != null, "Standalone R restores this level's initial roster and round")
	editor.free()
	editor = Editor.instantiate()
	editor.level = level
	viewport.add_child(editor)
	await settle()
	editor.editor_panel.set_editing(true)
	await settle()
	await click(editor.playtest_button.get_global_rect().get_center())
	await settle()
	check(is_instance_valid(editor.playtest_scene), "The actual GM play button enters the preview from edit mode")
	if not is_instance_valid(editor.playtest_scene):
		quit(1)
		return
	ui = editor.playtest_scene.get_node("AttackInteraction")
	check(ui.is_deploying() and ui.turn_hud.round_label.text == "回合 0/4" and ui.undo_move_button.disabled, "Four-turn preview displays the total during deployment")
	var draft_cells: Dictionary = editor.capture_level().cells.duplicate(true)
	check(ui.deployment.place(FIRST_HERO), "Place a player before resetting the editor preview")
	ui.combat._hurt_terrain(Vector2i(3,3), 1, ui.host.view.get_child(0).state)
	await click(ui.restart_button.get_global_rect().get_center())
	ui = editor.playtest_scene.get_node("AttackInteraction")
	check(ui.is_deploying() and not ui.roster.records[ui.deployment.units[0]].deployed and ui.host.view.get_child(0).state.terrain_kind(Vector2i(3,3)) == "collector", "Clicking reset restores the same editor level and unplaces the party")
	check(editor.capture_level().cells == draft_cells and editor.return_to_editor_button == ui._return_button, "Reset leaves the draft and return-to-editor wiring intact")
	for dimensions in [Vector2i(800, 600), Vector2i(1280, 720)]:
		viewport.size = dimensions
		await settle()
		var bounds := Rect2(Vector2.ZERO, Vector2(viewport.size))
		var rects := [ui.undo_move_button.get_global_rect(), editor.return_to_editor_button.get_global_rect(), ui.end_turn_button.get_global_rect()]
		check(bounds.encloses(rects[0]) and bounds.encloses(rects[2]) and not rects[0].intersects(rects[1]) and not rects[1].intersects(rects[2]), "Return, undo and end-turn buttons fit independently at %s" % dimensions)
	ui.deployment.place(FIRST_HERO)
	ui.deployment.place(SECOND_HERO)
	for round_index in range(1, 5):
		await click(ui.end_turn_button.get_global_rect().get_center())
		var deadline := Time.get_ticks_msec() + 20000
		while (ui.goblin_phase.busy or ui.goblin_phase.advancing) and Time.get_ticks_msec() < deadline: await process_frame
		check(ui.goblin_phase.round_index == round_index and ui.turn_hud.round_label.text == "回合 %d/4" % round_index, "Preview round %d matches the game state" % round_index)
	editor.free()
	await verify_enemy_bodies(level)
	print("Battle turn HUD checks=", checks, " failures=", failures)
	quit(1 if failures else 0)
