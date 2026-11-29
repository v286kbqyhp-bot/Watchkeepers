extends RefCounted
## 作者已确认黑底白牙、口中积血和下方不对称溢血；原生 Pixelorama 分层实色样稿。
const COLORS = ["000000","f5eddf","d4d0c8","a4a4a4","76000b","ac0017","d30021","ff1334"]
const BASES = {"牙齿_上排与长獠牙":1,"牙齿_下排":1,"血液_口内积血与不对称溢血":5}
var layers: Array = []
var images := {}
var palette: Array[Color] = []
var b

func nearest(c: Color) -> int:
	var best := 0
	var distance := INF
	for i in range(palette.size()):
		var is_blood := c.r > 0.12 and c.g < c.r * 0.5
		if (i >= 4) != is_blood: continue
		var v := palette[i]
		var d := Vector3(c.r-v.r,c.g-v.g,c.b-v.b).length_squared()
		if d < distance:
			distance = d
			best = i
	return best

func part(p: Vector2, index: int) -> String:
	if index >= 4: return "血液_口内积血与不对称溢血"
	return "牙齿_上排与长獠牙" if p.y < 21.5 else "牙齿_下排"

func run() -> void:
	var root := OS.get_environment("CREST_REPO_ROOT").trim_suffix("/")
	var out := root+"/docs/art/crests/bloodlust-v1/"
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
			if base.get_pixel(x,y).a > 0: base.set_pixel(x,y,Color("000000"))
			if rim.get_pixel(x,y).a > 0:
				match rim.get_pixel(x,y).to_html(false):
					"c3d3c5": rim.set_pixel(x,y,Color("494949"))
					"9db5ae": rim.set_pixel(x,y,Color("303030"))
					"78938f": rim.set_pixel(x,y,Color("1c1c1c"))
					_: rim.set_pixel(x,y,Color("0b0b0b"))
	for x in range(20,28): rim.set_pixel(x,46,Color("0b0b0b"))
	layers = [["圆盘_纯黑底色",base],["圆盘_高光阴影",rim]]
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
			var base_index: int = BASES[group]
			images[group+"_底色"].set_pixel(x,y,palette[base_index])
			if index != base_index: images[group+"_明暗"].set_pixel(x,y,palette[index])
	# 作者要求嘴巴整体累计下移三像素，所有主体层同步，圆盘不动。
	for name in images:
		var shifted: Image = b.blank()
		shifted.blit_rect(images[name],Rect2i(0,0,48,45),Vector2i(0,3))
		for y in range(48):
			for x in range(48):
				if base.get_pixel(x,y).a == 0 or rim.get_pixel(x,y).a > 0:
					shifted.set_pixel(x,y,Color.TRANSPARENT)
		images[name].copy_from(shifted)
	var nonempty: Array = []
	for item in layers:
		if not item[1].is_invisible(): nonempty.append(item)
	layers = nonempty
	var project = b.project_from_layers("嗜血纹章_纯黑底白牙与下方溢血_待审",layers)
	assert(OpenSave.save_pxo_file(out+"crest_bloodlust_color.pxo",false,project))
	var flat: Image = b.blank()
	for item in layers: flat.blend_rect(item[1],Rect2i(0,0,48,48),Vector2i.ZERO)
	assert(flat.save_png(out+"crest_bloodlust_color.png") == OK)
	flat.resize(576,576,Image.INTERPOLATE_NEAREST)
	assert(flat.save_png(out+"crest_bloodlust_review.png") == OK)
	print("BLOODLUST_V1_SAVED layers=",layers.size())
