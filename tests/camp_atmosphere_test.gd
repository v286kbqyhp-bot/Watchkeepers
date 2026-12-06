extends SceneTree
## 同一机位直接读取正式营地的 GPU 画面。--review 打开可操作的连续昼夜。
const CAMP := preload("res://camp/camp_scene.tscn")
const Cycle := preload("res://camp/camp_day_cycle.gd")
const REVIEW_HOURS := [7.5, 12.0, 17.7, 22.5]
const SKY := Rect2i(434, 132, 80, 123)
const MEADOW := Rect2i(365, 500, 297, 103)
var camp: Control
var cycle: Cycle
var failures := 0
var output := OS.get_environment("CAMP_ATMOSPHERE_CAPTURE_DIR")
var review := "--review" in OS.get_cmdline_user_args()

func _init() -> void:
	if not review:
		Engine.time_scale = 0.0
	run.call_deferred()

func check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", reason)

func capture(label := "") -> Image:
	for i in 3:
		await process_frame
	RenderingServer.force_draw(false)
	var image := root.get_texture().get_image()
	if not label.is_empty() and not output.is_empty():
		check(image.save_png(output.path_join(label + ".png")) == OK, "保存 " + label)
	return image

func changed_pixels(a: Image, b: Image, rect: Rect2i) -> int:
	var count := 0
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var d := a.get_pixel(x, y) - b.get_pixel(x, y)
			if maxf(absf(d.r), maxf(absf(d.g), absf(d.b))) > 5.0 / 255.0:
				count += 1
	return count

func mean_rgb(image: Image, rect: Rect2i) -> Vector3:
	var sum := Vector3.ZERO
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var c := image.get_pixel(x, y)
			sum += Vector3(c.r, c.g, c.b)
	return sum * (255.0 / rect.get_area())

