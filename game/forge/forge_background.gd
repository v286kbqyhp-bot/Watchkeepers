class_name ForgeBackground
extends Node2D
## 铁匠铺 2D 像素固有色＋法线光照实景舞台（原生 640×360，整数/等比放大至 1280×720）。
## 与商店 background_review 共用同一套 surface.gdshader / flame.gdshader / vignette.gdshader 光照管线：
## 左侧石砌拱炉与铁砧实时投射暖琥珀炉火点光，中央橡木工作台承托法线像素武器与酒红丝绒符文盒，无任何 3D 假光与黑底金框。

const NATIVE := Vector2i(640, 360)
const SHOP_BG_BASE := "res://shop/background_review"
const FORGE_SPRITE_BASE := "res://forge/art/sprites"

const SURFACE_SHADER := preload("res://shop/background_review/surface.gdshader")
const FLAME_SHADER := preload("res://shop/background_review/flame.gdshader")
const VIGNETTE_SHADER := preload("res://shop/background_review/vignette.gdshader")
const BLUEPRINT_SHADER := preload("res://forge/blueprint_chalk.gdshader")

## 工作台在 640×360 原生画布中的左上角原点（对应 1280×720 设计空间的 (296, 304)，完整容纳上下两排丝绒盒）。
const BENCH_ORIGIN := Vector2i(148, 152)
## 工作台内 3 列酒红丝绒盒偏移（对应设计空间中心 X 约 [492, 734, 978]）。
const BOX_COL_X := [34, 155, 277]
const BOX_ROW_Y := [50, 117]

const AMBIENT_COLOR := Color(0.40, 0.38, 0.49, 1.0)

var stage: SubViewport
var content: Node2D
var preview: Sprite2D
var ambient: CanvasModulate

var layer_groups := {}
var fire_materials: Array[ShaderMaterial] = []
var hearth_halos: Array[Sprite2D] = []
var real_lights: Array[PointLight2D] = []
var light_configs: Array[Dictionary] = []

var hero_weapon_holder: Node2D
var hero_weapon_shadow: Polygon2D
var hero_blueprint_cloth: Node2D
var hero_weapon_sprite: Sprite2D
var hero_weapon_mat: ShaderMaterial
var hero_blueprint_mat: ShaderMaterial
var current_weapon_id := "weapon_sword"
var is_blueprint_mode := false

var hot_blade_sprite: Sprite2D
var hammer_pivot: Node2D
var hammer_sprite: Sprite2D
var spark_canvas: Node2D

var box_nodes := {} # "r_c" -> Array[Sprite2D]

var noise := FastNoiseLite.new()
var image_cache := {}
var tex_cache := {}

var scene_time := 0.0
var _weapon_pop := 0.0
var _strike_active := false
var _strike_time := 0.0
var _strike_duration := 0.86
var _blow_index := -1
var _light_surge := 0.0
var _sparks: Array[Dictionary] = []
var _hearth_embers: Array[Dictionary] = []


func _ready() -> void:
	noise.seed = 4917
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.88

	stage = SubViewport.new()
	stage.name = "ForgePixelViewport"
	stage.size = NATIVE
	stage.disable_3d = true
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(stage)

	content = Node2D.new()
	content.name = "PixelContent"
	content.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	stage.add_child(content)

	ambient = CanvasModulate.new()
	ambient.color = AMBIENT_COLOR
	content.add_child(ambient)

	var backdrop := ColorRect.new()
	backdrop.name = "DeepBackdrop"
	backdrop.size = Vector2(NATIVE)
	backdrop.color = Color("#141015")
	backdrop.light_mask = 1
	content.add_child(backdrop)

	_build_layer_groups()
	_build_architecture_and_alcove()
	_build_hearth_fire_and_anvil()
	_build_oak_workbench()
	_build_hero_weapon_stage()
	_build_lights()
	_build_post_pass()
	_init_hearth_embers()

	preview = Sprite2D.new()
	preview.name = "ForgePixelDisplay"
	preview.centered = false
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	preview.texture = stage.get_texture()
	add_child(preview)

	if get_viewport() != null:
		get_viewport().size_changed.connect(fit_to_viewport)
	fit_to_viewport()
	_update_scene_motion(0.0, 0.0)


func fit_to_viewport() -> void:
	if preview == null or get_viewport() == null:
		return
	var view_size := get_viewport().get_visible_rect().size
	if view_size.x <= 0.0 or view_size.y <= 0.0:
		return
	var factor := minf(view_size.x / float(NATIVE.x), view_size.y / float(NATIVE.y))
	preview.scale = Vector2.ONE * factor
	preview.position = ((view_size - Vector2(NATIVE) * factor) * 0.5).floor()


func _load_img(res_path: String) -> Image:
	if image_cache.has(res_path):
		return image_cache[res_path]
	var img: Image = null
	var res := load(res_path)
	if res is Texture2D:
		img = (res as Texture2D).get_image()
		if img != null and img.is_compressed():
			img.decompress()
	if img == null:
		img = Image.new()
		var abs_p := ProjectSettings.globalize_path(res_path)
		if FileAccess.file_exists(abs_p):
			img.load_png_from_buffer(FileAccess.get_file_as_bytes(abs_p))
	if img != null and img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	image_cache[res_path] = img
	return img


