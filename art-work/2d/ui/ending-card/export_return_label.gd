extends SceneTree
## 主封面宋体、纸色描边、酒红选中与双竖线。只导出用户指定的新按钮文案。
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(144, 58)
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Songti SC"])
	font.font_weight = 700
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	for row in 2:
		var ink := Color("#79283b") if row == 1 else Color("#1e3830")
		for outline in [4, 2, 0]:
			var label := Label.new()
			label.text = "返回标题"
			label.position = Vector2(8, row * 29 - 1)
			label.size = Vector2(128, 29)
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.add_theme_font_override("font", font)
			label.add_theme_font_size_override("font_size", 24)
			label.add_theme_color_override("font_color", ink)
			label.add_theme_color_override("font_outline_color", Color("#f8ecd3") if outline == 2 else ink)
			label.add_theme_constant_override("outline_size", outline)
			viewport.add_child(label)
		if row == 1:
			for x in [8, 134]:
				var bar := ColorRect.new()
				bar.color = ink
				bar.position = Vector2(x, 35)
				bar.size = Vector2(2, 18)
				viewport.add_child(bar)
	for i in 4: await process_frame
	RenderingServer.force_draw(false)
	viewport.get_texture().get_image().save_png("res://title/art/ending/return-to-title.png")
	viewport.queue_free()
	await process_frame
	quit()
