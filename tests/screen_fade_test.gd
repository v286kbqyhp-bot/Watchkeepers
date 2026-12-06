extends SceneTree
## GPU 连续帧验证真实导航、全黑交接、重复输入隔离、窗口缩放及整场景替换。
const Fade := preload("res://art/ui/screen_fade.gd")
const Save := preload("res://title/camp_checkpoint.gd")
var failures := 0
var stage: SubViewport
var game: Control
var scratch := OS.get_temp_dir().path_join("watchkeepers-fade-%d" % OS.get_process_id())
var out := ProjectSettings.globalize_path("res://../docs/reviews/screen-transitions-20261206")
var results: Array[Dictionary] = []

func _initialize() -> void: run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func frames(count := 4) -> void:
	for i in count: await process_frame

func key(viewport: Viewport, code: Key) -> void:
	for held in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = held
		viewport.push_input(event, true)

func click(button: Control) -> void:
	var viewport := button.get_viewport()
	var point := button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = point
	viewport.push_input(motion, true)
	await frames(2)
	for held in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = held
		viewport.push_input(event, true)
		if held: await frames(4)

func sample(label: String, viewport: Viewport = stage, record := false) -> void:
	print("Screen fade route: ", label)
	check(viewport.has_meta(Fade.META), label + " starts the shared transition")
	if not viewport.has_meta(Fade.META): return
	var fade = viewport.get_meta(Fade.META)
	var out_samples := 0
	var in_samples := 0
	var black := false
	var luminances: Array[float] = []
	var index := 0
	var duration := Time.get_ticks_msec()
	while viewport.has_meta(Fade.META) and index < 90:
		check(viewport.is_input_disabled(), label + " blocks input during the whole transition")
		key(viewport, KEY_ESCAPE)
		key(viewport, KEY_ENTER)
		await process_frame
		# 独立无焦点窗口可能被 macOS 合并绘制；显式提交本次 GPU 帧。
		RenderingServer.force_draw(false)
		var image := viewport.get_texture().get_image()
		var peak := 0.0
		for y in range(0, image.get_height(), 11):
			for x in range(0, image.get_width(), 13):
				peak = maxf(peak, image.get_pixel(x, y).get_luminance())
		luminances.append(peak)
		# 以实际像素判定交接帧。渲染线程读回可能比节点属性落后一帧。
		if peak < 0.005:
			black = true
			image.save_png(out.path_join(label + "-black.png"))
		if is_instance_valid(fade) and fade.visible:
			var alpha: float = fade.shade.color.a
			if alpha > 0.05 and alpha < 0.95:
				if fade.previous_frame.visible: out_samples += 1
				else: in_samples += 1
		if record:
			image.save_png(out.path_join("frames").path_join("%s-%03d.png" % [label, index]))
		index += 1
	check(out_samples > 1 and in_samples > 1 and black, label + " has visible fade-out, black and fade-in frames")
	var darkest := luminances.find(luminances.min())
	var outgoing := {}
	var incoming := {}
	for i in luminances.size():
		if i < darkest: outgoing[roundi(luminances[i] * 1000)] = true
		elif i > darkest: incoming[roundi(luminances[i] * 1000)] = true
	check(outgoing.size() >= 3 and incoming.size() >= 3, label + " renders multiple actual brightness levels on both sides of black")
	check(not viewport.has_meta(Fade.META) and not viewport.is_input_disabled(), label + " restores input and removes its layer")
	await frames(3)
	RenderingServer.force_draw(false)
	viewport.get_texture().get_image().save_png(out.path_join(label + "-after.png"))
	results.append({"route": label, "fade_out_samples": out_samples, "fade_in_samples": in_samples,
		"black_frame": black, "frames": index, "luminance": luminances, "elapsed_ms": Time.get_ticks_msec() - duration})