func _make_canvas_tex(pig_path: String, nrm_path: String) -> CanvasTexture:
	var key := pig_path + "|" + nrm_path
	if tex_cache.has(key):
		return tex_cache[key]
	var pig := _load_img(pig_path)
	var nrm := _load_img(nrm_path)
	var ct := CanvasTexture.new()
	ct.diffuse_texture = ImageTexture.create_from_image(pig)
	ct.normal_texture = ImageTexture.create_from_image(nrm)
	ct.specular_color = Color.BLACK
	ct.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tex_cache[key] = ct
	return ct


func _make_surface_mat(
	kind: int,
	exposure: float,
	tint: Color,
	n_strength := 0.95,
	band_blend := 0.58,
	spec_strength := 0.10,
	spec_thresh := 0.90,
	wrap := 0.16,
	outline := 0.72,
	crease := 0.36,
	rim := 0.0,
	soften := 0.0
) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SURFACE_SHADER
	m.set_shader_parameter("material_kind", kind)
	m.set_shader_parameter("exposure", exposure)
	m.set_shader_parameter("albedo_tint", Vector3(tint.r, tint.g, tint.b))
	m.set_shader_parameter("normal_strength", n_strength)
	m.set_shader_parameter("band_blend", band_blend)
	m.set_shader_parameter("specular_strength", spec_strength)
	m.set_shader_parameter("specular_threshold", spec_thresh)
	m.set_shader_parameter("wrap_amount", wrap)
	m.set_shader_parameter("outline_strength", outline)
	m.set_shader_parameter("crease_strength", crease)
	m.set_shader_parameter("rim_strength", rim)
	m.set_shader_parameter("grain_soften", soften)
	return m


func _add_prop(
	node_name: String,
	base_dir: String,
	sprite_id: String,
	pos: Vector2i,
	group_name: String,
	mask: int,
	mat: ShaderMaterial
) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.name = node_name
	sp.centered = false
	sp.position = Vector2(pos)
	sp.texture = _make_canvas_tex(
		"%s/%s.png" % [base_dir, sprite_id],
		"%s/%s_normal.png" % [base_dir, sprite_id]
	)
	sp.material = mat
	sp.light_mask = mask
	(layer_groups[group_name] as Node2D).add_child(sp)
	return sp


func _build_layer_groups() -> void:
	for entry in [
		["StoneWalls", 0],
		["HearthBack", 1],
		["HearthFlames", 2],
		["HearthArch", 3],
		["DepthVeil", 4],
		["AnvilPit", 5],
		["Workbench", 6],
		["HeroWeapon", 7],
		["ForgeSparks", 8],
		["Lighting", 0],
		["PostGrade", 10],
	]:
		var g := Node2D.new()
		g.name = entry[0]
		g.z_index = int(entry[1])
		content.add_child(g)
		layer_groups[entry[0]] = g


