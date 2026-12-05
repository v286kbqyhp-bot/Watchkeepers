extends Control

signal new_game_requested
signal replace_requested
signal continue_requested
signal quit_requested
signal prologue_finished

const Types = preload("res://art/ui/ui_type.gd")
const Camp := preload("res://camp/camp_scene.gd")
const NavButton := preload("res://camp/camp_nav_button.gd")
const Palette := preload("res://camp/camp_palette.gd")
const DisplayOptions = preload("res://title/display_options.gd")
const Poster := preload("res://title/opening_poster.gd")

@onready var camp: Camp = get_parent()
@onready var poster: Poster = $OpeningPoster
@onready var frame: MarginContainer = $Frame
@onready var game_name: Label = $Frame/Wordmark/GameName
@onready var english_name: Label = $Frame/Wordmark/EnglishName
@onready var corner: VBoxContainer = $Frame/Corner
@onready var notice: Label = $Frame/Corner/Notice
@onready var commands: VBoxContainer = $Frame/Corner/Commands
@onready var settings: DisplayOptions = $Frame/Corner/Settings
@onready var overwrite: PanelContainer = $Frame/Corner/Overwrite
@onready var mode: OptionButton = $Frame/Corner/Settings/Rows/ModeRow/Mode
@onready var window_sizes: OptionButton = $Frame/Corner/Settings/Rows/SizeRow/WindowSize
var new_game: NavButton
var resume_game: NavButton
var options: NavButton
var quit_game: NavButton
var settings_back: NavButton
var overwrite_back: NavButton
var replace_game: NavButton
var use_pixel_poster := true


func setup(preferences_path: String) -> void:
	for label: Label in [game_name, english_name, notice]:
		label.add_theme_color_override("font_color", Palette.TEXT_PRIMARY if label != english_name else Palette.HERO_BORDER)
		label.add_theme_color_override("font_shadow_color", Palette.WALNUT_BASE)
		label.add_theme_color_override("font_outline_color", Palette.WALNUT_BASE)
		label.add_theme_constant_override("outline_size", 2)
		label.add_theme_constant_override("shadow_offset_x", 0)
		label.add_theme_constant_override("shadow_offset_y", 4 if label == game_name else 2)
	var panel := camp._make_surface_box(Palette.SURFACE_BAY, Palette.BRASS_SUBTLE, 2, 2, 18, 16, true)
	settings.add_theme_stylebox_override("panel", panel)
	overwrite.add_theme_stylebox_override("panel", panel)
	for picker in [mode, window_sizes]:
		camp._style_modal_button(picker, Palette.WALNUT_FACE, Palette.BRASS_BORDER)
		picker.add_theme_font_size_override("font_size", Types.BODY)
		var popup: PopupMenu = picker.get_popup()
		popup.add_theme_font_override("font", theme.default_font)
		popup.add_theme_font_size_override("font_size", Types.BODY)
		popup.add_theme_stylebox_override("panel", panel)
		popup.add_theme_stylebox_override("hover", camp._make_surface_box(Palette.WALNUT_FACE, Palette.BRASS_BORDER, 1, 2, 4, 2, false))
	settings.changed.connect(_settings_focus)
	settings.save_failed.connect(func(): _set_notice("显示设置未能保存。"))
	new_game = _button(commands, "NewGame", "新游戏", new_game_requested.emit)
	resume_game = _button(commands, "Continue", "继续", continue_requested.emit)
	options = _button(commands, "Options", "选项", _open_settings)
	quit_game = _button(commands, "Quit", "退出", quit_requested.emit)
	settings_back = _button(settings.get_node("Rows"), "Back", "返回", _back)
	overwrite_back = _button(overwrite.get_node("Rows"), "Back", "保留存档", _back)
	replace_game = _button(overwrite.get_node("Rows"), "Replace", "开始新游戏", replace_requested.emit)
	if use_pixel_poster:
		_mount_poster()
	else:
		poster.free()
		poster = null
		game_name.get_parent().show()
	resized.connect(_fit)
	_fit()
	settings.configure(preferences_path, true)


