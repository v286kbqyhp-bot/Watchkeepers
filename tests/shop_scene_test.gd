extends SceneTree
## 商店货位、营地出售与真实 GUI。设 SHOP_CAPTURE_DIR 可导出实机画面。

const SHOP_SCENE := preload("res://shop/shop_scene.tscn")
const CAMP_SCENE := preload("res://camp/camp_scene.tscn")
const ECONOMY := preload("res://economy/prototype.tres")
const Field := preload("res://battle/presentation/field_skin.gd")
const BookPopup := preload("res://art/ui/book_popup.gd")
const Checkpoint := preload("res://title/camp_checkpoint.gd")

var failures := 0
var capture_dir := OS.get_environment("SHOP_CAPTURE_DIR")
var stage: SubViewport


func _check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		push_error("FAIL: %s" % msg)


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	if DisplayServer.get_name() != "headless":
		root.set_flag(Window.FLAG_NO_FOCUS, true)
		process_frame.connect(func(): RenderingServer.force_draw(false))
	await _check_stock()
	await _check_redemption_save()
	if DisplayServer.get_name() != "headless":
		if not capture_dir.is_empty(): DirAccess.make_dir_recursive_absolute(capture_dir)
		await _check_sales()
	root.get_node("BackgroundMusic").queue_free()
	await process_frame
	await process_frame
	print("Shop scene test failures: %d" % failures)
	quit(1 if failures else 0)


func _check_stock() -> void:
	var shop: Control = SHOP_SCENE.instantiate()
	root.add_child(shop)
	await process_frame

	_check(shop.offers.size() == 8, "two rows of four counter slots")
	_check(shop.balance_g == 24, "initial balance should be 24")
	var rune_ids := {}
	for slot in [0, 1, 4, 5]:
		_check(shop.offers[slot].price_key == "rune", "the left four cases hold runes")
		rune_ids[shop.offers[slot].id] = true
	_check(rune_ids.size() == 4, "four distinct runes")
	_check(shop.offers[2].id == "crest_common", "a common crest stays available")
	for slot in [2, 3, 6, 7]:
		_check(shop.offers[slot].price_key in ["common_crest", "legendary_crest"], "right cases use the unlocked crest catalogue")

	var expected_rune_price: int = ECONOMY.price_g("rune", 1)
	var expected_crest_price: int = ECONOMY.price_g("common_crest", 1)
	_check(shop._price_of(shop.offers[0]) == expected_rune_price, "rune price matches economy table")
	_check(shop._price_of(shop.offers[2]) == expected_crest_price, "common crest price matches economy table")

	var purchased_events: Array = []
	shop.item_purchased.connect(func(slot: int, item: Dictionary, cost_g: int) -> void:
		purchased_events.append({"slot": slot, "id": item.id, "cost": cost_g})
	)
	var bought: bool = shop.buy_slot(0)
	_check(bought, "buy_slot(0) should succeed")
	_check(shop.balance_g == 24 - expected_rune_price, "balance should deduct rune price")
	_check(shop.sold_slots.has(0), "slot 0 should be marked sold")
	_check(purchased_events.size() == 1 and int(purchased_events[0].cost) == expected_rune_price, "item_purchased signal should fire with cost")
	_check(not shop.buy_slot(0), "buying already sold slot should return false")

	shop.set_balance_g(2)
	_check(not shop.buy_slot(2), "buying crest with insufficient dust should fail")
	_check(shop.balance_g == 2, "balance must stay unchanged on failed buy")
	shop._toggle_sell_mode()
	_check(shop.backpack.grid.get_child_count() == 0 and not shop.backpack.sale_button.is_visible_in_tree(), "standalone shop has an empty backpack")

	shop.queue_free()
	await process_frame


func _frames(amount: int) -> void:
	for i in amount: await process_frame
	while is_instance_valid(stage) and stage.has_meta(&"screen_fade"): await process_frame


func _check_redemption_save() -> void:
	var camp := CAMP_SCENE.instantiate()
	root.add_child(camp)
	var initial := Checkpoint.capture(camp)
	var path := "user://shop-test-%d.save" % OS.get_process_id()
	var legacy := initial.duplicate(true)
	legacy.camp.erase("redeemable_sales")
	_check(Checkpoint.write_slot(path, legacy) == OK and Checkpoint.read_slot(path, initial).camp.redeemable_sales.is_empty(), "older saves open with an empty sale history")
	camp.crest_progress["crest_common_1"] = {"experience": 9, "upgrades": []}
	var offer: Dictionary = camp._inventory_sale_items().filter(func(item): return item.uid == "crest_common_1")[0]
	_check(camp._sell_inventory_item(offer) == 3 and camp._sell_inventory_item(offer) < 0, "sale commits once per crest instance")
	var saved := Checkpoint.capture(camp)
	_check(Checkpoint.write_slot(path, saved) == OK, "pending redemptions save")
	var reopened := Checkpoint.read_slot(path, initial)
	_check(reopened == saved, "stored original price survives a save round trip")
	if not reopened.is_empty(): Checkpoint.restore(camp, reopened)
	_check(camp.redeem_crest("crest_common_1") and camp.crest_progress["crest_common_1"].experience == 9, "redeemed crest has the original experience")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	camp.queue_free()
	await process_frame


