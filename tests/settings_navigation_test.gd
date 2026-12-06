extends "res://../tests/battle_prep_layout_test.gd"
## 独立 GPU 视口操作真实封面、漫画、营地和战斗；存档只写临时目录。
const Checkpoint := preload("res://title/camp_checkpoint.gd")
var title: Control
var scratch := OS.get_temp_dir().path_join("watchkeepers-settings-navigation-%d" % OS.get_process_id())
var defaults: Dictionary
var expecting_quit := false

func wait_transition() -> void:
	var deadline := Time.get_ticks_msec() + 5000
	while stage.has_meta(&"screen_fade") and Time.get_ticks_msec() < deadline:
		await process_frame
	check(not stage.has_meta(&"screen_fade"), "Scene transition finishes before the next input")
	await frames(4)

func click_control(control: Control) -> void:
	await wait_transition()
	await super.click_control(control)
	await wait_transition()

func capture(label: String) -> void:
	await wait_transition()
	await super.capture(label)

func key(code: Key) -> void:
	for held in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = held
		stage.push_input(event, true)
		await frames(3)

func ask(overlay: Control, button: Button) -> void:
	await click_control(button)
	check(overlay.confirmation.visible and overlay.visible, "Navigation first opens confirmation")
	check(overlay.confirmation_cancel.has_focus(), "Confirmation defaults to cancel")
	check(overlay.confirmation_close.text == "×", "Confirmation has a close cross")
	var yes: Rect2 = overlay.confirmation_confirm.get_global_rect()
	var no: Rect2 = overlay.confirmation_cancel.get_global_rect()
	check(yes.end.x <= no.position.x and is_equal_approx(yes.position.y, no.position.y), "Confirm is left and Cancel is right")

func check_inside(overlay: Control) -> void:
	check(overlay.gameplay and overlay.credits == null and overlay.options.credits_button == null, "In-game settings have no credits")
	check(overlay.options.camp_button.text == "返回营地" and overlay.options.main_menu_button.text == "返回主菜单" and overlay.options.quit_button.text == "退出游戏", "In-game settings expose the three requested actions")
	check(overlay.get_parent() is CanvasLayer and overlay.get_parent().layer == overlay.SETTINGS_LAYER, "Settings use their own top canvas")

