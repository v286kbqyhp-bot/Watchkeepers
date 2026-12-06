extends RefCounted
## Pixelorama 原稿以最近邻导出两倍尺寸。框、实景和页签各自取图。
const ATLAS := preload("res://camp/art/menu/camp-menu.png")
const FRAME_SIZE := Vector2(380, 248)
const VIEW_SIZE := Vector2(188, 248)
const TAB_SIZE := Vector2(216, 58)
const TAB_ORIGIN := Vector2(156, 24)
const TAB_STEP := 64.0


static func frame() -> AtlasTexture:
	return _part(Rect2(Vector2.ZERO, FRAME_SIZE))


static func facility(index: int) -> AtlasTexture:
	return _part(Rect2(Vector2(index * 192, 256), VIEW_SIZE))


static func _part(region: Rect2) -> AtlasTexture:
	var part := AtlasTexture.new()
	part.atlas = ATLAS
	part.region = region
	part.filter_clip = true
	return part


static func tag(index: int, state: int) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = _part(Rect2(Vector2(392 + index * TAB_SIZE.x, state * TAB_SIZE.y), TAB_SIZE))
	return box


static func start(state: int, tone := Color.WHITE) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = _part(Rect2(580 + state * 168, 256, 168, 64))
	box.modulate_color = tone
	return box


static func plaque(padding_x: float, padding_y: float) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = _part(Rect2(580, 332, 128, 46))
	for edge in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		box.set_texture_margin(edge, 10)
	box.content_margin_left = padding_x
	box.content_margin_right = padding_x
	box.content_margin_top = padding_y
	box.content_margin_bottom = padding_y
	return box
