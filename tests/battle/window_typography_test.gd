extends SceneTree
## 直接调整主窗口，检查经过显示缩放的实际字高与鼠标位置；子视口不包含窗口倍率。
const Types = preload("res://art/ui/ui_type.gd")
const Camp = preload("res://camp/camp_scene.tscn")
const Editor = preload("res://level_editor/level_editor.tscn")
const SIZES := [Vector2i(640,360), Vector2i(800,600), Vector2i(1152,648), Vector2i(1280,720),
	Vector2i(1600,900), Vector2i(1919,1079), Vector2i(1920,1080), Vector2i(2560,1440), Vector2i(2718,1529)]
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func frames(count: int) -> void:
	for i in count: await process_frame

func screen_rect(control: Control) -> Rect2:
	return control.get_viewport_transform() * control.get_global_rect()

func screen_click(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	root.push_input(motion)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.global_position = point
		event.position = point
		event.pressed = pressed
		event.button_index = MOUSE_BUTTON_LEFT
		root.push_input(event)
		await frames(3)

func verify_ui(ui: Control, extent: Vector2i) -> void:
	var hud = ui.turn_hud
	var factor := minf(extent.x / 1280.0, extent.y / 720.0)
	var controls := {hud.round_label:Types.HEADING, hud.order_label:Types.BODY,
		ui.undo_move_button:Types.BODY, ui.end_turn_button:Types.BODY,
		ui.unit_tooltip.heading:Types.EMPHASIS, ui.unit_tooltip.health:Types.BODY,
		hud.budget.gauge.net_label:Types.EMPHASIS}
	for control: Control in controls:
		var pixels := control.get_theme_font_size("font_size") * control.get_global_transform().get_scale().y * control.get_viewport_transform().get_scale().y
		check(absf(pixels - controls[control] * factor) < 0.12, "%s at %s has physical size %.2f, expected %.2f" % [control.name, extent, pixels, controls[control] * factor])
	var bounds := Rect2(Vector2.ZERO, Vector2(extent)).grow(1)
	for control: Control in [hud.settings_button, hud.order_panel, ui.end_turn_button, ui.undo_move_button, ui.unit_tooltip]:
		check(bounds.encloses(screen_rect(control)), "%s fits the visible window at %s" % [control.name, extent])
	check(not screen_rect(ui.undo_move_button).intersects(screen_rect(ui.end_turn_button)), "Battle actions do not overlap")
	check(not screen_rect(hud.round_panel).intersects(screen_rect(hud.order_panel)), "Turn and order remain separate")
	check(screen_rect(ui.attack_button).size.distance_to(Vector2(40, 40) * factor) < 0.2, "The action disc follows the window stretch exactly once at %s" % extent)
	check(screen_rect(ui.end_turn_button).size.distance_to(Vector2(136, 42) * factor) < 0.2, "The phase button follows the same reference dimensions at %s" % extent)
	await screen_click(screen_rect(hud.settings_button).get_center())
	check(hud.settings_overlay.visible, "Physical window click reaches settings at %s" % extent)
	if extent == Vector2i(1920,1080):
		await screen_click(screen_rect(hud.display_options.screen_size).get_center())
		check(hud.display_options.screen_size.get_popup().visible, "Scaled display controls open the actual options list")
		hud.display_options.screen_size.get_popup().hide()
	hud.close_settings()
	await frames(4)
	await screen_click(screen_rect(ui.attack_button).get_center())
	check(ui.targeting, "Physical window click reaches the character's attack button at %s" % extent)
	ui.cancel_attack()
	await frames(6)
	var folder := OS.get_environment("WINDOW_TYPE_CAPTURE_DIR")
	if not folder.is_empty() and extent.x in [640,1280,1920]:
		await frames(4)
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		check(image.get_size() == extent, "Framebuffer matches the requested real window")
		image.save_png(folder.path_join("%d-%d.png" % [extent.x,extent.y]))
	print("Window ", extent, " logical ", ui.size, " scale ", hud.round_label.get_viewport_transform().get_scale())

func run() -> void:
	var folder := OS.get_environment("WINDOW_TYPE_CAPTURE_DIR")
	if not folder.is_empty(): DirAccess.make_dir_recursive_absolute(folder)
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280,720)
	var camp := Camp.instantiate()
	root.add_child(camp)
	await frames(4)
	check(camp.attempt_depart() == OK, "Enter battle from camp")
	var ui = camp.active_subscene.get_node("AttackInteraction")
	var deployment = ui.deployment
	for member: Node2D in deployment.units:
		deployment.select(member)
		for cell in ui.host.view.get_child(0).deployment.valid_cells:
			if deployment.legal(cell, member):
				deployment.place(cell)
				break
	Engine.time_scale = 5
	await deployment.finish()
	await frames(8)
	await screen_click(ui.get_viewport_transform() * ui._screen_point(ui.actor.position))
	await frames(10)
	check(ui.selected and ui.unit_tooltip.heading.is_visible_in_tree(), "Show the unit card through a board click")
	for extent: Vector2i in SIZES:
		root.size = extent
		await frames(7)
		await verify_ui(ui, extent)
	camp.free()
	root.size = Vector2i(1920,1080)
	var editor := Editor.instantiate()
	root.add_child(editor)
	await frames(5)
	editor.playtest()
	await frames(7)
	ui = editor.playtest_scene.get_node("AttackInteraction")
	var header: Label = ui.turn_hud.round_label
	check(absf(header.get_viewport_transform().get_scale().y * header.get_theme_font_size("font_size") - 36.0) < 0.1, "F6 editor playtest and camp use the same 1920-pixel-wide scale")
	check(is_equal_approx(root.content_scale_factor, 1.0), "Editor applies no second window zoom")
	editor.free()
	print("Window typography failures=", failures)
	quit(1 if failures else 0)