func _build_architecture_and_alcove() -> void:
	# 1. 石砌后墙平铺（压暗退远，保留石缝法线吃炉火侧光）
	var wall_mat := _make_surface_mat(0, 0.50, Color(0.84, 0.80, 0.90), 0.82, 0.56, 0.04, 0.93, 0.20, 0.0, 0.22, 0.0, 0.24)
	for col in 6:
		_add_prop("StoneWall_%d" % col, FORGE_SPRITE_BASE, "Wall_Brick", Vector2i(-10 + col * 116, 18), "StoneWalls", 1, wall_mat)

	# 2. 左侧铁砧坑深色石板地面（y = 204..360, x = 0..165）
	var floor_mat := _make_surface_mat(0, 0.42, Color(0.78, 0.74, 0.84), 0.70, 0.54, 0.06, 0.92, 0.18, 0.0, 0.18, 0.0, 0.30)
	for col in 2:
		_add_prop("AnvilFloor_%d" % col, FORGE_SPRITE_BASE, "Wall_Brick", Vector2i(-8 + col * 96, 206), "StoneWalls", 1, floor_mat)

	# 3. 顶部暗色棚布压边（复用商店 Ceiling，托稳顶栏返回按钮与粉尘胶囊）
	var ceil_mat := _make_surface_mat(5, 0.48, Color(0.84, 0.75, 0.74), 0.70, 0.46, 0.0, 0.95, 0.22, 0.0, 0.0, 0.0, 0.20)
	_add_prop("TopCanopyL", SHOP_BG_BASE + "/sprites", "CeilingBackground", Vector2i(0, -6), "StoneWalls", 1, ceil_mat)

	# 4. 右侧深色木护墙与退远货架（承托右侧淬炼词条与按钮，无需外框）
	var wainscot_mat := _make_surface_mat(0, 0.40, Color(0.82, 0.76, 0.84), 0.65, 0.50, 0.02, 0.94, 0.18, 0.0, 0.20, 0.0, 0.32)
	_add_prop("RightShelfBack", SHOP_BG_BASE + "/sprites", "Shelf_Arch", Vector2i(466, 24), "StoneWalls", 1, wainscot_mat)

	# 5. 中景工坊陈列（全部退暗至 0.48~0.62 曝光，绝不抢工作台主角）
	var wood_prop_mat := _make_surface_mat(0, 0.54, Color(0.90, 0.84, 0.86), 0.85, 0.56, 0.06, 0.92, 0.16, 0.70, 0.30, 0.0, 0.15)
	var metal_prop_mat := _make_surface_mat(2, 0.62, Color(0.86, 0.82, 0.84), 1.05, 0.65, 0.55, 0.86, 0.14, 0.76, 0.36, 0.10, 0.0)
	_add_prop("BgWeaponStand", FORGE_SPRITE_BASE, "WeaponStand", Vector2i(166, 138), "HearthBack", 2, wood_prop_mat)
	_add_prop("BgPegRack", FORGE_SPRITE_BASE, "Peg_Rack", Vector2i(356, 52), "HearthBack", 2, wood_prop_mat)
	_add_prop("BgAxe", FORGE_SPRITE_BASE, "Axe_Bronze", Vector2i(372, 62), "HearthBack", 2, metal_prop_mat)
	_add_prop("BgLantern", FORGE_SPRITE_BASE, "Lantern_Wall", Vector2i(436, 54), "HearthBack", 2, metal_prop_mat)
	_add_prop("BgBarrel", FORGE_SPRITE_BASE, "Barrel", Vector2i(590, 150), "HearthBack", 2, wood_prop_mat)

	# 6. 后景到前景的柔和景深薄雾带（让中央悬浮武器与右侧文字彻底跳出背景）
	var veil_grad := Gradient.new()
	veil_grad.offsets = PackedFloat32Array([0.0, 0.58, 1.0])
	veil_grad.colors = PackedColorArray([
		Color(0.06, 0.04, 0.08, 0.32),
		Color(0.05, 0.04, 0.08, 0.28),
		Color(0.04, 0.03, 0.07, 0.52),
	])
	var veil_tex := GradientTexture2D.new()
	veil_tex.width = 8
	veil_tex.height = 204
	veil_tex.fill = GradientTexture2D.FILL_LINEAR
	veil_tex.fill_from = Vector2(0.5, 0.0)
	veil_tex.fill_to = Vector2(0.5, 1.0)
	veil_tex.gradient = veil_grad
	var veil := Sprite2D.new()
	veil.centered = false
	veil.position = Vector2(146.0, 0.0)
	veil.scale = Vector2(62.0, 1.0)
	veil.texture = veil_tex
	var unshaded := CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	veil.material = unshaded
	(layer_groups["DepthVeil"] as Node2D).add_child(veil)

	# 右侧操作列柔暗衬底渐变（无硬边框！用柔和暗调承托右侧词条文字高对比可读性）
	var right_grad := Gradient.new()
	right_grad.offsets = PackedFloat32Array([0.0, 0.22, 1.0])
	right_grad.colors = PackedColorArray([
		Color(0.05, 0.04, 0.06, 0.0),
		Color(0.05, 0.04, 0.06, 0.48),
		Color(0.04, 0.03, 0.05, 0.68),
	])
	var right_tex := GradientTexture2D.new()
	right_tex.width = 64
	right_tex.height = 8
	right_tex.fill = GradientTexture2D.FILL_LINEAR
	right_tex.fill_from = Vector2(0.0, 0.5)
	right_tex.fill_to = Vector2(1.0, 0.5)
	right_tex.gradient = right_grad
	var right_veil := Sprite2D.new()
	right_veil.centered = false
	right_veil.position = Vector2(416.0, 34.0)
	right_veil.scale = Vector2(3.5, 41.0)
	right_veil.texture = right_tex
	right_veil.material = unshaded
	(layer_groups["Workbench"] as Node2D).add_child(right_veil)


