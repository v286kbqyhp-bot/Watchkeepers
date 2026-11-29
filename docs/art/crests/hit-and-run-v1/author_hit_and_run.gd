extends RefCounted
## Pixelorama 原生整理。仅制作可编辑样稿，不输出到正式资源目录。
const PALETTE = ["a4c8b5","83b19b","65917b","49735e","2e553f","6a8e3f","899537","626f2d","405b2d","293e25","19291f","9b713a","755128","503d22","f5c180","d9a364","a87542","674725","f2e8c4","d0c693","a49e65","151f19"]
const BASES = {"背景_远树与雾":0,"背景_近处树干":3,"背景_树叶":5,"人物_披风":8,"人物_衣袍":7,"人物_帽兜":8,"人物_面部":15,"人物_拉弓手臂":7,"人物_持弓手臂":7,"人物_护腕与皮带":12,"人物_拉弦手":15,"人物_握弓手":15,"武器_木长弓":11,"武器_弓弦":18,"武器_箭杆羽毛箭头":18,"人物_披风扣":6}
var b
var layers: Array = []
var images := {}
var palette: Array[Color] = []

func inside(pos: Vector2,coords: Array) -> bool:
	var poly := PackedVector2Array()
	for pair in coords: poly.append(Vector2(pair[0],pair[1]))
	return Geometry2D.is_point_in_polygon(pos,poly)

func nearest(c: Color) -> int:
	var best := 0
	var d := INF
	for i in range(palette.size()):
		var diff := Vector3(c.r-palette[i].r,c.g-palette[i].g,c.b-palette[i].b).length_squared()
		if diff < d:
			d = diff
			best = i
	return best

func subject(pos: Vector2) -> String:
	# 坐标在中间参考的 48 单位构图上，转换画布尺寸时统一换算。
	if inside(pos,[[12,21],[16,21],[17,23],[17,25],[16,26],[12,26],[11,24]]): return "人物_拉弦手"
	if inside(pos,[[37,24],[40,23],[43,25],[43,28],[42,30],[38,30],[37,27]]): return "人物_握弓手"
	if inside(pos,[[30,0],[32,0],[32,4],[34,7],[37,9],[39,12],[40,17],[41,21],[41,26],[42,30],[41,36],[39,41],[36,45],[32,48],[31,47],[34,42],[36,38],[38,33],[39,27],[38,20],[38,14],[36,11],[33,8],[31,5]]): return "武器_木长弓"
	if inside(pos,[[17,21],[18,17],[20,15],[22,15],[24,17],[24,21],[23,23],[20,23]]): return "人物_面部"
	if inside(pos,[[11,22],[11,18],[15,13],[16,11],[18,9],[21,9],[24,10],[26,12],[28,17],[29,22],[26,23],[23,23]]): return "人物_帽兜"
	if inside(pos,[[0,22],[5,19],[9,20],[13,22],[16,24],[15,28],[10,32],[7,32],[3,28]]): return "人物_拉弓手臂"
	if inside(pos,[[25,26],[30,25],[34,26],[37,24],[42,24],[43,27],[42,30],[39,31],[35,34],[32,36],[29,35],[26,32]]): return "人物_持弓手臂"
	if inside(pos,[[16,25],[24,24],[30,28],[30,34],[27,39],[30,43],[29,48],[11,48],[11,39],[12,34],[11,31]]): return "人物_衣袍"
	if inside(pos,[[10,30],[15,28],[16,32],[12,39],[10,44],[7,48],[0,48],[0,35]]): return "人物_披风"
	return ""

