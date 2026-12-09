extends Node2D
## Independent review: all visible assets are editable 2D pigment/normal parts.
## Light/shadow data is evaluated by Godot, never stored in those parts.
const BASE := "res://shop/background_review"
const NATIVE := Vector2i(640, 360)
# 偏冷环境底光，与暖琥珀烛火拉开冷暖层次，同时保持货架与柜内凹槽通透可读。
const AMBIENT := Color(0.46, 0.43, 0.53)

# 构图做减法：精简拥挤的“排排站”与吊灯身后打架的刺眼白卷轴/重复瓶罐，保留疏密成组与呼吸感。
const SKIP_STOCK_KEYS := {
	# 顶层吊灯正后方清空呼吸区（避免白卷轴与绿瓶跟火苗叠成噪音）
	"stock_r0_c1_03_Scroll_1": true,
	"stock_r0_c1_04_Potion_1": true,
	"stock_r0_c2_00_Pouch_Large": true,
	"stock_r0_c2_01_Potion_1": true,
	"stock_r0_c2_02_Bottle_1": true,
	# 顶层其余格删减重复小瓶，形成 2~3 件自然静物簇
	"stock_r0_c0_02_Potion_4": true,
	"stock_r0_c0_04_SmallBottle": true,
	"stock_r0_c1_02_SmallBottle": true,
	"stock_r0_c2_04_SmallBottle": true,
	"stock_r0_c3_00_SmallBottles_1": true,
	"stock_r0_c3_03_Potion_2": true,
	"stock_r0_c4_01_Candle_2": true,
	"stock_r0_c4_03_Potion_1": true,
	"stock_r0_c4_04_Potion_4": true,
	"stock_r0_c4_05_SmallBottle": true,
	# 中层减密并去掉最左最右过满队列，保留大罐、麻袋、圣杯、三头烛台等特色陈列
	"stock_r1_c0_00_SmallBottles_1": true,
	"stock_r1_c0_03_Potion_2": true,
	"stock_r1_c0_04_SmallBottle": true,
	"stock_r1_c1_01_Candle_2": true,
	"stock_r1_c1_03_Potion_1": true,
	"stock_r1_c1_05_SmallBottle": true,
	"stock_r1_c2_02_Potion_1": true,
	"stock_r1_c2_04_SmallBottle": true,
	"stock_r1_c3_01_SmallBottles_1": true,
	"stock_r1_c3_03_Potion_4": true,
	"stock_r1_c4_02_Potion_4": true,
	"stock_r1_c4_04_SmallBottle": true,
	# 下层靠近前景柜台台面：大幅减密让台面轮廓利落跳出，不与前景打架
	"stock_r2_c0_00_CandleStick_Triple": true,
	"stock_r2_c0_02_Potion_1": true,
	"stock_r2_c1_02_Potion_4": true,
	"stock_r2_c1_04_SmallBottle": true,
	"stock_r2_c2_00_Scroll_2": true,
	"stock_r2_c2_02_Bottle_1": true,
	"stock_r2_c2_04_SmallBottle": true,
	"stock_fill_075": true,
	"stock_r2_c3_01_Potion_1": true,
	"stock_r2_c3_03_SmallBottles_1": true,
	"stock_r2_c4_02_SmallBottle": true,
	"stock_r2_c4_03_Scroll_1": true,
	"stock_r2_c4_04_Potion_1": true,
}

var stage: SubViewport
var content: Node2D
var preview: Sprite2D
var ambient: CanvasModulate
var background_materials: Array[ShaderMaterial] = []
var counter_materials: Array[ShaderMaterial] = []
var fire_materials: Array[ShaderMaterial] = []
var fire_nodes: Array[CanvasItem] = []
var candle_glows: Array[Sprite2D] = []
var real_lights: Array[PointLight2D] = []
var light_configs: Array[Dictionary] = []
var occluders: Array[LightOccluder2D] = []
var source_counter_layers: Array[Dictionary] = []
var source_expected: Image
var source_normals: Image
var unlit_expected: Image
var post_material: ShaderMaterial
var post_pass: ColorRect
var scene_time := 0.0
var animate := true
var diagnostic := 0
var shadows_enabled := true
## 默认按窗口等比铺满缩放；按 I 键可切换严格整数倍像素锁定（1×/2×/3×）。
var integer_scale_only := false
var light_offset := Vector2.ZERO
var layout: Dictionary
var assembly_errors: Array[String] = []
var shader: Shader
var noise := FastNoiseLite.new()
var source_cache := {}
var layer_groups := {}