func run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("此测试需要图形渲染")
		quit(1)
		return
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1280, 720)
	camp = CAMP.instantiate()
	if not review:
		camp.parallax_strength_px = 0.0
	root.add_child(camp)
	cycle = camp.get_node("DayCycle")
	var observer := camp.get_node("CampWorld/04_ForegroundCliffBlur/MysteryShadowSlot")
	if review:
		root.title = "营地 · 1 晨 / 2 午 / 3 暮 / 4 夜"
		observer.apply_time(24.0)
		root.window_input.connect(review_input)
		return
	if not output.is_empty():
		check(DirAccess.make_dir_recursive_absolute(output) == OK, "创建实拍目录")
	await capture()
	camp.set_process(false)
	observer.animation_paused = true
	observer.apply_time(24.0)
	for sprite in camp.hero_sprites.values():
		sprite.frame = 0
	check(is_equal_approx(cycle.hour, 7.5), "正式入口从清晨开始")
	await capture("opening")
	camp.recruit_character("elf")
	camp.recruit_character("druid")
	var morning := await capture("morning")
	var dawn_beam_x := cycle.sun.global_position.x
	cycle.set_hour(12.0)
	var noon := await capture("noon")
	await check_shaft_contrast(noon)
	check(cycle.sun.global_position.x < dawn_beam_x - 100.0, "上午主光从画面东侧向天顶移动")
	cycle.set_hour(17.7)
	var sunset := await capture("sunset")
	cycle.set_hour(22.5)
	var night := await capture("night")
	var dark_woods := await capture_without_shafts()
	check(night.get_data() == dark_woods.get_data(), "深夜的森林没有残留的日间光束")
	var day_sky := mean_rgb(noon, SKY)
	var dusk_sky := mean_rgb(sunset, SKY)
	var night_sky := mean_rgb(night, SKY)
	check(day_sky.x > night_sky.x + 70 and night_sky.z > night_sky.x + 15, "远林由日光转为靛蓝")
	check(dusk_sky.x > dusk_sky.y + 22 and dusk_sky.y > dusk_sky.z, "黄昏的暖色与正午可区分")
	check(cycle.sun.energy < 0.001 and cycle.shafts.back().modulate.a < 0.001, "深夜关闭林隙光束和主光")
	var sleeve := Rect2i(422, 420, 25, 27)
	var cloth := mean_rgb(night, sleeve)
	check(cloth.x > cloth.z + 9.0, "夜间火光留在靠火一侧的衣摆")
	cycle.hearth.enabled = false
	cycle.set_hour(22.5)
	var no_fire := await capture()
	check(cloth.x - mean_rgb(no_fire, sleeve).x > 14.0, "夜间关闭火盆后衣摆失去暖光")
	cycle.hearth.enabled = true
	var tab: Rect2 = camp.nav_buttons[0].get_global_rect()
	var label_area := Rect2i(tab.get_center() - Vector2(40, 15), Vector2(80, 30))
	for rect in [Rect2i(1010, 320, 42, 97), Rect2i(812, 552, 48, 35), label_area]:
		check(morning.get_region(rect).get_data() == night.get_region(rect).get_data(), "各时刻保留前景及导航 " + str(rect))

	await check_druid_bush(noon, night)
	await check_sun_path()
	cycle.set_hour(7.5)
	var mist := camp.get_node("CampWorld/01_FarForestLayers/DistantMist") as ColorRect
	mist.hide()
	var no_mist := await capture()
	mist.show()
	check(changed_pixels(morning, no_mist, SKY) > 600, "远树间能看到薄雾")
	for rect in [Rect2i(224, 180, 46, 89), Rect2i(410, 370, 190, 112), MEADOW]:
		check(morning.get_region(rect).get_data() == no_mist.get_region(rect).get_data(), "近树、营火和地面遮挡远雾 " + str(rect))
	cycle.grass.hide()
	var bare_ground := await capture()
	cycle.grass.show()
	check(changed_pixels(morning, bare_ground, MEADOW) > 600, "空地边的草丛确实绘制")
	cycle.advance(12.0)
	cycle.set_hour(7.5)
	var breeze := await capture()
	check(changed_pixels(morning, breeze, SKY) > 300, "时间推进后远雾漂动")
	check(changed_pixels(morning, breeze, MEADOW) > 250, "风经过营地草尖")
	check_ground()
	await check_cropped_light()
	await check_rooted_blades()
	await check_elf_tree_order()
	check_clock_and_shop()
	print("Camp atmosphere failures=", failures)
	quit(failures)

func capture_without_shafts() -> Image:
	# 点灯是主光束的子节点。只关闭光束贴片，以便同一画面的相减只留下空气中的光。
	var sprites: Array[Sprite2D] = []
	for shaft in cycle.shafts:
		for child in shaft.get_children():
			if child is Sprite2D and child.visible:
				sprites.append(child)
				child.hide()
	var without := await capture()
	for sprite in sprites:
		sprite.show()
	return without

func check_shaft_contrast(lit: Image) -> void:
	var without := await capture_without_shafts()
	var core_samples := 0
	var edge_samples := 0
	# 林隙期望同时能读到亮带和边缘。只用关闭光束时底色相近的像素对识别边缘。
	for y in range(104, 344, 4):
		for x in range(280, 864, 4):
			var base := without.get_pixel(x, y).g8
			var neighbor := without.get_pixel(x + 10, y).g8
			var gain := lit.get_pixel(x, y).g8 - base
			var neighbor_gain := lit.get_pixel(x + 10, y).g8 - neighbor
			if gain >= 26:
				core_samples += 1
			if absi(base - neighbor) <= 3 and absi(gain - neighbor_gain) >= 9:
				edge_samples += 1
	check(core_samples >= 900, "林隙能看到成片的日光 " + str(cycle.hour))
	check(edge_samples >= 70, "同一底色上能读到光束的边缘 " + str(cycle.hour))

