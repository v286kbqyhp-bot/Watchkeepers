extends Control

signal new_game_requested
signal replace_requested
signal continue_requested
signal quit_requested
signal prologue_finished
signal prologue_cancelled
signal ending_finished

const Types = preload("res://art/ui/ui_type.gd")
const NavButton := preload("res://camp/camp_nav_button.gd")
const Palette := preload("res://camp/camp_palette.gd")
const DisplayOptions = preload("res://title/display_options.gd")
const BookPopup := preload("res://art/ui/book_popup.gd")
const ScreenFade := preload("res://art/ui/screen_fade.gd")
const Settings := preload("res://battle/presentation/field_display_settings.gd")
const Poster := preload("res://title/opening_poster.gd")

@onready var poster: Poster = $OpeningPoster
@onready var frame: MarginContainer = $Frame
@onready var game_name: Label = $Frame/Wordmark/GameName
@onready var english_name: Label = $Frame/Wordmark/EnglishName
@onready var corner: VBoxContainer = $Frame/Corner
@onready var notice: Label = $Frame/Corner/Notice
@onready var commands: VBoxContainer = $Frame/Corner/Commands
@onready var overwrite: BookPopup = $OverwriteBackdrop
@onready var overwrite_page: PanelContainer = $OverwriteBackdrop/Center/Overwrite
@onready var overwrite_close: Button = $OverwriteBackdrop/Center/Overwrite/Rows/Header/Close
@onready var overwrite_back: Button = $OverwriteBackdrop/Center/Overwrite/Rows/Actions/Back
@onready var replace_game: Button = $OverwriteBackdrop/Center/Overwrite/Rows/Actions/Replace
var settings_overlay := Settings.new("TitleSettings", false)
var prologue_settings := Settings.new("PrologueSettings")
var settings: DisplayOptions
var new_game: NavButton
var resume_game: NavButton
var options: NavButton
var quit_game: NavButton
var use_pixel_poster := true
var _preferences_path := DisplayOptions.DEFAULT_PATH
var _title_notice := ""
var _prologue_controls: HBoxContainer
var playing_ending := false
var ending_return_button: NavButton
var ending_return_ink: Control
var ending_return_wash: Sprite2D


func setup(preferences_path: String) -> void:
	_preferences_path = preferences_path
	for label: Label in [game_name, english_name, notice]:
		label.add_theme_color_override("font_color", Palette.TEXT_PRIMARY if label != english_name else Palette.HERO_BORDER)
		label.add_theme_color_override("font_shadow_color", Palette.WALNUT_BASE)
		label.add_theme_color_override("font_outline_color", Palette.WALNUT_BASE)
		label.add_theme_constant_override("outline_size", 2)
		label.add_theme_constant_override("shadow_offset_x", 0)
		label.add_theme_constant_override("shadow_offset_y", 4 if label == game_name else 2)
	settings_overlay.mount(self)
	prologue_settings.mount(self)
	settings = settings_overlay.options
	settings_overlay.closed.connect(_settings_closed)
	prologue_settings.closed.connect(_settings_closed)
	overwrite.get_node("Center").set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overwrite_page.add_theme_stylebox_override("panel", BookPopup.Book.workbook_style(26, 20))
	BookPopup.style_close(overwrite_close)
	BookPopup.style_button(overwrite_back)
	BookPopup.style_button(replace_game, &"brass")
	overwrite_close.pressed.connect(_close_overwrite)
	overwrite_back.pressed.connect(_close_overwrite)
	overwrite.dismiss_requested.connect(_close_overwrite)
	replace_game.pressed.connect(replace_requested.emit)
	BookPopup.focus_loop([overwrite_close, replace_game, overwrite_back])
	replace_game.focus_neighbor_right = replace_game.get_path_to(overwrite_back)
	overwrite_back.focus_neighbor_left = overwrite_back.get_path_to(replace_game)
	new_game = _button(commands, "NewGame", "新游戏", new_game_requested.emit)
	resume_game = _button(commands, "Continue", "继续", continue_requested.emit)
	options = _button(commands, "Options", "选项", _open_settings)
	options.accessibility_name = "设置"
	options.tooltip_text = "设置"
	quit_game = _button(commands, "Quit", "退出", quit_requested.emit)
	if use_pixel_poster:
		_mount_poster()
		_build_prologue_controls()
	else:
		poster.free()
		poster = null
		game_name.get_parent().show()
	resized.connect(_fit)
	_fit()
	settings.configure(preferences_path, true)


