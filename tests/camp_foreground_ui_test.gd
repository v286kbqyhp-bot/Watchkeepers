extends SceneTree
## 营地导航、前景时间线、镜头分层与真实渲染；Mac GPU 验证。
var failures := 0
var camp: Control
var out := OS.get_environment("CAMP_CAPTURE_DIR")
func _init() -> void:
	if out.is_empty():
		out = "res://../docs/art/camp/foreground-ui"
	if "--review" in OS.get_cmdline_user_args(): review.call_deferred()
	else: run.call_deferred()
func review() -> void:
	root.title = "营地 · 前景与导航审阅"
	root.size = Vector2i(1280,720)
	camp = load("res://camp/camp_scene.tscn").instantiate()
	root.add_child(camp)
	await frames(4)
	camp.get_node("CampWorld/04_ForegroundCliffBlur/MysteryShadowSlot").apply_time(24)

func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		printerr("FAIL: ",message)
func frames(n:=4) -> void:
	for i in n: await process_frame
func capture(label: String) -> void:
	await frames()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path(out.path_join(label + ".png")))
func click_control(control: Control) -> void:
	# 等待容器排版后，再按实际 Viewport 坐标派发输入。
	await frames(4)
	await click_at(control.get_global_rect().get_center())

func move_pointer(pt: Vector2) -> void:
	if not root.has_focus():
		root.grab_focus()
		await frames(4)
	var motion := InputEventMouseMotion.new()
	motion.position=pt
	root.push_input(motion)
	await frames(1)

