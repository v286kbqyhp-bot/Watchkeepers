extends SceneTree
## 从正式场景回读渲染。横坐标是逐层对照原图得到的有冠树和细树干的检查点。
const CAMP := preload("res://camp/camp_scene.tscn")
const ROWS := {
	"00_FarHorizonBackdrop/HorizonSilhouette_0009": [81,134,162,226,306,345,428,508,553,565,645,691,743,823],
	"01_FarForestLayers/FarTrees_RowA": [48,82,112,162,262,311,350,414,514,571,585,633,685,742,807,906],
	"01_FarForestLayers/FarTrees_RowB": [57,110,169,209,269,356,407,455,553,653,699,743,842,864],
	"02_MidForestLayers/MidTrees_RowA": [48,93,291,327,398,497,653,696,726,833,873],
	"03b_NearForestAndLight/NearForegroundTrees": [79,167,268,365,402,580,634,735,832,879],
	"03_CampStage/GladeSapling_Back": [269],
	"03_CampStage/GladeTrunk_Left": [398],
	"03_CampStage/GladeTrunk_Right": [356],
}
const BACKDROP := Color("#dedede")
var camp: Control
var world: Node2D
var cycle: Node
var shadows: Node2D
var failures := 0
var roots_checked := 0
var records := {}
var output := OS.get_environment("CAMP_TREE_SHADOW_CAPTURE_DIR")

func _init() -> void:
	Engine.time_scale = 0.0
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", message)

func capture(label := "") -> Image:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if not output.is_empty() and label:
		check(image.save_png(output.path_join(label + ".png")) == OK, label)
	return image

