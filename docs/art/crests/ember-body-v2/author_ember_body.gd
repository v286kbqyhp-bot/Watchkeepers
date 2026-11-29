extends RefCounted
## Pixelorama 原生编辑：完整保留 v1 心脏及圆盘，仅增加火山喷发背景。
var b
var layers: Array = []

func layer(name: String) -> Image:
	var im: Image = b.blank()
	layers.append([name,im])
	b.im = im
	return im

func run() -> void:
	var root := OS.get_environment("CREST_REPO_ROOT").trim_suffix("/")
	var out := root+"/docs/art/crests/ember-body-v2/"
	b = load("res://author_pins.gd").new()
	var zip := ZIPReader.new()
	assert(zip.open(root+"/docs/art/crests/ember-body-v1/crest_ember_body_color.pxo") == OK)
	var data = JSON.parse_string(zip.read_file("data.json").get_string_from_utf8())
	var original: Array = []
	for i in range(data.layers.size()):
		var cel = data.frames[0].cels[i]
		var size: Vector2i = str_to_var(cel.image_size)
		var offset: Vector2 = str_to_var("Vector2"+cel.offset)
		var im := Image.create_from_data(size.x,size.y,false,Image.FORMAT_RGBA8,zip.read_file("image_data/frames/1/layer_%d" % (i+1)))
		var canvas: Image = b.blank()
		canvas.blit_rect(im,Rect2i(Vector2i.ZERO,size),Vector2i(offset))
		original.append([data.layers[i].name,canvas])
	zip.close()
	var base: Image
	var rim: Image
	for item in original:
		if item[0] == "圆盘_暗红底色": base = item[1]
		if item[0] == "圆盘_高光阴影": rim = item[1]
	assert(base != null and rim != null)
	layers.append(["圆盘_暗红底色",base])
	layers.append(["圆盘_高光阴影",rim])
	# 烟柱从左后侧火山口升起，形成横向翻卷的烟云。
	layer("背景_喷发烟云_底色")
	b.poly([[7,23],[6,19],[9,16],[7,13],[9,10],[6,9],[8,6],[13,6],[15,3],[23,3],[25,5],[32,4],[35,6],[40,6],[43,10],[41,13],[37,14],[33,12],[28,14],[25,11],[20,12],[18,15],[14,16],[13,20],[14,23]],Color("5c3440"))
	layer("背景_喷发烟云_明暗")
	b.poly([[8,7],[13,7],[16,4],[22,4],[25,7],[31,5],[34,7],[39,7],[42,10],[39,11],[34,9],[30,10],[26,9],[22,7],[17,7],[14,10],[10,10]],Color("86504d"))
	b.poly([[9,13],[13,11],[17,12],[15,15],[12,16],[11,20],[9,21],[8,19],[11,16]],Color("a65338"))
	# 单座火山左侧露出山口与锥体，山脚延伸到圆盘下方。
	layer("背景_火山岩体_底色")
	b.poly([[0,39],[6,28],[8,22],[11,21],[14,23],[18,29],[25,34],[33,37],[39,34],[48,40],[48,48],[0,48]],Color("321e29"))
	layer("背景_火山岩体_明暗")
	b.poly([[1,38],[7,28],[8,23],[10,24],[8,30],[7,35],[5,36],[4,40]],Color("633034"))
	b.poly([[11,23],[14,24],[17,30],[22,34],[18,34],[14,29],[13,26]],Color("7b3932"))
	b.poly([[5,41],[10,36],[12,39],[9,43],[17,42],[20,45],[8,46]],Color("4b2831"))
	b.poly([[36,39],[39,35],[43,38],[46,42],[40,40],[37,44],[33,44]],Color("4b2831"))
	# 熔岩喷柱、抛物线与顺山体流动的熔岩共用独立材质层。
	layer("背景_喷流与熔岩河_底色")
	b.stroke([[9,23],[10,20],[10,16],[9,14]],Color("c34924"),2)
	b.stroke([[10,21],[13,17],[15,16],[17,17]],Color("c34924"),1)
	b.stroke([[9,20],[6,16],[4,16]],Color("c34924"),1)
	b.box(8,22,6,2,Color("c34924"))
	b.stroke([[10,24],[11,27],[9,30],[8,33],[10,36],[8,39],[10,42],[15,44]],Color("c34924"),2)
	layer("背景_喷流与熔岩河_明暗")
	b.stroke([[10,22],[11,20],[11,17]],Color("f88732"),1)
	b.stroke([[8,23],[12,23]],Color("ffc45e"),1)
	b.stroke([[11,25],[11,27],[9,30],[9,33],[11,36]],Color("f88732"),1)
	b.stroke([[9,40],[11,42],[14,44]],Color("f88732"),1)
	layer("背景_喷发飞溅")
	for p in [[5,20],[5,13],[8,11],[14,13],[17,20],[37,18],[40,21],[39,14]]:
		b.box(p[0],p[1],1,1,Color("ed7941"))
	# 裁切只应用于新增背景；圆盘和心脏逐字节保留原件。
	for item in layers:
		if not item[0].begins_with("背景_"): continue
		for y in range(48):
			for x in range(48):
				if base.get_pixel(x,y).a == 0 or rim.get_pixel(x,y).a > 0:
					item[1].set_pixel(x,y,Color.TRANSPARENT)
		if item[0].ends_with("_明暗"):
			var parent_name: String = item[0].replace("_明暗","_底色")
			for parent in layers:
				if parent[0] != parent_name: continue
				for y in range(48):
					for x in range(48):
						if parent[1].get_pixel(x,y).a == 0: item[1].set_pixel(x,y,Color.TRANSPARENT)
	for item in original:
		if not item[0].begins_with("圆盘_"): layers.append(item)
	var project = b.project_from_layers("熔岩纹章_火山喷发背景_待审",layers)
	assert(OpenSave.save_pxo_file(out+"crest_ember_body_color.pxo",false,project))
	var flat: Image = b.blank()
	for item in layers: flat.blend_rect(item[1],Rect2i(0,0,48,48),Vector2i.ZERO)
	assert(flat.save_png(out+"crest_ember_body_color.png") == OK)
	flat.resize(576,576,Image.INTERPOLATE_NEAREST)
	assert(flat.save_png(out+"crest_ember_body_review.png") == OK)
	print("EMBER_BODY_V2_SAVED layers=",layers.size())
