extends SceneTree
## 用实机控件和 GPU 像素复查圆边、文字中线和随按钮按下的内容。
const Battle := preload("res://battle/battle_scene.tscn")
const Editor := preload("res://level_editor/level_editor.tscn")
const Badge := preload("res://battle/presentation/field_badge.gd")
const BookPopup := preload("res://art/ui/book_popup.gd")
const Shop := preload("res://shop/shop_scene.tscn")
const Forge := preload("res://forge/forge_scene.tscn")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func frames(count := 5) -> void:
	for i in count: await process_frame

func point(view: Viewport, pos: Vector2, local_coords := true) -> void:
	var event := InputEventMouseMotion.new()
	event.position = pos
	event.global_position = pos
	view.push_input(event, local_coords)

func press(view: Viewport, pos: Vector2, down: bool, local_coords := true) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	event.pressed = down
	event.position = pos
	event.global_position = pos
	view.push_input(event, local_coords)

func center(control: Control) -> Vector2:
	return control.get_global_rect().get_center()

func make_stage(extent: Vector2i) -> SubViewport:
	var stage := SubViewport.new()
	stage.size = extent
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	stage.notify_mouse_entered()
	return stage

func verify_hud() -> void:
	var scene := Battle.instantiate()
	root.add_child(scene)
	var ui = scene.get_node("AttackInteraction")
	var hud = ui.turn_hud
	for extent in [Vector2i(640, 360), Vector2i(800, 600), Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2718, 1529)]:
		root.size = extent
		await frames(7)
		var settings: Button = hud.settings_button
		check(settings.text.is_empty() and settings.get_script() == Badge and settings.symbol == Badge.SETTINGS and is_equal_approx(settings.size.x, settings.size.y), "Settings uses the shared square gear at %s" % extent)
		for item: Control in [hud.budget, hud.order_panel, hud.round_panel]:
			check(absf(center(item).y - center(settings).y) <= 1, "%s shares the header centerline at %s" % [item.name, extent])
		for item: Control in [ui.restart_button, ui.undo_move_button]:
			check(absf(center(item).y - center(ui.end_turn_button).y) <= 1, "%s shares the footer centerline at %s" % [item.name, extent])
		var span: Rect2 = hud._sword.get_global_rect().merge(hud.order_label.get_global_rect())
		check(absf(span.get_center().x - center(hud.order_panel).x) <= 1 and hud.round_label.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER, "Order and round contents are centered at %s" % extent)
	scene.free()

func verify_settings_art() -> void:
	var stage := make_stage(Vector2i(120, 72))
	var button := Badge.new()
	button.symbol = Badge.SETTINGS
	button.position = Vector2(26, 14)
	button.size = Vector2(44, 44)
	stage.add_child(button)
	var target := center(button)
	for state in [BaseButton.DRAW_NORMAL, BaseButton.DRAW_HOVER, BaseButton.DRAW_PRESSED, BaseButton.DRAW_DISABLED]:
		if state == BaseButton.DRAW_HOVER: point(stage, target)
		if state == BaseButton.DRAW_PRESSED: press(stage, target, true)
		if state == BaseButton.DRAW_DISABLED:
			press(stage, target, false)
			button.disabled = true
		await frames()
		check(button.get_draw_mode() == state or (state == BaseButton.DRAW_PRESSED and button.get_draw_mode() == BaseButton.DRAW_HOVER_PRESSED), "Settings button renders state %s" % state)
		RenderingServer.force_draw(false)
		var image := stage.get_texture().get_image()
		var ink := Rect2i()
		var interior := Rect2i(button.get_global_rect().grow(-8))
		for y in range(interior.position.y, interior.end.y):
			for x in range(interior.position.x, interior.end.x):
				if image.get_pixel(x, y).get_luminance() > 0.26: continue
				var pixel := Rect2i(Vector2i(x, y), Vector2i.ONE)
				ink = ink.merge(pixel) if ink.has_area() else pixel
		check(ink.has_area() and Rect2(ink).get_center().distance_to(target) <= 2,
			"Settings glyphs are centered in state %s (ink %s, button %s)" % [state, ink, button.get_global_rect()])
	stage.free()