func run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("树影测试需要实际图形渲染")
		quit(1)
		return
	if not output.is_empty():
		DirAccess.make_dir_recursive_absolute(output)
	root.size = Vector2i(1280, 720)
	camp = CAMP.instantiate()
	root.add_child(camp)
	camp.set_process(false)
	world = camp.get_node("CampWorld")
	cycle = camp.get_node("DayCycle")
	shadows = cycle.tree_shadows
	var observer = world.get_node("04_ForegroundCliffBlur/MysteryShadowSlot")
	observer.animation_paused = true
	observer.apply_time(24.0)
	for hero in camp.hero_sprites.values():
		hero.frame = 0
	await capture()
	var near_row: MultiMeshInstance2D = shadows.get_node("NearForegroundTrees")
	var original_art := near_row.texture
	# 仅在影子贴图的副本上擦除指定树的原图列。正常镜头、树木本身和其他树影全程可见。
	var edge_masks := {}
	for specimen in [["edge", 244, 315], ["large", 327, 391]]:
		var art := original_art.get_image()
		art.convert(Image.FORMAT_RGBA8)
		art.fill_rect(Rect2i(specimen[1], 0, specimen[2] - specimen[1], art.get_height()), Color.TRANSPARENT)
		edge_masks[specimen[0]] = ImageTexture.create_from_image(art)
	for sample in [["morning",7.5], ["noon",12.0], ["afternoon",16.5], ["night",22.5]]:
		cycle.set_hour(sample[1])
		var with_shadows := await capture(sample[0])
		await check_left_trees(near_row, original_art, edge_masks, with_shadows, sample[0])
		shadows.hide()
		var without := await capture(sample[0] + "-off")
		shadows.show()
		var ground := Rect2i(318,425,415,105)
		check(with_shadows.get_region(ground).get_data() != without.get_region(ground).get_data(), "正式营地地面有树影 " + str(sample))
		for rect in [Rect2i(camp.nav_buttons[0].get_global_rect()).grow(-8), Rect2i(1020, 325, 42, 65), Rect2i(580, 393, 11, 13)]:
			check(with_shadows.get_region(rect).get_data() == without.get_region(rect).get_data(), "树影位于角色、前景及导航下方 " + str(rect))

	await check_stage_casters()
	await check_sunlit_ground()
	var row: Node2D = world.get_node("02_MidForestLayers/MidTrees_RowA")
	var tile_one: Sprite2D = row.get_node("Tile_1")
	var shadow_one: MultiMeshInstance2D = shadows.get_node("MidTrees_RowA")
	row.position.x += 13.0
	await capture()
	check(tile_one.global_transform.is_equal_approx(shadow_one.global_transform * shadow_one.multimesh.get_instance_transform_2d(1)), "单独移动树排时影子跟随树而非底图")
	row.hide()
	check(is_zero_approx(shadow_one.multimesh.get_instance_transform_2d(1).determinant()), "树排隐藏时投影一并隐藏")
	row.show()
	row.position.x -= 13.0
	var canopy: Node2D = world.get_node("03b_NearForestAndLight/TopCanopy")
	canopy.hide()
	check(not cycle.canopy_shadow.visible, "树顶退出时林下的树冠斑影一起退出")
	canopy.show()
	check(cycle.canopy_shadow.visible, "树冠恢复时斑影恢复")

	var right_tree: Node2D = world.get_node("03_CampStage/GladeTrunk_Right")
	for dims in [Vector2i(1150, 647), Vector2i(800, 600)]:
		root.size = dims
		cycle.set_hour(16.5)
		var normal := await capture()
		await check_left_trees(near_row, original_art, {"large": edge_masks["large"]}, normal, "afternoon")
		shadows.hide()
		var no_shadows := await capture()
		shadows.show()
		var foot := right_tree.to_global(Vector2(21.5, 0.0))
		var patch := Rect2i(Vector2i(foot) + Vector2i(8, 1), Vector2i(35, 10))
		check(normal.get_region(patch).get_data() != no_shadows.get_region(patch).get_data(), "裁幅后树影仍从右树根起投 " + str(dims))
		if dims == Vector2i(800, 600):
			var near_layer := world.get_node("03b_NearForestAndLight") as Node2D
			near_layer.position.x += 8.0
			cycle.sync_light_projection()
			await check_sunlit_ground()
			near_layer.position.x -= 8.0
			cycle.sync_light_projection()
	root.size = Vector2i(1280, 720)
	await capture()

	# 白底只在测试中覆盖其他景物。使用刚才实际绘制的同一批网格，将所有重复图块依次移入镜头。
	var board := ColorRect.new()
	board.color = BACKDROP
	board.size = Vector2(root.size)
	board.z_index = 98
	root.add_child(board)
	shadows.z_index = 99
	for batch in shadows.get_children():
		batch.hide()
	world.scale = Vector2.ONE
	cycle.hearth.enabled = false
	cycle.set_hour(12.0)
	var count := 0
	for path: String in ROWS:
		var source: Node2D = world.get_node(path)
		var tiles := [source] if path.begins_with("03_CampStage/") else source.get_children()
		var batch := shadows.get_node_or_null(NodePath(source.name)) as MultiMeshInstance2D
		check(batch != null, "树层有投影 " + path)
		if batch == null:
			continue
		check(batch.multimesh.instance_count == tiles.size(), "平铺实例合批 " + path)
		for i in tiles.size():
			var tile: Node2D = tiles[i]
			count += 1
			check(batch.texture == tile.get("texture"), "投影复用树的原图 " + str(tile.name))
			await check_roots(source, tile, batch, i, ROWS[path])
	check(shadows.get_child_count() == ROWS.size() + 1, "包含八个树木批次和营地物件")
	if not output.is_empty():
		FileAccess.open(output.path_join("roots.json"), FileAccess.WRITE).store_string(JSON.stringify(records, "  "))
	print("Camp tree shadows: ", ROWS.size(), " tree batches, ", count, " instances, ", roots_checked, " root samples, failures=", failures)
	quit(failures)

