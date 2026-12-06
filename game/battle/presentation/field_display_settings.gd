extends "res://art/ui/book_popup.gd"
## 共用顶层书页：封面提供制作者名单，游戏内提供经确认的离开操作。

signal closed

const DisplayOptions := preload("res://title/display_options.gd")
const Credits := preload("res://title/credits.gd")
const OPTIONS_SCENE := preload("res://title/display_options.tscn")
const PAUSE_OPTIONS_SCENE := preload("res://title/pause_options.tscn")
const CREDITS_SCENE := preload("res://title/credits.tscn")
const BookPopupBase := preload("res://art/ui/book_popup.gd")
const ScreenFade := preload("res://art/ui/screen_fade.gd")
const SETTINGS_LAYER := 1000

var options: DisplayOptions
var credits: Credits
var _return_focus: Control
var gameplay := true
var navigation_provider: Callable
var confirmation: BookPopupBase
var confirmation_confirm: Button
var confirmation_cancel: Button
var confirmation_close: Button
var _confirmation_heading: Label
var _confirmation_return: Button
var _pending_action: Callable
var _navigation: Dictionary


func _init(id: String, in_game := true) -> void:
	name = id
	gameplay = in_game


func mount(host: Node) -> void:
	var canvas := CanvasLayer.new()
	canvas.name = name + "Layer"
	canvas.layer = SETTINGS_LAYER
	host.add_child(canvas)
	canvas.add_child(self)


func _ready() -> void:
	super._ready()
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	options = (PAUSE_OPTIONS_SCENE if gameplay else OPTIONS_SCENE).instantiate()
	center.add_child(options)
	var paper := Book.workbook_style(26, 20)
	options.add_theme_stylebox_override("panel", paper)
	style_close(options.close_button)
	options.close_button.pressed.connect(close)
	var screen := options.screen_size
	style_button(screen)
	screen.add_theme_constant_override("modulate_arrow", 1)
	screen.add_theme_constant_override("arrow_margin", 10)
	_style_picker(screen.get_popup())
	_style_slider(options.music)
	if gameplay:
		for entry in [[options.camp_button, "camp"], [options.main_menu_button, "main_menu"], [options.quit_button, "quit"]]:
			style_button(entry[0])
			entry[0].pressed.connect(_request_navigation.bind(entry[1], entry[0]))
		_build_confirmation()
	else:
		credits = CREDITS_SCENE.instantiate()
		center.add_child(credits)
		credits.add_theme_stylebox_override("panel", paper)
		style_close(credits.close_button)
		credits.close_button.pressed.connect(close)
		focus_loop([credits.close_button, credits.details])
		style_button(options.credits_button)
		options.credits_button.pressed.connect(_open_credits)
		var scroll := credits.details.get_v_scroll_bar()
		scroll.add_theme_stylebox_override("scroll", Book.style(&"entry", &"disabled", 6, 0))
		for state: StringName in [&"grabber", &"grabber_highlight", &"grabber_pressed"]:
			scroll.add_theme_stylebox_override(state, Book.style(&"brass", &"normal", 6, 6))
	dismiss_requested.connect(close)
	reset()


func _style_picker(popup: PopupMenu) -> void:
	popup.add_theme_font_override("font", theme.default_font)
	popup.add_theme_font_size_override("font_size", BODY_SIZE)
	popup.add_theme_color_override("font_color", INK)
	popup.add_theme_color_override("font_hover_color", INK)
	popup.add_theme_color_override("font_accelerator_color", INK)
	popup.add_theme_stylebox_override("panel", Book.style(&"clasp", &"hover", 8, 6))
	popup.add_theme_stylebox_override("hover", Book.style(&"brass", &"hover", 5, 2))


func _style_slider(slider: HSlider) -> void:
	slider.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var rails := {
		&"slider": Book.style(&"clasp", &"normal", 0, 5),
		&"grabber_area": Book.style(&"brass", &"normal", 0, 5),
		&"grabber_area_highlight": Book.style(&"brass", &"hover", 0, 5),
	}
	var atlas := Book.CONTROLS.get_image()
	for slot: StringName in rails:
		var rail: StyleBoxTexture = rails[slot]
		var art := atlas.get_region(Rect2i(rail.region_rect))
		# 保留原图两条描边。纵向像素加倍，半尺寸窗口也能各显示一行。
		art.resize(art.get_width(), art.get_height() * 2, Image.INTERPOLATE_NEAREST)
		rail.texture = ImageTexture.create_from_image(art)
		rail.region_rect = Rect2()
		# 上下各四像素的切片留在十像素高的轨道内。
		rail.set_texture_margin(SIDE_TOP, 4)
		rail.set_texture_margin(SIDE_BOTTOM, 4)
		slider.add_theme_stylebox_override(slot, rail)
	slider.add_theme_icon_override("grabber", Book.index_tab(true, true))
	slider.add_theme_icon_override("grabber_highlight", Book.index_tab(false, true))