func pigment(path: String) -> Image:
	if not source_cache.has(path):
		var loaded: Image = null
		if ResourceLoader.exists(path):
			var resource := ResourceLoader.load(path)
			if resource is Texture2D:
				loaded = (resource as Texture2D).get_image()
			elif resource is Image:
				loaded = (resource as Image).duplicate()
		if loaded == null or loaded.is_empty():
			loaded = Image.new()
			var bytes := FileAccess.get_file_as_bytes(path)
			if bytes.is_empty() or loaded.load_png_from_buffer(bytes) != OK:
				assembly_errors.append("Missing or invalid PNG: " + path)
		else:
			if loaded.is_compressed():
				loaded.decompress()
			if loaded.get_format() != Image.FORMAT_RGBA8:
				loaded.convert(Image.FORMAT_RGBA8)
		source_cache[path] = loaded
	return source_cache[path]


func shader_file(path: String) -> Shader:
	if ResourceLoader.exists(path):
		var loaded := ResourceLoader.load(path)
		if loaded is Shader:
			return loaded as Shader
	var result := Shader.new()
	result.code = FileAccess.get_file_as_string(path)
	return result


func _ready() -> void:
	if get_parent() == get_tree().root:
		get_window().title = "商店 · 材质层次与暖烛光氛围优化审阅"
		RenderingServer.set_default_clear_color(Color("#120d11"))
	layout = JSON.parse_string(FileAccess.get_file_as_string(BASE + "/layout.json"))
	noise.seed = 6131
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.9
	stage = SubViewport.new()
	stage.size = NATIVE
	stage.disable_3d = true
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(stage)
	content = Node2D.new()
	content.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	stage.add_child(content)
	ambient = CanvasModulate.new()
	ambient.color = AMBIENT
	content.add_child(ambient)
	var backdrop := ColorRect.new()
	backdrop.name = "Backdrop"
	backdrop.size = NATIVE
	backdrop.color = Color("#181216")
	backdrop.light_mask = 1
	content.add_child(backdrop)
	unlit_expected = Image.create(NATIVE.x, NATIVE.y, false, Image.FORMAT_RGBA8)
	unlit_expected.fill(backdrop.color)
	build_layer_groups()
	shader = shader_file(BASE + "/surface.gdshader")
	for item in layout.layers:
		if int(item.role) in [1, 4]:
			add_background(item)
	build_right_wainscot()
	build_shelf_shadows()
	for item in layout.layers:
		if int(item.role) in [2, 3]:
			add_background(item)
	build_counter()
	build_candles()
	build_lights()
	build_post_pass()
	reserve_ui()
	preview = Sprite2D.new()
	preview.centered = false
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	preview.texture = stage.get_texture()
	add_child(preview)
	fit_preview()
	var host := get_parent() as Control
	if host:
		host.resized.connect(fit_preview)
	else:
		get_viewport().size_changed.connect(fit_preview)
	set_time(0.0)


func fit_preview() -> void:
	var host := get_parent() as Control
	var view_size := host.size if host else get_viewport_rect().size
	if view_size.x <= 0.0 or view_size.y <= 0.0:
		return
	var factor := minf(view_size.x / float(NATIVE.x), view_size.y / float(NATIVE.y))
	if integer_scale_only and factor >= 1.0:
		factor = floorf(factor)
	preview.scale = Vector2.ONE * factor
	preview.position = ((view_size - Vector2(NATIVE) * factor) * 0.5).floor()


func build_layer_groups() -> void:
	for entry in [
		["CeilingBackground", 0],
		["Shelves", 1],
		["ShelfShadowEffects", 1],
		["Stock", 2],
		["CounterSeparation", 2],
		["ForegroundCounter", 3],
		["Chandelier", 4],
		["CandleFlameEffects", 5],
		["LightingAndShadows", 0],
		["PostAtmosphere", 7],
		["UIReserved", 8],
	]:
		var layer := Node2D.new()
		layer.name = entry[0]
		layer.z_index = entry[1]
		content.add_child(layer)
		layer_groups[entry[0]] = layer