func _click(control: Control) -> void:
	await _frames(4)
	var at := control.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	stage.push_input(motion, true)
	await _frames(2)
	for held in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = at
		event.global_position = at
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
		event.pressed = held
		stage.push_input(event, true)
		await _frames(3)


func _capture(filename: String) -> void:
	if capture_dir.is_empty(): return
	_picture().save_png(capture_dir.path_join(filename + ".png"))


func _picture() -> Image:
	RenderingServer.force_draw(false)
	return stage.get_texture().get_image()


func _check_sales() -> void:
	stage = SubViewport.new()
	stage.size = Vector2i(1280, 720)
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	stage.notify_mouse_entered()
	var camp := CAMP_SCENE.instantiate()
	stage.add_child(camp)
	camp.expedition.equip("ranger_1", "weapon", "weapon_sword")
	var duplicate: Dictionary = camp.forge_state.add_inventory_rune("rune_value")
	var original_id: String = camp.forge_state.rune_inventory[0].uid
	camp.shop_progress = camp.ShopStock.create(camp.ShopStock.all_ids(), 93)
	camp.open_shop()
	var shop: Control = camp.active_subscene
	var pack: Control = shop.backpack
	var back := shop.ui_stage.get_node("ReturnToCampButton") as Button
	shop.bg_review.animate = false
	shop.bg_review.set_time(1.0)
	await _frames(18)
	var cabinet := _picture()
	_capture("01-buy")
	_check(back.accessibility_name == "返回营地" and back.size.x >= BookPopup.BACK_SIZE.x, "the toolbar has a full-sized return-to-camp target")
	_check(shop.settings_btn.is_visible_in_tree() and shop.settings_btn.accessibility_name == "设置", "the toolbar exposes a distinct settings entry")
	_check(shop.balance_card.get_theme_stylebox("panel").texture == Field.PAPER and shop.balance_amount.icon.custom_minimum_size.x == Field.CRYSTAL_ICON_SIZE, "wallet uses the battle frame and crystal size")
	_check(shop.ui_stage.get_node("RedemptionButton").position.y == 644, "one redemption button at the base of the right controls")
	_check(shop.mode_btn.face_color == Color("#8c2f2d") and shop.redeem_btn.face_color == Color("#362620"), "buy and redemption keep the original colors")
	await _click(shop.mode_btn)
	_check(shop.sell_mode and not shop.slot_roots[0].visible and not shop.slot_roots[4].visible, "entering sell clears both rows before the drawer settles")
	_check(not shop.buy_slot(0), "sell mode rejects purchase")
	var impact_samples: Array[Vector2] = []
	var record_impact := func(offset: Vector2): impact_samples.append(offset)
	pack.impact.connect(record_impact)
	for i in 35:
		_capture("rise-%02d" % i)
		await process_frame
	if not DisplayServer.accessibility_should_reduce_animation():
		_check(impact_samples.any(func(v): return v.y > 4) and impact_samples.any(func(v): return v.y < -3), "drawer lands with the settlement oscillation")
	_check(pack.drawer.position == pack.DRAWER_REST and shop.bg_review.content.position == Vector2.ZERO, "drawer stays inside the counter and shake settles")
	var drawer_frame: StyleBoxFlat = pack.drawer.get_node("Frame").get_theme_stylebox("panel")
	_check(pack.display_bay.clip_contents and drawer_frame.border_width_bottom == 0 and drawer_frame.border_width_left > 0 and drawer_frame.border_width_top > 0 and drawer_frame.border_width_right > 0, "drawer is clipped to the opening and has three borders")
	_check(pack.sale_button.get_parent().get_theme_stylebox("panel") is StyleBoxEmpty, "the sale button has no second enclosing frame")
	var background := _picture()
	for point in [Vector2i(540, 397), Vector2i(30, 480), Vector2i(1056, 477), Vector2i(534, 699)]:
		_check(background.get_pixelv(point) == cabinet.get_pixelv(point), "countertop and outer wood stay visible at %s" % point)
	_check(not pack.sale_button.is_visible_in_tree(), "no sell action before item selection")
	var staff := pack.grid.get_node("SaleItem_weapon_staff") as Button
	var staff_art := staff.get_child(0) as TextureRect
	_check(staff.accessibility_name == "法杖" and staff_art.texture.atlas == Field.Book.INK_ART, "staff shows its forge illustration and short name")

	var balance: int = camp.dust_balance_g
	var rune_cell := pack.grid.get_node("SaleItem_" + String(duplicate.uid)) as Button
	await _click(rune_cell)
	await _frames(15)
	_check(shop.tooltip_visible_target and shop.tooltip_name.get_parsed_text() == "价值符文", "click shows the inventory item in the shop detail card")
	_check(shop.tooltip_card.get_global_rect().end.y < rune_cell.get_global_rect().position.y and pack.sale_button.is_visible_in_tree(), "card above the item and sale action below")
	_capture("02-sell")
	await _click(pack.sale_button)
	_check(pack.confirmation.visible and pack.cancel_button.has_focus(), "sell opens the modal with cancel focused")
	_check(camp.dust_balance_g == balance and camp.forge_state.find_inventory_index(duplicate.uid) >= 0, "first confirmation stage moves no funds or items")
	_capture("03-confirm")
	_check(pack.confirmation.find_child("TradeSettingsButton", true, false) == null, "trade confirmation has no settings entry")
	await _click(pack.cancel_button)
	_check(not pack.confirmation.visible and camp.dust_balance_g == balance, "cancelling preserves the quote and inventory")
	await _click(pack.sale_button)
	await _click(pack.confirm_button)
	var gain: int = ECONOMY.resale_g(ECONOMY.price_g("rune", 1)) + 1
	_check(camp.forge_state.find_inventory_index(duplicate.uid) < 0 and camp.forge_state.find_inventory_index(original_id) >= 0, "only the selected duplicate rune is sold")
	_check(shop.balance_g == balance + gain and camp.dust_balance_g == shop.balance_g and camp.forge_state.dust_g == shop.balance_g, "sale proceeds appear exactly once in all wallets")
	await _frames(35)
	_capture("04-sold")

	await _click(pack.grid.get_node("SaleItem_weapon_sword"))
	await _frames(13)
	await _click(pack.sale_button)
	_check(pack._notes.text.contains("卸下") and pack._notes.text.contains("符文"), "second confirmation discloses the equipped weapon and its sockets")
	await _click(pack.confirm_button)
	_check(not camp.owned_weapons.has("weapon_sword") and not camp.forge_state.weapon_rune_slots.has("weapon_sword") and camp.expedition.loadout("ranger_1").weapon == null, "weapon sale clears its slots and loadout")

	await _click(shop.mode_btn)
	await _frames(15)
	_check(not shop.sell_mode and not pack.drawer.visible and shop.slot_roots[4].visible, "switching back restores the purchase cases")
	var veteran_slot: int = shop.offers.find_custom(func(item): return item.get("id") == "crest_veteran")
	_check(veteran_slot >= 0, "unlocked UP is among the current offers")
	await _click(shop.slot_price_btns[veteran_slot])
	_check(shop.sold_slots.has(veteran_slot) and camp.owned_crests.any(func(id): return id.begins_with("crest_veteran_")), "buying UP creates a real typed crest instance")
	await _click(shop.settings_btn)
	_check(shop.settings.visible and shop.settings.options.screen_size.has_focus(), "shop opens the same display options as battle")
	_capture("05-settings")
	await _click(shop.settings.options.close_button)
	_check(not shop.settings.visible and shop.settings_btn.has_focus(), "settings close back to the same shop")
	await _click(shop.ui_stage.get_node("RedemptionButton"))
	await _frames(35)
	_check(shop.redeem_mode and pack.drawer.visible and not camp.modal_host.visible and not shop.buy_slot(0), "redemption uses the same drawer and hides counter merchandise")
	await _click(pack.grid.get_node("SaleItem_" + String(duplicate.uid)))
	await _frames(15)
	_capture("06-redeem")
	await _click(pack.sale_button)
	var rune_price: int = ECONOMY.price_g("rune", 1)
	var before: int = camp.dust_balance_g
	_check(pack.confirmation.visible and pack.confirm_button.text == "确认赎回" and pack._quote.value == rune_price, "same confirmation shows the original store price")
	_capture("07-redeem-confirm")
	await _click(pack.confirm_button)
	_check(camp.dust_balance_g == before - rune_price and shop.balance_g == camp.dust_balance_g and camp.forge_state.find_inventory_index(duplicate.uid) >= 0 and not camp.redeemable_sales.has(duplicate.uid), "redeeming restores the same rune at full price")
	await _click(pack.grid.get_node("SaleItem_weapon_sword"))
	await _frames(15)
	await _click(pack.sale_button)
	await _click(pack.confirm_button)
	_check(camp.owned_weapons.has("weapon_sword") and camp.forge_state.get_slots("weapon_sword")[0].rune_id == "rune_sharp", "weapon redemption preserves the fitted rune")
	await _click(shop.redeem_btn)
	await _frames(35)
	stage.size = Vector2i(800, 600)
	await _frames(8)
	await _click(shop.mode_btn)
	await _frames(35)
	_check(shop.sell_mode, "compact viewport actually enters sell mode")
	if not shop.sell_mode:
		stage.queue_free()
		return
	await _click(pack.grid.get_node("SaleItem_" + original_id))
	await _frames(14)
	await _click(pack.sale_button)
	_check(pack.confirmation.visible and Rect2(Vector2.ZERO, Vector2(stage.size)).encloses(pack.confirm_button.get_global_rect()), "compact viewport presents the whole confirmation path")
	_capture("08-compact")
	await _click(pack.cancel_button)
	await _click(back)
	_check(camp.active_subscene_kind.is_empty(), "back chevron returns to camp")
	stage.queue_free()
	await process_frame
