extends SceneTree
## 用正式营地在同一动画帧开关各光源和镜头，比较 GPU 实际输出。
const CAMP := preload("res://camp/camp_scene.tscn")

var camp: Control
var world: Node2D
var optics: ShaderMaterial
var failures := 0

func _init() -> void:
	Engine.time_scale = 0.0
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", message)

func capture() -> Image:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func screen_rect(native_rect: Rect2) -> Rect2i:
	var start := world.to_global(native_rect.position).round()
	var end := world.to_global(native_rect.end).round()
	return Rect2i(Vector2i(start), Vector2i(end - start))

## 开/关两张图在指定区域的平均 RGB 差，以 8 位色阶计。
func mean_change(lit: Image, off: Image, area: Rect2i, absolute := false) -> Vector3:
	var total := Vector3.ZERO
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var diff := lit.get_pixel(x, y) - off.get_pixel(x, y)
			var rgb := Vector3(diff.r, diff.g, diff.b)
			total += rgb.abs() if absolute else rgb
	return total * (255.0 / area.get_area())

func identical(a: Image, b: Image, area: Rect2i) -> bool:
	return a.get_region(area).get_data() == b.get_region(area).get_data()

func check_focus(lit: Image) -> void:
	var radius: float = optics.get_shader_parameter("dof_max_blur_px")
	optics.set_shader_parameter("dof_max_blur_px", 0.0)
	var sharp := await capture()
	optics.set_shader_parameter("dof_max_blur_px", radius)
	var party := screen_rect(Rect2(203, 174, 105, 70))
	var woods := screen_rect(Rect2(80, 74, 160, 35))
	check(identical(lit, sharp, party), "队伍和火盆位于清晰带 " + str(root.size))
	check(mean_change(lit, sharp, woods, true).x > 1.0, "远树有实际散焦 " + str(root.size))

func check_floor_exposure(lit: Image, floor_area: Rect2i) -> void:
	var clipped := 0
	for y in range(floor_area.position.y, floor_area.end.y):
		for x in range(floor_area.position.x, floor_area.end.x):
			var c := lit.get_pixel(x, y)
			if c.r > 0.97 and c.g > 0.92:
				clipped += 1
	check(float(clipped) / floor_area.get_area() < 0.1, "火盆旁保留泥地纹理")

func run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("需要 GPU 渲染")
		quit(1)
		return
	# 本测试用世界坐标直接取帧缓冲像素，避免窗口拉伸再次缩放坐标。
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1280, 720)
	camp = CAMP.instantiate()
	root.add_child(camp)
	camp.recruit_character("elf")
	camp.recruit_character("druid")
	for i in 10:
		await process_frame
	camp.set_process(false)
	world = camp.get_node("CampWorld")
	var foreground := world.get_node("04_ForegroundCliffBlur")
	var observer: Sprite2D = foreground.get_node("MysteryShadowSlot")
	observer.animation_paused = true
	observer.apply_time(24.0)
	for hero in camp.hero_sprites.values():
		hero.frame = 0
	var lens: BackBufferCopy = camp.get_node("03c_CampLens")
	optics = lens.get_node("Grade").material
	var fire: PointLight2D = world.get_node("03_CampStage/Campfire/HearthLight")
	var sun: PointLight2D = world.get_node("03b_NearForestAndLight/MainSunbeams/SunlightOnStage")

	var lit := await capture()
	var capture_path := OS.get_environment("CAMP_LIGHTING_CAPTURE")
	if not capture_path.is_empty():
		check(lit.save_png(capture_path) == OK, "保存正式营地画面")
	await check_focus(lit)
	var bloom: float = optics.get_shader_parameter("bloom_intensity")
	optics.set_shader_parameter("bloom_intensity", 0.0)
	var no_bloom := await capture()
	optics.set_shader_parameter("bloom_intensity", bloom)
	check(mean_change(lit, no_bloom, Rect2i(477, 446, 45, 30)).y > 1.0, "篝火附近有光学泛光")

	lens.hide()
	var no_lens := await capture()
	lens.show()
	check(mean_change(lit, no_lens, Rect2i(125, 115, 450, 83), true).length() > 6.0, "镜头处理营地")
	check(identical(lit, no_lens, Rect2i(1000, 320, 50, 100)), "人物在镜头层前")
	check(identical(lit, no_lens, Rect2i(812, 552, 48, 35)), "土坡在镜头层前")
	var tab: Rect2 = camp.nav_buttons[0].get_global_rect()
	var label_area := Rect2i(tab.get_center() - Vector2(40, 15), Vector2(80, 30))
	check(identical(lit, no_lens, label_area), "锻造标签及文字在镜头层前")
	check(lit.get_pixel(1020, 350).is_equal_approx(Color.BLACK), "前景黑袍保持实黑")

	fire.enabled = false
	var no_fire := await capture()
	fire.enabled = true
	var floor_area := Rect2i(475, 480, 46, 15)
	for area in [floor_area, Rect2i(433, 420, 14, 38), Rect2i(552, 421, 23, 28)]:
		var gain := mean_change(lit, no_fire, area)
		check(gain.x > 6.0 and gain.x > gain.y and gain.y > gain.z, "同源暖光照亮地面和面向火盆的衣摆 " + str(area))
	check_floor_exposure(lit, floor_area)
	check(identical(lit, no_fire, Rect2i(125, 115, 450, 83)), "局部火光不照到远林")

	sun.enabled = false
	var no_sun := await capture()
	sun.enabled = true
	for shoulder in [Rect2i(430, 381, 13, 14), Rect2i(498, 378, 15, 18), Rect2i(577, 391, 16, 14)]:
		var gain := mean_change(lit, no_sun, shoulder)
		check(gain.x > 2.0 and gain.x > gain.z, "各角色肩部接收林隙主光 " + str(shoulder))

	root.size = Vector2i(1280, 500)
	var wide := await capture()
	await check_focus(wide)
	print("Camp lighting failures=", failures)
	quit(failures)