func check_druid_bush(noon: Image, night: Image) -> void:
	var stage := cycle.world.get_node("03_CampStage")
	var bush: Sprite2D = stage.get_node("GladeLowBush_Right")
	var tree: CanvasItem = stage.get_node("GladeTrunk_Right")
	var druid: Sprite2D = camp.hero_sprites.ranger_3
	var sheet := druid.texture.get_image()
	var cell := sheet.get_size() / Vector2i(druid.hframes, druid.vframes)
	var bush_top := bush.to_global(bush.get_rect().position).y
	for i in druid.hframes * druid.vframes:
		var tile := Vector2i(i % druid.hframes, floori(float(i) / druid.hframes))
		var body := sheet.get_region(Rect2i(tile * cell, cell)).get_used_rect()
		var feet := druid.to_global(druid.get_rect().position + Vector2(0, body.end.y))
		check(bush_top - feet.y >= 4.0 * stage.global_scale.y, "草顶与德鲁伊第 %d 帧脚底之间留出地面" % i)

	cycle.set_hour(12.0)
	tree.z_index -= 1
	var tree_behind := await capture()
	tree.z_index += 1
	var body_area := Rect2i(druid.global_transform * druid.get_rect())
	check(changed_pixels(noon, tree_behind, body_area) == 0, "树的旧裁片里没有草丛挡在德鲁伊面前")

	var crown := Rect2i(bush.global_transform * Rect2(-7, -16, 12, 8))
	var fireside := Rect2i(bush.global_transform * Rect2(-17, -10, 6, 6))
	var far_side := Rect2i(bush.global_transform * Rect2(11, -10, 6, 6))
	bush.hide()
	var bare := await capture()
	bush.show()
	for area in [crown, fireside, far_side]:
		check(changed_pixels(noon, bare, area) > area.get_area() * 0.85, "受光采样落在可见草叶上")
	check(mean_rgb(noon, crown).y - mean_rgb(night, crown).y > 35.0, "正午与深夜的草叶亮度可区分")

	cycle.sun.enabled = false
	var no_sun := await capture()
	cycle.sun.enabled = true
	check(mean_rgb(noon, crown).y - mean_rgb(no_sun, crown).y > 3.0, "叶冠实际接收正午林隙光")
	cycle.set_hour(22.5)
	cycle.hearth.enabled = false
	var no_fire := await capture()
	cycle.hearth.enabled = true
	var near_gain := mean_rgb(night, fireside) - mean_rgb(no_fire, fireside)
	var far_gain := mean_rgb(night, far_side) - mean_rgb(no_fire, far_side)
	check(near_gain.x > 10.0 and near_gain.x > near_gain.z * 2.0, "火盆实际照暖近侧草叶")
	check(near_gain.x - far_gain.x > 9.0, "草丛背火侧保留阴影")

