extends RefCounted
## 控件从 Pixelorama 原稿以原尺寸导出。四角与直边保留原生像素。
const CurrencyAmount := preload("res://art/currency/currency_amount.gd")
const INK_ART := preload("res://forge/art/folio/forge-illustrations.png")
const MOVEMENT_BOOT := preload("res://battle/art/ui/field/movement-boot.png")
const GLYPHS := [&"weapon_sword", &"weapon_bow", &"weapon_staff", &"weapon_hammer", &"life", &"attack", &"move", &"coin", &"dust", &"rim", &"rune"]
const WORKBOOK := preload("res://forge/art/folio/forge-workbook.png")
const PAPER_BACK := preload("res://forge/art/folio/forge-rune-papers-back.png")
const PAPER_FRONT := preload("res://forge/art/folio/forge-rune-papers-front.png")
const SHOP_RUNE_GLOW := preload("res://shop/rune_alpha_glow.gdshader")
const RUNE_STONES := {
	"rune_sharp": preload("res://forge/art/runes/rune_sharp.png"),
	"rune_flame": preload("res://forge/art/runes/rune_flame.png"),
	"rune_value": preload("res://forge/art/runes/rune_value.png"),
	"rune_tough": preload("res://forge/art/runes/rune_tough.png"),
	"rune_xi": preload("res://forge/art/runes/rune_xi.png"),
}
static var stone_glow: ShaderMaterial
const SLIPS := Rect2i(0, 50, 224, 190)
const RECIPE := Rect2i(236, 0, 232, 290)
const CONTROLS := preload("res://forge/art/folio/forge-controls.png")
const CELL := Vector2i(64, 24)
const ROWS := [&"brass", &"leather", &"clasp", &"wax", &"bookmark", &"annotation", &"entry", &"banner", &"receipt", &"hud", &"rule", &"socket", &"mark", &"focus", &"navigation"]
const COLUMNS := [&"normal", &"hover", &"pressed", &"disabled", &"selected", &"focus"]

static func region(family: StringName, state: StringName = &"normal") -> Rect2i:
	return Rect2i(Vector2i(COLUMNS.find(state), ROWS.find(family)) * CELL, CELL)

static func workbook_piece(area: Rect2i) -> AtlasTexture:
	return _piece(WORKBOOK, area)

static func _piece(texture: Texture2D, area: Rect2i) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = texture
	atlas.region = area
	atlas.filter_clip = true
	return atlas

static func index_tab(selected: bool, side := false) -> AtlasTexture:
	var origin := Vector2i(90 if side else 0, 259)
	origin.x += 36 if selected else 0
	return workbook_piece(Rect2i(origin,Vector2i(36,23 if side else 27)))

static func set_side_tab(button: Button, selected: bool) -> void:
	var face := StyleBoxTexture.new()
	face.texture = index_tab(selected,true)
	for edge in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		face.set_texture_margin(edge,4)
		face.set_content_margin(edge,4)
	face.content_margin_right = 14
	for state in [&"normal",&"hover",&"pressed",&"hover_pressed",&"disabled"]:
		button.add_theme_stylebox_override(state,face)
	button.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	for color in [&"font_color",&"font_focus_color",&"font_hover_color",&"font_pressed_color",&"font_hover_pressed_color"]:
		button.add_theme_color_override(color,Color("#292f25"))

static func show_stone(rect: TextureRect, id: String) -> void:
	if not stone_glow:
		stone_glow = ShaderMaterial.new()
		stone_glow.shader = SHOP_RUNE_GLOW
	rect.texture = RUNE_STONES[id]
	rect.material = stone_glow
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED

static func rune_icon(id: String, extent: int) -> TextureRect:
	var result := TextureRect.new()
	result.name = "RuneStone"
	show_stone(result, id)
	result.custom_minimum_size = Vector2.ONE * extent
	result.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	result.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return result

static func glyph(id: StringName) -> AtlasTexture:
	if id == &"move":
		return _piece(MOVEMENT_BOOT, Rect2i(0, 0, 16, 16))
	if id in [&"dust", &"coin"]:
		return _piece(CurrencyAmount.texture_for(id), Rect2i(0, 0, 16, 16))
	var art_id: StringName = &"weapon_sword" if id == &"attack" else id
	return _piece(INK_ART, Rect2i(GLYPHS.find(art_id) * 18 + 1, 134, 16, 16))

static func weapon_plate(id: String) -> AtlasTexture:
	return _piece(INK_ART, Rect2i(GLYPHS.find(StringName(id)) * 64, 0, 64, 128))

static func icon(id: StringName, extent: float) -> TextureRect:
	var result := TextureRect.new()
	result.name = String(id).capitalize() + "Icon"
	result.texture = glyph(id)
	result.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	result.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	result.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	result.custom_minimum_size = Vector2.ONE * 16 * maxi(1, roundi(extent / 16.0))
	result.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	result.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return result

static func paper_frame(area: Rect2i, texture := WORKBOOK) -> NinePatchRect:
	var frame := NinePatchRect.new()
	frame.texture = texture
	frame.region_rect = area
	frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.patch_margin_left = 28
	frame.patch_margin_right = 31
	frame.patch_margin_top = 25
	frame.patch_margin_bottom = 30
	frame.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_TILE
	frame.axis_stretch_vertical = NinePatchRect.AXIS_STRETCH_MODE_TILE
	return frame


static func workbook_style(padding_x: float, padding_y: float, front_sheet := false) -> StyleBoxTexture:
	var paper := StyleBoxTexture.new()
	paper.texture = PAPER_FRONT if front_sheet else WORKBOOK
	paper.region_rect = Rect2i(0, 0, 224, 190) if front_sheet else RECIPE
	paper.set_texture_margin(SIDE_LEFT, 28)
	paper.set_texture_margin(SIDE_RIGHT, 31)
	paper.set_texture_margin(SIDE_TOP, 25)
	paper.set_texture_margin(SIDE_BOTTOM, 30)
	paper.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	paper.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	paper.content_margin_left = padding_x
	paper.content_margin_right = padding_x
	paper.content_margin_top = padding_y
	paper.content_margin_bottom = padding_y
	return paper


static func detail(family: StringName, crop: Rect2i, state: StringName = &"normal") -> AtlasTexture:
	return _piece(CONTROLS, Rect2i(region(family, state).position + crop.position, crop.size))

static func navigation_arrow(forward: bool) -> AtlasTexture:
	return detail(&"navigation", Rect2i(16 if forward else 0, 4, 16, 16))

static func style(family: StringName, state: StringName = &"normal", px := 0, py := 0) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = CONTROLS
	box.region_rect = region(family, state)
	# 四边都固定八像素，仅拉伸单色中心，奇数宽度也能保留相同的转角。
	for edge in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		box.set_texture_margin(edge, 8)
	box.content_margin_left = px
	box.content_margin_right = px
	box.content_margin_top = py
	box.content_margin_bottom = py
	return box

static func set_rule(node: NinePatchRect, selection := false) -> void:
	node.texture = detail(&"mark" if selection else &"rule", Rect2i(0, 9, 64, 7))
	node.patch_margin_left = 10
	node.patch_margin_right = 10
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
