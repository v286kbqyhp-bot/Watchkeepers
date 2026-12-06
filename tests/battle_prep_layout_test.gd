extends SceneTree
## 在独立 GPU Viewport 中操作正式营地，不与其他图形测试争用系统焦点。
var failures := 0
var camp: Control
var stage: SubViewport
var out := OS.get_environment("CAMP_CAPTURE_DIR")

func _init() -> void:
	if out.is_empty(): out = "/tmp/watchkeepers-prep-layout"
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", message)

func frames(count := 4) -> void:
	for i in count: await process_frame
	while is_instance_valid(stage) and stage.has_meta(&"screen_fade"): await process_frame

func capture(label: String) -> void:
	await settle_navigation()
	await frames()
	await RenderingServer.frame_post_draw
	stage.get_texture().get_image().save_png(out.path_join(label + ".png"))

func click_control(control: Control) -> void:
	await settle_navigation()
	await frames(4)
	await click_at(control.get_global_rect().get_center())
	await settle_navigation()

func settle_navigation() -> void:
	for frame in 180:
		if not stage.has_meta(&"screen_fade"): return
		await process_frame
	check(false, "navigation fade completes before inspecting or operating the page")

func click_at(point: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	await move_pointer(point)
	for held in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = button
		event.pressed = held
		stage.push_input(event, true)
		await frames(4 if held else 2)


func move_pointer(pt: Vector2) -> void:
	# GPU 实际渲染正式场景；输入只进入该 Viewport，不争用系统鼠标。
	var motion := InputEventMouseMotion.new()
	motion.position = pt
	stage.push_input(motion, true)
	await frames(2)

func drag_item(from: Control, to: Control) -> bool:
	await frames(4)
	var start := from.get_global_rect().get_center()
	var end := to.get_global_rect().get_center()
	await move_pointer(start)
	var press := InputEventMouseButton.new()
	press.position = start
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	stage.push_input(press, true)
	await frames(4)
	var previous := start
	for point in [start.lerp(end, 0.15), end]:
		var motion := InputEventMouseMotion.new()
		motion.position = point
		motion.relative = point - previous
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		stage.push_input(motion, true)
		previous = point
		await frames(4)
	var grabbed := stage.gui_is_dragging()
	var release := InputEventMouseButton.new()
	release.position = end
	release.button_index = MOUSE_BUTTON_LEFT
	stage.push_input(release, true)
	await frames(8)
	return grabbed

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	# 让宿主在无焦点状态下完成启动，正式控件的 Window 失焦回调仍保持连接。
	get_root().set_flag(Window.FLAG_NO_FOCUS, true)
	stage = SubViewport.new()
	stage.size = Vector2i(1280, 720)
	stage.gui_disable_input = false
	stage.handle_input_locally = true
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(stage)
	stage.notify_mouse_entered()
	camp = load("res://camp/camp_scene.tscn").instantiate()
	stage.add_child(camp)
	await create_timer(1.0).timeout
	if OS.get_environment("PREP_NAV_ONLY") == "1": print("Navigation check: opening backpack")
	await click_control(camp.ui_stage.get_node("EquipmentButton"))
	if OS.get_environment("PREP_NAV_ONLY") == "1": print("Navigation check: backpack opened")
	await frames(12)
	var prep = camp.battle_prep
	check(prep != null and camp.current_modal_id == "squad", "real camp navigation opens battle prep")
	var back: Button = prep.find_child("ReturnToCampButton", true, false)
	check(back.text == "<" and back.get_global_rect().position == Vector2(16, 16), "backpack has only the shared upper-left return arrow")
	check(camp.modal_backdrop.color == Color.BLACK, "backpack backdrop is fully opaque black")
	check(not prep.character_tabs.is_visible_in_tree(), "one character has no redundant portrait rail")
	check(prep.find_child("PaperBacking", true, false) != null, "equipment page uses the original layered paper backing")
	check(prep.size.x <= 900.5 and prep.size.y <= 400.5, "the book fits the smaller 900 by 400 frame: " + str(prep.size))
	check(prep._figure.texture.atlas.get_size() == Vector2(160, 160), "the book loads the source-rendered 160px figure")
	check(prep._character_experience.text == "0", "equipped crest XP is readable without hovering")
	await move_pointer(Vector2(15, 15))
	await capture("01-overview")
	var pixels := Image.load_from_file(out.path_join("01-overview.png"))
	var visible_back_pixels := 0
	var back_bounds := Rect2i(back.get_global_rect())
	for y in range(back_bounds.position.y, back_bounds.end.y):
		for x in range(back_bounds.position.x, back_bounds.end.x):
			if pixels.get_pixel(x, y).get_luminance() > 0.1: visible_back_pixels += 1
	check(visible_back_pixels > 100, "the return arrow renders above the opaque backdrop")
	for point in [Vector2i(2, 100), Vector2i(640, 20), Vector2i(1278, 718)]:
		check(pixels.get_pixelv(point).to_rgba32() == Color.BLACK.to_rgba32(), "the rendered backdrop is pure black at " + str(point))
	var paper: Control = prep.find_child("EquipmentPage", true, false)
	check(pixels.get_pixelv(Vector2i(paper.get_global_rect().position + Vector2(30, 10))).get_luminance() > 0.4, "the book remains visible over the black background")
	if OS.get_environment("PREP_NAV_ONLY") == "1":
		for extent in [Vector2i(1150, 647), Vector2i(800, 600)]:
			stage.size = extent
			await frames(12)
			check(back.get_global_rect().position == Vector2(16, 16), "return arrow stays at the screen corner after resizing")
			await capture("07-overview-%dx%d" % [extent.x, extent.y])
		await click_control(back)
		check(camp.current_modal_id.is_empty() and not camp.modal_backdrop.visible and camp.ui_stage.visible, "the upper-left arrow restores the camp")
		stage.queue_free()
		await frames(8)
		print("Battle prep navigation failures=", failures)
		quit(failures)
		return
	var current_stats: Label = prep.weapon_slot.find_child("CurrentStats", true, false)
	check(current_stats.text == "攻击力 1\n生命 2\n移动力 3", "current staff stats form a vertical column from the forged loadout")
	await move_pointer(prep.inventory.get_node("weapon_sword").get_global_rect().get_center())
	await frames(24)
	var card = prep.get_node("ItemCard")
	check(card.is_visible_in_tree() and card.heading.caption == "长剑" and card.value.text == "2", "candidate sword stats appear on hover")
	check(not card.get_global_rect().intersects(prep.weapon_slot.get_global_rect()), "candidate and current weapon stay visible together")
	var video = card.preview.content as VideoStreamPlayer
	check(video != null and video.is_playing(), "actual attack recording plays")
	await capture("02-compare-weapons")
	var prior_pixels: PackedByteArray = video.get_video_texture().get_image().get_data()
	await frames(32)
	await RenderingServer.frame_post_draw
	if not is_instance_valid(video):
		printerr("Video disappeared; pointer=", stage.get_mouse_position(), " hovered=", stage.gui_get_hovered_control(), " card=", card.heading.caption)
		quit(99)
		return
	check(video.get_video_texture().get_image().get_data() != prior_pixels, "attack preview has advancing decoded pixels")
	await move_pointer(Vector2(15, 15))
	check(not card.visible and not video.is_playing(), "hover exit closes the card and stops playback")
	check(await drag_item(prep.inventory.get_node("weapon_sword"), prep.crest_slot), "candidate is draggable")
	check(not prep.confirm_equipment.visible, "wrong equipment type is rejected")
	check(await drag_item(prep.inventory.get_node("weapon_sword"), prep.weapon_slot), "weapon drops in its equipment slot")
	check(prep.confirm_equipment.visible and camp.expedition.loadout("ranger_1").weapon == "weapon_staff", "equipping still waits for confirmation")
	await capture("03-confirm")
	await click_control(prep.cancel_equipment)
	check(camp.expedition.loadout("ranger_1").weapon == "weapon_staff" and not prep.confirm_equipment.visible, "cancel preserves the equipped weapon")
	await drag_item(prep.inventory.get_node("weapon_sword"), prep.weapon_slot)
	await click_control(prep.confirm_equipment)
	check(camp.expedition.loadout("ranger_1").weapon == "weapon_sword" and "攻击力 2" in current_stats.text and "满血 +1" in current_stats.text, "confirmed equipment updates the persistent comparison stats")
	camp._meet_companions()
	check(prep.character_tabs.is_visible_in_tree() and prep.character_tabs.get_child_count() == 3, "recruited party exposes all three portrait tabs")
	camp.crest_progress["crest_sky_1"] = {"experience": 25, "upgrades": ["生命值加成"]}
	camp.forge_state._set_slot_direct("weapon_bow", 0, "rune_tough", false, 0)
	camp.forge_state.weapon_upgrades["weapon_bow"]["bow_hp"] = true
	await frames(4)
	for id in ["ranger_2", "ranger_3", "ranger_1"]:
		await click_control(prep.character_tabs.get_node(id))
		await move_pointer(Vector2(15, 15))
		check(prep.character_id == id, "portrait tab switches the selected character")
		check(prep._figure.texture.atlas.get_size() == Vector2(160, 160), "every character uses its corresponding new render")
		await capture("04-" + id)
	await click_control(prep.character_tabs.get_node("ranger_2"))
	check(prep._character_experience.text == "25", "XP follows the worn crest")
	await move_pointer(prep.crest_slot.get_global_rect().get_center())
	await frames(8)
	check(card.value.text == "25" and card.traits.text == "升级 · 生命值加成", "crest tooltip displays actual experience and earned upgrades")
	await capture("05-crest")
	await click_control(prep.crest_slot)
	await click_control(prep.confirm_equipment)
	check(prep._character_experience.text == "—", "confirmed removal clears XP rather than showing stale progress")
	await click_control(prep.character_tabs.get_node("ranger_1"))
	await drag_item(prep.inventory.get_node("crest_sky_1"), prep.crest_slot)
	check(prep.confirm_equipment.visible, "crest changes require their own confirmation")
	await click_control(prep.confirm_equipment)
	check(prep._character_experience.text == "25", "confirmed crest equip refreshes persistent XP")
	await move_pointer(Vector2(15, 15))
	await capture("06-sky-equipped")
	for dimensions in [Vector2i(1150, 647), Vector2i(800, 600)]:
		stage.size = dimensions
		await frames(12)
		check(stage.get_visible_rect().encloses(prep.get_global_rect()), "book stays within " + str(dimensions))
		await capture("07-overview-%dx%d" % [dimensions.x, dimensions.y])
		await move_pointer(prep.inventory.get_node("weapon_staff").get_global_rect().get_center())
		await frames(12)
		check(card.visible and stage.get_visible_rect().encloses(card.get_global_rect()), "long staff tooltip stays inside " + str(dimensions))
		check(not card.get_global_rect().intersects(prep.weapon_slot.get_global_rect()) and not card.get_global_rect().intersects(prep._experience_plate.get_global_rect()), "small-window comparison keeps equipped stats and XP visible")
		await capture("08-compare-%dx%d" % [dimensions.x, dimensions.y])
		await move_pointer(Vector2(15, 15))
	await click_control(prep.inventory.get_node("weapon_bow"))
	check(camp.active_subscene_kind == "forge" and camp.active_subscene.selected_weapon_id == "weapon_bow", "clicking a weapon opens its actual forge page")
	camp.close_subscene()
	await click_control(camp.ui_stage.get_node("EquipmentButton"))
	prep = camp.battle_prep
	await click_at(prep.weapon_slot.get_global_rect().get_center(), MOUSE_BUTTON_RIGHT)
	check(prep.confirm_equipment.visible, "right click still asks for weapon removal confirmation")
	await click_control(prep.cancel_equipment)
	await click_control(prep.find_child("ReturnToCampButton", true, false))
	check(camp.current_modal_id.is_empty(), "Return restores the camp")
	stage.queue_free()
	await frames(8)
	print("Battle prep layout failures=", failures)
	quit(failures)
