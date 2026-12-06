extends "res://../tests/battle_prep_layout_test.gd"
## 各正式页面均复用同一原齿轮；实际按下、拖出、松开和返回。
const BookUI := preload("res://art/ui/book_popup.gd")
var prefs := "user://settings_icon_test_%d.cfg" % OS.get_process_id()

func click_control(control: Control) -> void:
	while stage.has_meta(&"screen_fade"): await process_frame
	await super.click_control(control)
	while stage.has_meta(&"screen_fade"): await process_frame

func verify_entry(button: Button, overlay: Control, label: String) -> void:
	check(button.get_script() == BookUI.SettingsIcon and button.symbol == BookUI.SettingsIcon.SETTINGS, label + " uses the original gear component")
	check(button.text.is_empty() and button.tooltip_text == "设置" and button.accessibility_name == "设置", label + " keeps an icon with a readable tooltip and accessible name")
	check(is_equal_approx(button.size.x, button.size.y) and not button._has_point(Vector2.ZERO) and button._has_point(button.size * .5), label + " uses circular hit testing inside a square control")
	check(button.material != null and button.material.get_shader_parameter("settings_gear"), label + " uses the original centered round-gear shader")
	await move_pointer(Vector2(2, 2))
	await capture(label)
	await click_at(button.get_global_rect().position + Vector2.ONE)
	check(not overlay.visible, label + " transparent corner does not open settings")
	await click_control(button)
	check(overlay.visible, label + " click opens the actual settings page")
	await click_control(overlay.options.close_button)
	check(not overlay.visible, label + " return closes the actual settings page")

func run() -> void:
	out = OS.get_environment("SETTINGS_CAPTURE_DIR")
	if out.is_empty(): out = "/tmp/watchkeepers-settings-icons"
	DirAccess.make_dir_recursive_absolute(out)
	get_root().set_flag(Window.FLAG_NO_FOCUS, true)
	stage = SubViewport.new()
	stage.size = Vector2i(1280, 720)
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(stage)
	stage.notify_mouse_entered()
	await create_timer(1.0).timeout
	for kind in ["camp", "forge", "shop", "battle", "level_editor"]:
		var path := "res://level_editor/level_editor.tscn" if kind == "level_editor" else "res://%s/%s_scene.tscn" % [kind, kind]
		var scene = load(path).instantiate()
		if kind != "battle": scene.preferences_path = prefs
		stage.add_child(scene)
		await frames(12)
		match kind:
			"camp":
				await verify_entry(scene.camp_settings_button, scene.camp_settings, "01-camp")
				scene.open_modal("squad")
				await frames(12)
				await verify_entry(scene.camp_settings_button, scene.camp_settings, "02-prep")
			"forge":
				await verify_entry(scene.settings_button, scene.settings_overlay, "03-forge")
				scene.open_buy_coin_modal()
				await frames(8)
				check(scene.find_child("ForgeModalSettingsButton", true, false) == null, "forge confirmation has no settings entry")
				await capture("04-forge-confirm")
				await click_control(scene.find_child("ModalCancelButton", true, false))
				check(scene.active_modal.is_empty(), "forge confirmation still cancels")
			"shop":
				await verify_entry(scene.settings_btn, scene.settings, "05-shop")
				scene.backpack.set_open(true)
				scene.backpack.ask_confirmation({"name": "法杖", "value_g": 6, "equipped_by": "艾琳", "tax_g": 0}, false, 0)
				await frames(12)
				check(scene.backpack.confirmation.find_child("TradeSettingsButton", true, false) == null, "sale confirmation has no settings entry")
				await capture("10-trade-confirm")
				await click_control(scene.backpack.cancel_button)
				check(not scene.backpack.confirmation.visible, "sale confirmation still cancels")
				scene.backpack.ask_confirmation({"name": "法杖", "value_g": 6}, true, 5)
				await frames(8)
				check(scene.backpack.confirm_button.disabled and scene.backpack.cancel_button.focus_next == scene.backpack.cancel_button.get_path_to(scene.backpack.cancel_button), "unaffordable redemption keeps focus on its only available action")
				await click_control(scene.backpack.cancel_button)
			"battle":
				var hud = scene.get_node("AttackInteraction").turn_hud
				hud.preferences_path = prefs
				await verify_entry(hud.settings_button, hud.settings_overlay, "06-battle")
				stage.size = Vector2i(800, 600)
				await frames(12)
				await verify_entry(hud.settings_button, hud.settings_overlay, "07-battle-small")
			"level_editor":
				await verify_entry(scene.settings_button, scene.settings_overlay, "11-editor")
		scene.queue_free()
		await frames(8)
	stage.size = Vector2i(1280, 720)
	var title = load("res://title/title_screen.tscn").instantiate()
	title.checkpoint_path = "user://settings_icon_absent_%d.save" % OS.get_process_id()
	title.preferences_path = prefs
	stage.add_child(title)
	await frames(12)
	var menu = title.title_menu
	check(menu.commands.is_visible_in_tree() and not menu.settings_overlay.visible, "The title starts with its commands visible and credits closed")
	menu.confirm_overwrite()
	await frames(8)
	check(menu.find_child("OverwriteSettingsButton", true, false) == null, "overwrite confirmation has no settings entry")
	await capture("08-overwrite")
	await click_control(menu.overwrite_back)
	check(not menu.overwrite.visible, "overwrite confirmation still cancels")
	check(menu.begin_prologue(), "the original comic opens")
	await create_timer(menu.Poster.DURATION + 0.5).timeout
	await verify_entry(menu.find_child("PrologueSettingsButton", true, false), menu.prologue_settings, "09-comic")
	check(menu.in_prologue() and menu.poster.process_mode == Node.PROCESS_MODE_INHERIT, "return from comic settings resumes the comic")
	stage.queue_free()
	await frames(8)
	if FileAccess.file_exists(prefs): DirAccess.remove_absolute(ProjectSettings.globalize_path(prefs))
	print("Settings icon failures=", failures)
	quit(failures)
