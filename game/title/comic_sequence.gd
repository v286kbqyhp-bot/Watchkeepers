extends Node2D
## Two authored pages, panels appear in their original positions and remain visible. Captions are never typewritten.

signal finished
signal panel_changed(page: int, panel: int)
signal syllable_spoken(speaker: String, kind: String, voice: int)

enum State { CLOSED, ENTERING, TYPING, READY, ENDING }
const DATA := "res://title/art/prologue/pages.json"
const FONT := preload("res://camp/art/fonts/ark-pixel-12px-proportional-zh_hans.ttf")
const PIXEL_FALLBACK := preload("res://camp/art/fonts/fusion-pixel-12px-proportional-zh_hans.ttf")
const READ_AREA := Rect2(10, 6, 940, 528)
const PUNCTUATION := "，。！？、；：…,.!?;:‘’“”「」『』（）()—-"
const Voice := preload("res://title/comic_voice.gd")

var state := State.CLOSED
var page_index := 0
var panel_index := 0
var character_interval := 0.079
var pages: Array = []
var page_root: Control
var panel_root: Control
var speech: Voice
var current_speaker := ""
var actors: Node2D
var lines: Array[Label] = []
var line_data: Array = []
var line_index := 0
var character_index := 0
var sound_count := 0
var wait_time := 0.0
var _entry: Tween
var _font: FontFile


func _ready() -> void:
	pages = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	_font = FONT.duplicate()
	_font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	_font.hinting = TextServer.HINTING_NONE
	_font.allow_system_fallback = false
	var fallback: FontFile = PIXEL_FALLBACK.duplicate()
	fallback.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	fallback.hinting = TextServer.HINTING_NONE
	fallback.allow_system_fallback = false
	_font.fallbacks = [fallback]
	speech = Voice.new()
	add_child(speech)
	speech.syllable_played.connect(func(voice: int, kind: String, _resource: String):
		sound_count += 1
		syllable_spoken.emit(current_speaker, kind, voice)
	)
	stop()


func start(data_path := DATA) -> void:
	stop()
	pages = JSON.parse_string(FileAccess.get_file_as_string(data_path))
	show()
	page_index = 0
	panel_index = 0
	sound_count = 0
	_show_panel()


func stop() -> void:
	if _entry: _entry.kill()
	state = State.CLOSED
	if speech: speech.stop()
	hide()
	if page_root:
		remove_child(page_root)
		page_root.queue_free()
		page_root = null
	panel_root = null
	lines.clear()
	line_data.clear()


