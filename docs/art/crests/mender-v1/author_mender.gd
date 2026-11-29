extends RefCounted
## 已选修女与彩窗参考在 Pixelorama 原生环境的实色分层样稿。
const COLORS = ["7c746e","57514d","c1b199","948675","5b86a3","4e8989","95bfb1","3e4447","18151a","2b2730","494451","5c5563","ffedce","bba58b","90755a","ffbb8f","e99b71","b96d49","512c19"]
const BASES = {"背景_石窗框":2,"背景_蓝绿彩玻璃":5,"背景_窗格铅条":7,"修服_黑色头纱与长袍":10,"修服_米白头巾与袖口":12,"人物_闭眼面容":15,"人物_合十双手":15}
var layers: Array = []
var images := {}
var palette: Array[Color] = []
var b

func nearest(c: Color) -> int:
	var best := 0
	var distance := INF
	for i in range(palette.size()):
		var v := palette[i]
		var d := Vector3(c.r-v.r,c.g-v.g,c.b-v.b).length_squared()
		if d < distance:
			distance = d
			best = i
	return best

func inside(p: Vector2, coords: Array) -> bool:
	var points := PackedVector2Array()
	for c in coords: points.append(Vector2(c[0],c[1]))
	return Geometry2D.is_point_in_polygon(p,points)

func part(p: Vector2, index: int) -> String:
	if index in [4,5,6]: return "背景_蓝绿彩玻璃"
	var in_nun := inside(p,[[21,8],[27,8],[31,11],[33,18],[35,23],[36,28],[39,34],[40,37],[41,41],[39,44],[35,46],[12,46],[9,44],[7,41],[8,36],[11,30],[13,25],[14,20],[15,14],[18,10]])
	# 深紫黑修服的轮廓不因粗定位边界而漏到石框层。
	if index in [8,9,10,11] and p.y >= 8: in_nun = true
	if not in_nun:
		var inner_window := inside(p,[[24,2.7],[32,8],[39.5,18],[39.5,44],[8.3,44],[8.3,18],[16,8]])
		return "背景_窗格铅条" if index in [1,7] and inner_window else "背景_石窗框"
	if index in [12,13,14,2,3]: return "修服_米白头巾与袖口"
	if index in [15,16,17,18]:
		return "人物_闭眼面容" if p.y < 28 else "人物_合十双手"
	# 面部眼线和手部外轮廓随对应部位，不混到衣服。
	if inside(p,[[19,18],[28,18],[29,21],[28,24],[24,27],[20,24],[18.8,20.5]]): return "人物_闭眼面容"
	if inside(p,[[24,28],[26,31],[27,35],[27,38],[26,40],[24,37],[22,40],[21,38],[21,34],[22,31]]): return "人物_合十双手"
	return "修服_黑色头纱与长袍"

func run() -> void:
	var root := OS.get_environment("CREST_REPO_ROOT").trim_suffix("/")
	var out := root+"/docs/art/crests/mender-v1/"
	b = load("res://author_pins.gd").new()
	var zip := ZIPReader.new()
	assert(zip.open(root+"/docs/art/crests/source/crest_common_color.pxo") == OK)
	var data = JSON.parse_string(zip.read_file("data.json").get_string_from_utf8())
	var base: Image
	var rim: Image
	for i in range(data.layers.size()):
		var name: String = data.layers[i].name
		# 普通源文件的实际图层语义由保存名称定位。
		if name not in ["底盘_单一底色","圆盘边缘_高光阴影"]: continue
		var cel = data.frames[0].cels[i]
		var size: Vector2i = str_to_var(cel.image_size)
		var offset: Vector2 = str_to_var("Vector2"+cel.offset)
		var im := Image.create_from_data(size.x,size.y,false,Image.FORMAT_RGBA8,zip.read_file("image_data/frames/1/layer_%d" % (i+1)))
		var canvas: Image = b.blank()
		canvas.blit_rect(im,Rect2i(Vector2i.ZERO,size),Vector2i(offset))
		if name == "圆盘边缘_高光阴影": rim = canvas
		elif name == "底盘_单一底色": base = canvas
	zip.close()
	assert(base != null and rim != null)
	for y in range(48):
		for x in range(48):
			if base.get_pixel(x,y).a > 0: base.set_pixel(x,y,Color("7c746e"))
			if rim.get_pixel(x,y).a > 0:
				match rim.get_pixel(x,y).to_html(false):
					"c3d3c5": rim.set_pixel(x,y,Color("e9e6d0"))
					"9db5ae": rim.set_pixel(x,y,Color("b6b6a1"))
					"78938f": rim.set_pixel(x,y,Color("838c85"))
					_: rim.set_pixel(x,y,Color("48545b"))
	for x in range(20,28): rim.set_pixel(x,46,Color("48545b"))
	layers = [["圆盘_教堂石墙底色",base],["圆盘_高光阴影",rim]]
	for name in BASES:
		for suffix in ["_底色","_明暗"]:
			var im: Image = b.blank()
			layers.append([name+suffix,im])
			images[name+suffix] = im
	for hex in COLORS: palette.append(Color(hex))
	var source := Image.load_from_file(out+"reference-approved.png")
	source.resize(42,42,Image.INTERPOLATE_NEAREST)
	for y in range(48):
		for x in range(48):
			if base.get_pixel(x,y).a == 0 or rim.get_pixel(x,y).a > 0: continue
			var sx := clampi(x-3,0,41)
			var sy := clampi(y-3,0,41)
			var index := nearest(source.get_pixel(sx,sy))
			if index == 0: continue
			var pos := Vector2((sx+0.5)*48.0/42.0,(sy+0.5)*48.0/42.0)
			var group := part(pos,index)
			# 窗框底部两侧与浅色袖口同色，仍归石窗框。
			if Vector2i(x,y) in [Vector2i(9,37),Vector2i(38,37)]: group = "背景_石窗框"
			# 窗格横条与黑修服相近，按参考可见窗格位置归层。
			if index in [1,7,8,9] and ((y == 19 and (x < 15 or x > 33)) or (y == 27 and (x < 13 or x > 34))): group = "背景_窗格铅条"
			var base_index: int = BASES[group]
			images[group+"_底色"].set_pixel(x,y,palette[base_index])
			if index != base_index: images[group+"_明暗"].set_pixel(x,y,palette[index])
	var nonempty: Array = []
	for item in layers:
		if not item[1].is_invisible(): nonempty.append(item)
	layers = nonempty
	var project = b.project_from_layers("抚慰纹章_祈祷修女与蓝绿彩窗_待审",layers)
	assert(OpenSave.save_pxo_file(out+"crest_mender_color.pxo",false,project))
	var flat: Image = b.blank()
	for item in layers: flat.blend_rect(item[1],Rect2i(0,0,48,48),Vector2i.ZERO)
	assert(flat.save_png(out+"crest_mender_color.png") == OK)
	flat.resize(576,576,Image.INTERPOLATE_NEAREST)
	assert(flat.save_png(out+"crest_mender_review.png") == OK)
	print("MENDER_V1_SAVED layers=",layers.size())