func _build_hearth_fire_and_anvil() -> void:
	# 1. 烟囱与炉膛黑腔底衬
	var chim_mat := _make_surface_mat(0, 0.72, Color(0.92, 0.84, 0.82), 0.95, 0.58, 0.05, 0.92, 0.16, 0.74, 0.36)
	_add_prop("HearthChimney", FORGE_SPRITE_BASE, "Prop_Chimney", Vector2i(47, -22), "HearthBack", 1, chim_mat)

	var cavity := ColorRect.new()
	cavity.position = Vector2(28.0, 82.0)
	cavity.size = Vector2(92.0, 146.0)
	cavity.color = Color("#12090a")
	(layer_groups["HearthBack"] as Node2D).add_child(cavity)

	var pit_mat := _make_surface_mat(0, 0.80, Color(0.94, 0.80, 0.74), 1.05, 0.60, 0.08, 0.90, 0.18, 0.72, 0.36)
	_add_prop("HearthFirePit", FORGE_SPRITE_BASE, "FirePit_Stones", Vector2i(21, 180), "HearthBack", 2, pit_mat)

	# 2. 通红炭床 + 2D 像素炉火舌（Loop_Box CC0 flame.gdshader）
	var field := NoiseTexture2D.new()
	field.width = 64
	field.height = 64
	field.seamless = true
	field.noise = noise

	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	add_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED

	var coal_grad := Gradient.new()
	coal_grad.offsets = PackedFloat32Array([0.0, 0.45, 0.80, 1.0])
	coal_grad.colors = PackedColorArray([
		Color(1.0, 0.76, 0.30, 0.72),
		Color(0.98, 0.42, 0.12, 0.42),
		Color(0.80, 0.22, 0.08, 0.14),
		Color(0.80, 0.22, 0.08, 0.0),
	])
	var coal_tex := GradientTexture2D.new()
	coal_tex.width = 84
	coal_tex.height = 44
	coal_tex.fill = GradientTexture2D.FILL_RADIAL
	coal_tex.fill_from = Vector2(0.5, 0.55)
	coal_tex.fill_to = Vector2(0.5, 1.0)
	coal_tex.gradient = coal_grad

	var coal_glow := Sprite2D.new()
	coal_glow.position = Vector2(74.0, 188.0)
	coal_glow.texture = coal_tex
	coal_glow.material = add_mat
	(layer_groups["HearthFlames"] as Node2D).add_child(coal_glow)
	hearth_halos.append(coal_glow)

	var flame_specs := [
		{"pos": Vector2(48, 162), "sz": Vector2(14, 30), "ph": 0.3},
		{"pos": Vector2(58, 150), "sz": Vector2(18, 42), "ph": 1.4},
		{"pos": Vector2(69, 144), "sz": Vector2(20, 48), "ph": 2.7},
		{"pos": Vector2(81, 152), "sz": Vector2(17, 40), "ph": 4.1},
		{"pos": Vector2(91, 164), "sz": Vector2(13, 28), "ph": 5.3},
		# 右侧壁灯小烛火
		{"pos": Vector2(442, 68), "sz": Vector2(6, 10), "ph": 2.1},
	]
	for i in flame_specs.size():
		var fs: Dictionary = flame_specs[i]
		var fl := ColorRect.new()
		fl.position = fs.pos
		fl.size = fs.sz
		fl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fm := ShaderMaterial.new()
		fm.shader = FLAME_SHADER
		fm.set_shader_parameter("phase", float(fs.ph))
		fm.set_shader_parameter("noise_texture", field)
		fl.material = fm
		(layer_groups["HearthFlames"] as Node2D).add_child(fl)
		fire_materials.append(fm)

	# 3. 前层石砌拱门外框（精准遮住炉膛边缘，让火焰从石拱内部透出！）
	var arch_mat := _make_surface_mat(0, 0.88, Color(1.02, 0.92, 0.84), 1.08, 0.62, 0.08, 0.91, 0.16, 0.82, 0.44)
	_add_prop("HearthStoneArch", FORGE_SPRITE_BASE, "Wall_HearthArch", Vector2i(8, 34), "HearthArch", 2, arch_mat)

	# 4. 铁砧区地面投影 + 砂轮 + 淬火桶 + 树桩铁砧 + 烧红剑坯 + 铁匠锤
	var anvil_shadow := _make_shadow_poly(Vector2(73.0, 314.0), Vector2(34.0, 9.0), Color(0.04, 0.02, 0.04, 0.62))
	(layer_groups["AnvilPit"] as Node2D).add_child(anvil_shadow)

	var whet_mat := _make_surface_mat(0, 0.82, Color(0.98, 0.90, 0.84), 1.00, 0.60, 0.18, 0.89, 0.16, 0.80, 0.40)
	_add_prop("AnvilWhetstone", FORGE_SPRITE_BASE, "Whetstone", Vector2i(96, 184), "AnvilPit", 4, whet_mat)

	var bucket_mat := _make_surface_mat(2, 0.84, Color(0.92, 0.88, 0.88), 1.05, 0.64, 0.58, 0.86, 0.14, 0.82, 0.38)
	_add_prop("QuenchBucket", FORGE_SPRITE_BASE, "Bucket_Metal", Vector2i(12, 266), "AnvilPit", 4, bucket_mat)

	var anvil_mat := _make_surface_mat(2, 0.96, Color(1.00, 0.94, 0.88), 1.15, 0.66, 0.72, 0.85, 0.16, 0.86, 0.44, 0.14)
	_add_prop("MainAnvilLog", FORGE_SPRITE_BASE, "Anvil_Log", Vector2i(44, 236), "AnvilPit", 4, anvil_mat)

	# 铁砧顶面赤热钢坯（无光照自发光暖橙红，锤击时爆亮至白炽色）
	hot_blade_sprite = Sprite2D.new()
	hot_blade_sprite.name = "HotSteelBillet"
	hot_blade_sprite.texture = load(FORGE_SPRITE_BASE + "/Hot_Blade.png") as Texture2D
	hot_blade_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hot_blade_sprite.position = Vector2(73.0, 241.0)
	var unshaded := CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	hot_blade_sprite.material = unshaded
	hot_blade_sprite.modulate = Color(1.0, 0.56, 0.20, 0.95)
	(layer_groups["AnvilPit"] as Node2D).add_child(hot_blade_sprite)

	# 2D 法线像素锻锤（握柄为旋转枢轴，平时斜倚铁砧，锻造确认时三连挥锤敲击！）
	hammer_pivot = Node2D.new()
	hammer_pivot.name = "HammerSwingPivot"
	hammer_pivot.position = Vector2(93.0, 239.0)
	hammer_pivot.rotation_degrees = 26.0
	(layer_groups["AnvilPit"] as Node2D).add_child(hammer_pivot)

	var ham_mat := _make_surface_mat(2, 0.98, Color(1.02, 0.95, 0.86), 1.10, 0.64, 0.68, 0.85, 0.16, 0.86, 0.42)
	hammer_sprite = Sprite2D.new()
	hammer_sprite.name = "ForgeHammerSprite"
	hammer_sprite.centered = false
	hammer_sprite.position = Vector2(-20.0, -9.0)
	hammer_sprite.texture = _make_canvas_tex(FORGE_SPRITE_BASE + "/Forge_Hammer.png", FORGE_SPRITE_BASE + "/Forge_Hammer_normal.png")
	hammer_sprite.material = ham_mat
	hammer_sprite.light_mask = 4
	hammer_pivot.add_child(hammer_sprite)

	spark_canvas = Node2D.new()
	spark_canvas.name = "PixelSparkCanvas"
	spark_canvas.material = unshaded
	spark_canvas.draw.connect(_draw_sparks_and_embers)
	(layer_groups["ForgeSparks"] as Node2D).add_child(spark_canvas)


