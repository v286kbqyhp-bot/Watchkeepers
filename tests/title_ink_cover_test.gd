extends "res://../art-work/2d/ui/watchkeepers-title-silhouettes/ink_preview.gd"
## 检查首版原画、印刷海报、动态画面的局部约束和实际菜单的避让。

var failures := 0
var checks := 0


func _initialize() -> void:
	verify.call_deferred()


func expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func verify() -> void:
	await build()
	var source := cover.texture.get_image()
	var poster := Image.load_from_file(ProjectSettings.globalize_path(InkCaptures.path_join("poster.png")))
	expect(FileAccess.get_sha256(print_file) == "9ac5e6361fc37a98b71b20ccf28ebdae9254b4320e354ac88dbfe8dba4b4843d", "原图须与作者发回的整张附件一致")
	expect(poster != null and poster.get_size() == Vector2i(1920, 1080), "1920 × 1080 独立海报")
	if poster:
		source.convert(Image.FORMAT_RGBA8)
		poster.convert(Image.FORMAT_RGBA8)
		var art := Rect2i(0, 0, 1920, 883)
		expect(source.get_region(art).get_data() == poster.get_region(art).get_data(), "标题上方的静态海报与原画逐像素一致")
	for extent: Vector2i in [Vector2i(640, 360), Vector2i(800, 600), Vector2i(1280, 720)]:
		root.size = extent
		for i in 7: await process_frame
		var bounds := Rect2(Vector2.ZERO, Vector2(extent))
		var safe_y := cover.position.y + cover.size.y * 0.80
		expect(bounds.encloses(cover.get_global_rect()) and absf(cover.size.aspect() - 16.0/9.0) < 0.002, "原画比例与四边完整 %s" % extent)
		expect(bounds.encloses(wordmark.get_global_rect()) and wordmark.position.y >= safe_y, "完整标题落在暗色留白 %s" % extent)
		expect(bounds.encloses(menu.corner.get_global_rect()) and menu.corner.position.y >= safe_y, "操作区落在留白 %s" % extent)
		expect(not wordmark.get_global_rect().intersects(menu.corner.get_global_rect()), "标题和菜单避让 %s" % extent)
		expect(menu.commands.is_visible_in_tree() and not menu.camp.wallet.is_visible_in_tree(), "只有封面菜单可见 %s" % extent)
		for button in [menu.new_game, menu.resume_game, menu.options, menu.quit_game]:
			expect(button.is_visible_in_tree() and bounds.encloses(button.get_global_rect()), "按钮可见 %s %s" % [button.name, extent])
	expect(menu.quit_game.accessibility_name == "退出", "单一中文退出")
	if DisplayServer.accessibility_should_reduce_animation():
		expect(cover.material == null, "系统要求减少动态时显示静态画稿")
	else:
		await verify_motion()
	print("Ink cover art checks=", checks, " failures=", failures)
	quit(1 if failures else 0)


func verify_motion() -> void:
	var material := cover.material as ShaderMaterial
	expect(material != null, "启用三处局部动效")
	if not material: return
	material.set_shader_parameter("use_clock", false)
	var first := await at_time(0.0)
	var second := await at_time(3.7)
	var faces := Rect2i(0, 0, 1280, 401)
	expect(first.get_region(faces).get_data() == second.get_region(faces).get_data(), "人物五官和剪影上缘像素静止")
	for area: Rect2i in [Rect2i(185, 425, 62, 100), Rect2i(535, 499, 180, 81), Rect2i(994, 441, 108, 111)]:
		expect(first.get_region(area).get_data() != second.get_region(area).get_data(), "局部套色随时间变化 %s" % area)


func at_time(seconds: float) -> Image:
	cover.material.set_shader_parameter("proof_time", seconds)
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()
