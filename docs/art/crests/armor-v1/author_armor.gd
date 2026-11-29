extends RefCounted
## Pixelorama 原生环境：已选图转为 48px 实色、语义分层的可编辑样稿。
const PALETTE = ["45051c","700a2c","8d1536","0e0f17","262631","3d3d49","585661","79767e","a4a0a5","d5d1d4"]
const BASES = {"背景_暗红斜纹":1,"装甲_内衬与腰侧":4,"装甲_三段腹甲":8,"装甲_胸甲":6,"装甲_双肩甲":6,"装甲_领口":7}
var palette: Array[Color] = []
var images := {}
var layers: Array = []

func nearest(c: Color) -> int:
	var best := 0
	var distance := INF
	for i in range(palette.size()):
		var delta := Vector3(c.r-palette[i].r,c.g-palette[i].g,c.b-palette[i].b).length_squared()
		if delta < distance:
			distance = delta
			best = i
	return best

func inside(pos: Vector2, coords: Array) -> bool:
	var poly := PackedVector2Array()
	for p in coords: poly.append(Vector2(p[0],p[1]))
	return Geometry2D.is_point_in_polygon(pos,poly)

func armor_part(p: Vector2) -> String:
	if inside(p,[[16,6],[20,2],[30,2],[34,6],[35,13],[32,19],[21,15],[16,10]]): return "装甲_领口"
	# 肩甲轮廓的深色单像素也归肩甲，不遗留在内衬层。
	if (p.x < 20 and p.y < 23) or (p.x > 33 and p.y < 23): return "装甲_双肩甲"
	if inside(p,[[20,13],[31,18],[34,13],[38,16],[39,20],[36,25],[32,30],[26,28],[19,24],[16,20]]): return "装甲_胸甲"
	if inside(p,[[20,26],[26,29],[32,30],[35,28],[35,43],[30,45],[25,44],[18,40],[18,34],[17,28]]): return "装甲_三段腹甲"
	return "装甲_内衬与腰侧"

func run() -> void:
	var root := OS.get_environment("CREST_REPO_ROOT").trim_suffix("/")
	var out := root+"/docs/art/crests/armor-v1/"
	var b = load("res://author_pins.gd").new()
	var maps = load("res://author_common.gd").new()
	maps.source = root+"/docs/art/crests/source/"
	var original: Array = maps.read_color_layers()
	var base: Image = original[0].duplicate()
	var rim: Image = original[1].duplicate()
	for y in range(48):
		for x in range(48):
			if base.get_pixel(x,y).a > 0: base.set_pixel(x,y,Color("45051c"))
			if rim.get_pixel(x,y).a > 0:
				match rim.get_pixel(x,y).to_html(false):
					"c3d3c5": rim.set_pixel(x,y,Color("dda0ad"))
					"9db5ae": rim.set_pixel(x,y,Color("ad536a"))
					"78938f": rim.set_pixel(x,y,Color("722b44"))
					_: rim.set_pixel(x,y,Color("310f25"))
	for x in range(20,28): rim.set_pixel(x,46,Color("310f25"))
	layers = [["圆盘_暗红底色",base],["圆盘_高光阴影",rim]]
	for name in BASES:
		for suffix in ["_底色","_明暗"]:
			var im = b.blank()
			layers.append([name+suffix,im])
			images[name+suffix] = im
	for hex in PALETTE: palette.append(Color(hex))
	var source := Image.load_from_file(out+"reference-pixel.png")
	assert(source != null)
	source.resize(40,40,Image.INTERPOLATE_NEAREST)
	for y in range(48):
		for x in range(48):
			if base.get_pixel(x,y).a == 0 or rim.get_pixel(x,y).a > 0: continue
			# 双肩与腹甲完整收进圆盘内，背景延伸至边缘。
			var sx := clampi(x-4,0,39)
			var sy := clampi(y-4,0,39)
			var c := source.get_pixel(sx,sy)
			var index := nearest(c)
			if index == 0: continue
			var pos := Vector2((sx+0.5)*48.0/40.0,(sy+0.5)*48.0/40.0)
			var group := "背景_暗红斜纹" if index < 3 else armor_part(pos)
			var base_index: int = BASES[group]
			images[group+"_底色"].set_pixel(x,y,palette[base_index])
			if index != base_index: images[group+"_明暗"].set_pixel(x,y,palette[index])
	# 未实际使用的明暗层不保留空壳。
	var nonempty: Array = []
	for item in layers:
		if not item[1].is_invisible(): nonempty.append(item)
	layers = nonempty
	var project = b.project_from_layers("重甲纹章_朴素黑银胸甲_待审",layers)
	assert(OpenSave.save_pxo_file(out+"crest_armor_color.pxo",false,project))
	var flat = b.blank()
	for item in layers: flat.blend_rect(item[1],Rect2i(0,0,48,48),Vector2i.ZERO)
	assert(flat.save_png(out+"crest_armor_color.png") == OK)
	flat.resize(576,576,Image.INTERPOLATE_NEAREST)
	assert(flat.save_png(out+"crest_armor_review.png") == OK)
	print("ARMOR_V1_SAVED layers=",layers.size())