func _build_oak_workbench() -> void:
	# 复用商店已获作者视觉确认的橡木前柜部件 + 酒红丝绒珠宝盒（保持与商店 100% 材质语言一致）
	var counter_manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SHOP_BG_BASE + "/counter/manifest.json"))
	for entry in counter_manifest.layers:
		if float(entry.visible_layer_index) < 0.0:
			continue
		var key := String(entry.key)
		var mat := _make_counter_part_mat(key, false)
		var sp := Sprite2D.new()
		sp.name = "Bench_" + key
		sp.centered = false
		sp.position = Vector2(BENCH_ORIGIN)
		sp.texture = _make_canvas_tex(
			SHOP_BG_BASE + "/counter/" + String(entry.layer),
			SHOP_BG_BASE + "/counter/" + String(entry.normal)
		)
		sp.material = mat
		sp.light_mask = 4
		(layer_groups["Workbench"] as Node2D).add_child(sp)

	# 预建 2 行 × 3 列的酒红丝绒盒（第 0 行为当前武器符文槽，第 1 行为符文镶嵌模式下的符文匣格子）
	var box_manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SHOP_BG_BASE + "/box/manifest.json"))
	for row in 2:
		for col in 3:
			var slot_key := "%d_%d" % [row, col]
			var parts: Array[Sprite2D] = []
			var offset := BENCH_ORIGIN + Vector2i(int(BOX_COL_X[col]), int(BOX_ROW_Y[row]))
			for entry in box_manifest.layers:
				if float(entry.visible_layer_index) < 0.0:
					continue
				var bkey := String(entry.key)
				var bmat := _make_counter_part_mat(bkey, true)
				var bsp := Sprite2D.new()
				bsp.name = "VelvetBox_%s_%s" % [slot_key, bkey]
				bsp.centered = false
				bsp.position = Vector2(offset)
				bsp.texture = _make_canvas_tex(
					SHOP_BG_BASE + "/box/" + String(entry.layer),
					SHOP_BG_BASE + "/box/" + String(entry.normal)
				)
				bsp.material = bmat
				bsp.light_mask = 8
				(layer_groups["Workbench"] as Node2D).add_child(bsp)
				parts.append(bsp)
			box_nodes[slot_key] = parts

	# 台面左角放置一枚硬币堆小道具点缀
	var coin_mat := _make_surface_mat(2, 1.06, Color(1.08, 0.96, 0.74), 1.15, 0.68, 0.78, 0.84, 0.16, 0.80, 0.36)
	_add_prop("BenchCoinPile", FORGE_SPRITE_BASE, "Coin_Pile", Vector2i(158, 152), "Workbench", 4, coin_mat)


func _make_counter_part_mat(key: String, is_box: bool) -> ShaderMaterial:
	var lk := key.to_lower()
	if is_box:
		if lk.contains("lid_pad") or lk.contains("floor_pad"):
			return _make_surface_mat(3, 0.96, Color(0.96, 0.78, 0.82), 1.05, 0.42, 0.0, 0.92, 0.28, 0.58, 0.35, 0.18)
		elif lk.contains("hinge") or lk.contains("lock_front"):
			return _make_surface_mat(2, 1.18, Color(1.06, 0.96, 0.78), 1.15, 0.65, 0.72, 0.84, 0.16, 0.75, 0.35)
		else:
			return _make_surface_mat(0, 0.94, Color(0.94, 0.85, 0.79), 1.00, 0.60, 0.12, 0.92, 0.14, 0.78, 0.45)
	if lk.contains("back_panel") or lk.contains("lower_floor"):
		return _make_surface_mat(0, 0.64, Color(0.88, 0.82, 0.88), 0.68, 0.52, 0.0, 0.94, 0.16, 0.0, 0.0, 0.0, 0.40)
	if lk.contains("tabletop") or lk.contains("top_rim"):
		return _make_surface_mat(0, 1.02, Color(1.04, 0.93, 0.81), 1.00, 0.58, 0.10, 0.92, 0.16, 0.82, 0.46, 0.0, 0.24)
	return _make_surface_mat(0, 0.94, Color(0.98, 0.89, 0.81), 0.95, 0.58, 0.08, 0.93, 0.14, 0.66, 0.44, 0.0, 0.28)


