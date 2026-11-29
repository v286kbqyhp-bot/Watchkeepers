extends RefCounted
## Pixelorama 原生像素整理：由作者选定的构图生成像素参考，再限色、归层。
## 不覆盖已有原件；分层保留当前可见像素，不伪造遮挡下的形体。
const PALETTE = ["337cd0","b8d1f3","f0f4ff","f13649","b52439","7d2637","481f30","f4f2e6","c8cad6","949ab1","646d88","41495f","252a3e","eee3d3","ccbeb7","a1959e","776c7f","a47656","704a3b","ebcfaa","c7a07f","a77f62"]
var b
var layers: Array = []
var images := {}
var colors: Array[Color] = []

func add_layer(name: String) -> void:
	var im = b.blank()
	layers.append([name,im])
	images[name] = im

func inside(pos: Vector2, coords: Array) -> bool:
	var poly := PackedVector2Array()
	for pair in coords: poly.append(Vector2(pair[0],pair[1]))
	return Geometry2D.is_point_in_polygon(pos,poly)

func closest(c: Color) -> int:
	var best := 0
	var dist := INF
	for i in range(colors.size()):
		var d := Vector3(c.r-colors[i].r,c.g-colors[i].g,c.b-colors[i].b).length_squared()
		if d < dist:
			dist = d
			best = i
	return best

func region(pos: Vector2) -> String:
	# 从上覆部件向后覆部件判断，位置来自本稿像素参考而非旧稿坐标。
	if inside(pos,[[18,21],[23,21],[24,32],[23,40],[22,40],[20,33]]): return "骑枪_银白锥形枪身"
	if inside(pos,[[18,17],[22,17],[25,19],[25,22],[23,24],[20,21],[17,22],[16,20]]): return "骑枪_杯形护手"
	if inside(pos,[[28,17],[30,19],[33,19],[36,17],[37,22],[37,29],[35,37],[32,39],[29,37],[28,32],[27,26]]): return "战马_正面马头"
	if inside(pos,[[26,13],[31,13],[35,15],[36,19],[32,21],[29,24],[28,30],[29,34],[27,37],[24,33],[24,24],[25,20],[23,18]]): return "战马_白鬃"
	if inside(pos,[[24,4],[26,3],[29,4],[30,7],[30,11],[28,13],[25,13],[23,11],[23,7]]): return "骑士_头盔"
	if inside(pos,[[30,7],[34,8],[39,12],[42,16],[43,18],[41,20],[38,18],[37,15],[34,14],[32,12]]): return "骑士_持缰手臂"
	if inside(pos,[[19,8],[23,8],[24,13],[23,17],[20,19],[17,19],[15,17],[15,14],[17,11]]): return "骑士_持枪手臂"
	if inside(pos,[[15,24],[19,24],[19,30],[17,34],[16,41],[13,43],[9,41],[10,37],[12,32],[13,28]]): return "骑士_左侧骑乘腿"
	if inside(pos,[[37,24],[40,25],[41,30],[42,35],[45,40],[45,42],[40,42],[39,38],[38,34],[36,29]]): return "骑士_右侧骑乘腿"
	if inside(pos,[[20,34],[25,34],[29,36],[34,35],[37,36],[39,39],[37,44],[34,48],[23,48],[18,43],[17,39]]): return "战马_躯干前腿"
	if inside(pos,[[21,11],[25,12],[30,11],[32,15],[29,18],[24,21],[21,20]]): return "骑士_胸甲"
	return ""

