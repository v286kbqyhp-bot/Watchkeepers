extends RefCounted
## Pixelorama 原生环境：已选图转为 48px 实色、语义分层的可编辑样稿。
const PALETTE = ["123b76","075998","008fc9","06b5eb","76deef","b2f1f8","effeff","21130f","492519","704020","985024","bb6a30","e99950","ffe1a0","a87747","c79c68","edcc98","fff0c9","765044","422e29"]
const BASES = {"背景_速度斜纹":2,"尾气_卷云与气流":5,"皮靴_鞋面靴筒绑带":10}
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

func run() -> void:
	var root := OS.get_environment("CREST_REPO_ROOT").trim_suffix("/")
	var out := root+"/docs/art/crests/phantom-v1/"
	var b = load("res://author_pins.gd").new()
	var maps = load("res://author_common.gd").new()
	maps.source = root+"/docs/art/crests/source/"
	var original: Array = maps.read_color_layers()
	var base: Image = original[0].duplicate()
	var rim: Image = original[1].duplicate()
	for y in range(48):
		for x in range(48):
			if base.get_pixel(x,y).a > 0: base.set_pixel(x,y,Color("123b76"))
			if rim.get_pixel(x,y).a > 0:
				match rim.get_pixel(x,y).to_html(false):
					"c3d3c5": rim.set_pixel(x,y,Color("b2f1f8"))
					"9db5ae": rim.set_pixel(x,y,Color("449ac3"))
					"78938f": rim.set_pixel(x,y,Color("225e98"))
					_: rim.set_pixel(x,y,Color("142c50"))
	for x in range(20,28): rim.set_pixel(x,46,Color("142c50"))
	layers = [["圆盘_深蓝底色",base],["圆盘_高光阴影",rim]]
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
			# 蓝色背景可以延伸；靴子与尾气均采用参考原有构图。
			var sx := clampi(x-4,0,39)
			var sy := clampi(y-4,0,39)
			var c := source.get_pixel(sx,sy)
			var index := nearest(c)
			if index == 0: continue
			var group := "背景_速度斜纹"
			if index >= 7: group = "皮靴_鞋面靴筒绑带"
			elif index >= 4: group = "尾气_卷云与气流"
			# 尾气的青蓝暗边也属于尾气，不能因与速度线同色而错分。
			elif index in [2,3]:
				var trail := PackedVector2Array([Vector2(29,9),Vector2(40,9),Vector2(40,29),Vector2(13,37),Vector2(1,37),Vector2(1,32),Vector2(23,25),Vector2(29,17)])
				if Geometry2D.is_point_in_polygon(Vector2(sx+0.5,sy+0.5),trail): group = "尾气_卷云与气流"
			var base_index: int = BASES[group]
			images[group+"_底色"].set_pixel(x,y,palette[base_index])
			if index != base_index: images[group+"_明暗"].set_pixel(x,y,palette[index])
	var project = b.project_from_layers("疾影纹章_棕色皮靴与尾气_待审",layers)
	assert(OpenSave.save_pxo_file(out+"crest_phantom_color.pxo",false,project))
	var flat = b.blank()
	for item in layers: flat.blend_rect(item[1],Rect2i(0,0,48,48),Vector2i.ZERO)
	assert(flat.save_png(out+"crest_phantom_color.png") == OK)
	flat.resize(576,576,Image.INTERPOLATE_NEAREST)
	assert(flat.save_png(out+"crest_phantom_review.png") == OK)
	print("PHANTOM_V1_SAVED layers=",layers.size())
