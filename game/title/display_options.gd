extends PanelContainer
## 标题、战斗和商店共用同一份屏幕大小与音乐偏好。

const Audio := preload("res://art/audio/audio_preferences.gd")
const DEFAULT_PATH := Audio.PATH
const WINDOW_SIZES := [Vector2i(800, 600), Vector2i(1152, 648), Vector2i(1280, 720), Vector2i(1600, 900)]
const FULLSCREEN := Vector2i.ZERO

@onready var screen_size: OptionButton = $Rows/SizeRow/ScreenSize
@onready var music: HSlider = $Rows/MusicRow/MusicVolume
@onready var close_button: Button = $Rows/Header/Close
@onready var credits_button: Button = get_node_or_null("Rows/Credits")
@onready var main_menu_button: Button = get_node_or_null("Rows/MainMenu")
@onready var camp_button: Button = get_node_or_null("Rows/Camp")
@onready var quit_button: Button = get_node_or_null("Rows/Quit")
@onready var _percent: Label = $Rows/MusicRow/Percent
@onready var _error: Label = $Rows/Error
var _path := DEFAULT_PATH
var _windowed_size := Vector2i.ZERO
var _dragging := false
var _volume_dirty := false


func _ready() -> void:
	screen_size.item_selected.connect(_select_size)
	music.value_changed.connect(_change_music)
	music.drag_started.connect(func(): _dragging = true)
	music.drag_ended.connect(func(_changed: bool): _finish_music_edit())
	visibility_changed.connect(func():
		if not is_visible_in_tree(): _finish_music_edit()
	)
	get_window().size_changed.connect(_on_window_resized)
	screen_size.get_popup().popup_hide.connect(_on_window_resized)


func configure(path: String, apply_saved: bool) -> void:
	_path = path
	_error.hide()
	var window := get_window()
	var config := _load_preferences()
	var saved: Variant = config.get_value("display", "window_size", window.size)
	if saved is Vector2i and saved.x > 0 and saved.y > 0:
		_windowed_size = saved.min(_usable_size())
	else:
		_windowed_size = window.size
	if apply_saved:
		Audio.apply(config)
		if config.has_section("display"):
			var fullscreen: bool = config.get_value("display", "fullscreen", false) == true
			window.mode = Window.MODE_FULLSCREEN if fullscreen else Window.MODE_WINDOWED
			if not fullscreen: window.size = _windowed_size
	refresh()


func refresh() -> void:
	_refresh_sizes()
	var value := Audio.percent(Audio.MUSIC)
	music.set_value_no_signal(value)
	_percent.text = "%d%%" % value


func _usable_size() -> Vector2i:
	var usable := DisplayServer.screen_get_usable_rect(get_window().current_screen).size
	return usable if usable.x > 0 and usable.y > 0 else get_window().size


func _fullscreen() -> bool:
	return get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]


func _on_window_resized() -> void:
	if is_visible_in_tree() and not screen_size.get_popup().visible:
		_refresh_sizes.call_deferred()


func _refresh_sizes() -> void:
	if screen_size.get_popup().visible: return
	var fullscreen := _fullscreen()
	if not fullscreen: _windowed_size = get_window().size
	var available := _usable_size()
	var sizes: Array = WINDOW_SIZES.filter(func(extent: Vector2i): return extent.x <= available.x and extent.y <= available.y)
	if _windowed_size not in sizes:
		sizes.append(_windowed_size)
	screen_size.clear()
	for extent: Vector2i in sizes:
		screen_size.add_item("%d × %d" % [extent.x, extent.y])
		screen_size.set_item_metadata(screen_size.item_count - 1, extent)
	screen_size.add_item("全屏")
	screen_size.set_item_metadata(sizes.size(), FULLSCREEN)
	screen_size.select(sizes.size() if fullscreen else sizes.find(_windowed_size))


func _select_size(index: int) -> void:
	var window := get_window()
	var extent: Vector2i = screen_size.get_item_metadata(index)
	var fullscreen := extent == FULLSCREEN
	if fullscreen:
		if not _fullscreen(): _windowed_size = window.size
		window.mode = Window.MODE_FULLSCREEN
	else:
		_windowed_size = extent.min(_usable_size())
		window.mode = Window.MODE_WINDOWED
		window.size = _windowed_size
	var config := _load_preferences()
	config.set_value("display", "fullscreen", fullscreen)
	config.set_value("display", "window_size", _windowed_size)
	_store(config)


func _change_music(value: float) -> void:
	var percent := roundi(value)
	Audio.set_percent(Audio.MUSIC, percent)
	_percent.text = "%d%%" % percent
	_volume_dirty = true
	if not _dragging: _finish_music_edit()


func _finish_music_edit() -> void:
	_dragging = false
	if not _volume_dirty: return
	_volume_dirty = false
	var config := _load_preferences()
	config.set_value(Audio.SECTION, Audio.MUSIC_KEY, Audio.percent(Audio.MUSIC))
	_store(config)


func _load_preferences() -> ConfigFile:
	var config := ConfigFile.new()
	if FileAccess.file_exists(_path):
		if config.load(_path) != OK: config.clear()
	return config


func _store(config: ConfigFile) -> void:
	_error.visible = config.save(_path) != OK
