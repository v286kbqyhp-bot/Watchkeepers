extends SceneTree
## 真实窗口验证钱包、价格、货币提示与交易输入。通过 CURRENCY_CAPTURE_DIR 可留存画面。
const CAMP := preload("res://camp/camp_scene.tscn")
const Amount := preload("res://art/currency/currency_amount.gd")
const DescriptionTitle := preload("res://art/ui/description_title.gd")
var failures := 0
var out := OS.get_environment("CURRENCY_CAPTURE_DIR")

func _init() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", message)

func frames(n := 3) -> void:
	for i in n:
		await process_frame

func point(where: Vector2) -> void:
	root.warp_mouse(where)
	var event := InputEventMouseMotion.new()
	event.position = where
	event.global_position = where
	root.push_input(event, true)

func click(where: Vector2) -> void:
	point(where)
	await frames()
	for held in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = where
		event.global_position = where
		event.pressed = held
		root.push_input(event, true)
		await frames(5)

func check_amount(amount: Amount, kind: StringName, expected: int) -> void:
	check(amount.icon.texture == Amount.texture_for(kind), "approved image for " + String(kind))
	check(amount.digits.get_parsed_text() == str(expected), "only digits are visible for " + String(kind))
	check(amount.accessibility_name.contains(str(expected)), "balance is announced")

func shown_tip(node: Node) -> Control:
	if node.name == &"CurrencyTooltip" and node is Control and node.is_visible_in_tree():
		return node
	for child in node.get_children(true):
		var tip := shown_tip(child)
		if tip:
			return tip
	return null

func hover(amount: Amount, over: Control, label: String) -> void:
	if not root.has_focus():
		root.grab_focus()
		await frames(4)
	point(over.get_global_rect().get_center())
	await create_timer(float(ProjectSettings.get_setting("gui/timers/tooltip_delay_sec", 0.5)) + 0.22).timeout
	await frames()
	var tip := shown_tip(root)
	check(tip != null, label + " opens by mouse")
	if tip == null:
		printerr("Hover position ", root.get_mouse_position(), ", target ", over.get_global_rect(), ", current control ", root.gui_get_hovered_control())
		return
	var title := tip.find_children("*", "RichTextLabel", true, false)[0] as DescriptionTitle
	var body := tip.find_children("*", "Label", true, false)[0] as Label
	check(title.get_parsed_text() == Amount.TITLES[amount.denomination] and body.text == Amount.DETAILS[amount.denomination], label + " explains the pointed currency")
	var tip_window := tip.get_window()
	var inside := Rect2(Vector2.ZERO, Vector2(root.size))
	var origin := Vector2(tip_window.position) if tip_window.is_embedded() else Vector2(tip_window.position - root.position)
	check(inside.encloses(Rect2(origin, Vector2(tip_window.size))), label + " fits in the window")
	check(not Rect2(origin, Vector2(tip_window.size)).intersects(amount.get_global_rect()), label + " keeps the hovered currency in view")
	if not out.is_empty():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(label + ".png"))
		tip_window.get_texture().get_image().save_png(out.path_join(label + "-popup.png"))
	if label == "camp-coin":
		var wallet_rect: Rect2 = amount.get_parent().get_parent().get_global_rect()
		var preview := wallet_rect.merge(Rect2(origin, Vector2(tip_window.size))).grow(7).intersection(inside)
		await check_title_motion(title, body, Rect2i(preview))
	point(Vector2(8, root.size.y - 8))
	await frames(5)
	check(shown_tip(root) == null, label + " closes after the pointer leaves")