func _show_panel() -> void:
	if _entry: _entry.kill()
	var page: Dictionary = pages[page_index]
	if panel_index == 0:
		if page_root:
			remove_child(page_root)
			page_root.queue_free()
		var page_size := Vector2(page.size[0], page.size[1])
		var page_fit := minf(READ_AREA.size.x / page_size.x, READ_AREA.size.y / page_size.y)
		page_root = Control.new()
		page_root.name = "Page_%d" % (page_index + 1)
		page_root.size = page_size
		page_root.scale = Vector2.ONE * page_fit
		page_root.position = (READ_AREA.position + (READ_AREA.size - page_size * page_fit) * 0.5).round()
		page_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		page_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(page_root)
	var data: Dictionary = page.panels[panel_index]
	var fit := page_root.scale.x
	panel_root = Control.new()
	panel_root.name = "Panel_%d_%d" % [page_index + 1, panel_index + 1]
	panel_root.size = Vector2(data.size[0], data.size[1])
	panel_root.position = Vector2(data.origin[0], data.origin[1])
	panel_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_root.clip_contents = true
	page_root.add_child(panel_root)
	if data.has("frame_color"):
		var border := ColorRect.new()
		border.name = "PanelFrame"
		border.color = Color(data.frame_color)
		border.size = panel_root.size
		border.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel_root.add_child(border)
	actors = Node2D.new()
	actors.name = "Characters"
	panel_root.add_child(actors)
	var z := 0
	for item: Dictionary in data.layers:
		var sprite := Sprite2D.new()
		sprite.name = "Layer_%02d" % z
		sprite.set_meta("authored_name", item.name)
		sprite.texture = load(item.texture)
		if item.get("smooth", false): sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		sprite.centered = false
		sprite.position = Vector2(item.position[0], item.position[1])
		sprite.z_index = z
		z += 1
		if item.role == "actor": actors.add_child(sprite)
		else: panel_root.add_child(sprite)
	line_data = data.lines
	lines.clear()
	for item: Dictionary in data.get("captions", []):
		var caption := _reading_label(item)
		caption.set_meta("authored_name", item.name)
	for item: Dictionary in line_data:
		var label := _reading_label(item)
		label.name = "Dialogue_%d" % lines.size()
		label.visible_characters = 0
		lines.append(label)
	line_index = 0
	character_index = 0
	wait_time = 0.0
	state = State.ENTERING
	actors.position.y = 12.0 / fit
	actors.modulate.a = 0.0
	_entry = create_tween().set_parallel(true)
	var duration := 0.01 if DisplayServer.accessibility_should_reduce_animation() else 0.32
	_entry.tween_property(actors, "position:y", 0.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_entry.tween_property(actors, "modulate:a", 1.0, duration)
	_entry.chain().tween_callback(_begin_dialogue)
	panel_changed.emit(page_index, panel_index)


func _reading_label(item: Dictionary) -> Label:
	var label := Label.new()
	label.text = item.text
	if item.get("centered", false): label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = Vector2(item.position[0], item.position[1])
	label.add_theme_font_override("font", _font)
	if item.get("wide_bold", false):
		var display_font := FontVariation.new()
		display_font.base_font = _font
		display_font.variation_embolden = 0.35
		display_font.variation_transform = Transform2D(Vector2(1.22, 0), Vector2(0, 1), Vector2.ZERO)
		display_font.spacing_glyph = 2
		label.add_theme_font_override("font", display_font)
		label.add_theme_color_override("font_outline_color", Color("#f8ecd3"))
		label.add_theme_constant_override("outline_size", 2)
	label.add_theme_font_size_override("font_size", item.font_size)
	label.add_theme_color_override("font_color", Color(item.color))
	label.add_theme_constant_override("line_spacing", item.line_spacing)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.z_index = 100
	panel_root.add_child(label)
	if item.has("reading_bounds"):
		var b: Array = item.reading_bounds
		var bounds := Rect2(b[0], b[1], b[2], b[3])
		# Original hard wraps served a smaller type size; retain only paragraph breaks.
		label.text = "\n\n".join(Array(str(item.text).split("\n\n")).map(func(p: String): return p.replace("\n", "")))
		label.position = bounds.position
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.set_meta("reading_bounds", bounds)
		label.set_meta("reading_font_max", int(item.reading_font_max))
		_fit_screen_text(label)
	return label


func _fit_screen_text(label: Label) -> void:
	# Draw glyphs once at the final pixel size. The panel's fractional artwork
	# scale must not shrink an already rasterized 15/16/21 px glyph atlas.
	var parent_scale: Vector2 = label.get_parent().get_global_transform_with_canvas().get_scale().abs()
	var window_scale: Vector2 = get_viewport().get_stretch_transform().get_scale().abs()
	var screen_scale: Vector2 = parent_scale * window_scale
	if label.get_meta("screen_scale", Vector2.ZERO).is_equal_approx(screen_scale): return
	label.set_meta("screen_scale", screen_scale)
	var bounds: Rect2 = label.get_meta("reading_bounds")
	label.scale = Vector2.ONE / screen_scale
	var origin_pixels: Vector2 = (label.get_parent().get_global_transform_with_canvas() * bounds.position) * window_scale
	label.position = bounds.position + (origin_pixels.round() - origin_pixels) / screen_scale
	var pixels: Vector2 = (bounds.size * screen_scale).floor()
	label.add_theme_constant_override("line_spacing", -3)
	var largest := maxi(12, roundi(float(label.get_meta("reading_font_max")) * screen_scale.y))
	var smallest := mini(12, maxi(1, floori(12.0 * screen_scale.y)))
	for point_size in range(largest, smallest - 1, -1):
		label.add_theme_font_size_override("font_size", point_size)
		label.size = pixels
		if label.get_minimum_size().y <= pixels.y: break
	label.set_meta("screen_bounds", Rect2(Vector2.ZERO, pixels))


func _refresh_text_scale() -> void:
	if not is_instance_valid(page_root): return
	for panel in page_root.get_children():
		for child in panel.get_children():
			if child is Label and child.has_meta("reading_bounds"):
				_fit_screen_text(child)


func _begin_dialogue() -> void:
	if lines.is_empty():
		var data: Dictionary = pages[page_index].panels[panel_index]
		state = State.ENDING if data.has("finish_after") else State.READY
		wait_time = float(data.get("finish_after", 0.0))
	else:
		state = State.TYPING


func _process(delta: float) -> void:
	_refresh_text_scale()
	if state == State.ENDING:
		wait_time -= delta
		if wait_time <= 0.0:
			stop()
			finished.emit()
		return
	if state != State.TYPING: return
	wait_time -= delta
	if wait_time > 0.0: return
	var label := lines[line_index]
	if character_index >= label.text.length():
		line_index += 1
		character_index = 0
		speech.conclude()
		if line_index >= lines.size():
			state = State.READY
			return
		wait_time = 0.28
		return
	var character := label.text.substr(character_index, 1)
	character_index += 1
	label.visible_characters = character_index
	wait_time = character_interval
	if character.strip_edges().is_empty(): return
	if character in PUNCTUATION:
		wait_time += 0.22 if character in "。！？!?…" else 0.12
		speech.conclude()
		return
	current_speaker = line_data[line_index].speaker
	speech.speak(int(pages[page_index].voices[current_speaker]))


func advance() -> void:
	if state == State.TYPING:
		# A click completes this panel without a burst of skipped syllable sounds.
		for label in lines: label.visible_characters = -1
		if speech: speech.stop()
		state = State.READY
		return
	if state != State.READY: return
	panel_index += 1
	if panel_index >= pages[page_index].panels.size():
		page_index += 1
		panel_index = 0
	if page_index >= pages.size():
		stop()
		finished.emit()
		return
	_show_panel()


func accessible_caption() -> String:
	return "%s，第%d格。继续" % [pages[page_index].title, panel_index + 1]