func run() -> void:
	out = OS.get_environment("SETTINGS_NAV_CAPTURE_DIR")
	if out.is_empty(): out = "/tmp/watchkeepers-settings-navigation"
	DirAccess.make_dir_recursive_absolute(out)
	DirAccess.make_dir_recursive_absolute(scratch)
	get_root().set_flag(Window.FLAG_NO_FOCUS, true)
	stage = SubViewport.new()
	stage.size = Vector2i(1280, 720)
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(stage)
	stage.notify_mouse_entered()
	title = load("res://title/title_screen.tscn").instantiate()
	title.checkpoint_path = scratch.path_join("camp.save")
	title.preferences_path = scratch.path_join("display.cfg")
	stage.add_child(title)
	await create_timer(1.0).timeout
	defaults = title._initial_camp.duplicate(true)
	var menu = title.title_menu
	await click_control(menu.options)
	check(not menu.settings_overlay.gameplay and menu.settings.credits_button != null, "Cover has its own settings and credits")
	check(menu.settings.main_menu_button == null and menu.settings.camp_button == null and menu.settings.quit_button == null, "Cover settings have no in-game navigation")
	await capture("01-cover-settings")
	await click_control(menu.settings.credits_button)
	check(menu.settings_overlay.credits.visible, "Only cover settings open credits")
	await click_control(menu.settings_overlay.credits.close_button)
	await click_control(menu.settings.close_button)

	var existing := defaults.duplicate(true)
	existing.camp.dust_balance_g = 123
	check(Checkpoint.write_slot(title.checkpoint_path, existing) == OK, "Prepare isolated existing save")
	title._show_title()
	await click_control(menu.new_game)
	var yes: Rect2 = menu.replace_game.get_global_rect()
	var no: Rect2 = menu.overwrite_back.get_global_rect()
	check(yes.end.x <= no.position.x and is_equal_approx(yes.position.y, no.position.y), "New Game uses a horizontal confirm/cancel row")
	check(menu.overwrite_back.text == "取消" and menu.overwrite_close.text == "×", "New Game labels match the requested controls")
	await capture("02-new-game-confirm")
	await click_control(menu.overwrite_back)
	check(Checkpoint.read_slot(title.checkpoint_path, defaults) == existing, "Cancel preserves the previous save")
	await click_control(menu.new_game)
	await click_control(menu.overwrite_close)
	check(Checkpoint.read_slot(title.checkpoint_path, defaults) == existing, "Cross preserves the previous save")
	await click_control(menu.new_game)
	await click_control(menu.replace_game)
	check(menu.in_prologue(), "Confirm starts the real prologue")
	check(Checkpoint.read_slot(title.checkpoint_path, defaults).camp.dust_balance_g == defaults.camp.dust_balance_g, "Only Confirm replaces the save")
	menu.poster.sequence.character_interval = 0.001
	await create_timer(menu.Poster.DURATION + 1.0).timeout
	menu.poster.advance()
	await frames(80)
	await click_control(menu.find_child("PrologueSettingsButton", true, false))
	var overlay = menu.prologue_settings
	check_inside(overlay)
	check(overlay.visible and menu.poster.process_mode == Node.PROCESS_MODE_DISABLED, "Comic pauses beneath in-game settings")
	check(overlay.options.camp_button.disabled, "Prologue cannot bypass the first mission to an unstarted camp")
	await capture("03-comic-settings")
	await RenderingServer.frame_post_draw
	var front := stage.get_texture().get_image()
	var area := Rect2i(overlay.options.get_global_rect().grow(-12))
	menu.poster.sequence.hide()
	await frames(3)
	await RenderingServer.frame_post_draw
	var behind := stage.get_texture().get_image()
	check(front.get_region(area).get_data() == behind.get_region(area).get_data(), "Rendered settings pixels are unchanged when the comic behind them is hidden")
	menu.poster.sequence.show()
	stage.size = Vector2i(800, 600)
	await frames(12)
	check(Rect2(Vector2.ZERO, stage.size).encloses(overlay.options.get_global_rect()), "In-game settings fit the compact viewport")
	await capture("04-comic-settings-800")
	await ask(overlay, overlay.options.main_menu_button)
	await capture("05-main-menu-confirm")
	await click_control(overlay.confirmation_cancel)
	check(menu.in_prologue() and overlay.visible and not overlay.confirmation.visible, "Cancel stays on the same comic settings")
	await ask(overlay, overlay.options.main_menu_button)
	await click_control(overlay.confirmation_close)
	check(menu.in_prologue() and overlay.visible, "Confirmation cross stays on the same comic")
	await ask(overlay, overlay.options.main_menu_button)
	await click_control(overlay.confirmation_confirm)
	await frames(8)
	check(not menu.in_prologue() and menu.commands.visible and not overlay.visible, "Confirmed comic exit returns to the cover")
	stage.size = Vector2i(1280, 720)
	await frames(12)
	await click_control(menu.resume_game)
	check(title._playing and title.ui_stage.visible, "Continue restores the saved camp")
	title.open_modal("squad")
	await frames(8)
	await click_control(title.camp_settings_button)
	overlay = title.camp_settings
	check_inside(overlay)
	check(not overlay.options.camp_button.disabled, "Battle prep can return to camp")
	await ask(overlay, overlay.options.camp_button)
	await click_control(overlay.confirmation_cancel)
	check(title.current_modal_id == "squad", "Cancel keeps battle prep open")
	await ask(overlay, overlay.options.camp_button)
	await click_control(overlay.confirmation_confirm)
	await frames(8)
	check(title.current_modal_id.is_empty() and title.ui_stage.visible, "Confirm returns from battle prep to camp")

	title.open_shop()
	await frames(10)
	var shop = title.active_subscene
	await click_control(shop.settings_btn)
	overlay = shop.settings
	check_inside(overlay)
	await ask(overlay, overlay.options.main_menu_button)
	await click_control(overlay.confirmation_confirm)
	await frames(10)
	check(not title._playing and title.active_subscene == null and menu.commands.visible, "Shop main-menu exit clears the subscene")
	await click_control(menu.resume_game)
	check(title.active_subscene == null and title.ui_stage.visible, "Continue after shop exit has no stale subscene")

	var level_index: int = title.campaign.index
	check(title.attempt_depart() == OK, "Start a real campaign battle")
	await frames(20)
	var hud = title.active_subscene.get_node("AttackInteraction").turn_hud
	await click_control(hud.settings_button)
	overlay = hud.settings_overlay
	check_inside(overlay)
	await capture("06-battle-settings")
	await ask(overlay, overlay.options.camp_button)
	await click_control(overlay.confirmation_cancel)
	check(title.active_subscene_kind == "battle", "Cancel keeps the battle")
	await ask(overlay, overlay.options.camp_button)
	await click_control(overlay.confirmation_confirm)
	await frames(15)
	check(title.active_subscene == null and title.ui_stage.visible and title.campaign.index == level_index, "Returning before settlement keeps the same mission")
	check(title.attempt_depart() == OK, "Returned campaign can depart again")
	await frames(20)
	hud = title.active_subscene.get_node("AttackInteraction").turn_hud
	await click_control(hud.settings_button)
	overlay = hud.settings_overlay
	await ask(overlay, overlay.options.main_menu_button)
	await click_control(overlay.confirmation_confirm)
	await frames(12)
	check(title.active_subscene == null and menu.commands.visible, "Battle main-menu exit clears the active battle")
	await click_control(menu.resume_game)
	check(title.campaign.index == level_index and title.active_subscene == null, "Continue restores the camp without battle progress")
	await frames(12)
	title.dust_balance_g = 77
	check(Checkpoint.read_slot(title.checkpoint_path, defaults).camp.dust_balance_g != 77, "Quit probe has an unsaved camp change")
	await click_control(title.camp_settings_button)
	overlay = title.camp_settings
	check(overlay.options.camp_button.disabled, "Camp cannot return to itself")
	await ask(overlay, overlay.options.quit_button)
	await capture("07-quit-confirm")
	await click_control(overlay.confirmation_cancel)
	check(title._playing and not overlay.confirmation.visible, "Cancel does not quit the game")
	await ask(overlay, overlay.options.quit_button)
	expecting_quit = true
	get_root().tree_exiting.connect(_verify_quit)
	await click_control(overlay.confirmation_confirm)
	check(false, "Confirmed quit must end the process")
	quit(1)

func _verify_quit() -> void:
	var saved := Checkpoint.read_slot(scratch.path_join("camp.save"), defaults)
	check(expecting_quit and not saved.is_empty() and saved.camp.dust_balance_g == 77, "Confirmed quit saves the current camp before exiting")
	DirAccess.remove_absolute(scratch.path_join("camp.save"))
	DirAccess.remove_absolute(scratch.path_join("display.cfg"))
	DirAccess.remove_absolute(scratch)
	print("Settings navigation failures=", failures)
