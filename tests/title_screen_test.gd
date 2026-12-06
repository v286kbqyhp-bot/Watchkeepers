extends SceneTree
## Real-window title, settings, checkpoint and exit test. All writes use a private test directory.

const Game := preload("res://title/title_screen.gd")
const Save := preload("res://title/camp_checkpoint.gd")
const Poster := preload("res://title/opening_poster.gd")
const Audio := preload("res://art/audio/audio_preferences.gd")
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
	while root.has_meta(&"screen_fade"): await process_frame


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
	while root.has_meta(&"screen_fade"): await process_frame
	await hover(at)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		event.position = at
		event.global_position = at
		event.pressed = down
		root.push_input(event, true)
		await frames(5 if down else after_release)
	while root.has_meta(&"screen_fade"): await process_frame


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
	while root.has_meta(&"screen_fade"): await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	check(image != null and image.save_png(capture_dir.path_join(filename)) == OK, "Save " + filename)


func check_cover_music() -> void:
	var music := game._cover_music
	var stream := music.stream as AudioStreamOggVorbis
	if not check(stream != null and stream.loop and music.playing and music.bus == Audio.MUSIC, "Title starts its looping Ogg track on the Music bus"): return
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


func check_startup_menu() -> void:
	var menu := game.title_menu
	check(menu.commands.is_visible_in_tree() and menu.new_game.has_focus(), "Launch opens the title menu directly")
	check(not menu.settings_overlay.visible and not menu.settings_overlay.credits.visible, "Credits stay closed on launch")


func picker_index(button: OptionButton, extent: Vector2i) -> int:
	for i in button.item_count:
		if button.get_item_metadata(i) == extent: return i
	return -1


func check_close_alignment(button: Button) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var rect := button.get_viewport_transform() * button.get_global_rect()
	var interior := Rect2i(rect.grow(-rect.size.x * 0.21))
	var ink := Rect2i()
	for y in range(interior.position.y, interior.end.y):
		for x in range(interior.position.x, interior.end.x):
			if image.get_pixel(x, y).get_luminance() > 0.60: continue
			var pixel := Rect2i(Vector2i(x, y), Vector2i.ONE)
			ink = ink.merge(pixel) if ink.has_area() else pixel
	check(ink.has_area() and Rect2(ink).get_center().distance_to(rect.get_center()) <= 2.0,
		"The visible close mark is centered in its button at %s (ink %s, button %s)" % [root.size, ink, rect])


func check_settings() -> void:
	var menu := game.title_menu
	root.size = Vector2i(1280, 720)
	await frames()
	menu.new_game.grab_focus()
	await key(KEY_DOWN)
	check(menu.options.has_focus(), "Keyboard skips unavailable Continue")
	check(menu.poster.menu_ink.region_rect.position == Vector2(224, 0), "Focus selects the option's ink plate")
	await key(KEY_ENTER)
	var settings := menu.settings
	var sizes := settings.screen_size
	check(settings.visible and sizes.has_focus(), "Keyboard opens the settings")
	check(not menu.settings_overlay.credits.visible, "Opening settings leaves credits closed until their button is clicked")
	check(not menu.poster.menu_ink.visible, "Opening options clears the printed commands")
	await shot("options.png")
	await check_close_alignment(settings.close_button)
	check(settings.close_button.text == "×" and settings.close_button.accessibility_name == "关闭" and settings.close_button.size.x >= 44, "Settings has an accessible close button")
	await click(settings.get_global_rect().position + Vector2(14, 14))
	check(settings.visible, "Clicking the paper margin keeps settings open")
	await click(settings.music.get_global_rect().get_center())
	var volume := roundi(settings.music.value)
	check(volume in range(40, 61) and Audio.percent(Audio.MUSIC) == volume, "Clicking the music slider changes the actual bus")
	check(Audio.percent(Audio.SFX) == 100 and not AudioServer.is_bus_mute(0), "The music slider leaves the other audio buses alone")
	await key(KEY_HOME)
	check(settings.music.value == 0 and AudioServer.is_bus_mute(AudioServer.get_bus_index(Audio.MUSIC)), "Zero music volume mutes the music bus")
	await click(settings.music.get_global_rect().get_center())
	volume = roundi(settings.music.value)
	check(Audio.percent(Audio.MUSIC) == volume and not AudioServer.is_bus_mute(AudioServer.get_bus_index(Audio.MUSIC)), "Raising music volume unmutes it immediately")
	var target := Vector2i(800, 600)
	var size_index := picker_index(sizes, target)
	if check(size_index >= 0, "800 × 600 is available"):
		await pick(sizes, size_index)
		check(root.size == target, "Resolution changes the game window")
	await click(settings.credits_button.get_global_rect().get_center())
	var credits := menu.settings_overlay.credits
	check(credits.visible and not settings.visible and credits.close_button.has_focus(), "Clicking the credits button opens a separate modal with its own close control")
	check(credits.details.get_parsed_text().contains("ZIDYI") and credits.details.get_parsed_text().contains("CC BY 4.0"), "Credits show the credited name and material attribution")
	await shot("credits-800x600.png")
	await click(credits.close_button.get_global_rect().get_center())
	check(settings.visible and settings.credits_button.has_focus(), "Closing the credits returns to the same settings")
	await click(settings.credits_button.get_global_rect().get_center())
	await click(Vector2(90, 90))
	check(settings.visible and not credits.visible, "Clicking outside the credits closes only the top popup")
	await click(settings.close_button.get_global_rect().get_center())
	check(menu.commands.visible and menu.options.has_focus(), "The settings close button restores the menu and its focus (commands: %s, focus: %s)" % [menu.commands.visible, root.gui_get_focus_owner()])
	await click(menu.options.get_global_rect().get_center())
	await click(Vector2(90, 90))
	check(menu.commands.visible and not settings.visible, "Clicking outside settings returns to the title")
	root.size = Vector2i(640, 360)
	await frames(7)
	await click(menu.options.get_global_rect().get_center())
	await shot("options-640x360.png")
	await check_close_alignment(settings.close_button)
	await click(settings.credits_button.get_global_rect().get_center())
	check(root.get_visible_rect().encloses(credits.get_global_rect()), "The full credits fit the compact window")
	await shot("credits-640x360.png")
	await click(credits.close_button.get_global_rect().get_center())
	await pick(sizes, picker_index(sizes, Vector2i.ZERO))
	await wait_for_native_window(Window.MODE_FULLSCREEN)
	check(root.mode == Window.MODE_FULLSCREEN and sizes.get_selected_metadata() == Vector2i.ZERO, "Fullscreen activates from the shared size picker")
	await pick(sizes, picker_index(sizes, target))
	await wait_for_native_window(Window.MODE_WINDOWED, target)
	check(root.mode == Window.MODE_WINDOWED and root.size == target, "Selecting a window size leaves fullscreen (actual %s)" % [root.size])
	await key(KEY_ESCAPE)
	check(menu.commands.visible and menu.options.has_focus(), "Esc restores the menu and its focus")
	game.free()
	root.size = Vector2i(1280, 720)
	await boot()
	check(root.size == target, "A fresh launch reads the saved display settings")
	check(Audio.percent(Audio.MUSIC) == volume, "A fresh launch restores the music level after display settings also changed")
	root.size = Vector2i(1280, 720)
	await frames()