func _apply_material_profile(material: ShaderMaterial, key: String, asset_id: String, role: int, is_counter: bool) -> void:
	# 默认木料基础参数
	var kind := 0
	var exposure := 1.0
	var tint := Color(1.0, 1.0, 1.0)
	var n_strength := 0.85
	var band_blend := 0.58
	var spec_strength := 0.08
	var spec_thresh := 0.93
	var wrap := 0.14
	var outline := 0.0
	var crease := 0.0
	var rim := 0.0
	var soften := 0.0

	if is_counter:
		var lower_key := key.to_lower()
		if lower_key.contains("lid_pad") or lower_key.contains("floor_pad"):
			# 红绒软包：浓郁复古勃艮第酒红、宽包绕柔光、零塑料高光、克制绒边掠射光
			kind = 3
			exposure = 0.94
			tint = Color(0.95, 0.80, 0.84)
			n_strength = 1.05
			band_blend = 0.40
			spec_strength = 0.0
			wrap = 0.28
			outline = 0.58
			crease = 0.35
			rim = 0.18
		elif lower_key.contains("hinge") or lower_key.contains("lock_front"):
			# 黄铜合页与锁扣：锐利金属反光 + 清晰暗轮廓
			kind = 2
			exposure = 1.20
			tint = Color(1.06, 0.97, 0.80)
			n_strength = 1.15
			band_blend = 0.65
			spec_strength = 0.72
			spec_thresh = 0.84
			wrap = 0.16
			outline = 0.75
			crease = 0.35
		elif lower_key.contains("box_"):
			# 珠宝盒木框：温润偏深核桃木 + 利落 1px 轮廓，稳稳包住红绒
			kind = 0
			exposure = 0.96
			tint = Color(0.94, 0.85, 0.79)
			n_strength = 1.0
			band_blend = 0.60
			spec_strength = 0.12
			spec_thresh = 0.92
			wrap = 0.14
			outline = 0.78
			crease = 0.45
		elif lower_key.contains("back_panel"):
			# 柜内背板：温和退暗并柔化木纹，既把 8 只红绒木盒立体托出，又不压成死黑凹洞
			kind = 0
			exposure = 0.72
			tint = Color(0.89, 0.84, 0.90)
			n_strength = 0.65
			band_blend = 0.52
			spec_strength = 0.0
			wrap = 0.16
			soften = 0.45
		elif lower_key.contains("lower_floor"):
			# 柜内底板：次暗承托面
			kind = 0
			exposure = 0.74
			tint = Color(0.92, 0.86, 0.86)
			n_strength = 0.80
			soften = 0.25
		elif lower_key.contains("tabletop") or lower_key.contains("top_rim"):
			# 台面与前檐：前景主视觉木面，温暖饱满不刺眼，带利落收边与折角，与背景货架彻底断开
			kind = 0
			exposure = 1.04
			tint = Color(1.04, 0.94, 0.82)
			n_strength = 1.00
			band_blend = 0.58
			spec_strength = 0.10
			spec_thresh = 0.92
			wrap = 0.16
			outline = 0.82
			crease = 0.46
			soften = 0.26
		elif lower_key.contains("divider") or lower_key.contains("side") or lower_key.contains("end_frame") or lower_key.contains("middle_shelf") or lower_key.contains("front_beam") or lower_key.contains("base"):
			# 前景柜身框架与层板：暖实木主调，微降噪保留体块，加折角与边缘收口
			kind = 0
			exposure = 0.98
			tint = Color(1.00, 0.90, 0.82)
			n_strength = 0.95
			band_blend = 0.58
			spec_strength = 0.08
			spec_thresh = 0.93
			wrap = 0.14
			outline = 0.66
			crease = 0.46
			soften = 0.30
	else:
		match role:
			4:
				# 顶部棚布：压暗成暖暗顶框，不抢主角光芒
				kind = 5
				exposure = 0.68
				tint = Color(0.88, 0.78, 0.74)
				n_strength = 0.75
				band_blend = 0.48
				spec_strength = 0.0
				wrap = 0.22
			1:
				# 后景货架：吊灯悬在柜台与货架之间，正面照亮货架凹槽；仅微退冷以区分前景柜台
				kind = 0
				exposure = 0.86
				tint = Color(0.92, 0.87, 0.91)
				n_strength = 0.75
				band_blend = 0.52
				spec_strength = 0.03
				wrap = 0.18
				crease = 0.28
				soften = 0.18
			3:
				# 悬挂吊灯：铁链与木环带清晰轮廓和暖金属反光
				kind = 2
				exposure = 1.08
				tint = Color(1.04, 0.96, 0.86)
				n_strength = 1.10
				band_blend = 0.65
				spec_strength = 0.58
				spec_thresh = 0.86
				wrap = 0.18
				outline = 0.82
				crease = 0.40
			2:
				# 货架杂货按材质细分：玻璃 / 金属 / 羊皮纸 / 陶土与麻袋
				outline = 0.86
				crease = 0.42
				if asset_id.begins_with("Potion") or asset_id.begins_with("Bottle") or asset_id.begins_with("SmallBottle"):
					# 玻璃药水瓶：提亮色泽 + 锐利玻璃高光点 + 通透边缘光
					kind = 1
					exposure = 1.06
					tint = Color(1.04, 1.00, 1.06)
					n_strength = 1.25
					band_blend = 0.68
					spec_strength = 0.82
					spec_thresh = 0.89
					wrap = 0.18
					rim = 0.34
				elif asset_id in ["Cauldron", "Pot_1", "Chalice", "CandleStick_Triple"]:
					# 金属器皿：压掉灰白 3D 泡沫感，染成旧锡/锻铁并开启金属高光
					kind = 2
					exposure = 0.72 if asset_id in ["Cauldron", "Pot_1"] else 0.82
					tint = Color(0.76, 0.72, 0.74) if asset_id in ["Cauldron", "Pot_1"] else Color(0.96, 0.88, 0.72)
					n_strength = 1.20
					band_blend = 0.70
					spec_strength = 0.75
					spec_thresh = 0.85
					wrap = 0.12
					rim = 0.14
				elif asset_id.begins_with("Scroll") or asset_id.begins_with("Candle_"):
					# 卷轴与蜡烛：压暗刺眼纯白，转为陈旧暖羊皮/蜂蜡
					kind = 4
					exposure = 0.76
					tint = Color(0.94, 0.84, 0.68)
					n_strength = 0.90
					band_blend = 0.55
					spec_strength = 0.05
					wrap = 0.20
				else:
					# 陶罐、麻袋、绳卷：温润哑光陶土/粗布质感
					kind = 0
					exposure = 0.86
					tint = Color(0.95, 0.88, 0.84)
					n_strength = 0.95
					band_blend = 0.58
					spec_strength = 0.06
					wrap = 0.16

	material.set_shader_parameter("normal_strength", n_strength)
	material.set_shader_parameter("material_kind", kind)
	material.set_shader_parameter("exposure", exposure)
	material.set_shader_parameter("albedo_tint", Vector3(tint.r, tint.g, tint.b))
	material.set_shader_parameter("band_blend", band_blend)
	material.set_shader_parameter("specular_strength", spec_strength)
	material.set_shader_parameter("specular_threshold", spec_thresh)
	material.set_shader_parameter("wrap_amount", wrap)
	material.set_shader_parameter("outline_strength", outline)
	material.set_shader_parameter("crease_strength", crease)
	material.set_shader_parameter("rim_strength", rim)
	material.set_shader_parameter("grain_soften", soften)


