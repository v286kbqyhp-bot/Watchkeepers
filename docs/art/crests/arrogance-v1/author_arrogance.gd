extends RefCounted
## Pixelorama 原生制作。太阳采用已选透明原稿；背景取自已选火烧云图。
const GOLD = ["471e05","955707","c0810a","f5ad0c","ffcb3e","ffe584"]
const SKY = ["8c9cd1","a5a1ce","bda1bd","e7a9ac","ffb782"]
const CLOUD = ["96859f","b38b9f","d59ba6","f7a191","ffb572","ffe080"]
var layers: Array = []
var images := {}
var b

func nearest(c: Color, values: Array) -> Color:
	var result := Color(values[0])
	var distance := INF
	for hex in values:
		var v := Color(hex)
		var delta := Vector3(c.r-v.r,c.g-v.g,c.b-v.b).length_squared()
		if delta < distance:
			distance = delta
			result = v
	return result

func add_pair(name: String) -> void:
	for suffix in ["_底色","_明暗"]:
		var im: Image = b.blank()
		images[name+suffix] = im
		layers.append([name+suffix,im])

func paint_pair(name: String, x: int, y: int, base: Color, color: Color) -> void:
	images[name+"_底色"].set_pixel(x,y,base)
	if color != base: images[name+"_明暗"].set_pixel(x,y,color)

func run() -> void:
	var root := OS.get_environment("CREST_REPO_ROOT").trim_suffix("/")
	var out := root+"/docs/art/crests/arrogance-v1/"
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
			if base.get_pixel(x,y).a > 0: base.set_pixel(x,y,Color("8c9cd1"))
			if rim.get_pixel(x,y).a > 0:
				match rim.get_pixel(x,y).to_html(false):
					"c3d3c5": rim.set_pixel(x,y,Color("ffe5a5"))
					"9db5ae": rim.set_pixel(x,y,Color("e5a46e"))
					"78938f": rim.set_pixel(x,y,Color("a5686c"))
					_: rim.set_pixel(x,y,Color("694c68"))
	for x in range(20,28): rim.set_pixel(x,46,Color("694c68"))
	layers = [["圆盘_晚霞底色",base],["圆盘_高光阴影",rim]]
	add_pair("背景_夕照天空")
	add_pair("背景_火烧云")
	add_pair("太阳_直尖与波浪光芒")
	add_pair("太阳_人面")
	var sun := Image.load_from_file(out+"reference-sun.png")
	sun.resize(42,39,Image.INTERPOLATE_NEAREST)
	var sun_canvas: Image = b.blank()
	sun_canvas.blit_rect(sun,Rect2i(0,0,42,39),Vector2i(3,4))
	var ref := Image.load_from_file(out+"reference-approved.png")
	ref.resize(44,44,Image.INTERPOLATE_NEAREST)
	# 从参考的无遮挡位置取天空和云色；不让合成参考里的旧太阳残留到背景层。
	var valid: Array[Vector2i] = []
	for y in range(48):
		for x in range(48):
			var occupied := false
			for dy in range(-1,2):
				for dx in range(-1,2):
					if sun_canvas.get_pixel(clampi(x+dx,0,47),clampi(y+dy,0,47)).a > 0.5: occupied = true
			var c := ref.get_pixel(clampi(x-2,0,43),clampi(y-2,0,43))
			if not occupied and c.b > 0.36: valid.append(Vector2i(x,y))
	assert(valid.size() > 0)
	for y in range(48):
		for x in range(48):
			if base.get_pixel(x,y).a == 0 or rim.get_pixel(x,y).a > 0: continue
			var pos := Vector2i(x,y)
			var selected := pos
			if not valid.has(pos):
				var distance := INF
				for p in valid:
					var d := float((p.x-x)*(p.x-x)+4*(p.y-y)*(p.y-y))
					if d < distance:
						distance = d
						selected = p
			var c := ref.get_pixel(clampi(selected.x-2,0,43),clampi(selected.y-2,0,43))
			# 灰紫云影与橙桃色受光云团，和露出的蓝紫天空分离。
			var is_sky := c.b > c.r*1.08 or (y > 30 and c.r > 0.88 and c.g > 0.66 and c.b < 0.64)
			# 天空只保留夕照色带，云的亮边和暗部不能重复混入天空层。
			var sky_index := clampi(int(float(y-15)/7.0),0,SKY.size()-1)
			paint_pair("背景_夕照天空",x,y,Color("8c9cd1"),Color(SKY[sky_index]))
			if not is_sky: paint_pair("背景_火烧云",x,y,Color("d59ba6"),nearest(c,CLOUD))
			var gold := sun_canvas.get_pixel(x,y)
			if gold.a < 0.5: continue
			var face := Vector2((x-24.3)/9.7,(y-24.1)/9.5).length_squared() <= 1.0
			var name := "太阳_人面" if face else "太阳_直尖与波浪光芒"
			paint_pair(name,x,y,Color("f5ad0c"),nearest(gold,GOLD))
	var nonempty: Array = []
	for item in layers:
		if not item[1].is_invisible(): nonempty.append(item)
	layers = nonempty
	var project = b.project_from_layers("狂傲纹章_人面太阳与火烧云_待审",layers)
	assert(OpenSave.save_pxo_file(out+"crest_arrogance_color.pxo",false,project))
	var flat: Image = b.blank()
	for item in layers: flat.blend_rect(item[1],Rect2i(0,0,48,48),Vector2i.ZERO)
	assert(flat.save_png(out+"crest_arrogance_color.png") == OK)
	flat.resize(576,576,Image.INTERPOLATE_NEAREST)
	assert(flat.save_png(out+"crest_arrogance_review.png") == OK)
	print("ARROGANCE_V1_SAVED layers=",layers.size())