func check_sun_path() -> void:
	var west_sky := Rect2i(0, 107, 168, 190)
	var east_sky := Rect2i(1189, 111, 90, 169)
	var west_shoulder := Rect2i(549, 382, 28, 66)
	var east_shoulder := Rect2i(590, 382, 27, 66)
	var foot: Polygon2D = cycle.world.get_node("03_CampStage/Hero_ranger_1/FootShadow")
	var caster := cycle.tree_shadows.get_node("StageCasters/Hero_ranger_1") as MultiMeshInstance2D
	var feet := foot.global_position
	for h: float in [7.5, 16.5]:
		cycle.set_hour(h)
		var morning_sign := 1.0 if h < 12.0 else -1.0
		var lit := await capture("afternoon" if h > 12.0 else "")
		await check_shaft_contrast(lit)
		cycle.skylight.hide()
		var no_sky := await capture()
		cycle.skylight.show()
		var east := mean_rgb(lit, east_sky).x - mean_rgb(no_sky, east_sky).x
		var west := mean_rgb(lit, west_sky).x - mean_rgb(no_sky, west_sky).x
		check((east - west) * morning_sign > 8.0, "地平线的实拍亮区随太阳换边 " + str(h))
		cycle.sun.enabled = false
		var no_key := await capture()
		cycle.sun.enabled = true
		east = mean_rgb(lit, east_shoulder).x - mean_rgb(no_key, east_shoulder).x
		west = mean_rgb(lit, west_shoulder).x - mean_rgb(no_key, west_shoulder).x
		check((east - west) * morning_sign > 1.5, "角色的迎光侧随太阳换边 " + str(h))
		cycle.hearth.enabled = false
		cycle.set_hour(h)
		var sunlight := await capture()
		caster.hide()
		var no_shadow := await capture()
		caster.show()
		cycle.hearth.enabled = true
		cycle.set_hour(h)
		var sum := Vector2.ZERO
		var count := 0
		for y in range(int(feet.y) - 10, int(feet.y) + 50):
			for x in range(int(feet.x) - 220, int(feet.x) + 220):
				if no_shadow.get_pixel(x, y).g8 - sunlight.get_pixel(x, y).g8 > 3:
					sum += Vector2(x + 0.5, y + 0.5) - feet
					count += 1
		var centroid := sum / maxi(count, 1)
		check(count > 25 and centroid.x * morning_sign < -2.0 and centroid.y > 0.0, "人物轮廓投在脚底前方背光侧 %s / %s 像素 / %s" % [h, count, centroid])
		for beam in cycle.shafts:
			var axis := beam.to_global(Vector2(-1, 1)) - beam.global_position
			check(axis.y > 0.0 and axis.x / axis.y * morning_sign < -1.0, "原始光束从相应一侧斜入 " + str(h))
	cycle.set_hour(12.0)
	for beam in cycle.shafts:
		var axis := beam.to_global(Vector2(-1, 1)) - beam.global_position
		check(absf(axis.x / axis.y) < 0.02, "正午两层林光均从上方落入")
	check(absf(foot.position.x) < 0.01 and absf(foot.scale.x - 1.0) < 0.01, "正午影子收回脚边")

func check_ground() -> void:
	var ground: Sprite2D = cycle.world.get_node("00_BattleGroundBase/ParallelGroundSprite")
	var image := ground.texture.get_image()
	for p in [Vector2i(218, 145), Vector2i(658, 65), Vector2i(329, 33), Vector2i(580, 176)]:
		var grass := mean_rgb(image, Rect2i(p, Vector2i(7, 7)))
		check(grass.y > grass.x + 15.0, "原外围泥斑恢复草地 " + str(p))
	var soil := mean_rgb(image, Rect2i(405, 92, 8, 7))
	check(soil.x > soil.y and soil.y > soil.z, "火盆脚下保留露土")

func check_cropped_light() -> void:
	root.size = Vector2i(980, 720)
	cycle.set_hour(22.5)
	var frame := await capture()
	var real_center := cycle.hearth.get_global_transform_with_canvas().origin
	var uniform_uv: Vector4 = cycle.grade.get_shader_parameter("hearth_uv")
	var projected := Vector2(uniform_uv.x, uniform_uv.y) * Vector2(frame.get_size())
	check(projected.distance_to(real_center) < 1.0, "裁幅后暖光保护与真实点灯对齐")
	var hearth_pixels := mean_rgb(frame, Rect2i(Vector2i(real_center) - Vector2i(15, 8), Vector2i(30, 18)))
	check(hearth_pixels.x > hearth_pixels.z + 70.0, "裁幅后火盆在实际落点呈暖色")
	root.size = Vector2i(1280, 720)
	cycle.set_hour(7.5)
	await capture()

