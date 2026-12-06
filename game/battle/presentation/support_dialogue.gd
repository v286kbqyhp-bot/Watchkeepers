extends CanvasLayer
## 第二波出土后，两个半身像共用当前战场与底部对白栏。
signal finished

const Voice := preload("res://title/comic_voice.gd")
const Catalog := preload("res://battle/units/unit_catalog.gd")
const ELF := preload("res://battle/art/units/dialogue/elf.png")
const DRUID := preload("res://battle/art/units/dialogue/druid.png")
const ELF_LINE := "躲在我身后"
const DRUID_LINE := "..."
const LETTER_INTERVAL := 0.16
const DOT_INTERVAL := 0.32
const READ_TIME := 1.65

var show_elf := true
var show_druid := true
var elf_name := Catalog.ELF_NAME
var druid_name := Catalog.DRUID_NAME
var druid_speaking := false
var settings_overlay: Control
var veil := ColorRect.new()
var figures := Control.new()
var elf := TextureRect.new()
var druid := TextureRect.new()
var box := SpeechBox.new()
var speech := Voice.new()
var shade := ShaderMaterial.new()
var elapsed := 0.0
var voice_index := -1
var interval := LETTER_INTERVAL


class RisingText extends RichTextLabel:
	# 与项目的逐字说明标题一样用字形效果，位移只在该字出现时跑一遍。
	class Rise extends RichTextEffect:
		const DURATION := 0.24
		var clock := 0.0
		var first_at := 0.0
		var step := 0.1
		var distance := 8.0
		var reduced_motion := false

		func _process_custom_fx(glyph: CharFXTransform) -> bool:
			if reduced_motion: return true
			var age := clock - first_at - glyph.relative_index * step
			var remaining := pow(clampf(1.0 - age / DURATION, 0.0, 1.0), 2)
			glyph.offset.y += roundf(distance * remaining)
			glyph.color.a *= 1.0 - remaining
			return true

	var rise := Rise.new()
	var words := ""

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		scroll_active = false
		autowrap_mode = TextServer.AUTOWRAP_OFF
		horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		add_theme_color_override("default_color", Color("f7f6f2"))
		rise.reduced_motion = DisplayServer.accessibility_should_reduce_animation()

	func set_words(value: String, first_at: float, step: float) -> void:
		words = value
		accessibility_name = value
		rise.first_at = first_at
		rise.step = step
		clear()
		push_customfx(rise, {})
		add_text(value)
		pop()
		set_time(0.0)

	func set_time(time: float) -> void:
		rise.clock = time
		visible_characters = clampi(1 + floori((time - rise.first_at) / rise.step + 0.00001), 0, words.length())
		queue_redraw()

	func set_point_size(points: int) -> void:
		add_theme_font_size_override("normal_font_size", points)
		rise.distance = maxf(3.0, roundf(points * 0.33))


