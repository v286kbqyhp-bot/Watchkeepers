extends SceneTree
## 独立试玩，使用正式新游戏、继续、设置及退出逻辑。

const Title := preload("res://title/title_screen.tscn")
const TitleMenu := preload("res://title/title_menu.gd")
const PrintFile := "res://../art-work/2d/ui/watchkeepers-title-silhouettes/story-poster.png"
const CaptureDir := "res://../docs/art/title-screen/three-watchkeepers"
const Paper := Color("#fae8cd")
const Burgundy := Color("#691d20")

var scratch := OS.get_temp_dir().path_join("watchkeepers-story-cover-%d" % OS.get_process_id())
var temporary_progress := true
var menu: TitleMenu
var cover := TextureRect.new()
var shade := ColorRect.new()
var row := HBoxContainer.new()
var print_file := PrintFile
var window_title := "守望者们 · 三人故事封面"


func _initialize() -> void:
	build.call_deferred()


func build() -> void:
	var source := Image.load_from_file(ProjectSettings.globalize_path(print_file))
	if source == null or source.is_empty() or DirAccess.make_dir_recursive_absolute(scratch) != OK:
		push_error("无法打开海报预览")
		quit(1)
		return
	root.size = Vector2i(1280, 720)
	var game := Title.instantiate()
	game.checkpoint_path = scratch.path_join("camp.save")
	game.preferences_path = scratch.path_join("display.cfg")
	game.get_node("TitleMenu").use_pixel_poster = false
	root.add_child(game)
	root.title = window_title
	menu = game.title_menu
	cover.texture = ImageTexture.create_from_image(source)
	cover.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cover.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.accessibility_name = "守望者们 · WATCHKEEPERS"
	mount_art(source)
	shade.color = Color(0.12, 0.095, 0.085, 0.65)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.hide()

	menu.corner.reparent(menu, false)
	menu.frame.hide()
	menu.commands.add_child(row)
	for button in [menu.new_game, menu.resume_game, menu.options, menu.quit_game]:
		button.reparent(row, false)
	menu.show_commands(not menu.resume_game.disabled)
	for control: Control in [menu, menu.commands, menu.settings, menu.overwrite, menu.notice]:
		control.visibility_changed.connect(schedule_layout)
	menu.resized.connect(schedule_layout)
	arrange()
	if "--capture" in OS.get_cmdline_user_args():
		await capture()


func mount_art(source: Image) -> void:
	var paper := TextureRect.new()
	paper.texture = ImageTexture.create_from_image(source.get_region(Rect2i(4, 5, 96, 72)))
	paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paper.stretch_mode = TextureRect.STRETCH_TILE
	paper.texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(paper)
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var edge := Shader.new()
	edge.code = FileAccess.get_file_as_string(ProjectSettings.globalize_path(PrintFile.get_base_dir().path_join("paper_edge.gdshader")))
	var mount := ShaderMaterial.new()
	mount.shader = edge
	cover.material = mount
	cover.accessibility_description = "精灵截击地精，白袍女走向第一台采集器，德鲁伊越过断层。"
	menu.add_child(cover)


func schedule_layout() -> void:
	arrange.call_deferred()


func update_commands(factor: float) -> void:
	var font_size := 24 if factor >= 0.83 else 18
	if factor > 1.33: font_size = 36
	var height := maxf(36.0, roundf(46.0 * factor))
	var main_button := menu.new_game if menu.resume_game.disabled else menu.resume_game
	var order: Array[Control] = []
	for button in [menu.new_game, menu.resume_game, menu.options, menu.quit_game]:
		var primary: bool = button == main_button
		var caption: Label = button.get_content_root().get_node("Caption")
		caption.add_theme_font_size_override("font_size", font_size)
		tint_button(button, caption, primary)
		var width := (128.0 if button == menu.new_game else 104.0) * factor
		button.custom_minimum_size = Vector2(maxf(roundf(width), caption.text.length() * font_size + 20), height)
		if not button.disabled: order.append(button)
	for i in order.size():
		order[i].focus_neighbor_left = order[i].get_path_to(order[posmod(i - 1, order.size())])
		order[i].focus_neighbor_right = order[i].get_path_to(order[(i + 1) % order.size()])
	row.add_theme_constant_override("separation", maxi(8, roundi(14 * factor)))
	menu.commands.custom_minimum_size.x = 0
	menu.corner.reset_size()


func tint_button(button: Control, caption: Label, primary: bool) -> void:
	var face := Burgundy if primary else Paper
	var text_ink := Paper if primary else Burgundy
	caption.add_theme_color_override("font_color", Paper if button.disabled else text_ink)
	caption.modulate = Color.WHITE
	button.set_colors(face, Color("#713f35") if primary else Color("#a28563"), text_ink, Burgundy)
	button.modulate = Color(1.0, 1.0, 1.0, 0.50 if button.disabled else 1.0)


func arrange() -> void:
	if not menu.visible: return
	var page := menu.size
	var factor := clampf(minf(page.x / 1280.0, page.y / 720.0), 0.5, 2.0)
	update_commands(factor)
	var height := menu.new_game.custom_minimum_size.y
	var gap := maxf(6, roundf(12 * factor))
	var padding := maxf(6, roundf(14 * factor))
	var bar_height := height if not menu.notice.visible else menu.corner.size.y
	var room := Vector2(page.x - 2 * padding, maxf(1, page.y - 2 * padding - gap - bar_height))
	var extent := cover.texture.get_size()
	var ratio := minf(room.x / extent.x, room.y / extent.y)
	cover.size = (extent * ratio).round()
	cover.position = Vector2((page.x - cover.size.x) * 0.5, (page.y - cover.size.y - gap - bar_height) * 0.5).round()
	var modal := menu.settings.visible or menu.overwrite.visible
	shade.visible = modal
	if modal:
		menu.corner.position = ((page - menu.corner.size) * 0.5).round()
	else:
		menu.corner.position = Vector2((page.x - menu.corner.size.x) * 0.5, cover.position.y + cover.size.y + gap).round()


func capture() -> void:
	var folder := ProjectSettings.globalize_path(CaptureDir)
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		quit(1)
		return
	for extent: Vector2i in [Vector2i(1280, 720), Vector2i(640, 360)]:
		root.size = extent
		for frame in 6: await process_frame
		await RenderingServer.frame_post_draw
		var pixels := root.get_texture().get_image()
		var filename := "menu.png" if extent.x == 1280 else "menu-640.png"
		if pixels == null or pixels.get_size() != extent or pixels.save_png(folder.path_join(filename)) != OK:
			push_error("无法保存 " + filename)
			quit(1)
			return
	quit()


func _finalize() -> void:
	if not temporary_progress: return
	for name in ["camp.save", "display.cfg"]:
		var file := scratch.path_join(name)
		if FileAccess.file_exists(file): DirAccess.remove_absolute(file)
	if DirAccess.dir_exists_absolute(scratch): DirAccess.remove_absolute(scratch)