func run() -> void:
	var root := OS.get_environment("CREST_REPO_ROOT").trim_suffix("/")
	var out := root+"/docs/art/crests/vanguard-v4/"
	b = load("res://author_pins.gd").new()
	var maps = load("res://author_common.gd").new()
	maps.source = root+"/docs/art/crests/source/"
	var original: Array = maps.read_color_layers()
	var base: Image = original[0].duplicate()
	var rim: Image = original[1].duplicate()
	for y in range(48):
		for x in range(48):
			if base.get_pixel(x,y).a > 0: base.set_pixel(x,y,Color("337cd0"))
			if rim.get_pixel(x,y).a > 0:
				match rim.get_pixel(x,y).to_html(false):
					"c3d3c5": rim.set_pixel(x,y,Color("e4edf3"))
					"9db5ae": rim.set_pixel(x,y,Color("afc9e3"))
					"78938f": rim.set_pixel(x,y,Color("6388b2"))
					_: rim.set_pixel(x,y,Color("344e73"))
	for x in range(20,28): rim.set_pixel(x,46,Color("344e73"))
	layers = [["圆盘_蔚蓝底色",base],["圆盘_高光阴影",rim]]
	for name in ["背景_白云","背景_沙土与扬尘","骑士_披风红缨","战马_红鞍布","骑士_胸甲","骑士_左侧骑乘腿","骑士_右侧骑乘腿","战马_躯干前腿","战马_白鬃","骑士_头盔","骑士_持缰手臂","骑士_持枪手臂","战马_正面马头","战马_缰绳","骑枪_杯形护手","骑枪_银白锥形枪身"]:
		add_layer(name+"_底色")
		add_layer(name+"_明暗")
	for hex in PALETTE: colors.append(Color(hex))
	var source := Image.load_from_file(out+"reference-pixel.png")
	assert(source != null)
	# 最近邻转换统一到原有 48×48 网格，消除生成图中的不等宽像素及渐变。
	source.resize(48,48,Image.INTERPOLATE_NEAREST)
	# 全图层联系表复核后的遮挡边界归属；不靠合成图掩盖错层碎像素。
	var ownership_fixes := {
		Vector2i(27,8):"骑士_头盔",Vector2i(23,24):"骑枪_银白锥形枪身",Vector2i(23,25):"骑枪_银白锥形枪身",
		Vector2i(7,29):"骑士_披风红缨",Vector2i(30,31):"战马_正面马头",Vector2i(24,30):"战马_白鬃",
		Vector2i(36,20):"战马_缰绳",Vector2i(38,23):"战马_缰绳",Vector2i(39,24):"战马_缰绳",Vector2i(36,31):"战马_缰绳",
		Vector2i(36,35):"战马_躯干前腿",Vector2i(37,35):"战马_躯干前腿",Vector2i(37,36):"战马_躯干前腿",
		Vector2i(15,23):"骑枪_杯形护手",Vector2i(16,23):"骑枪_杯形护手",Vector2i(17,22):"骑枪_杯形护手",Vector2i(17,23):"骑枪_杯形护手"
	}
	for y in range(48):
		for x in range(48):
			if base.get_pixel(x,y).a == 0 or rim.get_pixel(x,y).a > 0: continue
			var c := source.get_pixel(x,y)
			var index := closest(c)
			var group := region(Vector2(x+0.5,y+0.5))
			# 色相与部件轮廓共同确定归属；天空不进入主体，红布不进入盔甲。
			if c.b-c.r > 0.19 and c.b-c.g > 0.12:
				continue
			if index in [3,4,5,6] and c.r > c.b*1.22:
				if group != "骑士_胸甲":
					group = "战马_红鞍布" if y > 28 and x > 14 else "骑士_披风红缨"
			elif group.is_empty():
				var cloud_area := (y < 8 and (x < 12 or x > 36)) or (y > 22 and x < 8) or (y > 20 and x > 41)
				if y > 35 and index in [13,14,15,17,18,19,20,21]: group = "背景_沙土与扬尘"
				elif cloud_area and index in [1,2,7,8,13]: group = "背景_白云"
				elif y < 14 and x >= 29: group = "骑士_持缰手臂"
				elif y < 14 and x >= 22: group = "骑士_头盔"
				elif y < 24 and x >= 30: group = "骑士_持缰手臂"
				elif y < 24 and x >= 15 and index not in [5,6,12]: group = "骑士_持枪手臂"
				elif y > 24 and x > 37: group = "骑士_右侧骑乘腿"
				elif y > 24 and x < 18 and index not in [5,6,12]: group = "骑士_左侧骑乘腿"
				elif x < 24: group = "骑士_披风红缨"
				else: group = "战马_白鬃"
			if index == 0: continue
			if x >= 35 and y >= 19 and y <= 31 and index in [17,18]: group = "战马_缰绳"
			if ownership_fixes.has(Vector2i(x,y)): group = ownership_fixes[Vector2i(x,y)]
			var base_index := 8
			if group in ["骑士_披风红缨","战马_红鞍布","骑士_胸甲"]: base_index = 3
			elif group in ["战马_正面马头","战马_躯干前腿","战马_白鬃"]: base_index = 13
			elif group == "背景_白云": base_index = 2
			elif group == "背景_沙土与扬尘": base_index = 19
			elif group == "战马_缰绳": base_index = 17
			images[group+"_底色"].set_pixel(x,y,colors[base_index])
			if index != base_index: images[group+"_明暗"].set_pixel(x,y,colors[index])
	# 48 像素尺寸的眼缝用连续暗像素重整，避免采样后只剩头盔亮脊。
	for pos in [Vector2i(24,8),Vector2i(25,9),Vector2i(26,9),Vector2i(27,9),Vector2i(28,8)]:
		if images["骑士_头盔_底色"].get_pixelv(pos).a > 0:
			images["骑士_头盔_明暗"].set_pixelv(pos,colors[12])
	# 删除无像素图层，避免把空层作为已完成分层交付。
	var nonempty: Array = []
	for item in layers:
		if not item[1].is_invisible(): nonempty.append(item)
	layers = nonempty
	var project = b.project_from_layers("先锋纹章_正面冲锋_v4_待审",layers)
	assert(OpenSave.save_pxo_file(out+"crest_vanguard_color.pxo",false,project))
	var flat = b.blank()
	for item in layers: flat.blend_rect(item[1],Rect2i(0,0,48,48),Vector2i.ZERO)
	assert(flat.save_png(out+"crest_vanguard_color.png") == OK)
	flat.resize(576,576,Image.INTERPOLATE_NEAREST)
	assert(flat.save_png(out+"crest_vanguard_review.png") == OK)
	print("VANGUARD_V4_SAVED layers=",layers.size())