func _mount_poster() -> void:
	ending_return_button = _button(poster.board, "EndingReturnToTitle", "返回标题", poster.finish)
	ending_return_button.fixed_bounds = true
	ending_return_button.modulate.a = 0.0
	ending_return_button.position = Vector2(408, 340)
	ending_return_button.size = Vector2(144, 29)
	ending_return_wash = Sprite2D.new()
	ending_return_wash.name = "EndingReturnWash"
	var wash_atlas := AtlasTexture.new()
	wash_atlas.atlas = poster.wash.texture
	wash_atlas.region = Rect2(poster.wash.texture.get_image().get_used_rect()).grow(12)
	ending_return_wash.texture = wash_atlas
	ending_return_wash.position = ending_return_button.position + ending_return_button.size * 0.5
	ending_return_wash.scale = Vector2(300, 132) / wash_atlas.region.size
	ending_return_wash.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var wash_material := ShaderMaterial.new()
	wash_material.shader = preload("res://title/art/ending/return_wash.gdshader")
	ending_return_wash.material = wash_material
	poster.board.add_child(ending_return_wash)
	ending_return_wash.hide()
	ending_return_ink = preload("res://title/ending_return_label.gd").new()
	ending_return_ink.position = ending_return_button.position
	poster.board.add_child(ending_return_ink)
	ending_return_ink.hide()
	ending_return_button.mouse_entered.connect(ending_return_button.grab_focus)
	ending_return_button.focus_entered.connect(func(): ending_return_ink.selected = true)
	ending_return_button.focus_exited.connect(func(): ending_return_ink.selected = false)
	ending_return_button.hide()
	poster.sequence.panel_changed.connect(_update_ending_actions)
	poster.finished.connect(func():
		if playing_ending: ending_finished.emit()
		else: prologue_finished.emit()
	)
	corner.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	corner.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	commands.reparent(poster.board, false)
	commands.position = Poster.MENU_ORIGIN - Vector2(4, 0)
	commands.add_theme_constant_override("separation", 0)
	notice.reparent(poster.board, false)
	notice.position = Vector2(230, 354)
	notice.size = Vector2(500, 44)
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice.add_theme_color_override("font_color", Color("#79283b"))
	notice.add_theme_color_override("font_outline_color", Poster.COVER_PAPER)
	notice.add_theme_constant_override("shadow_offset_y", 0)
	for i in commands.get_child_count():
		var button: NavButton = commands.get_child(i)
		button.fixed_bounds = true
		# The full set of captions and focus bars is a single plate in the Pixelorama drawing.
		button.modulate.a = 0.0
		button.custom_minimum_size = Vector2(120, 29)
		button.focus_entered.connect(_focus_poster.bind(i))
		button.mouse_entered.connect(_hover_command.bind(button))
	commands.size = Vector2(120, 116)


func _update_ending_actions(page: int, panel: int) -> void:
	var data: Dictionary = poster.sequence.pages[page].panels[panel]
	var at_end: bool = playing_ending and data.get("return_to_title", false)
	ending_return_button.visible = at_end
	ending_return_ink.visible = at_end
	ending_return_wash.visible = at_end
	if at_end:
		poster._pose(0.0)
		poster.portraits.show()
		poster.menu_ink.hide()
		poster.wordmark.hide()
		_prologue_controls.hide()
		poster.reader.hide()
		ending_return_button.grab_focus()


func _focus_poster(index: int) -> void:
	poster.set_selection(index, not resume_game.disabled)


func _build_prologue_controls() -> void:
	_prologue_controls = HBoxContainer.new()
	_prologue_controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_prologue_controls)
	_prologue_controls.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_prologue_controls.offset_left = 16
	_prologue_controls.offset_right = -16
	_prologue_controls.offset_top = 16
	var back := Button.new()
	back.name = "PrologueBackButton"
	BookPopup.style_back(back, "返回主菜单")
	back.pressed.connect(prologue_cancelled.emit)
	_prologue_controls.add_child(back)
	_prologue_controls.add_spacer(false)
	_prologue_controls.add_child(BookPopup.settings_entry("PrologueSettingsButton", _open_settings))
	_prologue_controls.hide()


func _hover_command(button: NavButton) -> void:
	if commands.is_visible_in_tree() and not button.disabled:
		button.grab_focus()


func _button(parent: Node, id: String, caption: String, action: Callable) -> NavButton:
	var button := NavButton.new()
	button.name = id
	button.accessibility_name = caption
	button.corner_px = 2
	button.depth_px = 4
	_skin(button, false)
	var label := Label.new()
	label.name = "Caption"
	label.text = caption
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", Palette.TEXT_PRIMARY)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.get_content_root().add_child(label)
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _skin(button: NavButton, primary: bool) -> void:
	if primary:
		button.set_colors(Palette.HERO_FACE, Palette.HERO_BASE, Palette.TEXT_PRIMARY, Palette.HERO_BORDER)
	else:
		button.set_colors(Palette.WALNUT_FACE, Palette.WALNUT_BASE, Palette.TEXT_PRIMARY, Palette.BRASS_BORDER)