func add_surface(key: String, image: Image, normal: Image, offset: Vector2i, mask: int, is_counter := false, group_name := "", asset_id := "", role := 1) -> Sprite2D:
	if image.get_size() != normal.get_size():
		assembly_errors.append(key + ": mismatched normal dimensions")
	var texture := CanvasTexture.new()
	texture.diffuse_texture = ImageTexture.create_from_image(image)
	texture.normal_texture = ImageTexture.create_from_image(normal)
	texture.specular_color = Color.BLACK
	texture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var material := ShaderMaterial.new()
	material.shader = shader
	_apply_material_profile(material, key, asset_id, role, is_counter)
	var sprite := Sprite2D.new()
	sprite.name = key
	sprite.centered = false
	sprite.position = offset
	sprite.texture = texture
	sprite.material = material
	sprite.light_mask = mask
	var target := group_name if not group_name.is_empty() else ("ForegroundCounter" if is_counter else "Shelves")
	layer_groups[target].add_child(sprite)
	if is_counter:
		counter_materials.append(material)
	else:
		background_materials.append(material)
	unlit_expected.blend_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), offset)
	return sprite


func add_caster(key: String, image: Image, offset: Vector2i, mask: int) -> void:
	var bitmap := BitMap.new()
	bitmap.create_from_image_alpha(image, 0.5)
	for contour in bitmap.opaque_to_polygons(Rect2i(Vector2i.ZERO, image.get_size()), 0.7):
		if contour.size() < 3:
			continue
		var polygon := OccluderPolygon2D.new()
		polygon.polygon = contour
		polygon.cull_mode = OccluderPolygon2D.CULL_DISABLED
		var occluder := LightOccluder2D.new()
		occluder.name = key + "_Shadow"
		occluder.occluder = polygon
		occluder.position = offset
		occluder.occluder_light_mask = mask
		layer_groups.LightingAndShadows.add_child(occluder)
		occluders.append(occluder)


