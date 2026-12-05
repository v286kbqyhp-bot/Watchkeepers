extends SceneTree
## 从游戏资源根运行。直接运行可试玩海报标题页，--capture 输出两种用途的画面。

const Title := preload("res://title/title_screen.tscn")
const TitleMenu := preload("res://title/title_menu.gd")
const Castle := "res://../art-work/2d/comics/imperial-council-v2/assets/castle-background.png"
const Crystal := "res://../docs/art/comic/crystal-review-20261203/crystal-concept-v1.png"
const Composite := "res://../art-work/2d/ui/watchkeepers-title-poster/crystal_city.gdshader"
const ReviewDir := "res://../docs/art/title-screen/poster-study"
const LightInk := Color("#f7e9cc")
const DarkInk := Color("#152c38")
const Lettering := Color("#b7d6d5")

var menu: TitleMenu
var wordmark: VBoxContainer
var row := HBoxContainer.new()
var art := ShaderMaterial.new()
var tracking: FontVariation
var print_only := false
var localized_save := OS.get_temp_dir().path_join("watchkeepers-poster-%d" % OS.get_process_id())


func _initialize() -> void:
	build.call_deferred()


func build() -> void:
	root.size = Vector2i(1280, 720)
	var game := Title.instantiate()
	DirAccess.make_dir_recursive_absolute(localized_save)
	game.checkpoint_path = localized_save.path_join("camp.save")
	game.preferences_path = localized_save.path_join("display.cfg")
	game.get_node("TitleMenu").use_pixel_poster = false
	root.add_child(game)
	root.title = "守望者们 · 海报封面预览"
	menu = game.title_menu

	var shader := Shader.new()
	shader.code = FileAccess.get_file_as_string(ProjectSettings.globalize_path(Composite))
	art.shader = shader
	for ref in [["castle", Castle], ["crystal_sheet", Crystal]]:
		var original := Image.load_from_file(ProjectSettings.globalize_path(ref[1]))
		if original == null or original.is_empty():
			push_error("找不到海报原图 " + str(ref[1]))
			quit(1)
			return
		art.set_shader_parameter(ref[0], ImageTexture.create_from_image(original))
	var backdrop := ColorRect.new()
	backdrop.name = "CrystalCity"
	backdrop.material = art
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(backdrop)
	menu.move_child(backdrop, 0)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	wordmark = menu.game_name.get_parent()
	wordmark.reparent(menu, false)
	menu.corner.reparent(menu, false)
	tracking = menu.english_name.get_theme_font("font").duplicate()
	menu.english_name.add_theme_font_override("font", tracking)
	for label: Label in [menu.game_name, menu.english_name]:
		label.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
		label.add_theme_constant_override("outline_size", 0)
	menu.game_name.add_theme_color_override("font_color", LightInk)
	menu.english_name.add_theme_color_override("font_color", Lettering)
	menu.commands.add_child(row)
	for button in [menu.new_game, menu.resume_game, menu.options, menu.quit_game]:
		button.reparent(row, false)
	menu.show_commands(not menu.resume_game.disabled)
	menu.resized.connect(schedule_layout)
	menu.visibility_changed.connect(schedule_layout)
	menu.commands.visibility_changed.connect(schedule_layout)
	menu.settings.visibility_changed.connect(schedule_layout)
	menu.overwrite.visibility_changed.connect(schedule_layout)
	arrange()
	if "--capture" in OS.get_cmdline_user_args():
		await export_images()


func schedule_layout() -> void:
	arrange.call_deferred()


