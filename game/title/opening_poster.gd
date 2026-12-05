extends ColorRect
## A single camera match between the onion domes in the two approved illustrations.

signal finished

enum Phase { COVER, TURNING, READING, BARON_RISING }
const BOARD := Vector2(960, 540)
const PAGE_WITH_HINT := Vector2(683, 535)
const COVER_PAPER := Color("#f8ecd3")
const PAGE_PAPER := Color("#f4ecd9")
# Centers of the onion domes in the native 320 × 180 print and 683 × 512 page.
const POSTER_DOME := Vector2(157.5, 82.5)
const COMIC_DOME := Vector2(156.5, 100.5)
const PRINT_SCALE := 3.0
const PAGE_TO_POSTER := 0.154
const PRINT_BOUNDS := Rect2(96, 0, 121, 158)
const CITY_BOUNDS := Rect2(9, 9, 326, 497)
const MENU_ORIGIN := Vector2(424, 212)
const MARK_ORIGIN := Vector2(249, 453)
const DURATION := 1.6
const BARON_RISE_TIME := 0.72
const PANEL_FLOOR := 506.0

@onready var board: Node2D = $Board
@onready var portraits: Node2D = $Board/Portraits
@onready var elf: Sprite2D = $Board/Portraits/Elf
@onready var druid: Sprite2D = $Board/Portraits/Druid
@onready var gold: Sprite2D = $Board/Portraits/Gold
@onready var wash: Sprite2D = $Board/Portraits/Wash
@onready var wordmark: Sprite2D = $Board/Portraits/Wordmark
@onready var menu_ink: Sprite2D = $Board/Portraits/MenuInk
@onready var comic: Node2D = $Board/Comic
@onready var city: Sprite2D = $Board/Comic/City
@onready var caption: Sprite2D = $Board/Comic/FrameAndCaption
@onready var panels: Array[Sprite2D] = [$Board/Comic/Panel2, $Board/Comic/Panel3, $Board/Comic/Panel4]
@onready var baron: Sprite2D = $Board/Comic/Baron
@onready var baron_speech: Sprite2D = $Board/Comic/BaronSpeech
@onready var baron_origin := baron.position
@onready var hint: Label = $Board/Comic/NextHint
@onready var reader: Button = $ReadPage

var sequence: Node2D

var phase := Phase.COVER
var panel_number := 0
var elapsed := 0.0
var _turn: Tween


func _ready() -> void:
	gold.material.set_shader_parameter("poster_dome", POSTER_DOME)
	gold.material.set_shader_parameter("comic_dome", COMIC_DOME)
	gold.material.set_shader_parameter("page_to_poster", PAGE_TO_POSTER)
	sequence = preload("res://title/comic_sequence.gd").new()
	sequence.name = "ComicSequence"
	board.add_child(sequence)
	sequence.finished.connect(finish)
	sequence.panel_changed.connect(_panel_changed)
	caption.hide()
	reader.pressed.connect(advance)
	reader.gui_input.connect(_reader_key)
	resized.connect(_fit)
	_fit()


func _fit() -> void:
	var fit := maxf(0.001, minf(size.x / BOARD.x, size.y / BOARD.y))
	board.scale = Vector2.ONE * fit
	board.position = ((size - BOARD * fit) * 0.5).round()
	_pose(elapsed)


func set_selection(index: int, has_checkpoint: bool) -> void:
	menu_ink.region_rect = Rect2(112 * index, 116 if has_checkpoint else 0, 112, 116)


func show_cover() -> void:
	if sequence: sequence.stop()
	if _turn: _turn.kill()
	phase = Phase.COVER
	panel_number = 0
	portraits.show()
	comic.hide()
	reader.hide()
	reader.disabled = false
	hint.hide()
	baron.hide()
	baron_speech.hide()
	for panel in panels: panel.hide()
	menu_ink.show()
	_pose(0.0)