func click_at(pt: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	await move_pointer(pt)
	for held in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index=button
		event.pressed=held
		event.position=pt
		root.push_input(event)
		await frames(4 if held else 1)

func drag_item(from: Control, to: Control) -> bool:
	var start := from.get_global_rect().get_center()
	var end := to.get_global_rect().get_center()
	await move_pointer(start)
	var press := InputEventMouseButton.new()
	press.position = start
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	root.push_input(press)
	await frames(3)
	var step := start.lerp(end, 0.15)
	var pointer := start
	for pt in [step, end]:
		var motion := InputEventMouseMotion.new()
		motion.position = pt
		motion.relative = pt - pointer
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		pointer = pt
		root.push_input(motion)
		await frames(3)
	var grabbed := root.gui_is_dragging()
	var release := InputEventMouseButton.new()
	release.position = end
	release.button_index = MOUSE_BUTTON_LEFT
	root.push_input(release)
	await frames(4)
	return grabbed

func check_shop_layout(shop: Control, expected: Rect2, margin: Vector2i) -> void:
	var background: Sprite2D = shop.bg_review.preview
	check((background.global_transform * background.get_rect()).is_equal_approx(expected), "shop counter fits %s" % root.size)
	check(shop.ui_stage.get_global_rect().is_equal_approx(expected), "shop controls align with counter at %s" % root.size)
	var back := camp.subscene_host.find_child("ReturnToCampButton", true, false) as Control
	check(back != null and expected.encloses(back.get_global_rect()), "return button sits inside the shop")
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	for point in [margin, image.get_size() - Vector2i.ONE - margin]:
		check(image.get_pixelv(point).to_html(false) == "120d11", "shop margin covers the camp at %s" % point)

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	root.size=Vector2i(1280,720)
	camp=load("res://camp/camp_scene.tscn").instantiate()
	root.add_child(camp)
	await frames(8)
	var observer: Sprite2D=camp.get_node("CampWorld/04_ForegroundCliffBlur/MysteryShadowSlot")
	observer.animation_paused=true
	var home:Vector2=observer.home_position
	for spec in [[0.0,"absent"],[19.9,"absent"],[21.0,"arriving"],[24.0,"staying"],[143.9,"staying"],[144.0,"turning"],[146.0,"leaving"],[151.5,"absent"],[171.49,"absent"],[171.5,"arriving"],[175.5,"staying"]]:
		observer.apply_time(spec[0])
		check(observer.phase==spec[1],"observer phase at %s"%spec[0])
	observer.apply_time(24)
	check(observer.position==home,"arrival keeps authored home position")
	# 新版近景按画面下缘裁切，不再以可见鞋脚贴侧视山顶作为标准。
	var bottom:Vector2=observer.to_global(Vector2(75,399))
	check(bottom.y>root.size.y,"lower body stays outside the camera frame")
	var frame_0:int=observer.frame
	observer.apply_time(26)
	check(observer.frame!=frame_0,"breathing frame advances")
	check(camp.get_node("03c_CampLens").z_index==14,"lens below foreground")
	check(camp.get_node("CampWorld/04_ForegroundCliffBlur").z_index==15,"foreground after lens")
	check(camp.ui_stage.z_index==30,"UI after foreground")
	check(camp.ui_stage.get_node_or_null("GuardianBays")==null,"no loadout bays on hub")
	check(camp.ui_stage.get_node_or_null("ScavengerButton")==null,"no standalone redemption on hub")
	observer.apply_time(0)
	var nav_names: Array[StringName] = []
	for button in camp.nav_buttons:
		nav_names.append(button.name)
	check(nav_names == [&"BlacksmithButton", &"ShopButton", &"EquipmentButton", &"DeployButton"], "camp navigation order")
	check(camp.ui_stage.get_node_or_null("CampNavigation") == null, "facilities and Start have no spanning backplate")
	var frame: TextureRect = camp.facility_backplate
	check(frame.position.x == 0.0 and frame.size.x > frame.size.y, "the illustration and labels share a wide frame at the left edge")
	check(camp.facility_illustration.get_parent() == frame, "the facility scene sits inside the frame")
	check(camp.deploy_btn.accessibility_name == "开始", "the separate button says Start")
	check(camp.ui_stage.get_node_or_null("CatalogButton") == null, "catalog button removed from the hub")
	for dimensions in [Vector2i(1280,720),Vector2i(800,600),Vector2i(1150,647),Vector2i(1600,1000)]:
		root.size=dimensions
		await frames(5)
		var bounds := root.get_visible_rect()
		var prev:=Rect2()
		for button in camp.nav_buttons:
			var rect:Rect2=button.get_global_rect()
			check(bounds.encloses(rect),"navigation contained %s/%s"%[dimensions,button.name])
			check(rect.size.y>=44,"minimum target height")
			check(prev.size==Vector2.ZERO or not prev.intersects(rect),"navigation not overlapping")
			prev=rect
		check(camp.nav_buttons[2].get_global_rect().end.x < bounds.get_center().x, "the three facilities stay on the left")
		var start: Rect2 = camp.deploy_btn.get_global_rect()
		check(is_equal_approx(start.end.x, bounds.end.x) and is_equal_approx(bounds.end.y - start.end.y, 24), "Start is a flush bottom-right tab")
		var plaque: Rect2 = camp.wallet.get_global_rect()
		check(bounds.encloses(plaque) and plaque.position.is_equal_approx(Vector2(24, 20)), "the wallet and tax sit in the top-left plaque")
		check(not plaque.intersects(frame.get_global_rect()), "resource plaque stays clear of facilities")
		check(absf(camp.tax_icon.get_global_rect().get_center().y - plaque.get_center().y) < 4, "tax shares the currency line")
		check(camp.ui_stage.get_node_or_null("CampHeader") == null and camp.tax_icon.texture == camp.TAX_CROWN, "tax uses the same crown as the settlement")
		await capture("hub-%dx%d"%[dimensions.x,dimensions.y])
	root.size=Vector2i(1280,720)
	await frames()
	for point in [camp.tax_icon.get_global_rect().get_center(), camp.tax_value.get_global_rect().get_center()]:
		await move_pointer(point)
		var hovered := root.gui_get_hovered_control()
		check(hovered == camp.tax_chip and "下次税收" in hovered.get_tooltip(), "crown and value share a tax tooltip")
	await frames(45)
	await capture("tax-hover")
	var forge_entry: Control = camp.ui_stage.get_node("BlacksmithButton")
	var shop_entry: Control = camp.ui_stage.get_node("ShopButton")
	var prep_entry: Control = camp.ui_stage.get_node("EquipmentButton")
	var picture := Rect2i(Vector2i(frame.global_position) + Vector2i(28, 72), Vector2i(98, 108))
	await RenderingServer.frame_post_draw
	var forge_view := root.get_texture().get_image().get_region(picture).get_data()
	await move_pointer(shop_entry.get_global_rect().get_center())
	await frames(16)
	var shop_hover_box: Rect2 = shop_entry.facility_rect()
	check(shop_hover_box.position.x < 8 and shop_hover_box.end.x > shop_entry.size.x + 20.0, "hovered label extends right from the illustration seam")
	check(forge_entry.facility_rect().position.y < -8.0 and prep_entry.facility_rect().position.y > 8.0, "neighbors make room on both sides")
	await capture("hub-hover")
	var shop_view := root.get_texture().get_image().get_region(picture).get_data()
	check(forge_view != shop_view, "shop hover reveals a different scene in the same illustration frame")
	await move_pointer(Vector2(640, 240))
	await frames(16)
	for button in [forge_entry, shop_entry, prep_entry]:
		check(button.facility_rect().is_equal_approx(Rect2(Vector2.ZERO, button.size)), "labels return to their starting position")
	await move_pointer(prep_entry.get_global_rect().get_center())
	await frames(16)
	await capture("hub-battle-prep-hover")
	var prep_view := root.get_texture().get_image().get_region(picture).get_data()
	check(prep_view != forge_view and prep_view != shop_view, "battle prep hover reveals the campfire scene")
	var expanded: Rect2 = prep_entry.facility_rect()
	var extended_point := prep_entry.position + Vector2(expanded.end.x - 24.0, expanded.get_center().y)
	check(not prep_entry.get_global_rect().has_point(extended_point), "the hover test uses the visibly extended area")
	var visible_color := root.get_texture().get_image().get_pixelv(Vector2i(extended_point))
	check(visible_color.r > 0.5 and visible_color.g > 0.30 and visible_color.b < 0.62, "the extended hit lands on the lit tab art")
	await click_at(extended_point)
	check(camp.current_modal_id == "squad", "battle prep opens from the actual menu")
	var prep: Control = camp.battle_prep
	check(prep.character_tabs.get_node_or_null("ranger_2") == null, "only recruited characters can be selected")
	check(prep.find_child("DepartToggle", true, false) == null, "the equipment book has no participation switches")
	check(camp.modal_backdrop.color == Color.BLACK, "battle prep fully covers the camp with a black background")
	check(prep._character_experience.is_visible_in_tree() and prep._character_experience.text == "0", "the character page shows equipped crest experience with no hover")
	check(prep._figure.texture.atlas.get_size() == Vector2(160, 160), "the equipment figure uses a fresh source render rather than the 80px camp atlas")
	await capture("prep-first-mission")
	var sword := prep.inventory.get_node("weapon_sword") as Control
	check(prep.inventory.get_node_or_null("crest_common_1") != null, "weapons and crests share one backpack grid")
	var common_art: TextureRect = prep.inventory.get_node("crest_common_1/ItemArt")
	var sky_art: TextureRect = prep.inventory.get_node("crest_sky_1/ItemArt")
	check(common_art.texture.resource_path.ends_with("crest_common_color.png") and sky_art.texture.resource_path.ends_with("crest_sky_color.png"), "the two crests use their own inventory artwork")
	await move_pointer(sky_art.get_parent().get_global_rect().get_center())
	var item_card := prep.get_node("ItemCard") as Control
	check(item_card.visible and item_card.value.text == "0" and not item_card.traits.visible, "an untrained crest shows XP and leaves out upgrade rows")
	var frame_style := item_card.get_theme_stylebox("panel") as StyleBoxFlat
	var currency_tip: Control = camp.dust_amount._make_custom_tooltip("")
	var currency_style := currency_tip.get_theme_stylebox("panel") as StyleBoxFlat
	check(frame_style != null and frame_style.bg_color == currency_style.bg_color and frame_style.border_color == currency_style.border_color and frame_style.border_width_left == currency_style.border_width_left and item_card.size.x < 244, "the crest card shares the currency tooltip's plain surface and thin border")
	currency_tip.free()
	await capture("prep-sky-hover")
	await move_pointer(sword.get_global_rect().get_center())
	await frames(24)
	var video := item_card.preview.content as VideoStreamPlayer
	check(item_card.visible and item_card.heading.caption == "长剑" and item_card.value.text == "2" and item_card._conditional.text == "满血 +1", "the sword name and actual damage lead the tooltip")
	check(video != null and video.is_playing() and video.stream.resource_path.ends_with("eirvanna-ground-sword.ogv"), "the unequipped sword uses the selected character's battle recording")
	check(item_card.heading.get_theme_font_size("normal_font_size") >= 24 and item_card.description.get_theme_font_size("font_size") == 14, "title and effect use visibly different size roles")
	check(item_card.size.y < 215 and video.size == Vector2(110, 95) and video.global_position.x > item_card.value.global_position.x,
		"the compact recording sits to the right of attack (card %s, minimum %s, recording %s)" % [item_card.size, item_card.get_combined_minimum_size(), video.size])
	await capture("prep-sword-hover")
	var attack_frame: Image = video.get_video_texture().get_image()
	await frames(32)
	await RenderingServer.frame_post_draw
	check(attack_frame.get_data() != video.get_video_texture().get_image().get_data(), "decoded attack pixels advance during hover")
	await move_pointer(Vector2(15, 15))
	check(not item_card.visible and video != null and not video.is_playing(), "leaving a weapon dismisses the tooltip and stops the recording")
	await click_control(prep.inventory.get_node("weapon_bow"))
	check(camp.active_subscene_kind == "forge" and camp.active_subscene.selected_weapon_id == "weapon_bow", "clicking the backpack bow opens its own upgrade page")
	check(camp.expedition.loadout("ranger_1").weapon == "weapon_staff", "forge navigation never changes the equipped weapon")
	camp.close_subscene()
	await click_control(prep_entry)
	prep = camp.battle_prep
	sword = prep.inventory.get_node("weapon_sword")
	check(await drag_item(sword, prep.crest_slot), "the actual weapon is draggable")
	check(not prep.confirm_equipment.visible and camp.expedition.loadout("ranger_1").weapon == "weapon_staff", "the crest slot rejects a weapon")
	check(await drag_item(sword, prep.weapon_slot), "a weapon drags to its matching slot")
	check(prep.confirm_equipment.visible and camp.expedition.loadout("ranger_1").weapon == "weapon_staff", "dropping a weapon opens confirmation without changing gear")
	await capture("prep-confirm-weapon")
	await click_control(prep.cancel_equipment)
	check(not prep.confirm_equipment.visible and camp.expedition.loadout("ranger_1").weapon == "weapon_staff", "cancel leaves the weapon equipped")
	check(await drag_item(sword, prep.weapon_slot), "the cancelled weapon remains draggable")
	await click_control(prep.confirm_equipment)
	check(camp.expedition.loadout("ranger_1").weapon == "weapon_sword", "confirm equips the real weapon")
	var current_stats: Label = prep.weapon_slot.find_child("CurrentStats", true, false)
	check(current_stats.is_visible_in_tree() and "攻击力 2" in current_stats.text and "满血 +1" in current_stats.text, "current weapon stats refresh on confirmed equip and remain available for comparison")
	check(prep.weapon_slot.find_child("RuneStone", true, false) != null, "weapon change displays its equipped rune")
	check(camp.recruit_character("elf") and camp.recruit_character("druid"), "companions can join battle prep")
	camp.crest_progress["crest_sky_1"] = {"experience":25, "upgrades":["生命值加成"]}
	camp.forge_state._set_slot_direct("weapon_bow", 0, "rune_tough", false, 0)
	camp.forge_state.weapon_upgrades["weapon_bow"]["bow_hp"] = true
	await frames()
	await click_control(prep.character_tabs.get_node("ranger_2"))
	check(prep.character_id == "ranger_2" and "长弓" in prep.weapon_slot.accessibility_name, "character tab reads the selected loadout")
	check(prep._character_experience.text == "25", "the XP readout follows the selected character's equipped crest")
	await move_pointer(Vector2(15, 15))
	await capture("prep-elf")
	await click_control(prep.character_tabs.get_node("ranger_3"))
	await move_pointer(Vector2(15, 15))
	await capture("prep-druid")
	await click_control(prep.character_tabs.get_node("ranger_2"))
	check(not await drag_item(prep.inventory.get_node("weapon_sword"), prep.weapon_slot), "already equipped weapons cannot be dragged off another character")
	check(not prep.confirm_equipment.visible and camp.expedition.loadout("ranger_2").weapon == "weapon_bow", "a weapon carried by someone else cannot be taken implicitly")
	await move_pointer(prep.crest_slot.get_global_rect().get_center())
	await move_pointer(prep.weapon_slot.get_global_rect().get_center())
	item_card = prep.get_node("ItemCard")
	video = item_card.preview.content as VideoStreamPlayer
	check(video != null and video.stream.resource_path.ends_with("elf-air-bow-pull.ogv"), "the equipped bow demonstrates its wearer's air and pull variant")
	check("生命 3" in item_card.attributes.text and "拉近" in item_card.description.text, "forged stats and targeting modifiers are live")
	check(prep.weapon_slot.find_child("RuneStone", true, false) != null, "the equipped bow renders the rune used by its recording")
	await capture("prep-air-bow-hover")
	await click_control(prep.weapon_slot)
	check(camp.active_subscene_kind == "forge" and camp.active_subscene.selected_weapon_id == "weapon_bow", "clicking the equipped bow opens the same weapon in the forge")
	await capture("prep-bow-forge")
	camp.close_subscene()
	await click_control(prep_entry)
	prep = camp.battle_prep
	await click_control(prep.character_tabs.get_node("ranger_2"))
	await click_at(prep.weapon_slot.get_global_rect().get_center(), MOUSE_BUTTON_RIGHT)
	check(prep.confirm_equipment.visible and camp.expedition.loadout("ranger_2").weapon == "weapon_bow", "right click preserves the weapon removal confirmation")
	await click_control(prep.cancel_equipment)
	await click_control(prep.crest_slot)
	check(prep.confirm_equipment.visible and camp.expedition.loadout("ranger_2").crest == "crest_sky_1", "unequip also waits for confirmation")
	await click_control(prep.confirm_equipment)
	check(camp.expedition.loadout("ranger_2").crest == null, "a confirmed crest removal releases it to the backpack")
	check(prep._character_experience.text == "—", "an empty crest slot does not show another character's XP")
	await click_control(prep.find_child("ReturnToCampButton", true, false))
	await click_control(camp.deploy_btn)
	check(camp.active_subscene_kind.is_empty() and camp.expedition.party_snapshot().is_empty(), "missing crests block the expedition without skipping a member")
	check("凯尔" in camp.toast_label.text and "布兰" in camp.toast_label.text and "商店购买" in camp.toast_label.text, "the Start notice names every missing crest and points to the shop")
	var notice: Rect2 = camp.toast_panel.get_global_rect()
	check(notice.size.y < 85 and notice.end.y < camp.deploy_btn.get_global_rect().position.y, "the crest notice stays compact above Start")
	await capture("missing-crest")
	await click_control(prep_entry)
	prep = camp.battle_prep
	await click_control(prep.character_tabs.get_node("ranger_1"))
	check(await drag_item(prep.inventory.get_node("crest_sky_1"), prep.crest_slot), "the actual crest drags to the crest slot")
	check(prep.confirm_equipment.visible and camp.expedition.loadout("ranger_1").crest == "crest_common_1", "a crest also waits for confirmation")
	await capture("prep-confirm-crest")
	await click_control(prep.confirm_equipment)
	check(camp.expedition.loadout("ranger_1").crest == "crest_sky_1", "confirm equips the real crest")
	check(prep._character_experience.text == "25", "equipping a crest refreshes the static XP readout immediately")
	var equipped_art := prep.crest_slot.find_child("ItemArt", true, false) as TextureRect
	check(equipped_art.texture.resource_path.ends_with("crest_sky_color.png"), "the equipped sky crest uses the same correct artwork")
	await move_pointer(Vector2(15, 15))
	await capture("prep-character-experience")
	await move_pointer(prep.crest_slot.get_global_rect().get_center())
	item_card = prep.get_node("ItemCard")
	check(item_card.value.text == "25" and item_card.traits.text == "升级 · 生命值加成", "the hovered crest reads the same real XP and earned upgrades")
	await capture("prep-crest-upgrade")
	await click_control(prep.inventory.get_node("crest_common_1"))
	await click_control(prep.confirm_equipment)
	check(prep._character_experience.text == "0", "returning to the untrained crest restores its own XP")
	await click_control(prep.character_tabs.get_node("ranger_2"))
	await click_control(prep.inventory.get_node("crest_sky_1"))
	await click_control(prep.confirm_equipment)
	await click_control(prep.character_tabs.get_node("ranger_1"))
	await capture("prep-party")
	var panel := camp.modal_host.get_node("Content") as Control
	var equipment_page := panel.find_child("EquipmentPage", true, false) as Control
	var backpack_page := panel.find_child("BackpackPage", true, false) as Control
	check(prep.character_tabs.get_global_rect().end.x <= equipment_page.get_global_rect().position.x, "the only character tabs are at the left edge of the equipment page")
	check(equipment_page.get_global_rect().end.x < backpack_page.get_global_rect().position.x, "the backpack is the separate right-hand page")
	# 接下来用实际布局宽度触发窄版配装与商店留边。
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(800,600)
	await capture("prep-800x600")
	check(root.get_visible_rect().encloses(panel.get_global_rect()), "battle prep stays inside a narrow window")
	await move_pointer(prep.inventory.get_node("weapon_sword").get_global_rect().get_center())
	await frames(8)
	item_card = prep.get_node("ItemCard")
	check(item_card.visible and root.get_visible_rect().encloses(item_card.get_global_rect()), "weapon hover remains within the compact viewport")
	check(not item_card.get_global_rect().intersects(prep._experience_plate.get_global_rect()), "the hover card keeps character experience fully readable")
	check(not item_card.get_global_rect().intersects(prep.weapon_slot.get_global_rect()), "the backpack hover leaves the current weapon visible in the compact viewport")
	await capture("prep-weapon-800x600")
	await move_pointer(prep.inventory.get_node("weapon_staff").get_global_rect().get_center())
	await frames(8)
	check(item_card.heading.caption == "法杖" and item_card.size.y < 215 and root.get_visible_rect().encloses(item_card.get_global_rect()), "the staff title and effect fit the compact card")
	await capture("prep-staff-800x600")
	camp._close_modal()
	root.size=Vector2i(1280,720)
	await frames()
	var forge_button = camp.ui_stage.get_node("BlacksmithButton")
	forge_button.grab_focus()
	check(forge_button.focus_outline.visible,"keyboard focus is visible above button")
	var key:=InputEventAction.new()
	key.action="ui_accept"
	key.pressed=true
	root.push_input(key)
	await frames()
	check(camp.active_subscene_kind=="forge","keyboard opens the forge")
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	root.push_input(escape)
	await frames()
	check(camp.active_subscene_kind.is_empty() and forge_button.has_focus(), "return restores forge button focus")
	root.size = Vector2i(800, 600)
	await frames()
	var camp_title := root.title
	await click_control(camp.nav_buttons[1])
	check(camp.active_subscene_kind=="shop","shop real input")
	check(root.size == Vector2i(800, 600) and root.title == camp_title, "entering the shop preserves the game window")
	check(observer.animation_paused,"observer paused behind shop")
	var shop:Control=camp.active_subscene
	camp.open_modal("catalog")
	check(camp.current_modal_id.is_empty() and not camp.modal_host.visible and shop.can_process(), "removed catalog route leaves the shop interactive")
	await check_shop_layout(shop, Rect2(0, 75, 800, 450), Vector2i(400, 38))
	root.size = Vector2i(1440, 720)
	await frames()
	await check_shop_layout(shop, Rect2(80, 0, 1280, 720), Vector2i(24, 360))
	root.size = Vector2i(1280, 720)
	await frames()
	await click_control(shop.ui_stage.get_node("RedemptionButton"))
	await frames(35)
	var backpack: Control = shop.backpack
	check(shop.redeem_mode and backpack.drawer.visible and not camp.modal_host.visible, "redemption uses the shop drawer")
	await click_control(backpack.grid.get_node("SaleItem_crest_common_2"))
	await frames(15)
	await capture("shop-redemption")
	var old_balance: int = camp.dust_balance_g
	await click_control(backpack.sale_button)
	check(backpack.confirmation.visible and backpack.confirm_button.text == "确认赎回", "redemption has a second confirmation")
	await click_control(backpack.confirm_button)
	check(camp.dust_balance_g == old_balance - 6, "redemption costs the original price")
	check(shop.balance_g == camp.dust_balance_g, "shop balance synchronized after redemption")
	check(camp.redeemable_crests.is_empty(), "redemption removed entry")
	check(not camp.redeem_crest("crest_common_2") and camp.dust_balance_g == old_balance - 6, "duplicate redeem cannot charge twice")
	check(camp.expedition.loadout("ranger_3").crest == "crest_common_2", "existing auto-equip preserved")
	await click_control(shop.redeem_btn)
	check(camp.active_subscene_kind == "shop" and not shop.redeem_mode, "closing redemption returns to purchasing")
	camp.close_subscene()
	check(not observer.animation_paused,"observer resumes on return")
	camp._meet_companions()
	await click_control(camp.deploy_btn)
	check(camp.active_subscene_kind == "battle", "the right-hand Start enters the real battle scene")
	check(camp.expedition.party_snapshot().size() == 3, "every recruited character departs once the crests are equipped")
	camp.close_subscene()
	observer.animation_paused=true
	observer.apply_time(0)
	await capture("observer-absent")
	observer.apply_time(24)
	await capture("observer-present")
	observer.apply_time(26)
	await capture("observer-breath")
	print("Camp foreground UI failures=",failures)
	quit(failures)