func run() -> void:
	var root := OS.get_environment("CREST_REPO_ROOT").trim_suffix("/")
	var out := root+"/docs/art/crests/hit-and-run-v1/"
	b = load("res://author_pins.gd").new()
	var maps = load("res://author_common.gd").new()
	maps.source = root+"/docs/art/crests/source/"
	var original: Array = maps.read_color_layers()
	var base: Image = original[0].duplicate()
	var rim: Image = original[1].duplicate()
	for y in range(48):
		for x in range(48):
			if base.get_pixel(x,y).a > 0: base.set_pixel(x,y,Color("83b19b"))
			if rim.get_pixel(x,y).a > 0:
				match rim.get_pixel(x,y).to_html(false):
					"c3d3c5": rim.set_pixel(x,y,Color("dbe5bf"))
					"9db5ae": rim.set_pixel(x,y,Color("a1b689"))
					"78938f": rim.set_pixel(x,y,Color("68876a"))
					_: rim.set_pixel(x,y,Color("304b39"))
	for x in range(20,28): rim.set_pixel(x,46,Color("304b39"))
	layers = [["圆盘_森林底色",base],["圆盘_高光阴影",rim]]
	for name in BASES:
		for suffix in ["_底色","_明暗"]:
			var im = b.blank()
			layers.append([name+suffix,im])
			images[name+suffix] = im
	for hex in PALETTE: palette.append(Color(hex))
	var source := Image.load_from_file(out+"reference-pixel.png")
	assert(source != null)
	# 主体略缩入圆盘，保留长弓两端与右侧箭头；边缘森林向外延伸。
	source.resize(40,40,Image.INTERPOLATE_NEAREST)
	for y in range(48):
		for x in range(48):
			if base.get_pixel(x,y).a == 0 or rim.get_pixel(x,y).a > 0: continue
			var sx := clampi(x-4,0,39)
			var sy := clampi(y-4,0,39)
			var pos := Vector2((sx+0.5)*1.2,(sy+0.5)*1.2)
			var index := nearest(source.get_pixel(sx,sy))
			var group := subject(pos)
			# 森林偏灰青，人物偏橄榄绿：结合轮廓与颜色，避免把树干归入帽兜。
			if index in [0,1,2,3,4]:
				group = "背景_近处树干" if index in [3,4] else "背景_远树与雾"
			elif group.is_empty():
				group = "背景_树叶"
				# 森林没有棕色器具或近黑的人物描边，收回轮廓外一像素采样误差。
				if index in [11,12,13,17,21] and pos.x > 29:
					group = "武器_木长弓" if pos.x > 34 or pos.y < 12 or pos.y > 39 else "人物_衣袍"
				elif index in [6,7,8,9,10,11,12,13,17,21] and ((pos.y >= 9 and pos.x > 10 and pos.x < 30) or (pos.y > 19 and pos.x < 39)):
					group = "人物_披风" if pos.x < 13 and pos.y > 30 else "人物_衣袍"
			if group.begins_with("人物_") and index in [11,12,13,17] and group not in ["人物_面部","人物_拉弦手","人物_握弓手"]:
				group = "人物_护腕与皮带"
			if pos.y > 21.6 and pos.y < 24.7 and pos.x > 16.5 and index in [11,14,15,18,19,20]: group = "武器_箭杆羽毛箭头"
			if index in [18,19]:
				var distance_top := Geometry2D.get_closest_point_to_segment(pos,Vector2(30,2),Vector2(16,23)).distance_to(pos)
				var distance_bottom := Geometry2D.get_closest_point_to_segment(pos,Vector2(16,23),Vector2(32,47)).distance_to(pos)
				if minf(distance_top,distance_bottom) < 1.2 and group != "武器_箭杆羽毛箭头": group = "武器_弓弦"
			if pos.x > 13.5 and pos.x < 18.5 and pos.y > 28.0 and pos.y < 32.0 and index in [6,18,19,20]: group = "人物_披风扣"
			# 全图层回读后，明确修正箭线附近的人脸、握弓手和弓弦描边归属。
			var coord := Vector2i(x,y)
			if coord in [Vector2i(20,22),Vector2i(22,22)]: group = "人物_面部"
			if coord in [Vector2i(35,24),Vector2i(37,24),Vector2i(38,24),Vector2i(39,24)]: group = "人物_握弓手"
			if coord in [Vector2i(27,8),Vector2i(27,9)]: group = "武器_弓弦"
			if coord == Vector2i(35,15): group = "武器_木长弓"
			if coord == Vector2i(42,23): group = "武器_箭杆羽毛箭头"
			var base_index: int = BASES[group]
			images[group+"_底色"].set_pixel(x,y,palette[base_index])
			if index != base_index: images[group+"_明暗"].set_pixel(x,y,palette[index])
	# 弓弦与箭杆在缩小时容易断线，用原生像素笔修成连续的单像素线。
	b.im = images["武器_弓弦_底色"]
	b.stroke([[29,6],[17,23],[30,42]],palette[18],1)
	b.im = images["武器_箭杆羽毛箭头_底色"]
	b.stroke([[18,23],[42,23]],palette[19],1)
	b.poly([[41,22],[44,23],[41,25]],palette[18])
	# 全部主体与背景图层避开圆盘边框，含模板底端补齐的八个阴影像素。
	for item in layers:
		if item[0].begins_with("圆盘_"): continue
		for y in range(48):
			for x in range(48):
				if base.get_pixel(x,y).a == 0 or rim.get_pixel(x,y).a > 0: item[1].set_pixel(x,y,Color.TRANSPARENT)
	# 依真实编辑对象合并人物底色与人物明暗，避免把服装交界碎片当成独立部件。
	var person_base = b.blank()
	var person_shade = b.blank()
	for item in layers:
		if item[0].begins_with("人物_"):
			var target: Image = person_base if item[0].ends_with("_底色") else person_shade
			target.blend_rect(item[1],Rect2i(0,0,48,48),Vector2i.ZERO)
	var merged: Array = []
	var added_person := false
	for item in layers:
		if item[0].begins_with("人物_"):
			if not added_person:
				merged.append(["射手_人物_底色",person_base])
				merged.append(["射手_人物_明暗",person_shade])
				added_person = true
		else: merged.append(item)
	layers = merged
	var nonempty: Array = []
	for item in layers:
		if not item[1].is_invisible(): nonempty.append(item)
	layers = nonempty
	var project = b.project_from_layers("游击纹章_绿色帽兜射手与森林_待审",layers)
	assert(OpenSave.save_pxo_file(out+"crest_hit_and_run_color.pxo",false,project))
	var flat = b.blank()
	for item in layers: flat.blend_rect(item[1],Rect2i(0,0,48,48),Vector2i.ZERO)
	assert(flat.save_png(out+"crest_hit_and_run_color.png") == OK)
	flat.resize(576,576,Image.INTERPOLATE_NEAREST)
	assert(flat.save_png(out+"crest_hit_and_run_review.png") == OK)
	print("HIT_AND_RUN_V1_SAVED layers=",layers.size())