func _build_hero_weapon_stage() -> void:
	# 主角武器陈列在橡木台面正上方（原生坐标中心 (306, 110) = 设计空间 (612, 220)）
	hero_weapon_shadow = _make_shadow_poly(Vector2(306.0, 160.0), Vector2(68.0, 6.0), Color(0.04, 0.02, 0.04, 0.48))
	(layer_groups["HeroWeapon"] as Node2D).add_child(hero_weapon_shadow)

	# 制作模式专用的靛蓝铁匠图纸底布（平时隐藏，切至未打造武器图纸时铺开）
	hero_blueprint_cloth = Node2D.new()
	hero_blueprint_cloth.name = "BlueprintParchment"
	hero_blueprint_cloth.position = Vector2(306.0, 110.0)
	hero_blueprint_cloth.visible = false
	var unshaded := CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	hero_blueprint_cloth.material = unshaded
	hero_blueprint_cloth.draw.connect(_draw_blueprint_parchment)
	(layer_groups["HeroWeapon"] as Node2D).add_child(hero_blueprint_cloth)

	hero_weapon_holder = Node2D.new()
	hero_weapon_holder.name = "HeroWeaponHolder"
	hero_weapon_holder.position = Vector2(306.0, 110.0)
	(layer_groups["HeroWeapon"] as Node2D).add_child(hero_weapon_holder)

	hero_weapon_mat = _make_surface_mat(2, 1.08, Color(1.04, 0.98, 0.94), 1.18, 0.66, 0.78, 0.85, 0.20, 0.92, 0.46, 0.16)
	hero_blueprint_mat = ShaderMaterial.new()
	hero_blueprint_mat.shader = BLUEPRINT_SHADER

	hero_weapon_sprite = Sprite2D.new()
	hero_weapon_sprite.name = "HeroWeaponSprite"
	hero_weapon_sprite.centered = true
	hero_weapon_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hero_weapon_sprite.light_mask = 8
	hero_weapon_holder.add_child(hero_weapon_sprite)

	set_hero_weapon("weapon_sword", false, false)


func _draw_blueprint_parchment() -> void:
	var rect := Rect2(-108.0, -56.0, 216.0, 112.0)
	hero_blueprint_cloth.draw_rect(Rect2(rect.position + Vector2(2, 3), rect.size), Color(0.03, 0.02, 0.05, 0.55))
	hero_blueprint_cloth.draw_rect(rect, Color(0.10, 0.21, 0.34, 0.92))
	hero_blueprint_cloth.draw_rect(rect.grow(-3.0), Color(0.36, 0.62, 0.82, 0.35), false, 1.0)
	# 细微工程标尺网格线
	for gx in range(-92, 96, 16):
		hero_blueprint_cloth.draw_line(Vector2(gx, -52), Vector2(gx, 52), Color(0.45, 0.72, 0.92, 0.09), 1.0)
	for gy in range(-40, 48, 16):
		hero_blueprint_cloth.draw_line(Vector2(-104, gy), Vector2(104, gy), Color(0.45, 0.72, 0.92, 0.09), 1.0)
	# 四角铁钉压角
	for corner in [Vector2(-102, -50), Vector2(102, -50), Vector2(-102, 50), Vector2(102, 50)]:
		hero_blueprint_cloth.draw_rect(Rect2(corner - Vector2(1, 1), Vector2(3, 3)), Color(0.72, 0.86, 0.96, 0.68))


func set_hero_weapon(weapon_id: String, blueprint: bool, animate_pop: bool = true) -> void:
	var sprite_map := {
		"weapon_sword": "Weapon_sword",
		"weapon_bow": "Weapon_bow",
		"weapon_staff": "Weapon_staff",
		"weapon_hammer": "Weapon_hammer",
	}
	var sp_id: String = sprite_map.get(weapon_id, "Weapon_sword")
	current_weapon_id = weapon_id
	is_blueprint_mode = blueprint
	if hero_weapon_sprite == null:
		return

	var pig_path := "%s/%s.png" % [FORGE_SPRITE_BASE, sp_id]
	var nrm_path := "%s/%s_normal.png" % [FORGE_SPRITE_BASE, sp_id]
	if blueprint:
		hero_weapon_sprite.texture = load(pig_path) as Texture2D
		hero_blueprint_mat.set_shader_parameter("normal_tex", load(nrm_path) as Texture2D)
		hero_weapon_sprite.material = hero_blueprint_mat
		hero_weapon_sprite.light_mask = 0
		if hero_blueprint_cloth != null:
			hero_blueprint_cloth.visible = true
	else:
		hero_weapon_sprite.texture = _make_canvas_tex(pig_path, nrm_path)
		hero_weapon_sprite.material = hero_weapon_mat
		hero_weapon_sprite.light_mask = 8
		if hero_blueprint_cloth != null:
			hero_blueprint_cloth.visible = false

	if animate_pop:
		trigger_weapon_pop(0.16)


func set_workbench_box_layout(mode: String, top_slot_count: int, bottom_box_count: int) -> void:
	for row in 2:
		for col in 3:
			var key := "%d_%d" % [row, col]
			if not box_nodes.has(key):
				continue
			var show_box := false
			var bright := 1.0
			if mode == "upgrade":
				if row == 0 and col < top_slot_count:
					show_box = true
				elif row == 1 and col < 2:
					show_box = true
					bright = 0.28
			elif mode == "craft":
				if row == 1 and col < 2:
					show_box = true
					bright = 0.26
			elif mode == "rune":
				if row == 0 and col < top_slot_count:
					show_box = true
				elif row == 1 and col < maxi(2, mini(bottom_box_count, 3)):
					show_box = true
					bright = 0.98 if col < bottom_box_count else 0.40
			for sp in box_nodes[key]:
				sp.visible = show_box
				sp.modulate = Color(bright, bright, bright, 1.0)