func check_left_trees(batch: MultiMeshInstance2D, original_art: Texture2D, masks: Dictionary, normal: Image, phase: String) -> void:
	var start := Vector2i(world.to_global(Vector2(0, 230))).max(Vector2i.ZERO)
	var end := Vector2i(int(world.to_global(Vector2(310, 0)).x), int(camp.nav_backdrop.get_global_rect().position.y) - 2)
	var area := Rect2i(start, end - start).intersection(Rect2i(Vector2i.ZERO, normal.get_size()))
	for id: String in masks:
		batch.texture = masks[id]
		var without := await capture()
		batch.texture = original_art
		var hits := 0
		for y in range(area.position.y, area.end.y, 2):
			for x in range(area.position.x, area.end.x, 2):
				if without.get_pixel(x, y).g8 - normal.get_pixel(x, y).g8 >= 8:
					hits += 1
		var label := "%s %s %s" % [id, phase, normal.get_size()]
		print("Left visible meadow on 2px grid ", label, ": ", hits)
		# 正常镜头中这两棵树的根在导航之后。另将两棵树移入镜头逐一测量影尖。
		check(hits == 0, "近树的影子不能从底栏后面倒伸进前方可见草地 " + label)

func check_stage_casters() -> void:
	var stage := shadows.get_node("StageCasters")
	check(stage.get_child_count() == 6, "队员、两株灌木和石圈都有投影")
	for template: String in ["elf", "druid"]:
		var id := "ranger_2" if template == "elf" else "ranger_3"
		var sprite: Sprite2D = camp.hero_sprites[id]
		var batch: MultiMeshInstance2D = stage.get_node(String(sprite.name))
		check(is_zero_approx(batch.multimesh.get_instance_transform_2d(0).determinant()), "未招募角色没有影子 " + id)
		camp.recruit_character(template)
	for hero: Sprite2D in camp.hero_sprites.values():
		var batch: MultiMeshInstance2D = stage.get_node(String(hero.name))
		check(batch.texture == hero.texture and (batch.global_transform * batch.multimesh.get_instance_transform_2d(0)).is_equal_approx(hero.global_transform), "轮廓使用角色本身的纹理和落脚位置")
		for frame in hero.hframes * hero.vframes:
			hero.frame = frame
			var data := batch.multimesh.get_instance_custom_data(0)
			var uv := Vector2(hero.frame_coords) / Vector2(hero.hframes, hero.vframes)
			check(Vector2(data.r, data.g).distance_to(uv) < 0.002, "投影跟随 %s 第 %d 帧" % [hero.name, frame])
		hero.frame = 0
	var white_robe: Sprite2D = camp.hero_sprites.ranger_1
	var robe_shadow := stage.get_node(String(white_robe.name)) as MultiMeshInstance2D
	cycle.set_hour(16.5)
	var floor_patch := Rect2i(Vector2i(white_robe.global_position) + Vector2i(6, 4), Vector2i(235, 45))
	for visible_cast in [true, false]:
		robe_shadow.visible = visible_cast
		var first := (await capture()).get_region(floor_patch).get_data()
		var moved := false
		for frame in [2, 5, 8]:
			white_robe.frame = frame
			var posed := (await capture()).get_region(floor_patch).get_data()
			moved = moved or posed != first
		check(moved == visible_cast, "身体动作改变脚前草地上的轮廓，只在实际绘制投影时生效")
		white_robe.frame = 0
	robe_shadow.show()
	cycle.set_hour(22.5)
	var lit := await capture()
	stage.get_node("FirePitBase").hide()
	check((await capture()).get_data() == lit.get_data(), "石圈不会被自己的火焰投出长影")
	stage.get_node("FirePitBase").show()
	stage.get_node("Hero_ranger_1").hide()
	var without := await capture()
	stage.get_node("Hero_ranger_1").show()
	var foot: Vector2 = camp.hero_sprites.ranger_1.global_position
	var center := shadow_centroid(lit, without, Rect2i(Vector2i(foot) - Vector2i(115, 55), Vector2i(230, 110)))
	check(center.is_finite() and (center - foot).dot(foot - cycle.hearth.global_position) > 0.0, "夜里白袍女的可见投影背向篝火")