func open(preferences_path: String) -> void:
	if visible: return
	_return_focus = get_viewport().gui_get_focus_owner()
	var controls := [options.close_button, options.screen_size, options.music]
	if gameplay:
		_navigation = navigation_provider.call() if navigation_provider.is_valid() else {
			"main_menu": _default_main_menu, "camp": _default_camp, "quit": _default_quit,
		}
		for entry in [[options.camp_button, "camp"], [options.main_menu_button, "main_menu"], [options.quit_button, "quit"]]:
			var action: Callable = _navigation.get(entry[1], Callable())
			entry[0].disabled = not action.is_valid()
			if not entry[0].disabled: controls.append(entry[0])
	else:
		controls.append(options.credits_button)
	focus_loop(controls)
	get_parent().move_child(self, -1)
	options.show()
	show()
	options.configure(preferences_path, false)
	options.screen_size.grab_focus()


func _open_credits() -> void:
	options.hide()
	credits.show_credits()


func reset() -> void:
	_return_focus = null
	_navigation.clear()
	_pending_action = Callable()
	if confirmation: confirmation.hide()
	options.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	options.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	options.screen_size.get_popup().hide()
	options.hide()
	if credits: credits.hide()
	hide()


func close() -> void:
	if confirmation and confirmation.visible:
		_cancel_navigation()
	elif options.screen_size.get_popup().visible:
		options.screen_size.get_popup().hide()
	elif credits and credits.visible:
		credits.hide()
		options.show()
		options.credits_button.grab_focus()
	else:
		var previous := _return_focus
		reset()
		closed.emit()
		if is_instance_valid(previous) and previous.is_visible_in_tree() and previous.get_focus_mode_with_override() != Control.FOCUS_NONE:
			previous.grab_focus()


func _build_confirmation() -> void:
	confirmation = BookPopupBase.new()
	confirmation.name = "NavigationConfirmation"
	confirmation.z_index = 1
	add_child(confirmation)
	confirmation.dismiss_requested.connect(_cancel_navigation)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	confirmation.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var paper := PanelContainer.new()
	paper.custom_minimum_size.x = 390
	paper.mouse_filter = Control.MOUSE_FILTER_STOP
	paper.add_theme_stylebox_override("panel", Book.workbook_style(26, 20))
	center.add_child(paper)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 12)
	paper.add_child(rows)
	var header := HBoxContainer.new()
	rows.add_child(header)
	_confirmation_heading = Label.new()
	_confirmation_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_confirmation_heading.add_theme_font_size_override("font_size", 28)
	header.add_child(_confirmation_heading)
	confirmation_close = Button.new()
	style_close(confirmation_close)
	confirmation_close.pressed.connect(_cancel_navigation)
	header.add_child(confirmation_close)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	rows.add_child(actions)
	confirmation_confirm = Button.new()
	confirmation_confirm.text = "确认"
	confirmation_cancel = Button.new()
	confirmation_cancel.text = "取消"
	for button in [confirmation_confirm, confirmation_cancel]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 38
		style_button(button, &"brass" if button == confirmation_confirm else &"clasp")
		actions.add_child(button)
	confirmation_confirm.pressed.connect(_confirm_navigation)
	confirmation_cancel.pressed.connect(_cancel_navigation)
	focus_loop([confirmation_close, confirmation_confirm, confirmation_cancel])
	confirmation_confirm.focus_neighbor_right = confirmation_confirm.get_path_to(confirmation_cancel)
	confirmation_cancel.focus_neighbor_left = confirmation_cancel.get_path_to(confirmation_confirm)
	confirmation.hide()


func _request_navigation(kind: String, button: Button) -> void:
	var action: Callable = _navigation.get(kind, Callable())
	if not action.is_valid(): return
	_pending_action = action
	_confirmation_return = button
	_confirmation_heading.text = button.text + "？"
	options.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	options.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	confirmation.show()
	confirmation_cancel.grab_focus()


func _cancel_navigation() -> void:
	confirmation.hide()
	_pending_action = Callable()
	options.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	options.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	if is_instance_valid(_confirmation_return): _confirmation_return.grab_focus()


func _confirm_navigation() -> void:
	var action := _pending_action
	_cancel_navigation()
	close()
	if action.is_valid(): action.call_deferred()


func _default_main_menu() -> void:
	ScreenFade.change_scene(self, "res://title/title_screen.tscn")


func _default_camp() -> void:
	ScreenFade.change_scene(self, "res://camp/camp_scene.tscn")


func _default_quit() -> void:
	get_tree().quit()


func _input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
