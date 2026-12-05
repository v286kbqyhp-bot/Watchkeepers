extends SceneTree
## 从《御前会议》的独立水晶层导出战场矿晶。
const SOURCE := "res://../art-work/2d/comics/imperial-council-v2/godot-preview/components/layer-33.png"
const SOURCE_REGION := Rect2i(604, 41, 43, 75)
const TARGET := "res://battle/art/terrain/crystal-deposit.png"
const FOOT := Vector2i(16, 26)
# 保留原棱面。各列露出到不同高度，使晶体底端埋进地面。
const EXPOSED_ROWS := [16, 17, 17, 18, 18, 18, 19, 19, 20, 20, 19, 19, 18, 18, 18, 17, 17, 16]

func _initialize() -> void:
	var source := Image.load_from_file(ProjectSettings.globalize_path(SOURCE))
	if source == null or not Rect2i(Vector2i.ZERO, source.get_size()).encloses(SOURCE_REGION):
		push_error("无法读取《御前会议》的原始水晶区域")
		quit(1)
		return
	var crystal := source.get_region(SOURCE_REGION)
	crystal.resize(EXPOSED_ROWS.size(), 24, Image.INTERPOLATE_NEAREST)
	var output := Image.create(32, 34, false, Image.FORMAT_RGBA8)
	# 沿用采集器接地阴影的色调，收窄到晶体底部的实际宽度。
	for y in range(22, 31):
		for x in range(5, 27):
			var delta := (Vector2(x + 0.5, y + 0.5) - Vector2(FOOT)) / Vector2(10.5, 3.8)
			var alpha := 0.23 * (1.0 - smoothstep(0.45, 1.0, delta.length()))
			output.set_pixel(x, y, Color(0.09, 0.13, 0.10, alpha))
	var origin := FOOT - Vector2i(9, 18)
	for x in EXPOSED_ROWS.size():
		var rows: int = EXPOSED_ROWS[x]
		for y in rows:
			var color := crystal.get_pixel(x, y)
			var shade := float(clampi(y - rows + 3, 0, 2))
			var point := origin + Vector2i(x, y)
			output.set_pixelv(point, output.get_pixelv(point).blend(color.darkened(0.13 * shade)))
	var status := output.save_png(ProjectSettings.globalize_path(TARGET))
	if status != OK: push_error("写入战场矿晶失败")
	quit(0 if status == OK else 1)