func check_sunlit_ground() -> void:
	var tile: Sprite2D = cycle.main_beam.get_node("Tile_1")
	var art := tile.texture.get_image()
	var dark := Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
	var closed := ImageTexture.create_from_image(dark)
	var meadow := Rect2i(world.global_transform * Rect2(0, 155, 640, 153)).intersection(Rect2i(Vector2i.ZERO, root.size))
	var bottom := mini(meadow.end.y, int(camp.nav_backdrop.get_global_rect().position.y))
	for hour: float in [7.5, 16.5]:
		cycle.set_hour(hour)
		var lit := await capture()
		shadows.shade.set_shader_parameter("sun_mask", closed)
		var without := await capture()
		shadows.shade.set_shader_parameter("sun_mask", tile.texture)
		var hits := 0
		var outside := 0
		for y in range(meadow.position.y, bottom, 2):
			for x in range(meadow.position.x, meadow.end.x, 2):
				if without.get_pixel(x,y).g8 - lit.get_pixel(x,y).g8 < 5:
					continue
				hits += 1
				var p := Vector2i(tile.to_local(Vector2(x + 0.5, y + 0.5)).floor())
				if not Rect2i(Vector2i.ZERO, art.get_size()).has_point(p) or art.get_pixelv(p).a8 == 0:
					outside += 1
		check(hits > 100 and outside == 0, "实际日影落在可见主光束透光范围内 %s / %d / 越界 %d" % [hour, hits, outside])
		print("Sunlit ground ", root.size, " ", hour, ": ", hits, " samples, ", outside, " outside shafts")

func shadow_centroid(shaded: Image, clear: Image, region: Rect2i) -> Vector2:
	var moment := Vector2.ZERO
	var weight := 0.0
	var area := region.intersection(Rect2i(Vector2i.ZERO, shaded.get_size()))
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var delta := clear.get_pixel(x, y).g8 - shaded.get_pixel(x, y).g8
			if delta > 2:
				moment += Vector2(x + 0.5, y + 0.5) * delta
				weight += delta
	return moment / weight if weight > 0.0 else Vector2.INF

func check_roots(source: Node2D, tile: Node2D, batch: MultiMeshInstance2D, slot: int, xs: Array) -> void:
	var stage_tree := source == tile
	var id := String(source.name) if stage_tree else "%s_%s" % [source.name, tile.name]
	var base: int = source.get_meta("tree_shadow_base")
	var texture: Texture2D = tile.get("texture")
	var art := texture.get_image()
	var origin := Vector2.ZERO
	if tile is Polygon2D:
		origin = tile.polygon[0] - tile.uv[0]
	elif tile.region_enabled:
		origin = tile.get_rect().position - tile.region_rect.position
	var mid := float(xs[0]) if stage_tree else texture.get_width() * 0.5
	world.position += (Vector2(640, 330) - tile.to_global(origin + Vector2(mid, base))).round()
	cycle.sync_light_projection()
	cycle.set_hour(12.0)
	batch.show()
	var image := await capture()
	check((batch.global_transform * batch.multimesh.get_instance_transform_2d(slot)).is_equal_approx(tile.global_transform), "镜头与视差移动后树根对齐 " + str(batch.name))
	var samples := []
	for x: int in xs:
		var foot := -1
		for y in range(base - 1, base - 9, -1):
			var c := art.get_pixel(x, y)
			if c.a > 0.5 and (not source.has_meta("painted_horizon") or c.r8 == 79):
				foot = y + 1
				break
		check(foot >= 0, "%s 原图树根 x=%d" % [batch.name, x])
		if foot < 0:
			continue
		var point := tile.to_global(origin + Vector2(x + 0.5, foot))
		var pixel := Vector2i(point.floor())
		var darkest := 255
		for dy in range(1, 3):
			for dx in range(-1, 2):
				darkest = mini(darkest, image.get_pixelv(pixel + Vector2i(dx,dy)).r8)
		check(darkest < BACKDROP.r8 - 5, "%s 根外地面有实拍影子 x=%d" % [batch.name, x])
		var native := world.to_local(point)
		samples.append([x, foot, snappedf(native.x, 0.01), snappedf(native.y, 0.01), BACKDROP.r8 - darkest])
		roots_checked += 1
	records[id] = samples
	if stage_tree:
		await check_shadow_ray(tile, origin, batch, int(mid), base)
		await check_fire_direction(tile.to_global(origin + Vector2(mid + 0.5, base)), batch.name)
	elif source.name == &"NearForegroundTrees" and slot == 1:
		for x in [268, 365]:
			await check_shadow_ray(tile, origin, batch, x, base)
	batch.hide()

