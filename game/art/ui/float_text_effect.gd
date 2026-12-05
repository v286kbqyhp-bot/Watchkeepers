extends RichTextEffect
## 原营地、商店的逐字浮动。高度以 UI 像素计，字间相位以弧度计。
var bbcode := "juice_wave"
var height_px: float

func _init(height := 2.4) -> void:
	height_px = height

func _process_custom_fx(glyph: CharFXTransform) -> bool:
	glyph.offset.y += sin(glyph.elapsed_time * 3.8 + glyph.relative_index * 0.9) * height_px
	return true
