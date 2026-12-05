extends "res://../art-work/2d/ui/watchkeepers-title-silhouettes/preview.gd"
## 作者发回的第一版套色原画。原生菜单与海报共用同一份字标。

const Folder := "res://../art-work/2d/ui/watchkeepers-title-silhouettes"
const InkCaptures := "res://../docs/art/title-screen/ink-cover"
const Footer := Color("#111a1a")
const Ivory := Color("#f3e5c6")
const Gold := Color("#dbb777")

var wordmark := TextureRect.new()
var menu_type := FontVariation.new()


func _init() -> void:
	print_file = Folder.path_join("first-print.png")
	window_title = "守望者们 · 三色剪影封面"


func _initialize() -> void:
	if "--capture" not in OS.get_cmdline_user_args():
		scratch = ProjectSettings.globalize_path("user://watchkeepers-ink-cover")
		temporary_progress = false
	super._initialize()


func mount_art(_source: Image) -> void:
	var matte := ColorRect.new()
	matte.color = Footer
	matte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(matte)
	matte.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	cover.accessibility_description = "左侧精灵的肩甲里，两人在林间营火旁歇脚。中央的路通往白袍女衣袍里的王城。右侧德鲁伊的发梢连着林地，水晶立在树根旁。"
	if not DisplayServer.accessibility_should_reduce_animation():
		var details := Shader.new()
		details.code = FileAccess.get_file_as_string(ProjectSettings.globalize_path(Folder.path_join("ink_details.gdshader")))
		var ink := ShaderMaterial.new()
		ink.shader = details
		cover.material = ink
	menu.add_child(cover)

	var letters := Image.load_from_file(ProjectSettings.globalize_path(Folder.path_join("ink-wordmark.png")))
	letters.generate_mipmaps()
	wordmark.texture = ImageTexture.create_from_image(letters)
	wordmark.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	wordmark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wordmark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	wordmark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wordmark.accessibility_name = "守望者们 · WATCHKEEPERS"
	menu.add_child(wordmark)
	var lettering := SystemFont.new()
	lettering.font_names = PackedStringArray(["Songti SC", "Noto Serif CJK SC", "Source Han Serif SC", "SimSun"])
	lettering.font_weight = 600
	lettering.fallbacks = [menu.theme.default_font]
	menu_type.base_font = lettering
	menu_type.spacing_glyph = 2


func tint_button(button: Control, caption: Label, primary: bool) -> void:
	var face := Gold if primary else Color("#1a2523")
	var border := Gold if primary else Color("#5e604f")
	var text_color := Footer if primary else Ivory
	if button.disabled:
		border = Color("#635e50")
		text_color = Color("#adaa9a")
	button.depth_px = 1
	button.corner_px = 1
	button.set_colors(face, Color("#645236") if primary else Footer, text_color, border)
	caption.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	caption.add_theme_font_override("font", menu_type)
	caption.add_theme_color_override("font_color", text_color)
	caption.modulate = Color.WHITE
	var outline := button.focus_outline.get_theme_stylebox("panel") as StyleBoxFlat
	outline.set_border_width_all(0)
	outline.border_width_bottom = 2
	outline.border_color = Color("#87692e") if primary else Ivory


func arrange() -> void:
	if not menu.visible: return
	var page := menu.size
	var extent := cover.texture.get_size()
	cover.size = (extent * minf(page.x / extent.x, page.y / extent.y)).round()
	cover.position = Vector2(roundf((page.x - cover.size.x) * 0.5), 0)
	var factor := clampf(cover.size.x / 1280.0, 0.5, 2.0)
	update_commands(factor)

	# 在 4:3 窗口把画面下方自然延长的墨色用于第二行，保住原画左右边缘。
	var top := roundf(cover.size.y * 0.80)
	var inset := roundf(cover.size.x * 0.052)
	var footer_center := (top + page.y) * 0.5
	var stacked := page.y - cover.size.y > cover.size.y * 0.13
	var width := cover.size.x * (0.43 if stacked else 0.315)
	wordmark.size = (wordmark.texture.get_size() * width / wordmark.texture.get_width()).round()
	var left := cover.position.x + inset
	var right := cover.position.x + cover.size.x - inset
	var available := maxf(1, right - left)
	var menu_scale := minf(1, available / maxf(1, menu.corner.size.x))
	menu.corner.scale = Vector2.ONE * menu_scale
	var controls := menu.corner.size * menu_scale
	var separation := clampf((page.y - top) * 0.15, 12, 34)
	if stacked:
		var group_height := wordmark.size.y + separation + controls.y
		wordmark.position = Vector2((page.x - wordmark.size.x) * 0.5, footer_center - group_height * 0.5).round()
		menu.corner.position = Vector2((page.x - controls.x) * 0.5, wordmark.position.y + wordmark.size.y + separation).round()
	else:
		wordmark.position = Vector2(left, footer_center - wordmark.size.y * 0.5).round()
		menu.corner.position = Vector2(right - controls.x, footer_center - controls.y * 0.5).round()
	shade.visible = menu.settings.visible or menu.overwrite.visible
	wordmark.visible = not shade.visible
	if shade.visible:
		menu.corner.position = ((page - controls) * 0.5).round()


func capture() -> void:
	var output := ProjectSettings.globalize_path(InkCaptures)
	if DirAccess.make_dir_recursive_absolute(output) != OK:
		quit(1)
		return
	# 原像素导出静态海报，与显示器可用尺寸、Retina 比例和动效时间无关。
	var poster := cover.texture.get_image()
	poster.convert(Image.FORMAT_RGBA8)
	var mark := wordmark.texture.get_image()
	mark.clear_mipmaps()
	mark.resize(640, roundi(640.0 * mark.get_height() / mark.get_width()), Image.INTERPOLATE_LANCZOS)
	var position := Vector2i((poster.get_width() - mark.get_width()) / 2, roundi(poster.get_height() * 0.9 - mark.get_height() * 0.5))
	poster.blend_rect(mark, Rect2i(Vector2i.ZERO, mark.get_size()), position)
	if poster.save_png(output.path_join("poster.png")) != OK:
		quit(1)
		return
	for extent: Vector2i in [Vector2i(1280, 720), Vector2i(800, 600), Vector2i(640, 360)]:
		root.size = extent
		for frame in 8: await process_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		var filename := "menu.png" if extent.x == 1280 else "menu-%d.png" % extent.x
		if image == null or image.get_size() != extent or image.save_png(output.path_join(filename)) != OK:
			push_error("无法保存 " + filename)
			quit(1)
			return
	quit()