func start() -> void:
	if phase != Phase.COVER: return
	phase = Phase.TURNING
	panel_number = 1
	comic.show()
	menu_ink.show()
	if DisplayServer.accessibility_should_reduce_animation():
		_open_first_panel()
		return
	_turn = create_tween()
	_turn.tween_method(_pose, 0.0, DURATION, DURATION)
	_turn.tween_callback(_open_first_panel)


func _pose(seconds: float) -> void:
	elapsed = seconds
	var view := size / board.scale
	var page_scale := minf((view.x - 12.0) / PAGE_WITH_HINT.x, (view.y - 8.0) / PAGE_WITH_HINT.y)
	var page_origin := ((BOARD - PAGE_WITH_HINT * page_scale) * 0.5).round()
	var arrival := page_origin + COMIC_DOME * page_scale
	var camera := smoothstep(0.09, 1.28, seconds)
	var track := (POSTER_DOME * PRINT_SCALE).lerp(arrival, camera)
	var scale_at_dome := lerpf(PRINT_SCALE, page_scale / PAGE_TO_POSTER, camera)
	gold.scale = Vector2.ONE * scale_at_dome
	gold.position = track - POSTER_DOME * scale_at_dome
	gold.material.set_shader_parameter("seconds", seconds)
	var page_min := page_origin + CITY_BOUNDS.position * page_scale
	var page_max := page_origin + CITY_BOUNDS.end * page_scale
	var crop_min := (PRINT_BOUNDS.position * PRINT_SCALE).lerp(page_min, camera)
	var crop_max := (PRINT_BOUNDS.end * PRINT_SCALE).lerp(page_max, camera)
	gold.material.set_shader_parameter("crop_min", (crop_min - gold.position) / scale_at_dome)
	gold.material.set_shader_parameter("crop_max", (crop_max - gold.position) / scale_at_dome)
	# Both prints occupy the same plate until it has reached the exact position of the page.
	comic.scale = Vector2.ONE * (scale_at_dome * PAGE_TO_POSTER)
	comic.position = track - COMIC_DOME * comic.scale
	city.visible = seconds >= 1.38
	gold.visible = not city.visible
	elf.position.x = roundf(940 * smoothstep(0.04, 0.99, seconds))
	druid.position.x = roundf(450 * smoothstep(0.0, 0.68, seconds))
	# Her path crosses behind the capital. Finish the fade while she is still behind it.
	elf.self_modulate.a = 1.0 - smoothstep(0.10, 0.49, seconds)
	druid.self_modulate.a = 1.0 - smoothstep(0.14, 0.68, seconds)
	var clear := smoothstep(0.0, 0.54, seconds)
	menu_ink.position = MENU_ORIGIN - Vector2(0, roundf(130 * clear))
	wordmark.position = MARK_ORIGIN + Vector2(0, roundf(112 * clear))
	menu_ink.self_modulate.a = 1.0 - clear
	wordmark.self_modulate.a = 1.0 - clear
	wash.self_modulate.a = 1.0 - smoothstep(0.0, 0.33, seconds)
	caption.self_modulate.a = smoothstep(1.39, DURATION, seconds)
	color = COVER_PAPER.lerp(PAGE_PAPER, smoothstep(0.72, 1.42, seconds))


func _open_first_panel() -> void:
	_pose(DURATION)
	phase = Phase.READING
	portraits.hide()
	comic.hide()
	sequence.start()
	reader.show()
	reader.grab_focus()


func _panel_changed(page: int, panel: int) -> void:
	panel_number = panel + 1
	reader.accessibility_name = sequence.accessible_caption()


func _reader_key(event: InputEvent) -> void:
	if event.is_action_pressed("ui_right"):
		reader.accept_event()
		advance()


func advance() -> void:
	if phase == Phase.READING: sequence.advance()


func finish() -> void:
	if phase == Phase.COVER: return
	if _turn: _turn.kill()
	sequence.stop()
	phase = Phase.COVER
	reader.hide()
	finished.emit()