func _mount_poster() -> void:
	poster.finished.connect(prologue_finished.emit)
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


func _focus_poster(index: int) -> void:
	poster.set_selection(index, not resume_game.disabled)


func _hover_command(button: NavButton) -> void:
	if commands.is_visible_in_tree() and not button.disabled:
		button.grab_focus()


func _button(parent: Container, id: String, caption: String, action: Callable) -> NavButton:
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
	settings.custom_minimum_size.x = 248 if compact else 306
	overwrite.custom_minimum_size.x = settings.custom_minimum_size.x
	var height := 36 if compact else (44 if medium else 50)
	var buttons := [settings_back, overwrite_back, replace_game]
	if not poster:
		commands.custom_minimum_size.x = 166 if compact else (196 if medium else 224)
		commands.add_theme_constant_override("separation", 6 if compact else 10)
		buttons.append_array([new_game, resume_game, options, quit_game])
	for button in buttons:
		button.custom_minimum_size.y = height
		button.get_content_root().get_node("Caption").add_theme_font_size_override("font_size", Types.EMPHASIS)



func show_commands(has_checkpoint: bool, message := "") -> void:
	settings.hide()
	overwrite.hide()
	commands.show()
	resume_game.set_disabled_state(not has_checkpoint)
	resume_game.focus_mode = Control.FOCUS_ALL if has_checkpoint else Control.FOCUS_NONE
	if poster:
		poster.show_cover()
		poster.set_selection(1 if has_checkpoint else 0, has_checkpoint)
	resume_game.tooltip_text = "" if has_checkpoint else "暂无可继续的营地存档"
	var caption: Label = resume_game.get_content_root().get_node("Caption")
	caption.modulate = Color.WHITE if has_checkpoint else Palette.TEXT_SECONDARY.darkened(0.23)
	_skin(new_game, not has_checkpoint)
	_skin(resume_game, has_checkpoint)
	var order := [new_game, resume_game, options, quit_game] if has_checkpoint else [new_game, options, quit_game]
	_focus_loop(order)
	_set_notice(message)
	if has_checkpoint: resume_game.grab_focus()
	else: new_game.grab_focus()


func confirm_overwrite() -> void:
	commands.hide()
	if poster: poster.menu_ink.hide()
	_set_notice("")
	overwrite.show()
	_focus_loop([overwrite_back, replace_game])
	overwrite_back.grab_focus()


func _open_settings() -> void:
	commands.hide()
	if poster: poster.menu_ink.hide()
	_set_notice("")
	settings.show()
	settings.refresh()
	mode.grab_focus()


func _back() -> void:
	var opener := options if settings.visible else new_game
	show_commands(not resume_game.disabled)
	opener.grab_focus()


func cancel() -> void:
	if in_prologue():
		poster.finish()
	elif settings.visible or overwrite.visible:
		_back()


func begin_prologue() -> bool:
	if not poster: return false
	commands.hide()
	overwrite.hide()
	settings.hide()
	_set_notice("")
	poster.set_selection(0, not resume_game.disabled)
	poster.start()
	return true


func in_prologue() -> bool:
	return poster != null and poster.phase != Poster.Phase.COVER


func _focus_loop(controls: Array) -> void:
	for i in controls.size():
		var control: Control = controls[i]
		var previous := control.get_path_to(controls[posmod(i - 1, controls.size())])
		var following := control.get_path_to(controls[(i + 1) % controls.size()])
		control.focus_neighbor_top = previous
		control.focus_neighbor_bottom = following
		control.focus_previous = previous
		control.focus_next = following


func _set_notice(message: String) -> void:
	notice.text = message
	notice.visible = not message.is_empty()


func _settings_focus() -> void:
	if settings.visible and settings_back:
		_focus_loop([mode, settings_back] if window_sizes.disabled else [mode, window_sizes, settings_back])
