extends HBoxContainer
## 钱包及报价共用的货币读数。图标与鼠标命中区静止，数字按字形浮动。
const COIN := preload("res://art/currency/coin.png")
const CRYSTAL := preload("res://art/currency/crystal.png")
const FONT := preload("res://camp/art/fonts/ark-pixel-12px-proportional-zh_hans.ttf")
const WAVE := preload("res://art/ui/float_text_effect.gd")
const DescriptionTitle := preload("res://art/ui/description_title.gd")
const PALETTE := preload("res://camp/camp_palette.gd")
const TITLES := {&"dust": "水晶", &"coin": "强化硬币"}
const DETAILS := {
	&"dust": "保护采集器可带回水晶粉尘。水晶与粉尘按克等值。\n可以用来缴税、购物，也可以在铁匠铺锻造武器或装配符文。",
	&"coin": "在铁匠铺花 1 枚硬币，可强化一项武器能力或已装配的符文能力。\n硬币可用水晶粉尘购买。完整拆下已强化的符文，会返还投入的硬币。",
}

var denomination: StringName
var value: int = -1
var digits := RichTextLabel.new()
var icon := TextureRect.new()
var _digit_size: int
var _places: int
var _pulse: Tween

func _init(kind := &"dust", icon_size := 16, digit_size := 18, ink := Color.WHITE, places := 1) -> void:
	denomination = kind
	_digit_size = digit_size
	_places = places
	name = "CrystalAmount" if kind == &"dust" else "CoinAmount"
	mouse_filter = Control.MOUSE_FILTER_PASS
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 6)
	tooltip_text = "%s\n%s" % [TITLES[kind], DETAILS[kind]]
	accessibility_description = DETAILS[kind]

	icon.name = "DustIcon" if kind == &"dust" else "CoinIcon"
	icon.texture = texture_for(kind)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.custom_minimum_size = Vector2.ONE * icon_size
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(icon)

	digits.name = "Digits"
	digits.mouse_filter = Control.MOUSE_FILTER_IGNORE
	digits.focus_mode = Control.FOCUS_NONE
	digits.bbcode_enabled = true
	digits.scroll_active = false
	digits.autowrap_mode = TextServer.AUTOWRAP_OFF
	digits.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	digits.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	digits.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	digits.add_theme_font_override("normal_font", FONT)
	digits.add_theme_font_size_override("normal_font_size", digit_size)
	digits.install_effect(WAVE.new(minf(2.4, digit_size * 0.10)))
	add_child(digits)
	set_ink(ink)
	set_amount(0)

static func texture_for(kind: StringName) -> Texture2D:
	return CRYSTAL if kind == &"dust" else COIN

func set_amount(next: int) -> void:
	if value == next:
		return
	value = next
	var number := str(value)
	_size_digits(number)
	digits.text = number if DisplayServer.accessibility_should_reduce_animation() else "[juice_wave]%s[/juice_wave]" % number
	accessibility_name = "%s %d %s" % [TITLES[denomination], value, "克" if denomination == &"dust" else "枚"]

func set_digit_size(next: int) -> void:
	if next == _digit_size: return
	_digit_size = next
	digits.add_theme_font_size_override("normal_font_size", next)
	_size_digits(str(value))

func _size_digits(number: String) -> void:
	var width := FONT.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, _digit_size).x
	var reserved := FONT.get_string_size("0".repeat(_places), HORIZONTAL_ALIGNMENT_LEFT, -1, _digit_size).x
	digits.custom_minimum_size = Vector2(ceilf(maxf(reserved, width)), ceilf(FONT.get_height(_digit_size)) + 6)

func set_ink(color: Color) -> void:
	digits.add_theme_color_override("default_color", color)

func set_digit_scale(factor: float) -> void:
	digits.pivot_offset = digits.size * 0.5
	digits.scale = Vector2.ONE * factor

func pulse_digits() -> void:
	if DisplayServer.accessibility_should_reduce_animation():
		return
	if _pulse:
		_pulse.kill()
	set_digit_scale(1.085)
	_pulse = create_tween()
	_pulse.tween_method(set_digit_scale, 1.085, 1.0, 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _make_custom_tooltip(_for_text: String) -> Object:
	var tip := PanelContainer.new()
	tip.name = "CurrencyTooltip"
	var surface := StyleBoxFlat.new()
	surface.bg_color = PALETTE.SURFACE_BAY
	surface.border_color = PALETTE.BRASS_SUBTLE
	surface.set_border_width_all(1)
	surface.content_margin_left = 12
	surface.content_margin_right = 12
	surface.content_margin_top = 8
	surface.content_margin_bottom = 9
	tip.add_theme_stylebox_override("panel", surface)
	var column := VBoxContainer.new()
	tip.add_child(column)
	var ink: Color = PALETTE.DUST_TEXT if denomination == &"dust" else PALETTE.COIN_TEXT
	var heading := DescriptionTitle.new(TITLES[denomination], 20, ink, FONT)
	column.add_child(heading)
	var body := Label.new()
	body.text = DETAILS[denomination]
	body.add_theme_font_override("font", FONT)
	body.add_theme_font_size_override("font_size", 16)
	body.add_theme_color_override("font_color", PALETTE.TEXT_PRIMARY)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size.x = minf(288, maxf(100, get_viewport_rect().size.x - 48))
	column.add_child(body)
	tip.ready.connect(_clear_amount_rect.bind(tip), CONNECT_DEFERRED | CONNECT_ONE_SHOT)
	return tip

func _clear_amount_rect(tip: Control) -> void:
	if not is_instance_valid(tip) or not tip.is_inside_tree():
		return
	var popup := tip.get_window()
	var host := get_window()
	if popup == host:
		return
	var origin := Vector2i.ZERO if popup.is_embedded() else host.position
	var target := Rect2i(get_global_rect()).grow(5)
	target.position += origin
	if not target.intersects(Rect2i(popup.position, popup.size)):
		return
	var bottom := origin.y + host.size.y
	var y := target.end.y if target.end.y + popup.size.y <= bottom else target.position.y - popup.size.y
	popup.position.y = clampi(y, origin.y, maxi(origin.y, bottom - popup.size.y))