func add_background(item: Dictionary) -> void:
	var key: String = item.key
	if int(item.role) == 2 and SKIP_STOCK_KEYS.has(key):
		return
	var id: String = item.asset
	var image := pigment(BASE + "/sprites/" + id + ".png")
	var normal := pigment(BASE + "/sprites/" + id + "_normal.png")
	var offset := Vector2i(item.position[0], item.position[1])
	var role := int(item.role)
	var mask := 2 if role == 2 or role == 3 else (16 if role == 4 else 1)
	if role == 2:
		add_caster(key, image, offset, 1 | 32)
	var group_name := {1: "Shelves", 2: "Stock", 3: "Chandelier", 4: "CeilingBackground"}[role] as String
	add_surface(key, image, normal, offset, mask, false, group_name, id, role)


func build_right_wainscot() -> void:
	# 复用既有 Shelf_Arch 原图背板木条补封右下角交易按钮后方空洞，向左多收 12px 严密压在柜台背后不留黑缝。
	var shelf_img := pigment(BASE + "/sprites/Shelf_Arch.png")
	var shelf_nrm := pigment(BASE + "/sprites/Shelf_Arch_normal.png")
	if shelf_img.is_empty() or shelf_nrm.is_empty():
		return
	var panel_rect := Rect2i(14, 122, 130, 68)
	var panel_img := shelf_img.get_region(panel_rect)
	var panel_nrm := shelf_nrm.get_region(panel_rect)
	for row in 3:
		var y_pos := 192 + row * 62
		var sprite := add_surface(
			"RightWainscot_%d" % row,
			panel_img,
			panel_nrm,
			Vector2i(524, y_pos),
			1,
			false,
			"Shelves",
			"Shelf_Arch",
			1
		)
		var mat := sprite.material as ShaderMaterial
		mat.set_shader_parameter("exposure", 0.56)
		mat.set_shader_parameter("albedo_tint", Vector3(0.84, 0.78, 0.86))
		mat.set_shader_parameter("grain_soften", 0.32)


func build_shelf_shadows() -> void:
	var source := pigment(BASE + "/sprites/Shelf_Arch.png")
	var normal := pigment(BASE + "/sprites/Shelf_Arch_normal.png")
	var support := pigment(BASE + "/sprites/Shelf_Arch_support.png")
	if source.is_empty() or normal.is_empty() or support.is_empty():
		return
	var support_size := support.get_size()
	for entry in layout.layers:
		if int(entry.role) != 1:
			continue
		var offset := Vector2i(entry.position[0], entry.position[1])
		var mask := Image.create(source.get_width(), source.get_height(), false, Image.FORMAT_RGBA8)
		for row in layout.shelf_shadow_rows:
			for y in range(int(row.support_y) - 2, int(row.support_y) + 1):
				if y < 0 or y >= support_size.y:
					continue
				for x in range(14, mini(146, support_size.x)):
					if support.get_pixel(x, y).r > 0.5:
						mask.set_pixel(x, y, Color.WHITE)
			var area := Rect2i(14, row.front_bottom_y, 130, row.receiver_height)
			var s := add_surface(
				entry.key + "_ShelfShadow_%d" % int(row.support_y),
				source.get_region(area),
				normal.get_region(area),
				offset + area.position,
				32,
				false,
				"ShelfShadowEffects",
				"Shelf_Arch",
				1
			)
			(s.material as ShaderMaterial).set_shader_parameter("exposure", 0.64)
		add_caster(entry.key + "_OriginalBoards", mask, offset, 32)