class SpeechBox extends ColorRect:
	var line := RisingText.new()
	var nameplate := RisingText.new()
	var name_on_right := false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		color = Color(0.075, 0.095, 0.12, 0.88)
		# 复用商店的系统中文黑体，按实际字号栅格化。只有人物图使用最近邻。
		var font := SystemFont.new()
		font.font_names = PackedStringArray(["PingFang SC", "Hiragino Sans GB", "Microsoft YaHei", "Noto Sans CJK SC", "sans-serif"])
		font.font_weight = 500
		font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		for label: RisingText in [nameplate, line]:
			label.add_theme_font_override("normal_font", font)
			add_child(label)

	func set_line(speaker: String, words: String, on_right: bool, step: float) -> void:
		name_on_right = on_right
		nameplate.set_words(speaker, 0.0, 0.08)
		line.set_words(words, step, step)

	func set_time(time: float) -> void:
		nameplate.set_time(time)
		line.set_time(time)

	func arrange(screen: Vector2) -> void:
		var ui_scale := minf(screen.x / 1280.0, screen.y / 720.0)
		var line_size := maxi(16, roundi(35 * ui_scale))
		var name_size := maxi(13, roundi(25 * ui_scale))
		line.set_point_size(line_size)
		nameplate.set_point_size(name_size)
		var pad := roundf(screen.x * 0.075)
		var top := maxf(6, roundf(14 * ui_scale))
		var gap := maxf(2, roundf(5 * ui_scale))
		var width := maxf(1, screen.x - 2 * pad)
		var font := line.get_theme_font("normal_font")
		var name_height := ceilf(font.get_height(name_size))
		var line_height := ceilf(font.get_height(line_size))
		var band_height := maxf(roundf(screen.y * 0.205), 2 * top + gap + name_height + line_height)
		position = Vector2(0, screen.y - band_height)
		size = Vector2(screen.x, band_height)
		var name_width := minf(width, ceilf(font.get_string_size(nameplate.words, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x) + 1)
		nameplate.position = Vector2(screen.x - pad - name_width if name_on_right else pad, top)
		nameplate.size = Vector2(name_width, name_height + nameplate.rise.distance + 2)
		line.position = Vector2(pad, top + name_height + gap)
		line.size = Vector2(width, line_height + line.rise.distance + 2)


func _ready() -> void:
	name = "SupportDialogue"
	layer = 100
	var backdrop_copy := BackBufferCopy.new()
	backdrop_copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(backdrop_copy)
	add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.color = Color(0.17, 0.17, 0.17, 0.56)
	var background := ShaderMaterial.new()
	background.shader = preload("res://battle/presentation/support_backdrop.gdshader")
	veil.material = background
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	figures.mouse_filter = Control.MOUSE_FILTER_IGNORE
	figures.clip_contents = true
	veil.add_child(figures)
	shade.shader = preload("res://battle/presentation/acted_portrait.gdshader")
	for portrait: TextureRect in [elf, druid]:
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		figures.add_child(portrait)
	elf.texture = ELF
	druid.texture = DRUID
	elf.visible = show_elf
	druid.visible = show_druid
	veil.add_child(box)
	add_child(speech)
	speech.player.bus = &"SFX"
	veil.resized.connect(_layout)
	_begin_line(not show_elf)

func _layout() -> void:
	var screen := veil.size
	if screen.x < 1 or screen.y < 1: return
	figures.size = screen
	box.arrange(screen)
	var height := roundf(minf(screen.y * 0.62, screen.x * 0.40))
	# 美术导出裁在腰带。用双眼在图内的位置对齐两边，发梢与披风的宽度不参与居中。
	_place_portrait(elf, height, screen.x * 0.205, 0.51)
	_place_portrait(druid, height, screen.x * 0.795, 0.43)

func _place_portrait(portrait: TextureRect, height: float, face_x: float, eye_ratio: float) -> void:
	portrait.size = Vector2(roundf(height * portrait.texture.get_width() / portrait.texture.get_height()), height)
	portrait.position = Vector2(roundf(face_x - portrait.size.x * eye_ratio), figures.size.y - height)

func _begin_line(on_right: bool) -> void:
	druid_speaking = on_right
	elapsed = 0.0
	var speaker := "druid" if on_right else "elf"
	voice_index = speech.banks.find_custom(func(bank): return bank.speaker == speaker)
	speech.stop()
	interval = DOT_INTERVAL if on_right else LETTER_INTERVAL
	var active := druid if on_right else elf
	var listening := elf if on_right else druid
	active.material = null
	active.self_modulate = Color.WHITE
	listening.material = shade
	listening.self_modulate = Color(0.60, 0.60, 0.60)
	figures.move_child(active, -1)
	box.set_line(druid_name if on_right else elf_name, DRUID_LINE if on_right else ELF_LINE, on_right, interval)
	_layout()

func _process(delta: float) -> void:
	if is_instance_valid(settings_overlay) and settings_overlay.is_visible_in_tree(): return
	elapsed += minf(delta, interval)
	var previous := box.line.visible_characters
	var length := box.line.words.length()
	box.set_time(elapsed)
	var count := box.line.visible_characters
	if count > previous and voice_index >= 0:
		speech.play_syllable(voice_index, "ending" if count == length else "quick")
	if elapsed >= length * interval + READ_TIME:
		_advance()

func _advance() -> void:
	var length := box.line.words.length()
	if box.line.visible_characters < length:
		elapsed = length * interval + RisingText.Rise.DURATION
		box.set_time(elapsed)
		return
	if not druid_speaking and show_druid:
		_begin_line(true)
		return
	speech.stop()
	hide()
	set_process(false)
	set_process_input(false)
	queue_free()
	finished.emit()

func _input(event: InputEvent) -> void:
	if not visible: return
	if is_instance_valid(settings_overlay) and settings_overlay.is_visible_in_tree(): return
	if event.is_action_pressed(&"ui_cancel"): return
	get_viewport().set_input_as_handled()
	var advance: bool = (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT) or event.is_action(&"ui_accept")
	if advance and not event.is_pressed() and not event.is_echo(): _advance()
