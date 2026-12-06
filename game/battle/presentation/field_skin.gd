extends RefCounted
## 方案 2 · 极简深色战术风：半透明深墨绿磨砂 + 45° 斜切角 + 1px 香槟金细线。
const Types = preload("res://art/ui/ui_type.gd")
const Book = preload("res://forge/forge_book_skin.gd")
const BADGES = preload("res://battle/art/ui/field/field-badges.png")
const CLOTH = preload("res://battle/art/ui/field/field-cloth.png")
const PAPER = preload("res://battle/art/ui/field/field-paper.png")
const HEADING = preload("res://battle/art/ui/field/field-heading.fnt")
const FONT = preload("res://camp/art/fonts/ark-pixel-12px-proportional-zh_hans.ttf")
const CRYSTAL_ICON_SIZE := 26
const INK := Color("#0b110e")
const GLASS := Color("#16211ce2")
const DEEP := Color("#0f1714ee")
const WHITE := Color("#f4eedc")
const GOLD := Color("#ebd69b")
const GOLD_LINE := Color("#c7b073")
const GOLD_DIM := Color("#7a6e4c")
const MUTED := Color("#aeb8ae")
const BLUSH := Color("#f2a896")
const PRINT := Color("#f4eedc")
const FADED := Color("#aeb8ae")
const GREEN_INK := Color("#c8f0a4")
const SEAL := Color("#9e3b33")
const EXCLAMATION_SIZE := Vector2(3, 12)

static func draw_exclamation(canvas: CanvasItem, origin: Vector2, color: Color) -> void:
	canvas.draw_rect(Rect2(origin, Vector2(3, 7)), color)
	canvas.draw_rect(Rect2(origin + Vector2(0, 9), Vector2(3, 3)), color)

static func round_icon_material() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://battle/presentation/round_icon.gdshader")
	return material

static func cloth(pad_x := 12, pad_y := 7) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = CLOTH
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		box.set_texture_margin(side, 10)
		box.set_content_margin(side, pad_x if side in [SIDE_LEFT, SIDE_RIGHT] else pad_y)
	return box

static func paper(pad_x := 12, pad_y := 8) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = PAPER
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		box.set_texture_margin(side, 10)
		box.set_content_margin(side, pad_x if side in [SIDE_LEFT, SIDE_RIGHT] else pad_y)
	return box

static func divider() -> ColorRect:
	var line := ColorRect.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.color = Color(GOLD_LINE, 0.42)
	line.custom_minimum_size = Vector2(0, 1)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return line

static func button(control: Button) -> void:
	control.add_theme_font_override("font", FONT)
	control.add_theme_font_size_override("font_size", Types.BODY)
	var normal := paper(12, 6)
	var hover := paper(12, 6)
	hover.modulate_color = Color("#d8e6dc")
	var held := cloth(12, 6)
	var disabled := cloth(12, 6)
	disabled.modulate_color = Color(0.72, 0.76, 0.73, 0.72)
	for state in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled"]:
		var face := normal
		if state == &"hover": face = hover
		elif state in [&"pressed", &"hover_pressed"]: face = held
		elif state == &"disabled": face = disabled
		control.add_theme_stylebox_override(state, face)
	control.add_theme_stylebox_override("focus", Book.style(&"focus", &"focus"))
	control.add_theme_color_override("font_color", WHITE)
	control.add_theme_color_override("font_hover_color", GOLD)
	control.add_theme_color_override("font_focus_color", GOLD)
	control.add_theme_color_override("font_pressed_color", GOLD)
	control.add_theme_color_override("font_hover_pressed_color", GOLD)
	control.add_theme_color_override("font_disabled_color", Color("#7c857e"))
	control.add_theme_color_override("font_outline_color", INK)
	control.add_theme_constant_override("outline_size", 1)

static func headline(label: Label) -> void:
	label.add_theme_font_override("font", HEADING)
	label.add_theme_font_size_override("font_size", Types.HEADING)
	label.add_theme_color_override("font_color", WHITE)
	label.add_theme_color_override("font_shadow_color", INK)
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.add_theme_color_override("font_outline_color", INK)
	label.add_theme_constant_override("outline_size", 2)

static func printed(label: Label, color: Color = PRINT, pixels := Types.CAPTION) -> void:
	lettering(label, color, pixels)
	label.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	label.add_theme_constant_override("outline_size", 0)

static func lettering(label: Label, color: Color = WHITE, pixels := Types.CAPTION) -> void:
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", INK)
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.add_theme_color_override("font_outline_color", INK)
	label.add_theme_constant_override("outline_size", 1)
