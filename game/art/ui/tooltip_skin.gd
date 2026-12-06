extends RefCounted
## 沿用货币说明浮框的纯深绿底与一像素灰绿边。
const Palette := preload("res://camp/camp_palette.gd")

static func panel(pad_x := 12, pad_top := 8, pad_bottom := 9) -> StyleBoxFlat:
	var surface := StyleBoxFlat.new()
	surface.bg_color = Palette.SURFACE_BAY
	surface.border_color = Palette.BRASS_SUBTLE
	surface.set_border_width_all(1)
	surface.content_margin_left = pad_x
	surface.content_margin_right = pad_x
	surface.content_margin_top = pad_top
	surface.content_margin_bottom = pad_bottom
	return surface