func read_opening(poster: Poster) -> void:
	if not check(poster.phase != Poster.Phase.COVER, "A real New Game click starts the prologue"): return
	check(game._cover_music.playing and not game._cover_music.stream_paused, "Menu music continues into the prologue")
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
	check(game.recruited_party() == ["ranger_1"] and game.campaign.index == 0, "New campaign starts with the first party and mission")
	var before := game.dust_balance_g
	if not check(game.active_subscene_kind == "battle", "Prologue enters the real first battle"): return
	check(game.active_subscene.get_node("BattleMusic").bus == Audio.MUSIC, "Battle and result tracks share the Music bus")
	await shot("first-mission.png")
	var ui = game.active_subscene.get_node("AttackInteraction")
	check(ui.deployment.place(Vector2i(3, 2)), "Deploy the white-robed unit")
	Engine.time_scale = 5
	await ui.deployment.finish()
	for cell in ui.goblin_phase.initial_collectors:
		ui.combat.resolve("weapon_bow", cell + Vector2i.UP, cell, 1)
	Engine.time_scale = 1
	check(ui.goblin_phase.outcome == &"defeat", "Losing the collectors ends the first mission in defeat")
	var deadline := Time.get_ticks_msec() + 10000
	while not ui.turn_hud.result_panel.visible and Time.get_ticks_msec() < deadline: await process_frame
	if not check(ui.turn_hud.result_panel.visible, "Evacuation finishes and presents the settlement"): return
	if ui.turn_hud.result_panel.running: await ui.turn_hud.result_panel.tally_finished
	await frames(3)
	var back := game.subscene_host.find_child("ReturnToCampButton", true, false) as Control
	await click(back.get_global_rect().get_center())
	check(game.campaign.index == 0 and game.ui_stage.visible and game.recruited_character_ids == ["ranger_1"], "Defeat returns to camp with the first mission ready to retry")
	await click(game.nav_buttons[1].get_global_rect().get_center())
	if not check(game.active_subscene_kind == "shop", "Returned camp opens its shop"): return
	var shop_balance := game.dust_balance_g
	check(game.active_subscene.buy_slot(0), "Purchase a rune after the first mission")
	game.crest_progress["crest_sky_1"] = {"experience":25, "upgrades":["生命值加成"]}
	await key(KEY_ESCAPE)
	check(not menu.visible and not game.subscene_host.visible and game.dust_balance_g < shop_balance, "Esc exits only the shop")
	var expected := Save.capture(game)
	check(Save.read_slot(game.checkpoint_path, game._initial_camp) == expected, "Autosave includes the complete returned camp")
	var legacy := expected.duplicate(true)
	legacy.camp.erase("crest_progress")
	legacy.camp["selected_for_depart"] = {"ranger_1": false, "ranger_2": false, "ranger_3": false}
	var legacy_path := scratch.path_join("legacy-camp.save")
	check(Save.write_slot(legacy_path, legacy) == OK, "Write the old checkpoint shape")
	var migrated := Save.read_slot(legacy_path, game._initial_camp)
	check(not migrated.is_empty() and migrated.camp.crest_progress.is_empty(), "Old checkpoints open with zero crest experience")
	DirAccess.remove_absolute(legacy_path)
	legacy.camp.crest_progress = expected.camp.crest_progress
	check(Save.write_slot(game.checkpoint_path, legacy) == OK, "Legacy participation flags can coexist with stored crest progression")
	game.free()
	await boot()
	menu = game.title_menu
	check(menu.resume_game.has_focus() and not menu.resume_game.disabled, "Save enables and selects Continue on fresh launch")
	check(menu.poster.menu_ink.region_rect.position == Vector2(112, 116), "Existing save selects the active Continue artwork")
	await key(KEY_ENTER)
	check(not menu.in_prologue() and not menu.visible and Save.capture(game) == expected, "Continue directly restores mission, balances, loadouts, forge and runes")
	check(game.crest_progress.crest_sky_1.experience == 25 and game.crest_progress.crest_sky_1.upgrades == ["生命值加成"], "Continue restores per-crest XP and existing upgrades")
	check(game.recruited_party() == ["ranger_1"], "Old participation choices cannot exclude the recruited first-mission character")
	check(game._cover_music.playing and not game._cover_music.stream_paused, "Continue keeps menu music playing in camp")
	await click(game.deploy_btn.get_global_rect().get_center())
	check(game.active_subscene_kind == "battle" and game.active_subscene.level.level_number == 1, "Departing after reloading the defeat checkpoint reopens the first mission")
	ui = game.active_subscene.get_node("AttackInteraction")
	check(ui.deployment.active and ui.goblin_phase.round_index == 0, "Retry starts at deployment")
	game.close_subscene()
	await frames()
	await key(KEY_ESCAPE)
	check(game.camp_settings.visible and game.ui_stage.visible and game.camp_settings.options.main_menu_button.visible, "Esc in the camp opens settings")
	await click(game.camp_settings.options.main_menu_button.get_global_rect().get_center())
	check(game.camp_settings.confirmation.visible and game.ui_stage.visible, "Returning to the title first asks for confirmation")
	await frames(6)
	await click(game.camp_settings.confirmation_confirm.get_global_rect().get_center())
	check(menu.commands.is_visible_in_tree() and not game.ui_stage.visible, "Main Menu in camp settings saves and returns to the title")
	check(not menu.settings_overlay.visible, "Returning to the title leaves credits closed")
	check(game._cover_music.playing and not game._cover_music.stream_paused, "Returning to the title keeps menu music playing")
	check(not menu.poster.baron.visible and not menu.poster.baron_speech.visible, "Replaying the prologue starts with the baron and speech hidden")
	await click(menu.new_game.get_global_rect().get_center())
	check(menu.overwrite.visible and menu.overwrite_back.has_focus(), "Replacing an existing file defaults to keeping it")
	await key(KEY_ENTER)
	check(menu.commands.visible and Save.read_slot(game.checkpoint_path, game._initial_camp) == expected, "Keeping the save preserves the campaign")
	await click(menu.new_game.get_global_rect().get_center())
	await click(menu.overwrite_close.get_global_rect().get_center())
	check(menu.commands.visible and Save.read_slot(game.checkpoint_path, game._initial_camp) == expected, "The overwrite back control preserves the campaign")
	await click(menu.new_game.get_global_rect().get_center())
	await click(Vector2(90, 90))
	check(menu.commands.visible and Save.read_slot(game.checkpoint_path, game._initial_camp) == expected, "Outside the overwrite popup is a safe cancel")
	await click(menu.new_game.get_global_rect().get_center())
	await click(menu.replace_game.get_global_rect().get_center())
	check(menu.in_prologue() and not game.ui_stage.visible, "Only confirmation starts the replacement prologue")
	root.size = Vector2i(800, 600)
	await frames(5)
	var prologue_settings := menu.find_child("PrologueSettingsButton", true, false) as Button
	await click(prologue_settings.get_global_rect().get_center())
	check(menu.in_prologue() and menu.prologue_settings.visible, "The prologue opens the in-game settings")
	await key(KEY_ESCAPE)
	check(menu.in_prologue() and not menu.prologue_settings.visible, "Esc closes settings over the prologue")
	await key(KEY_ESCAPE)
	check(menu.commands.is_visible_in_tree() and game.active_subscene_kind.is_empty(), "Esc from the prologue returns to the title")
	await click(menu.resume_game.get_global_rect().get_center())
	check(game.campaign.index == 0 and game.recruited_character_ids == ["ranger_1"] and game.dust_balance_g == before, "Confirmed replacement resets the campaign")
	check(game.forge_state.rune_inventory == game._initial_camp.forge.rune_inventory, "New game clears acquired runes")


func run() -> void:
	DirAccess.make_dir_recursive_absolute(scratch)
	if not capture_dir.is_empty(): DirAccess.make_dir_recursive_absolute(capture_dir)
	root.size = Vector2i(1280, 720)
	await boot()
	check_startup_menu()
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