func check_rooted_blades() -> void:
	# 隔离实景中同一簇叶子，保留真实画幅与着色器。关闭镜头以免景深卷积混入根部像素。
	camp.get_node("03c_CampLens").hide()
	var blade: Sprite2D
	for node in cycle.grass.get_children():
		var candidate := node as Sprite2D
		candidate.hide()
		if Rect2(166, 269, 95, 37).has_point(candidate.position) and (blade == null or candidate.scale.y > blade.scale.y):
			blade = candidate
	check(blade != null, "可见草地区内有采样草叶")
	if blade == null:
		return
	var ground := await capture()
	blade.show()
	cycle.grass.set_wind_time(0.0)
	var still := await capture()
	var box := blade.get_global_transform_with_canvas() * blade.get_rect()
	var area := Rect2i(box.grow(1.0))
	var root_start := ceili(box.position.y + box.size.y * 0.76)
	var base := Rect2i(area.position.x, root_start, area.size.x, area.end.y - root_start)
	check(changed_pixels(still, ground, base) > 0, "对比区确实含有可见草根")
	var moving := 0
	for t in [0.8, 1.6, 2.4]:
		cycle.grass.set_wind_time(t)
		var frame := await capture()
		moving += changed_pixels(still, frame, area)
		check(still.get_region(base).get_data() == frame.get_region(base).get_data(), "摆动时草根逐像素固定")
	check(moving > 8, "固定根部的同一片草确实摆动")

func check_elf_tree_order() -> void:
	var elf: Sprite2D = camp.hero_sprites.ranger_2
	var tree: Sprite2D = cycle.world.get_node("03_CampStage/GladeSapling_Back")
	var resting_frame := elf.frame
	var resting_z := tree.z_index
	var window_size := root.size
	check(tree.get_parent() == elf.get_parent() and elf.get_parent().y_sort_enabled, "树和精灵使用同一脚底排序")
	check(tree.position.y < elf.position.y, "树根落在精灵脚底后方")
	# 窄窗口中弧形入口可以盖住这棵树。排序专项直接测其下方场景。
	camp.ui_stage.hide()
	cycle.set_hour(7.5)
	for dims in [Vector2i(1280,720), Vector2i(800,600)]:
		root.size = dims
		await capture()
		var intersection := (tree.global_transform * tree.get_rect()).intersection(elf.global_transform * elf.get_rect())
		var overlap := Rect2i(intersection).intersection(Rect2i(Vector2i.ZERO, dims))
		for f in elf.hframes * elf.vframes:
			elf.frame = f
			var normal := await capture("elf-tree" if f == 0 and dims.x == 1280 else "")
			tree.z_index = resting_z - 1
			var behind := await capture()
			tree.z_index = resting_z + 1
			var in_front := await capture()
			tree.z_index = resting_z
			check(changed_pixels(normal, behind, overlap) == 0, "精灵轮廓覆盖树干 %s 帧%d" % [dims, f])
			check(changed_pixels(normal, in_front, overlap) > 35, "树干和精灵确实交叠 %s 帧%d" % [dims, f])
	root.size = window_size
	elf.frame = resting_frame
	camp.ui_stage.show()
	await capture()

func check_clock_and_shop() -> void:
	cycle.set_hour(23.95)
	camp._process(0.5)
	check(is_equal_approx(cycle.hour, 0.05), "正式营地时钟跨过午夜")
	var before_shop := cycle.hour
	camp.open_shop()
	camp._process(3.0)
	check(is_equal_approx(cycle.hour, before_shop), "进入商店暂停营地时钟")
	camp.close_subscene()
	camp._process(cycle.cycle_seconds * 2.0 + 1.0)
	check(is_equal_approx(cycle.hour, before_shop + 24.0 / cycle.cycle_seconds), "返回后继续，跨多个昼夜仍能回绕")

func review_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var index: int = event.keycode - KEY_1
		if index >= 0 and index < REVIEW_HOURS.size():
			cycle.set_hour(REVIEW_HOURS[index])
		elif event.keycode == KEY_R or event.keycode == KEY_D:
			var actor := camp.get_node("CampWorld/04_ForegroundCliffBlur/MysteryShadowSlot")
			actor.apply_time(20.0 if event.keycode == KEY_R else 143.0)