func check_title_motion(title: DescriptionTitle, body: Label, preview: Rect2i) -> void:
	var font := title.get_theme_font("normal_font")
	var em := title.get_theme_font_size("normal_font_size")
	var strips: Array[Rect2i] = []
	var left := 0
	for i in title.caption.length():
		var right := roundi(font.get_string_size(title.caption.left(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, em).x)
		strips.append(Rect2i(Vector2i(title.global_position) + Vector2i(left, 0), Vector2i(right - left, ceili(title.size.y))))
		left = right
	var poses: Array[Array] = []
	var frequencies := {}
	var body_baseline := PackedByteArray()
	var deadline := Time.get_ticks_msec() + 4050
	while Time.get_ticks_msec() < deadline:
		await create_timer(0.035).timeout
		await RenderingServer.frame_post_draw
		if not is_instance_valid(title) or not is_instance_valid(body):
			check(false, "currency tooltip stayed open throughout the recording")
			return
		var shot := title.get_viewport().get_texture().get_image()
		var body_pixels := shot.get_region(Rect2i(body.get_global_rect())).get_data()
		if poses.is_empty():
			body_baseline = body_pixels
		check(body_baseline == body_pixels, "description stays pixel-still")
		var pose: Array = []
		for strip in strips:
			pose.append(hash(shot.get_region(strip).get_data()))
		poses.append(pose)
		frequencies[pose] = frequencies.get(pose, 0) + 1
		if not out.is_empty():
			root.get_texture().get_image().get_region(preview).save_png(out.path_join("title-%02d.png" % poses.size()))
	if DisplayServer.accessibility_should_reduce_animation():
		check(frequencies.size() == 1, "reduced motion keeps every title glyph at rest")
		return
	var resting: Array = poses[0]
	for pose: Array in frequencies:
		if frequencies[pose] > frequencies[resting]:
			resting = pose
	var took_off := {}
	var completed := false
	for pose in poses:
		if pose == resting:
			completed = completed or took_off.keys() == range(strips.size())
			took_off.clear()
			continue
		for letter in strips.size():
			if pose[letter] != resting[letter]:
				took_off[letter] = true
	check(frequencies.size() > strips.size() and completed, "each title glyph lifts from left to right and all return to their baseline")

func check_motion(amount: Amount, badge: Control) -> void:
	point(Vector2(8, root.size.y - 8))
	await frames()
	var icon_rect := Rect2i(amount.icon.get_global_rect())
	var digits_rect := Rect2i(amount.digits.get_global_rect())
	var first_icon := PackedByteArray()
	var variations := {}
	for i in 15:
		await create_timer(0.105).timeout
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		var icon_pixels := image.get_region(icon_rect).get_data()
		if i == 0:
			first_icon = icon_pixels
		check(icon_rect == Rect2i(amount.icon.get_global_rect()) and first_icon == icon_pixels, "icon pixels stay fixed throughout the wave")
		variations[hash(image.get_region(digits_rect).get_data())] = true
		if not out.is_empty():
			image.get_region(Rect2i(badge.get_global_rect())).save_png(out.path_join("wallet-%02d.png" % i))
	if not DisplayServer.accessibility_should_reduce_animation():
		check(variations.size() > 2, "rendered digits visibly change over one wave")

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Currency display requires a graphical window.")
		quit(1)
		return
	if not out.is_empty():
		DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1280, 720)
	root.grab_focus()
	var camp := CAMP.instantiate()
	root.add_child(camp)
	await frames(6)
	check_amount(camp.dust_amount, &"dust", camp.dust_balance_g)
	check_amount(camp.coin_amount, &"coin", camp.upgrade_coins)
	await hover(camp.dust_amount, camp.dust_amount.icon, "camp-crystal")
	await hover(camp.coin_amount, camp.coin_amount.digits, "camp-coin")
	camp.open_modal("catalog")
	await frames()
	var catalogue := camp.modal_host.find_children("*", "TabContainer", true, false)[0] as TabContainer
	check(catalogue.get_tab_control(0).get_child(0) is Label, "catalogue names without a description stay still")
	catalogue.current_tab = 1
	await frames()
	var entries := catalogue.get_current_tab_control()
	check(entries.get_child(0) is DescriptionTitle and entries.get_child(1) is Label, "catalogue animates the title of a described entry")
	camp.open_shop()
	await frames(6)
	var shop: Control = camp.active_subscene
	check_amount(shop.balance_amount, &"dust", camp.dust_balance_g)
	point(shop.slot_goods_hosts[0].get_global_rect().get_center())
	await create_timer(0.40).timeout
	check(shop.tooltip_visible_target and shop.tooltip_name.get_parsed_text() == shop.offers[0].name and shop.tooltip_desc.text == shop.offers[0].desc, "shop item hover uses its animated name and static description")
	var offer: Amount = shop.slot_prices[0]
	await hover(offer, offer.icon, "shop-price")
	var before: int = shop.balance_g
	var cost := offer.value
	await click(offer.digits.get_global_rect().get_center())
	check(shop.balance_g == before - cost and shop.sold_slots.has(0), "currency hover preserves purchase on release")
	await create_timer(1.1).timeout
	check_amount(shop.balance_amount, &"dust", before - cost)
	camp.close_subscene()
	await frames()
	check_amount(camp.dust_amount, &"dust", before - cost)
	camp.open_forge()
	await frames(8)
	var forge: Control = camp.active_subscene
	await check_motion(forge.dust_amount, forge.wallet_plaque)
	var socket: Control = forge.socket_items[0]
	point(socket.get_global_rect().get_center())
	await create_timer(0.42).timeout
	check(forge.item_hint.visible and forge.hint_title.get_parsed_text() == socket.item_title and forge.hint_body.text == socket.preview_text, "forge socket opens its title and description")
	check(forge.hint_title.get_global_rect().end.y <= forge.hint_body.global_position.y, "forge hint reserves space above the description")
	root.size = Vector2i(800, 600)
	await frames(8)
	await hover(forge.coin_amount, forge.coin_amount.icon, "forge-compact-coin")
	await hover(forge.dust_amount, forge.dust_amount.digits, "forge-compact-crystal")
	var buy := forge.find_child("OpenBuyCoinButton", true, false).get_node("Price") as Amount
	await click(buy.digits.get_global_rect().get_center())
	check(forge.active_modal == "buy_coin", "forge price opens the existing purchase dialog")
	var coins_before: int = forge.state.coins
	var icon_position: Vector2 = forge.coin_amount.icon.global_position
	var confirm := forge.find_child("ModalConfirmBuyCoinButton", true, false) as Control
	if confirm:
		await click(confirm.get_global_rect().get_center())
		await create_timer(1.0).timeout
	check_amount(forge.coin_amount, &"coin", coins_before + 1)
	check(forge.coin_amount.icon.global_position == icon_position and forge.wallet_card.scale == Vector2.ONE, "hammer feedback preserves the icon position")
	camp.close_subscene()
	await frames()
	check_amount(camp.coin_amount, &"coin", coins_before + 1)
	camp.queue_free()
	await frames()
	print("Currency display failures=", failures)
	quit(1 if failures else 0)
