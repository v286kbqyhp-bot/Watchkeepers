extends PanelContainer
## 标题与战斗共享窗口设置；只有标题启动时恢复已保存的窗口模式。
signal changed
signal save_failed

const DEFAULT_PATH := "user://watchkeepers-display.cfg"
const WINDOW_SIZES := [Vector2i(800, 600), Vector2i(1152, 648), Vector2i(1280, 720), Vector2i(1600, 900)]
@onready var mode: OptionButton = $Rows/ModeRow/Mode
@onready var window_sizes: OptionButton = $Rows/SizeRow/WindowSize
var _path := ""
var _windowed_size := Vector2i.ZERO

func _ready() -> void:
	mode.add_item("窗口")
	mode.add_item("全屏")
	mode.item_selected.connect(_select_mode)
	window_sizes.item_selected.connect(_select_size)
	get_window().size_changed.connect(_on_window_resized)

func configure(path: String, apply_saved: bool) -> void:
	_path = path
	var window := get_window()
	_windowed_size = window.size
	var config := ConfigFile.new()
	if FileAccess.file_exists(path) and config.load(path) == OK:
		var saved: Variant = config.get_value("display", "window_size", window.size)
		if saved is Vector2i and saved.x > 0 and saved.y > 0:
			_windowed_size = saved.min(_usable_size())
		if apply_saved:
			var full: bool = config.get_value("display", "fullscreen", false) == true
			window.mode = Window.MODE_FULLSCREEN if full else Window.MODE_WINDOWED
			if not full: window.size = _windowed_size
	refresh()

func _usable_size() -> Vector2i:
	var usable := DisplayServer.screen_get_usable_rect(get_window().current_screen).size
	return usable if usable.x > 0 and usable.y > 0 else get_window().size

func _fullscreen() -> bool:
	return get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]

func _on_window_resized() -> void:
	if not _path.is_empty() and is_visible_in_tree() and not mode.get_popup().visible and not window_sizes.get_popup().visible:
		refresh.call_deferred()

func refresh() -> void:
	var fullscreen := _fullscreen()
	mode.select(1 if fullscreen else 0)
	if not fullscreen: _windowed_size = get_window().size
	var available := _usable_size()
	var sizes: Array = WINDOW_SIZES.filter(func(extent: Vector2i): return extent.x <= available.x and extent.y <= available.y)
	if _windowed_size not in sizes: sizes.append(_windowed_size)
	window_sizes.clear()
	for extent: Vector2i in sizes:
		window_sizes.add_item("%d × %d" % [extent.x, extent.y])
		window_sizes.set_item_metadata(window_sizes.item_count - 1, extent)
	window_sizes.select(sizes.find(_windowed_size))
	window_sizes.disabled = fullscreen
	changed.emit()

func _select_mode(index: int) -> void:
	var window := get_window()
	if index == 1:
		if not _fullscreen(): _windowed_size = window.size
		window.mode = Window.MODE_FULLSCREEN
	else:
		window.mode = Window.MODE_WINDOWED
		window.size = _windowed_size.min(_usable_size())
	refresh()
	_store()

func _select_size(index: int) -> void:
	if _fullscreen(): return
	_windowed_size = window_sizes.get_item_metadata(index)
	get_window().size = _windowed_size
	_store()

func _store() -> void:
	var config := ConfigFile.new()
	config.set_value("display", "fullscreen", _fullscreen())
	config.set_value("display", "window_size", _windowed_size)
	if config.save(_path) != OK: save_failed.emit()