func counter_source(directory: String, offset: Vector2i, is_box: bool, prefix: String) -> void:
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(directory + "/manifest.json"))
	for entry in manifest.layers:
		if entry.visible_layer_index < 0:
			continue
		var image := pigment(directory + "/" + entry.layer)
		var normal := pigment(directory + "/" + entry.normal)
		source_expected.blend_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), offset)
		source_normals.blend_rect(normal, Rect2i(Vector2i.ZERO, normal.get_size()), offset)
		source_counter_layers.append({"key": prefix + entry.key, "image": image, "normal": normal, "box": is_box, "offset": offset})


func build_counter() -> void:
	source_expected = Image.create(560, 224, false, Image.FORMAT_RGBA8)
	source_normals = Image.create(560, 224, false, Image.FORMAT_RGBA8)
	counter_source(BASE + "/counter", Vector2i.ZERO, false, "Counter_")
	var box_composite := Image.create(128, 80, false, Image.FORMAT_RGBA8)
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(BASE + "/box/manifest.json"))
	for entry in manifest.layers:
		if entry.visible_layer_index >= 0:
			var image := pigment(BASE + "/box/" + entry.layer)
			box_composite.blend_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), Vector2i.ZERO)
	var origin := Vector2i(layout.counter_position[0], layout.counter_position[1])

	# 前景柜台与背景货架之间的柔和景深分离带（自然托出前柜台面，不产生生硬黑带）
	var sep_grad := Gradient.new()
	sep_grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	sep_grad.colors = PackedColorArray([Color(0.06, 0.04, 0.08, 0.0), Color(0.06, 0.04, 0.08, 0.20), Color(0.05, 0.03, 0.07, 0.42)])
	var sep_tex := GradientTexture2D.new()
	sep_tex.width = 4
	sep_tex.height = 42
	sep_tex.fill = GradientTexture2D.FILL_LINEAR
	sep_tex.fill_from = Vector2(0.5, 0.0)
	sep_tex.fill_to = Vector2(0.5, 1.0)
	sep_tex.gradient = sep_grad
	var sep := Sprite2D.new()
	sep.name = "CounterDepthSeparator"
	sep.centered = false
	sep.position = Vector2(0, origin.y - 18)
	sep.scale = Vector2(160.0, 1.0)
	sep.texture = sep_tex
	var sep_mat := CanvasItemMaterial.new()
	sep_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	sep.material = sep_mat
	layer_groups.CounterSeparation.add_child(sep)

	for row in 2:
		for column in 4:
			var offset := Vector2i([34, 155, 277, 398][column], [50, 117][row])
			add_caster("Box_%d_%d" % [row, column], box_composite, origin + offset, 4)
			counter_source(BASE + "/box", offset, true, "Box_%d_%d_" % [row, column])
	for source in source_counter_layers:
		add_surface(source.key, source.image, source.normal, origin + source.offset, 8 if source.box else 4, true, "ForegroundCounter", "", 0)


