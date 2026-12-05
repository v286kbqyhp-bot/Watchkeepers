extends SceneTree
## Real-window title, settings, checkpoint and exit test. All writes use a private test directory.

const Game := preload("res://title/title_screen.gd")
const Save := preload("res://title/camp_checkpoint.gd")
const Poster := preload("res://title/opening_poster.gd")
var game: Game
var checks := 0
var failures := 0
var scratch := OS.get_temp_dir().path_join("watchkeepers-title-%d" % OS.get_process_id())
var capture_dir := OS.get_environment("TITLE_CAPTURE_DIR")


func _initialize() -> void:
	run.call_deferred()


func check(value: bool, description: String) -> bool:
	checks += 1
	if not value:
		failures += 1
		push_error(description)
	return value


func frames(count := 4) -> void:
	for i in count: await process_frame


func boot() -> void:
	var main: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene"))
	game = main.instantiate() as Game
	game.checkpoint_path = scratch.path_join("camp.save")
	game.preferences_path = scratch.path_join("display.cfg")
	root.add_child(game)
	await frames()


func hover(at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	root.push_input(motion, true)
	await frames(2)


func click(at: Vector2, after_release := 5) -> void:
	await hover(at)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.global_position = at
		event.pressed = down
		root.push_input(event, true)
		await frames(5 if down else after_release)


func key(code: Key, popup: PopupMenu = null) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		if popup == null:
			root.push_input(event, true)
		else:
			# PopupMenu processes keys in Window's input callback, before Viewport.push_input.
			event.window_id = root.get_window_id() if popup.is_embedded() else popup.get_window_id()
			Input.parse_input_event(event)
			Input.flush_buffered_events()
		await frames(2)


func pick(button: OptionButton, index: int) -> void:
	await click(button.get_global_rect().get_center())
	var popup := button.get_popup()
	if not check(popup.visible, button.name + " opens its actual list"): return
	popup.set_focused_item(index)
	await key(KEY_ENTER, popup)
	await frames(5)
	check(button.selected == index and not popup.visible, "%s selects %d (actual %d)" % [button.name, index, button.selected])


func wait_for_native_window(mode: Window.Mode, extent := Vector2i.ZERO) -> void:
	# The macOS Spaces animation uses wall time even when Godot runs at --fixed-fps.
	var since := Time.get_ticks_msec()
	var stable := since
	while Time.get_ticks_msec() - since < 3500:
		await process_frame
		if root.mode != mode or (extent != Vector2i.ZERO and root.size != extent):
			stable = Time.get_ticks_msec()
		elif Time.get_ticks_msec() - stable >= 700:
			return


func shot(filename: String) -> void:
	if capture_dir.is_empty(): return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	check(image != null and image.save_png(capture_dir.path_join(filename)) == OK, "Save " + filename)


func check_cover_music() -> void:
	var music := game._cover_music
	var stream := music.stream as AudioStreamOggVorbis
	if not check(stream != null and stream.loop and music.playing, "Title starts its looping Ogg track"): return
	var duration := stream.get_length()
	music.seek(duration - 0.25)
	var reached_tail := false
	var wrapped := false
	var deadline := Time.get_ticks_msec() + 2000
	while not wrapped and Time.get_ticks_msec() < deadline:
		await process_frame
		var position := music.get_playback_position()
		reached_tail = reached_tail or position >= duration - 0.35
		wrapped = reached_tail and position < 1.0 and music.playing
	check(wrapped, "Title music plays across the end of the original recording")


func check_cover() -> void:
	var menu := game.title_menu
	var quit_caption: Label = menu.quit_game.get_content_root().get_node("Caption")
	check(quit_caption.text == "退出" and menu.quit_game.accessibility_name == "退出", "Quit has the Chinese caption and accessible name")
	var poster := menu.poster
	for extent: Vector2i in [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(800, 600), Vector2i(640, 360)]:
		root.size = extent
		await frames(6)
		var bounds := root.get_visible_rect()
		var title := poster.wordmark.global_transform * poster.wordmark.get_rect()
		var controls := menu.commands.get_global_rect()
		check(bounds.encloses(title) and bounds.encloses(controls), "Title and menu fit " + str(extent))
		check(not title.intersects(controls), "Title and menu have independent space " + str(extent))
		check(controls.get_center().distance_to(bounds.get_center()) <= 1.5, "Menu is centered " + str(extent))
		check(not game.camp_world.is_visible_in_tree() and not game.is_processing(), "Poster covers the camp and pauses its clock")
		for button in [menu.new_game, menu.resume_game, menu.options, menu.quit_game]:
			check(button.is_visible_in_tree() and bounds.encloses(button.get_global_rect()), "Button fits " + str(extent))
		check(not game.wallet.is_visible_in_tree() and not game.deploy_btn.is_visible_in_tree(), "Camp HUD is hidden")
		if extent == Vector2i(960, 540):
			menu.new_game.grab_focus()
			await frames(2)
			await match_approved_cover()
		if extent == Vector2i(1280, 720): await shot("cover.png")
		if extent == Vector2i(800, 600): await shot("cover-800x600.png")
	await click(Vector2(64, 85))
	await click(Vector2(315, 332))
	await hover(menu.quit_game.get_global_rect().get_center())
	check(menu.quit_game.has_focus() and poster.menu_ink.region_rect.position == Vector2(336, 0), "Pointer hover alone moves the two bars to Quit")
	await click(menu.resume_game.get_global_rect().get_center())
	check(menu.visible and game.current_modal_id == "" and game.active_subscene == null, "No input reaches the camp or empty save")
	check(menu.resume_game.disabled and not FileAccess.file_exists(game.checkpoint_path), "Title alone creates no checkpoint")


func match_approved_cover() -> void:
	var source := ProjectSettings.globalize_path("res://../docs/art/title-screen/paper-menu/watchkeepers-centered-pixel-focus.png")
	var approved := Image.load_from_file(source)
	approved.resize(960, 540, Image.INTERPOLATE_NEAREST)
	await RenderingServer.frame_post_draw
	var rendered := root.get_texture().get_image()
	if not check(rendered.get_size() == approved.get_size(), "One-to-one poster readback"): return
	var mismatches := 0
	for y in approved.get_height():
		for x in approved.get_width():
			var delta := rendered.get_pixel(x, y) - approved.get_pixel(x, y)
			if maxf(absf(delta.r), maxf(absf(delta.g), absf(delta.b))) > 2.1 / 255.0: mismatches += 1
	check(mismatches == 0, "Approved cover including both focus bars (different pixels: %d)" % mismatches)


func check_settings() -> void:
	var menu := game.title_menu
	root.size = Vector2i(1280, 720)
	await frames()
	menu.new_game.grab_focus()
	await key(KEY_DOWN)
	check(menu.options.has_focus(), "Keyboard skips unavailable Continue")
	check(menu.poster.menu_ink.region_rect.position == Vector2(224, 0), "Focus selects the option's ink plate")
	await key(KEY_ENTER)
	check(menu.settings.visible and menu.mode.has_focus(), "Keyboard opens the settings")
	check(not menu.poster.menu_ink.visible, "Opening options clears the printed commands")
	await shot("options.png")
	var target := Vector2i(800, 600)
	var size_index := -1
	for i in menu.window_sizes.item_count:
		if menu.window_sizes.get_item_metadata(i) == target: size_index = i
	if check(size_index >= 0, "800 × 600 is available"):
		await pick(menu.window_sizes, size_index)
		check(root.size == target, "Resolution changes the game window")
	await pick(menu.mode, 1)
	await wait_for_native_window(Window.MODE_FULLSCREEN)
	check(root.mode == Window.MODE_FULLSCREEN and menu.window_sizes.disabled, "Fullscreen activates and locks window-size picker")
	await pick(menu.mode, 0)
	await wait_for_native_window(Window.MODE_WINDOWED, target)
	check(root.mode == Window.MODE_WINDOWED and root.size == target, "Windowed mode restores the selected size (actual %s, remembered %s)" % [root.size, menu.settings._windowed_size])
	await key(KEY_ESCAPE)
	check(menu.commands.visible and menu.options.has_focus(), "Esc restores the menu and its focus")
	game.free()
	root.size = Vector2i(1280, 720)
	await boot()
	check(root.size == target, "A fresh launch reads the saved display settings")
	root.size = Vector2i(1280, 720)
	await frames()


func read_opening(poster: Poster) -> void:
	if not check(poster.phase != Poster.Phase.COVER, "A real New Game click starts the prologue"): return
	check(not game._cover_music.playing, "Title music stops when the prologue starts")
	check(not game.ui_stage.visible and not game.camp_world.visible, "Camp stays hidden during both pages")
	var sequence = poster.sequence
	var deadline := Time.get_ticks_msec() + 10000
	while poster.phase == Poster.Phase.TURNING and Time.get_ticks_msec() < deadline: await process_frame
	sequence.character_interval = 0.008
	for panel in range(9):
		deadline = Time.get_ticks_msec() + 15000
		while sequence.state not in [sequence.State.READY, sequence.State.ENDING] and Time.get_ticks_msec() < deadline: await process_frame
		if not check(sequence.state in [sequence.State.READY, sequence.State.ENDING], "Panel becomes readable %d" % panel): return
		check(not poster.hint.visible, "No textual next-panel control")
		await shot("comic-%02d.png" % panel)
		if panel < 8: await click(poster.board.to_global(Vector2(888, 504)))
	deadline = Time.get_ticks_msec() + 15000
	while game.active_subscene_kind != "battle" and Time.get_ticks_msec() < deadline: await process_frame


func exercise_campaign() -> void:
	var menu := game.title_menu
	await click(menu.new_game.get_global_rect().get_center(), 0)
	await read_opening(menu.poster)
	check(not menu.visible and not game.ui_stage.visible and not game.camp_world.visible, "Finishing both pages bypasses camp")
	check(game._selected_depart_ids() == ["ranger_1"] and game.campaign.index == 0, "New campaign starts with the first party and mission")
	var before := game.dust_balance_g
	if not check(game.active_subscene_kind == "battle", "Prologue enters the real first battle"): return
	await shot("first-mission.png")
	var ui = game.active_subscene.get_node("AttackInteraction")
	check(ui.deployment.place(Vector2i(3, 2)), "Deploy the white-robed unit")
	Engine.time_scale = 5
	await ui.deployment.finish()
	for turn in game._destination().turn_limit:
		if ui.goblin_phase.is_finished(): break
		await ui.goblin_phase.end_turn()
	Engine.time_scale = 1
	check(ui.goblin_phase.is_finished(), "First mission produces an actual result")
	var deadline := Time.get_ticks_msec() + 10000
	while not ui.turn_hud.result_panel.visible and Time.get_ticks_msec() < deadline: await process_frame
	if not check(ui.turn_hud.result_panel.visible, "Evacuation finishes and presents the settlement"): return
	if ui.turn_hud.result_panel.running: await ui.turn_hud.result_panel.tally_finished
	await frames(3)
	var back := game.subscene_host.find_child("ReturnToCampButton", true, false) as Control
	await click(back.get_global_rect().get_center())
	check(game.campaign.index == 1 and game.recruited_character_ids.size() == 3, "Mission result and recruitment are committed on return")
	await click(game.nav_buttons[1].get_global_rect().get_center())
	if not check(game.active_subscene_kind == "shop", "Returned camp opens its shop"): return
	var shop_balance := game.dust_balance_g
	check(game.active_subscene.buy_slot(0), "Purchase a rune after the first mission")
	await key(KEY_ESCAPE)
	check(not menu.visible and not game.subscene_host.visible and game.dust_balance_g < shop_balance, "Esc exits only the shop")
	var expected := Save.capture(game)
	check(Save.read_slot(game.checkpoint_path, game._initial_camp) == expected, "Autosave includes the complete returned camp")
	game.free()
	await boot()
	menu = game.title_menu
	check(menu.resume_game.has_focus() and not menu.resume_game.disabled, "Save enables and selects Continue on fresh launch")
	check(menu.poster.menu_ink.region_rect.position == Vector2(112, 116), "Existing save selects the active Continue artwork")
	await key(KEY_ENTER)
	check(not menu.in_prologue() and not menu.visible and Save.capture(game) == expected, "Continue directly restores mission, balances, loadouts, forge and runes")
	check(not game._cover_music.playing, "Continue stops title music on entry to the camp")
	await key(KEY_ESCAPE)
	check(menu.commands.is_visible_in_tree() and not game.ui_stage.visible, "Esc in the camp returns to the title")
	check(game._cover_music.playing, "Returning to the title restarts its music")
	check(not menu.poster.baron.visible and not menu.poster.baron_speech.visible, "Replaying the prologue starts with the baron and speech hidden")
	await click(menu.new_game.get_global_rect().get_center())
	check(menu.overwrite.visible and menu.overwrite_back.has_focus(), "Replacing an existing file defaults to keeping it")
	await key(KEY_ENTER)
	check(menu.commands.visible and Save.read_slot(game.checkpoint_path, game._initial_camp) == expected, "Keeping the save preserves the campaign")
	await click(menu.new_game.get_global_rect().get_center())
	await click(menu.replace_game.get_global_rect().get_center())
	check(menu.in_prologue() and not game.ui_stage.visible, "Only confirmation starts the replacement prologue")
	root.size = Vector2i(800, 600)
	await frames(5)
	await key(KEY_ESCAPE)
	check(game.campaign.index == 0 and game.recruited_character_ids == ["ranger_1"] and game.dust_balance_g == before, "Confirmed replacement resets the campaign")
	check(game.forge_state.rune_inventory == game._initial_camp.forge.rune_inventory, "New game clears acquired runes")


func run() -> void:
	DirAccess.make_dir_recursive_absolute(scratch)
	if not capture_dir.is_empty(): DirAccess.make_dir_recursive_absolute(capture_dir)
	root.size = Vector2i(1280, 720)
	await boot()
	await check_cover_music()
	await check_cover()
	root.size = Vector2i(1280, 720)
	await frames()
	await exercise_campaign()
	game.free()
	DirAccess.remove_absolute(scratch.path_join("camp.save"))
	await boot()
	await check_settings()
	var path := game.checkpoint_path
	var display := game.preferences_path
	game.free()
	var corrupt := FileAccess.open(path, FileAccess.WRITE)
	corrupt.store_string("interrupted save")
	corrupt.close()
	await boot()
	check(game.title_menu.resume_game.disabled and game.title_menu.notice.visible, "Damaged file cannot be continued")
	await click(game.title_menu.new_game.get_global_rect().get_center())
	check(game.title_menu.overwrite.visible and FileAccess.get_file_as_string(path) == "interrupted save", "Damaged file is preserved until replacement is confirmed")
	await key(KEY_ESCAPE)
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(display)
	DirAccess.remove_absolute(scratch)
	game.title_menu.quit_requested.connect(func():
		print("Title screen checks=", checks, " failures=", failures)
		if failures: quit(1)
	)
	await click(game.title_menu.quit_game.get_global_rect().get_center())
	check(false, "Quit must close the process")
	quit(1)