func run() -> void:
	DirAccess.make_dir_recursive_absolute(scratch)
	DirAccess.make_dir_recursive_absolute(out.path_join("frames"))
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	stage = SubViewport.new()
	stage.size = Vector2i(1280, 720)
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	stage.notify_mouse_entered()
	game = load("res://title/title_screen.tscn").instantiate()
	game.preferences_path = scratch.path_join("display.cfg")
	game.checkpoint_path = scratch.path_join("camp.save")
	stage.add_child(game)
	await frames(20)
	RenderingServer.force_draw(false)
	var menu = game.title_menu
	await click(menu.new_game)
	await sample("01-title-comic", stage, true)
	check(menu.in_prologue() and not menu.prologue_settings.visible, "Repeated transition keys neither cancel nor skip the comic")
	await click(menu.find_child("PrologueBackButton", true, false))
	await sample("02-comic-title")
	check(menu.commands.is_visible_in_tree(), "Comic back returns to title")
	await click(menu.resume_game)
	await sample("03-title-camp")
	check(game.ui_stage.visible and game._playing, "Continue restores the camp")
	var before := Save.capture(game)
	await click(game.ui_stage.get_node("EquipmentButton"))
	await sample("04-camp-prep")
	check(game.current_modal_id == "squad", "Battle prep remains open after ignored transition keys")
	key(stage, KEY_ESCAPE)
	await sample("05-prep-camp")
	await click(game.nav_buttons[1])
	await sample("06-camp-shop", stage, true)
	check(game.active_subscene_kind == "shop", "Repeated transition keys cannot leave shop")
	key(stage, KEY_ESCAPE)
	await sample("07-shop-camp")
	await click(game.ui_stage.get_node("BlacksmithButton"))
	await sample("08-camp-forge", stage, true)
	check(game.active_subscene_kind == "forge", "Forge opens through its actual camp button")
	key(stage, KEY_ESCAPE)
	await sample("09-forge-camp")
	check(Save.capture(game) == before, "Navigation preserves equipment, balance, progression and inventory")
	await click(game.deploy_btn)
	await sample("10-camp-battle")
	check(game.active_subscene_kind == "battle" and game.active_subscene.get_node("AttackInteraction").is_deploying(), "Battle remains in deployment after the fade")
	var battle_settings = game.active_subscene.get_node("AttackInteraction").turn_hud.settings_overlay
	key(stage, KEY_ESCAPE)
	await frames()
	await click(battle_settings.options.camp_button)
	await frames()
	await click(battle_settings.confirmation_confirm)
	await process_frame
	await sample("11-battle-camp")
	check(game.active_subscene_kind.is_empty() and game.campaign.index == 0, "Mid-battle return does not grant a settlement or advance the campaign")
	# 经正式设置确认回标题，确认弹窗的 CanvasLayer 也必须被转场覆盖。
	key(stage, KEY_ESCAPE)
	await frames()
	await click(game.camp_settings.options.main_menu_button)
	await frames()
	await click(game.camp_settings.confirmation_confirm)
	await process_frame # 设置导航使用 call_deferred。
	await sample("12-settings-title")
	check(menu.commands.is_visible_in_tree() and not game.camp_settings.visible, "Settings navigation returns to title")
	# 两页漫画正常结束所用的同一个完成入口。
	game._new_game()
	await sample("13-new-comic")
	menu.poster.finish()
	await sample("14-comic-battle")
	check(game.active_subscene_kind == "battle" and not game.ui_stage.visible, "Comic completion goes directly into the first battle")
	game.queue_free()
	await frames(5)
	var editor = load("res://level_editor/level_editor.tscn").instantiate()
	editor.preferences_path = scratch.path_join("display.cfg")
	stage.add_child(editor)
	await frames(10)
	var draft: Resource = editor.capture_level()
	await click(editor.playtest_button)
	# 在过场进行中改成非宽屏，检查遮罩没有露边。
	stage.size = Vector2i(800, 600)
	await sample("15-editor-playtest")
	check(is_instance_valid(editor.playtest_scene), "Editor launches its independent playtest")
	await click(editor.return_to_editor_button)
	await process_frame
	await sample("16-playtest-editor")
	check(not is_instance_valid(editor.playtest_scene) and editor.capture_level().cells == draft.cells, "Returning restores the original editor draft")
	stage.queue_free()
	await frames(5)
	# 整场景替换会删除原宿主；转场层应留在根 Viewport，结束后释放输入。
	root.size = Vector2i(960, 540)
	var shop = load("res://shop/shop_scene.tscn").instantiate()
	shop.preferences_path = scratch.path_join("display.cfg")
	root.add_child(shop)
	current_scene = shop
	await frames(12)
	shop._leave_shop()
	await sample("17-standalone-title", root)
	check(current_scene.scene_file_path == "res://title/title_screen.tscn", "Standalone return survives source scene deletion")
	current_scene.queue_free()
	await frames(4)
	var report := FileAccess.open(out.path_join("results.json"), FileAccess.WRITE)
	report.store_string(JSON.stringify({"failures": failures, "engine": Engine.get_version_info().string, "routes": results}, "\t"))
	print("Screen fade failures=", failures, " routes=", results.size())
	quit(failures)