func check_shadow_ray(tile: Node2D, origin: Vector2, batch: MultiMeshInstance2D, x: int, base: int) -> void:
	# 白底均匀受光。仅留下原树干上距根约 36 纹素的一小块，直接量出它的投影。
	var original := batch.texture
	var art := original.get_image()
	art.convert(Image.FORMAT_RGBA8)
	var patch := Rect2i(x - 3, base - 40, 7, 8)
	var marker := Image.create_empty(art.get_width(), art.get_height(), false, Image.FORMAT_RGBA8)
	marker.blit_rect(art, patch, patch.position)
	batch.texture = ImageTexture.create_from_image(marker)
	var white := Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
	white.fill(Color.WHITE)
	shadows.shade.set_shader_parameter("sun_mask", ImageTexture.create_from_image(white))
	var source := tile.to_global(origin + Vector2(patch.get_center()))
	var foot := tile.to_global(origin + Vector2(x, base))
	var area := Rect2i(Vector2i(foot) - Vector2i(230, 30), Vector2i(460, 95))
	var beam: Sprite2D = cycle.main_beam.get_node("Tile_1")
	var beam_art := beam.texture.get_image()
	var top_edge := beam_edge(beam_art, 500)
	var bottom_edge := beam_edge(beam_art, 540)
	cycle.hearth.enabled = false
	cycle.set_hour(22.5)
	var contact := await capture()
	for hour: float in [7.5, 12.0, 16.5]:
		cycle.set_hour(hour)
		var point := shadow_centroid(await capture(), contact, area)
		var label := "%s x=%d 时刻=%s" % [batch.name, x, hour]
		if hour == 12.0:
			check(not point.is_finite(), "正午直立树干的标记收回根部 " + label)
			continue
		check(point.is_finite(), "树干标记在草地上有实际投影 " + label)
		if not point.is_finite():
			continue
		var ray := (beam.to_global(bottom_edge) - beam.to_global(top_edge)).normalized()
		var error := absf(ray.cross(point - source))
		print("Shadow ray ", label, " error_px=", snappedf(error, 0.01))
		check(error < 3.0 and ray.dot(point - source) > 0.0, "原树干到影尖沿实景光束 %s / 误差 %.2f 像素" % [label, error])
		check(point.y > foot.y and (point.x - foot.x) * signf(hour - 12.0) > 10.0, "落点在树根的前方背光侧 " + label)
	shadows.shade.set_shader_parameter("sun_mask", cycle.sun.texture)
	batch.texture = original

func beam_edge(art: Image, y: int) -> Vector2:
	var peak := 0
	for x in art.get_width():
		peak = maxi(peak, art.get_pixel(x, y).a8)
	for x in art.get_width():
		if peak > 0 and 2 * art.get_pixel(x, y).a8 >= peak:
			return Vector2(x, y)
	check(false, "原图测量行应穿过可见亮带")
	return Vector2.ZERO

func check_fire_direction(foot: Vector2, id: String) -> void:
	cycle.hearth.enabled = false
	cycle.set_hour(22.5)
	var no_fire := await capture()
	check(no_fire.get_pixelv(Vector2i(foot) + Vector2i(0, 10)).r8 == BACKDROP.r8, "深夜关火后长投影退回树根 " + id)
	cycle.hearth.enabled = true
	cycle.set_hour(22.5)
	var with_fire := await capture()
	var count := 0
	var delta_x := 0.0
	for y in range(int(foot.y) - 30, int(foot.y) + 30):
		for x in range(int(foot.x) - 70, int(foot.x) + 70):
			if no_fire.get_pixel(x, y).r8 - with_fire.get_pixel(x, y).r8 > 2:
				count += 1
				delta_x += x + 0.5 - foot.x
	if id != "GladeTrunk_Right":
		check(count > 15 and delta_x * (foot.x - cycle.hearth.global_position.x) > 0, "火边树木向篝火背面投影 " + id)
	cycle.hearth.enabled = false