func build_candles() -> void:
	var fire_shader := shader_file(BASE + "/flame.gdshader")
	var field := NoiseTexture2D.new()
	field.width = 64
	field.height = 64
	field.seamless = true
	field.noise = noise

	# 暖烛火柔光晕（叠加在火苗背后，让吊灯真正发亮）
	var halo_grad := Gradient.new()
	halo_grad.offsets = PackedFloat32Array([0.0, 0.35, 0.72, 1.0])
	halo_grad.colors = PackedColorArray([
		Color(1.0, 0.85, 0.45, 0.42),
		Color(1.0, 0.62, 0.22, 0.18),
		Color(0.95, 0.42, 0.14, 0.05),
		Color(0.95, 0.42, 0.14, 0.0),
	])
	var halo_tex := GradientTexture2D.new()
	halo_tex.width = 48
	halo_tex.height = 48
	halo_tex.fill = GradientTexture2D.FILL_RADIAL
	halo_tex.fill_from = Vector2(0.5, 0.5)
	halo_tex.fill_to = Vector2(0.5, 1.0)
	halo_tex.gradient = halo_grad
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	add_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED

	for index in layout.flames.size():
		var tip: Array = layout.flames[index]
		var halo := Sprite2D.new()
		halo.name = "CandleHalo_%02d" % index
		halo.position = Vector2(tip[0], tip[1] - 3)
		halo.texture = halo_tex
		halo.material = add_mat
		layer_groups.CandleFlameEffects.add_child(halo)
		candle_glows.append(halo)

		var flame := ColorRect.new()
		flame.name = "CandleFlame_%02d" % index
		flame.position = Vector2(tip[0] - 2, tip[1] - 7)
		flame.size = Vector2(5, 8)
		flame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var material := ShaderMaterial.new()
		material.shader = fire_shader
		material.set_shader_parameter("phase", index * 1.713)
		material.set_shader_parameter("noise_texture", field)
		flame.material = material
		layer_groups.CandleFlameEffects.add_child(flame)
		fire_materials.append(material)
		fire_nodes.append(flame)


func _make_radial_light_texture(size_px: int, mid1: float, mid2: float) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.36, 0.72, 1.0])
	gradient.colors = PackedColorArray([
		Color.WHITE,
		Color(mid1, mid1, mid1),
		Color(mid2, mid2, mid2),
		Color(0.0, 0.0, 0.0),
	])
	var falloff := GradientTexture2D.new()
	falloff.width = size_px
	falloff.height = size_px
	falloff.fill = GradientTexture2D.FILL_RADIAL
	falloff.fill_from = Vector2(0.5, 0.5)
	falloff.fill_to = Vector2(0.5, 1.0)
	falloff.gradient = gradient
	return falloff


func build_lights() -> void:
	var falloff_bg := _make_radial_light_texture(1280, 0.84, 0.44)
	var falloff_fg := _make_radial_light_texture(1240, 0.88, 0.50)
	var origin := Vector2(layout.light_origin[0], layout.light_origin[1])

	# 吊灯位于前柜与后景货架之间：
	# - 后景货架凹槽（mask 1）正面朝向吊灯，保持温润通透明亮，不再被 2D 射线投影切出夸张的黑锥；
	# - 层板底沿（mask 32）保留真实实时动态短投影，随烛火轻晃；
	# - 前景柜台与红绒盒（mask 4/8）由同源暖烛光柔和铺亮，无刺眼假黑条。
	var specs := [
		{"mask": 1, "pos": origin, "height": 205.0, "color": Color(1.0, 0.85, 0.60), "energy": 0.96, "shadow": false, "shadow_col": Color(0.14, 0.11, 0.18, 0.12), "smooth": 5.0, "tex": falloff_bg},
		{"mask": 2, "pos": origin, "height": 160.0, "color": Color(1.0, 0.86, 0.62), "energy": 1.04, "shadow": false, "shadow_col": Color(0.12, 0.09, 0.18, 0.16), "smooth": 4.0, "tex": falloff_bg},
		{"mask": 16, "pos": origin + Vector2(0, -10), "height": 150.0, "color": Color(1.0, 0.79, 0.50), "energy": 0.80, "shadow": false, "shadow_col": Color(0.12, 0.09, 0.18, 0.16), "smooth": 4.0, "tex": falloff_bg},
		{"mask": 32, "pos": origin, "height": 185.0, "color": Color(1.0, 0.84, 0.58), "energy": 0.92, "shadow": true, "shadow_col": Color(0.12, 0.09, 0.17, 0.34), "smooth": 4.0, "tex": falloff_bg},
		# 前景柜台与红绒盒受同源烛火主照，凹槽受光自然柔和
		{"mask": 4, "pos": Vector2(268, 102), "height": 215.0, "color": Color(1.0, 0.88, 0.66), "energy": 1.00, "shadow": false, "shadow_col": Color(0.12, 0.09, 0.16, 0.18), "smooth": 4.5, "tex": falloff_fg},
		{"mask": 8, "pos": Vector2(268, 112), "height": 200.0, "color": Color(1.0, 0.89, 0.68), "energy": 1.02, "shadow": false, "shadow_col": Color(0.12, 0.09, 0.16, 0.18), "smooth": 4.0, "tex": falloff_fg},
	]
	for spec in specs:
		var light := PointLight2D.new()
		light.name = "CandleLight_Mask%d" % int(spec.mask)
		light.texture = spec.tex
		light.height = spec.height
		light.color = spec.color
		light.energy = spec.energy
		light.range_item_cull_mask = int(spec.mask)
		light.shadow_item_cull_mask = int(spec.mask)
		light.shadow_enabled = bool(spec.shadow)
		light.shadow_color = spec.shadow_col
		light.shadow_filter = Light2D.SHADOW_FILTER_PCF13
		light.shadow_filter_smooth = float(spec.smooth)
		layer_groups.LightingAndShadows.add_child(light)
		real_lights.append(light)
		light_configs.append(spec)