func _fit() -> void:
	var area := size
	# Explicit bounds also cover release templates that omit anchor layout.
	if is_instance_valid(poster):
		poster.position = Vector2.ZERO
		poster.size = area
		poster.reader.position = Vector2.ZERO
		poster.reader.size = area
	frame.size = area
	var compact := area.y < 480 or area.x < 640
	var medium := area.x < 1050 or area.y < 620
	var margin_x := roundi(clampf(area.x * 0.055, 14, 80))
	var margin_y := roundi(clampf(area.y * 0.065, 10, 56))
	for side in ["left", "right"]:
		frame.add_theme_constant_override("margin_" + side, margin_x)
	for side in ["top", "bottom"]:
		frame.add_theme_constant_override("margin_" + side, margin_y)
	var title_size := 96
	if compact: title_size = 36 if area.x < 480 else 48
	elif medium: title_size = 72
	game_name.add_theme_font_size_override("font_size", title_size)
	english_name.add_theme_font_size_override("font_size", Types.HEADING)
	var height := 36 if compact else (44 if medium else 50)
	if not poster:
		commands.custom_minimum_size.x = 166 if compact else (196 if medium else 224)
		commands.add_theme_constant_override("separation", 6 if compact else 10)
		for button: NavButton in [new_game, resume_game, options, quit_game]:
			button.custom_minimum_size.y = height
			button.get_content_root().get_node("Caption").add_theme_font_size_override("font_size", Types.EMPHASIS)



func show_commands(has_checkpoint: bool, message := "") -> void:
	playing_ending = false
	if ending_return_button: ending_return_button.hide()
	if ending_return_ink: ending_return_ink.hide()
	if ending_return_wash: ending_return_wash.hide()
	settings_overlay.reset()
	prologue_settings.reset()
	overwrite.hide()
	_title_notice = message
	commands.show()
	resume_game.set_disabled_state(not has_checkpoint)
	resume_game.focus_mode = Control.FOCUS_ALL if has_checkpoint else Control.FOCUS_NONE
	if poster:
		_prologue_controls.hide()
		poster.process_mode = Node.PROCESS_MODE_INHERIT
		poster.show_cover()
		poster.set_selection(1 if has_checkpoint else 0, has_checkpoint)
	resume_game.tooltip_text = "" if has_checkpoint else "暂无可继续的营地存档"
	var caption: Label = resume_game.get_content_root().get_node("Caption")
	caption.modulate = Color.WHITE if has_checkpoint else Palette.TEXT_SECONDARY.darkened(0.23)
	_skin(new_game, not has_checkpoint)
	_skin(resume_game, has_checkpoint)
	var order := [new_game, resume_game, options, quit_game] if has_checkpoint else [new_game, options, quit_game]
	BookPopup.focus_loop(order)
	_set_notice(message)
	if has_checkpoint: resume_game.grab_focus()
	else: new_game.grab_focus()


func confirm_overwrite() -> void:
	_hide_commands()
	overwrite.show()
	overwrite_back.grab_focus()


func _open_settings() -> void:
	if in_prologue():
		poster.process_mode = Node.PROCESS_MODE_DISABLED
		prologue_settings.open(_preferences_path)
		return
	elif not overwrite.visible:
		_hide_commands()
	settings_overlay.open(_preferences_path)


func _settings_closed() -> void:
	if in_prologue():
		poster.process_mode = Node.PROCESS_MODE_INHERIT
		return
	if overwrite.visible: return
	show_commands(not resume_game.disabled, _title_notice)
	options.grab_focus()


func _close_overwrite() -> void:
	show_commands(not resume_game.disabled, _title_notice)
	new_game.grab_focus()


func _hide_commands() -> void:
	commands.hide()
	if poster: poster.menu_ink.hide()
	_set_notice("")


func cancel() -> void:
	if prologue_settings.visible:
		prologue_settings.close()
	elif settings_overlay.visible:
		settings_overlay.close()
	elif in_prologue():
		prologue_cancelled.emit()
	elif overwrite.visible:
		_close_overwrite()


func begin_prologue() -> bool:
	playing_ending = false
	return _begin_comic("res://title/art/prologue/pages.json")


func begin_ending() -> bool:
	playing_ending = true
	return _begin_comic("res://title/art/ending/pages.json")


func _begin_comic(data_path: String) -> bool:
	if not poster: return false
	ScreenFade.begin(self)
	_hide_commands()
	overwrite.hide()
	settings_overlay.reset()
	prologue_settings.reset()
	poster.set_selection(0, not resume_game.disabled)
	_prologue_controls.show()
	poster.start(data_path)
	return true


func in_prologue() -> bool:
	return poster != null and poster.phase != Poster.Phase.COVER


func _set_notice(message: String) -> void:
	notice.text = message
	notice.visible = not message.is_empty()