func get_box_design_center(row: int, col: int) -> Vector2:
	# 每个丝绒盒原生尺寸 128×80，底垫陈列视觉中心约在 +(64, 44)，乘 2 转入 1280×720 设计坐标
	var native_pt := Vector2(BENCH_ORIGIN) + Vector2(float(BOX_COL_X[col]) + 64.0, float(BOX_ROW_Y[row]) + 44.0)
	return native_pt * 2.0


func trigger_weapon_pop(strength := 0.22) -> void:
	_weapon_pop = maxf(_weapon_pop, strength)


func play_forge_strike() -> void:
	_strike_active = true
	_strike_time = 0.0
	_blow_index = -1


func _spawn_anvil_spark_burst(count: int) -> void:
	for i in count:
		var ang := randf_range(-PI * 0.88, -PI * 0.12)
		var spd := randf_range(42.0, 128.0)
		_sparks.append({
			"pos": Vector2(73.0 + randf_range(-4.0, 4.0), 239.0 + randf_range(-2.0, 1.0)),
			"vel": Vector2(cos(ang), sin(ang)) * spd,
			"life": 0.0,
			"max_life": randf_range(0.32, 0.68),
			"big": i % 3 == 0,
		})


func _init_hearth_embers() -> void:
	for i in 12:
		_hearth_embers.append({
			"x": randf_range(46.0, 98.0),
			"y": randf_range(108.0, 184.0),
			"spd": randf_range(10.0, 24.0),
			"ph": randf() * TAU,
		})


func _draw_sparks_and_embers() -> void:
	# 炉膛常驻上升像素火星
	for e in _hearth_embers:
		var a := clampf((float(e.y) - 96.0) / 88.0, 0.0, 1.0) * 0.82
		var c := Color(1.0, 0.74, 0.28, a)
		spark_canvas.draw_rect(Rect2(Vector2(roundf(float(e.x)), roundf(float(e.y))), Vector2(1.0, 1.0)), c)

	# 锤击铁砧飞溅像素火花
	for s in _sparks:
		var ratio := clampf(1.0 - float(s.life) / float(s.max_life), 0.0, 1.0)
		var col := Color(1.0, 0.96, 0.76, 1.0).lerp(Color(1.0, 0.42, 0.12, 0.0), 1.0 - ratio)
		var sz := Vector2(2.0, 2.0) if (bool(s.big) and ratio > 0.45) else Vector2(1.0, 1.0)
		var p: Vector2 = s.pos
		spark_canvas.draw_rect(Rect2(Vector2(roundf(p.x), roundf(p.y)), sz), col)


func _make_radial_light_tex(size_px: int, mid1: float, mid2: float) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.34, 0.70, 1.0])
	g.colors = PackedColorArray([
		Color.WHITE,
		Color(mid1, mid1, mid1),
		Color(mid2, mid2, mid2),
		Color(0.0, 0.0, 0.0),
	])
	var t := GradientTexture2D.new()
	t.width = size_px
	t.height = size_px
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 1.0)
	t.gradient = g
	return t


func _build_lights() -> void:
	var hearth_tex := _make_radial_light_tex(1280, 0.86, 0.44)
	var bench_tex := _make_radial_light_tex(1280, 0.90, 0.52)
	var specs := [
		# 左侧炉膛主火光（照亮石墙、铁砧、工作台左侧与主角武器钢刃）
		{"mask": 1, "pos": Vector2(76, 168), "height": 180.0, "color": Color(1.0, 0.72, 0.40), "energy": 1.05, "surge_mul": 0.75, "tex": hearth_tex},
		{"mask": 2, "pos": Vector2(76, 168), "height": 165.0, "color": Color(1.0, 0.76, 0.44), "energy": 1.12, "surge_mul": 0.85, "tex": hearth_tex},
		{"mask": 4, "pos": Vector2(118, 176), "height": 210.0, "color": Color(1.0, 0.82, 0.54), "energy": 1.08, "surge_mul": 0.90, "tex": bench_tex},
		# 主角武器与红绒符文盒高光主灯（柔和暖金顶侧光，让剑脊与绒面立体饱满）
		{"mask": 8, "pos": Vector2(246, 108), "height": 205.0, "color": Color(1.0, 0.88, 0.66), "energy": 1.10, "surge_mul": 0.65, "tex": bench_tex},
		# 右上壁灯暖辅助光
		{"mask": 2 | 4, "pos": Vector2(444, 72), "height": 160.0, "color": Color(1.0, 0.84, 0.56), "energy": 0.46, "surge_mul": 0.15, "tex": hearth_tex},
	]
	for spec in specs:
		var l := PointLight2D.new()
		l.texture = spec.tex
		l.height = float(spec.height)
		l.color = spec.color
		l.energy = float(spec.energy)
		l.range_item_cull_mask = int(spec.mask)
		l.position = spec.pos
		(layer_groups["Lighting"] as Node2D).add_child(l)
		real_lights.append(l)
		light_configs.append(spec)


