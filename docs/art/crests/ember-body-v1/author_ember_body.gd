extends RefCounted
## Pixelorama 原生环境：已选图转为 48px 实色、语义分层的可编辑样稿。
const PALETTE = ["350515","180c14","34222e","503b4b","6c5261","987b8b","6e191c","a62b16","d53e09","ff6507","ff9b0b","ffcf25","fff278"]
const BASES = {"心室_岩壳":3,"血管_主动脉与管口岩壳":3,"熔岩_裂缝与管口":9}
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

func heart_part(p: Vector2, index: int) -> String:
	if index >= 7: return "熔岩_裂缝与管口"
	# 依参考的血管与心室交界划分，保留主动脉拱洞与各管口。
	if p.y < 18 or (p.x > 23 and p.y < 22) or (p.x > 34 and p.y < 26): return "血管_主动脉与管口岩壳"
	return "心室_岩壳"

func run() -> void:
	var root := OS.get_environment("CREST_REPO_ROOT").trim_suffix("/")
	var out := root+"/docs/art/crests/ember-body-v1/"
	var b = load("res://author_pins.gd").new()
	var maps = load("res://author_common.gd").new()
	maps.source = root+"/docs/art/crests/source/"
	var original: Array = maps.read_color_layers()
	var base: Image = original[0].duplicate()
	var rim: Image = original[1].duplicate()
	for y in range(48):
		for x in range(48):
			if base.get_pixel(x,y).a > 0: base.set_pixel(x,y,Color("350515"))
			if rim.get_pixel(x,y).a > 0:
				match rim.get_pixel(x,y).to_html(false):
					"c3d3c5": rim.set_pixel(x,y,Color("e7a385"))
					"9db5ae": rim.set_pixel(x,y,Color("aa5b47"))
					"78938f": rim.set_pixel(x,y,Color("6e302e"))
					_: rim.set_pixel(x,y,Color("30131d"))
	for x in range(20,28): rim.set_pixel(x,46,Color("30131d"))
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
			# 主动脉与心尖完整收进圆盘，暗红背景延伸至边缘。
			var sx := clampi(x-4,0,39)
			var sy := clampi(y-4,0,39)
			var c := source.get_pixel(sx,sy)
			var index := nearest(c)
			if index == 0: continue
			var pos := Vector2((sx+0.5)*48.0/40.0,(sy+0.5)*48.0/40.0)
			var group := heart_part(pos,index)
			var base_index: int = BASES[group]
			images[group+"_底色"].set_pixel(x,y,palette[base_index])
			if index != base_index: images[group+"_明暗"].set_pixel(x,y,palette[index])
	# 未实际使用的明暗层不保留空壳。
	var nonempty: Array = []
	for item in layers:
		if not item[1].is_invisible(): nonempty.append(item)
	layers = nonempty
	var project = b.project_from_layers("熔岩纹章_岩壳心脏_待审",layers)
	assert(OpenSave.save_pxo_file(out+"crest_ember_body_color.pxo",false,project))
	var flat = b.blank()
	for item in layers: flat.blend_rect(item[1],Rect2i(0,0,48,48),Vector2i.ZERO)
	assert(flat.save_png(out+"crest_ember_body_color.png") == OK)
	flat.resize(576,576,Image.INTERPOLATE_NEAREST)
	assert(flat.save_png(out+"crest_ember_body_review.png") == OK)
	print("EMBER_BODY_V1_SAVED layers=",layers.size())
