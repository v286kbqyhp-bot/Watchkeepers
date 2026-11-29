extends Node2D
## 仅供柜台审阅。按整数倍率居中，保持正面原件的像素与各层位置。

const SOURCE_SIZE := Vector2(560, 224)
const WINDOW_SIZE := Vector2i(1280, 720)
const PREVIEW_COLOUR := Color("343238")
const MARGIN := Vector2(80, 80) ## 窗口两侧合计留白，单位：屏幕像素。

@onready var counter: Node2D = $Counter


func _ready() -> void:
	var window := get_window()
	window.title = "柜台预览"
	window.min_size = Vector2i(640, 360)
	window.size = WINDOW_SIZE
	RenderingServer.set_default_clear_color(PREVIEW_COLOUR)
	get_viewport().size_changed.connect(_fit_counter)
	_fit_counter()


func _fit_counter() -> void:
	var viewport_size := get_viewport_rect().size
	var available := viewport_size - MARGIN
	var pixel_scale := maxi(1, floori(minf(available.x / SOURCE_SIZE.x, available.y / SOURCE_SIZE.y)))
	counter.scale = Vector2.ONE * pixel_scale
	counter.position = ((viewport_size - SOURCE_SIZE * pixel_scale) * 0.5).floor()