func arrange() -> void:
	if not menu.visible: return
	var page := menu.size
	var scale_factor := minf(page.x / 1280.0, page.y / 720.0)
	var compact := page.x < 960 or page.y < 500
	var margin := roundf(page.x * (0.065 if compact else 0.079))
	art.set_shader_parameter("viewport_px", page)
	var center_x := 0.754 if compact else 0.733
	art.set_shader_parameter("crystal_center", Vector2(center_x, 0.495))

	var font_step := maxi(3, roundi(9.0 * scale_factor))
	menu.game_name.add_theme_font_size_override("font_size", 12 * font_step)
	menu.english_name.add_theme_font_size_override("font_size", 12 * maxi(1, roundi(2.0 * scale_factor)))
	tracking.spacing_glyph = maxi(3, roundi(8.0 * scale_factor))
	wordmark.reset_size()
	var secondary_page := menu.settings.visible or menu.overwrite.visible
	var center_y := 0.49 if print_only else 0.44
	if secondary_page: center_y = 0.25

	var buttons := [menu.new_game, menu.resume_game, menu.options, menu.quit_game]
	var enabled: Array = buttons.filter(func(button): return not button.disabled)
	var primary := menu.new_game if menu.resume_game.disabled else menu.resume_game
	for button in buttons:
		var emphasis: bool = button == primary
		var caption: Label = button.get_content_root().get_node("Caption")
		var type_size := 12 * maxi(1, roundi(1.55 * scale_factor))
		if compact: type_size = 16
		var width := (121 if button == menu.new_game else 92) * scale_factor
		button.custom_minimum_size = Vector2(maxf(width, type_size * caption.text.length() + 20), maxf(36, roundf(46 * scale_factor)))
		caption.add_theme_font_size_override("font_size", type_size)
		caption.add_theme_color_override("font_color", DarkInk if emphasis else LightInk)
		button.set_colors(
			Color("#d7c8a7") if emphasis else Color("#1b3340"),
			Color("#736b58") if emphasis else Color("#0e222e"),
			DarkInk if emphasis else LightInk,
			LightInk if emphasis else Color("#5e787c"))
		if button in enabled:
			var i := enabled.find(button)
			button.focus_neighbor_left = button.get_path_to(enabled[posmod(i - 1, enabled.size())])
			button.focus_neighbor_right = button.get_path_to(enabled[(i + 1) % enabled.size()])
	row.add_theme_constant_override("separation", maxi(7, roundi(11.0 * scale_factor)))
	menu.commands.custom_minimum_size.x = 0
	menu.corner.reset_size()
	var gap := roundf(page.y * (0.04 if secondary_page else 0.074))
	var inset := maxf(8, roundf(page.y * 0.025))
	var title_y := page.y * center_y - wordmark.size.y * 0.5
	var latest_title_top := page.y - inset - menu.corner.size.y - gap - wordmark.size.y
	wordmark.visible = not secondary_page or latest_title_top >= inset
	if secondary_page: title_y = minf(title_y, latest_title_top)
	wordmark.position = Vector2(margin, roundf(maxf(inset, title_y)))
	var top := wordmark.position.y + wordmark.size.y + gap
	if not wordmark.visible: top = (page.y - menu.corner.size.y) * 0.5
	menu.corner.position = Vector2(margin, roundf(top))


func export_images() -> void:
	var folder := ProjectSettings.globalize_path(ReviewDir)
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		push_error("无法写入海报审阅目录")
		quit(1)
		return
	print_only = true
	menu.corner.hide()
	root.size = Vector2i(1920, 1080)
	if not await save_frame(folder.path_join("watchkeepers-poster.png"), root.size):
		quit(1)
		return
	print_only = false
	menu.corner.show()
	root.size = Vector2i(1280, 720)
	menu.new_game.grab_focus()
	if not await save_frame(folder.path_join("watchkeepers-menu.png"), root.size):
		quit(1)
		return
	print("海报与标题页实拍已保存。")
	quit()


func save_frame(path: String, expected_size: Vector2i) -> bool:
	for i in 4: await process_frame
	arrange()
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	var pixels := root.get_texture().get_image()
	return pixels != null and pixels.get_size() == expected_size and pixels.save_png(path) == OK


func _finalize() -> void:
	for name in ["camp.save", "display.cfg"]:
		var path := localized_save.path_join(name)
		if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
	if DirAccess.dir_exists_absolute(localized_save): DirAccess.remove_absolute(localized_save)