func _build_post_pass() -> void:
	var copy := BackBufferCopy.new()
	copy.copy_mode = BackBufferCopy.COPY_MODE_RECT
	copy.rect = Rect2(0, 0, NATIVE.x, NATIVE.y)
	(layer_groups["PostGrade"] as Node2D).add_child(copy)

	var post_mat := ShaderMaterial.new()
	post_mat.shader = VIGNETTE_SHADER
	post_mat.set_shader_parameter("vignette_strength", 0.13)
	post_mat.set_shader_parameter("contrast", 1.05)
	post_mat.set_shader_parameter("saturation", 1.06)
	var post_rect := ColorRect.new()
	post_rect.size = Vector2(NATIVE)
	post_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post_rect.material = post_mat
	(layer_groups["PostGrade"] as Node2D).add_child(post_rect)


func _make_shadow_poly(center: Vector2, radii: Vector2, col: Color) -> Polygon2D:
	var p := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 18:
		var a := TAU * float(i) / 18.0
		pts.append(Vector2(cos(a) * radii.x, sin(a) * radii.y))
	p.polygon = pts
	p.position = center
	p.color = col
	return p


func _process(delta: float) -> void:
	_update_scene_motion(scene_time + delta, delta)


func _update_scene_motion(new_time: float, delta: float) -> void:
	scene_time = new_time
	for fm in fire_materials:
		fm.set_shader_parameter("scene_time", scene_time)

	# 锤击铁砧三连敲击动作与火花物理
	if _strike_active:
		_strike_time += delta
		var p := _strike_time / _strike_duration
		if p >= 1.0:
			_strike_active = false
			hammer_pivot.rotation_degrees = 26.0
		else:
			var sub := fmod(p * 3.0, 1.0)
			var cur_idx := int(floor(p * 3.0))
			if sub < 0.56:
				var u := sub / 0.56
				hammer_pivot.rotation_degrees = lerpf(16.0, 74.0, sin(u * PI * 0.5))
			else:
				var d := (sub - 0.56) / 0.44
				hammer_pivot.rotation_degrees = lerpf(74.0, -4.0, d * d)
				if d >= 0.82 and _blow_index != cur_idx:
					_blow_index = cur_idx
					_light_surge = 1.0
					_spawn_anvil_spark_burst(22)
	else:
		hammer_pivot.rotation_degrees = 26.0 + sin(scene_time * 1.8) * 1.4

	_light_surge = move_toward(_light_surge, 0.0, delta * 2.8)
	if hot_blade_sprite != null:
		var idle_pulse := 0.92 + sin(scene_time * 4.2) * 0.08
		hot_blade_sprite.modulate = Color(1.0, 0.54 * idle_pulse, 0.18, 0.95).lerp(Color(1.0, 0.98, 0.86, 1.0), _light_surge)

	# 炉火实时微晃点光 + 锤击爆亮
	var flicker := noise.get_noise_1d(scene_time * 3.2) * 0.055 + noise.get_noise_1d(scene_time * 8.4 + 91.0) * 0.02
	var shift := Vector2(noise.get_noise_1d(scene_time * 2.5 + 17.0) * 1.4, noise.get_noise_1d(scene_time * 3.6 + 63.0) * 0.6)
	for i in real_lights.size():
		var cfg := light_configs[i]
		var surge := _light_surge * float(cfg.surge_mul)
		real_lights[i].energy = float(cfg.energy) * (1.0 + flicker) + surge
		real_lights[i].position = (cfg.pos as Vector2) + shift
	for h in hearth_halos:
		h.scale = Vector2.ONE * (1.0 + flicker * 1.2 + _light_surge * 0.22)

	# 主角武器轻微呼吸悬浮 + 锻造回弹
	_weapon_pop = move_toward(_weapon_pop, 0.0, delta * 1.4)
	if hero_weapon_holder != null:
		var bob := 0.0 if is_blueprint_mode else sin(scene_time * 2.1) * 1.8
		hero_weapon_holder.position = Vector2(306.0, 110.0 + bob)
		var sc := 1.0 + sin(_weapon_pop * PI * 3.2) * _weapon_pop * 0.45
		hero_weapon_holder.scale = Vector2.ONE * sc
		if hero_weapon_shadow != null:
			hero_weapon_shadow.visible = not is_blueprint_mode
			hero_weapon_shadow.scale.x = 1.0 - bob * 0.02

	# 更新炉膛火星与铁砧飞溅火花
	for e in _hearth_embers:
		e.y = float(e.y) - float(e.spd) * delta
		e.x = float(e.x) + sin(scene_time * 3.4 + float(e.ph)) * 5.0 * delta
		if float(e.y) < 96.0:
			e.y = 184.0
			e.x = randf_range(46.0, 98.0)

	var next_sparks: Array[Dictionary] = []
	for s in _sparks:
		s.life = float(s.life) + delta
		if float(s.life) < float(s.max_life):
			var v: Vector2 = s.vel
			v.y += 260.0 * delta
			var np: Vector2 = (s.pos as Vector2) + v * delta
			if np.y > 312.0 and v.y > 0.0:
				np.y = 312.0
				v.y = -v.y * 0.36
				v.x *= 0.72
			s.vel = v
			s.pos = np
			next_sparks.append(s)
	_sparks = next_sparks
	if spark_canvas != null:
		spark_canvas.queue_redraw()