func build_post_pass() -> void:
	var copy := BackBufferCopy.new()
	copy.name = "AtmosphereCopy"
	copy.copy_mode = BackBufferCopy.COPY_MODE_RECT
	copy.rect = Rect2(0, 0, NATIVE.x, NATIVE.y)
	layer_groups.PostAtmosphere.add_child(copy)

	post_material = ShaderMaterial.new()
	post_material.shader = shader_file(BASE + "/vignette.gdshader")
	post_pass = ColorRect.new()
	post_pass.name = "AtmosphereGrade"
	post_pass.size = Vector2(NATIVE)
	post_pass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post_pass.material = post_material
	layer_groups.PostAtmosphere.add_child(post_pass)


func reserve_ui() -> void:
	for entry in layout.ui_reserved:
		var area := Control.new()
		area.name = entry.key
		area.position = Vector2(entry.rect[0], entry.rect[1])
		area.size = Vector2(entry.rect[2], entry.rect[3])
		area.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer_groups.UIReserved.add_child(area)


func set_shadows(value: bool) -> void:
	shadows_enabled = value
	for i in real_lights.size():
		real_lights[i].shadow_enabled = value and bool(light_configs[i].shadow)


func set_diagnostic(mode: int) -> void:
	diagnostic = mode
	for material in background_materials + counter_materials:
		material.set_shader_parameter("diagnostic", mode)
	for flame in fire_nodes:
		flame.visible = mode == 0
	for halo in candle_glows:
		halo.visible = mode == 0
	layer_groups.CounterSeparation.visible = mode == 0
	if post_material:
		post_material.set_shader_parameter("enabled", mode == 0)
	for light in real_lights:
		light.enabled = mode == 0
	ambient.color = AMBIENT if mode == 0 else Color.WHITE


func set_time(value: float) -> void:
	scene_time = value
	for material in fire_materials:
		material.set_shader_parameter("scene_time", value)
	var flicker := noise.get_noise_1d(value * 3.0) * 0.05 + noise.get_noise_1d(value * 8.0 + 113.0) * 0.015
	var shift := Vector2(noise.get_noise_1d(value * 2.6 + 24.0) * 1.1, noise.get_noise_1d(value * 3.7 + 71.0) * 0.45)
	for i in real_lights.size():
		var cfg := light_configs[i]
		real_lights[i].energy = float(cfg.energy) * (1.0 + flicker)
		real_lights[i].position = (cfg.pos as Vector2) + shift + light_offset
	for i in candle_glows.size():
		var pulse := 1.0 + sin(value * 5.2 + i * 1.37) * 0.08 + flicker * 1.1
		candle_glows[i].scale = Vector2.ONE * pulse


func _process(delta: float) -> void:
	if animate:
		set_time(scene_time + delta)


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed:
		return
	if event.keycode == KEY_SPACE:
		animate = not animate
	elif event.keycode == KEY_1:
		set_diagnostic(1)
	elif event.keycode == KEY_N:
		set_diagnostic(2)
	elif event.keycode == KEY_0:
		set_diagnostic(0)
	elif event.keycode == KEY_S:
		set_shadows(not shadows_enabled)
	elif event.keycode == KEY_I:
		integer_scale_only = not integer_scale_only
		fit_preview()