func verify_phase_badges() -> void:
	var stage := make_stage(Vector2i(200, 64))
	var badge := Badge.new()
	badge.position = Vector2(8, 8)
	badge.size = Vector2(184, 48)
	badge.add_theme_font_size_override("font_size", 16)
	stage.add_child(badge)
	for symbol in [Badge.ADVANCE, Badge.PENDING]:
		badge.symbol = symbol
		badge.text = "传送" if symbol == Badge.ADVANCE else "结束回合"
		for muted in [false, true]:
			badge.disabled = muted
			await frames(2)
			RenderingServer.force_draw(false)
			var image := stage.get_texture().get_image()
			var ink := Color("#8f9891") if muted else (Badge.Field.WHITE if symbol == Badge.PENDING else Color("#141e19"))
			var bounds := Rect2i()
			for y in range(15, 49):
				for x in range(25, 176):
					var p := Vector2i(x, y)
					if image.get_pixelv(p).to_rgba32() != ink.to_rgba32(): continue
					var pixel := Rect2i(p, Vector2i.ONE)
					bounds = bounds.merge(pixel) if bounds.has_area() else pixel
			check(bounds.has_area() and Rect2(bounds).get_center().distance_to(center(badge)) <= 1.5, "The ink of the caption and its actual marker is centered for %s, disabled=%s" % [badge.text, muted])
	stage.free()

func verify_shop() -> void:
	var stage := make_stage(Vector2i(1280, 720))
	var shop := Shop.instantiate()
	stage.add_child(shop)
	await frames()
	for sell in [false, true]:
		if sell: shop._toggle_sell_mode()
		check(shop.mode_small_lbl.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER and absf(center(shop.mode_small_lbl).x - center(shop.mode_big_rtl).x) <= 1, "Buy and sell subtitles share their heading centerline")
	if shop.sell_mode: shop._toggle_sell_mode()
	for i in shop.slot_prices.size():
		var button: Control = shop.slot_price_btns[i]
		var amount: Control = shop.slot_prices[i]
		check(center(amount).distance_to(center(button.get_content_root())) <= 1, "Offer %d price is centered on its face" % i)
	var offer: Control = shop.slot_price_btns[0]
	var price: Control = shop.slot_prices[0]
	point(stage, center(price))
	press(stage, center(price), true)
	await frames(10)
	check(offer._press_val > 0.5 and center(price).distance_to(center(offer.get_content_root())) <= 1, "The price stays centered on the depressed face")
	press(stage, center(price), false)
	await frames(4)
	check(shop.sold_slots.has(0), "Release on the price still purchases the offer")
	stage.free()

func verify_forge() -> void:
	var forge := Forge.instantiate()
	root.add_child(forge)
	forge.state.craft_weapon("weapon_hammer", true)
	for extent in [Vector2i(800, 600), Vector2i(1920, 1080)]:
		root.size = extent
		await frames()
		for runes in [false, true]:
			if runes: forge.open_rune_assembly()
			else: forge.switch_mode("upgrade")
			await frames()
			var back: Control = forge.top_back_btn.get_content_root()
			var arrow: Control = back.find_child("BackArrow", true, false)
			var caption: Label = forge.top_back_lbl
			if runes:
				check(not arrow.visible and caption.text == "<" and absf(center(caption).x - center(back).x) <= 1, "Rune assembly centers its larger back glyph at %s" % extent)
			else:
				var group := arrow.get_global_rect().merge(caption.get_global_rect())
				check(group.get_center().distance_to(center(back)) <= 1 and absf(center(arrow).y - center(caption).y) <= 1, "The return-to-camp arrow and caption stay centered together at %s" % extent)
		forge.switch_mode("upgrade")
		await frames()
		for id in forge.state.owned_weapons:
			var tab: Control = forge.weapon_tabs.get_node("WeaponTab_" + id)
			var pos := tab.get_viewport_transform() * center(tab)
			point(root, pos, false)
			for down in [true, false]:
				press(root, pos, down, false)
				await frames(3)
			check(forge.selected_weapon_id == id, "The physical center of the %s tab selects it at %s" % [id, extent])
	forge.free()

func verify_editor() -> void:
	var editor := Editor.instantiate()
	root.add_child(editor)
	await frames()
	var form = editor.editor_panel
	for key in form.party_checks:
		var toggle: CheckBox = form.party_checks[key]
		check(absf(center(toggle).x - center(form.party_buttons[key]).x) <= 1 and is_equal_approx(toggle.size.x, toggle.get_combined_minimum_size().x), "The checkbox and its caption center below the portrait of %s" % key)
	editor.free()

func run() -> void:
	await verify_hud()
	await verify_settings_art()
	await verify_phase_badges()
	root.size = Vector2i(1280, 720)
	await verify_shop()
	await verify_forge()
	await verify_editor()
	print("Button alignment failures=", failures)
	quit(1 if failures else 0)
