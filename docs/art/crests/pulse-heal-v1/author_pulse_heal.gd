extends RefCounted
## Pixelorama 原生环境：已选图转为 48px 实色、语义分层的可编辑样稿。
const PALETTE = ["003521","00582e","00842d","00b731","24db30","67fa37","bdfb9c","e8ffd0","dff7ed","9be6d1","70c9b0","3d9b83","bdd0d7","819faa","487c8e","f4d269","ffffed","c9ec47"]
const BASES = {"光球_球面":2,"气流_外围弧线":4,"人物_施法者与飘发":8,"法杖_杖身与光芒":9}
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

func subject(pos: Vector2, index: int) -> String:
	# 杖顶白色亮心优先归法杖，不因颜色与人物高光相同而错层。
	if index >= 5 and inside(pos,[[30,10],[35,10],[36,7],[38,10],[44,11],[38,13],[37,15],[34,15],[33,13],[30,13]]): return "法杖_杖身与光芒"
	# 青绿色头发与杖身共用颜色，按杖线位置区分，握杖手保留在人层。
	if index in [8,9,10,11,12,13,14,15,16]:
		var hand := pos.x > 33 and pos.x < 36.5 and pos.y > 18.5 and pos.y < 21.5
		if pos.x > 30 and pos.y > 14 and not hand: return "法杖_杖身与光芒"
		return "人物_施法者与飘发"
	# 球面与球外环流以参考中的球体边界分开，不混入圆盘边缘。
	var ellipse := Vector2((pos.x-24.0)/20.0,(pos.y-22.5)/19.5)
	return "气流_外围弧线" if ellipse.length() > 1.06 else "光球_球面"

func run() -> void:
	var root := OS.get_environment("CREST_REPO_ROOT").trim_suffix("/")
	var out := root+"/docs/art/crests/pulse-heal-v1/"
	var b = load("res://author_pins.gd").new()
	var maps = load("res://author_common.gd").new()
	maps.source = root+"/docs/art/crests/source/"
	var original: Array = maps.read_color_layers()
	var base: Image = original[0].duplicate()
	var rim: Image = original[1].duplicate()
	for y in range(48):
		for x in range(48):
			if base.get_pixel(x,y).a > 0: base.set_pixel(x,y,Color("003521"))
			if rim.get_pixel(x,y).a > 0:
				match rim.get_pixel(x,y).to_html(false):
					"c3d3c5": rim.set_pixel(x,y,Color("c8f5c3"))
					"9db5ae": rim.set_pixel(x,y,Color("6ebc86"))
					"78938f": rim.set_pixel(x,y,Color("357953"))
					_: rim.set_pixel(x,y,Color("183e2e"))
	for x in range(20,28): rim.set_pixel(x,46,Color("183e2e"))
	layers = [["圆盘_墨绿底色",base],["圆盘_高光阴影",rim]]
	for name in BASES:
		for suffix in ["_底色","_明暗"]:
			var im = b.blank()
			layers.append([name+suffix,im])
			images[name+suffix] = im
	for hex in PALETTE: palette.append(Color(hex))
	var source := Image.load_from_file(out+"reference-pixel.png")
	assert(source != null)
	source.resize(42,42,Image.INTERPOLATE_NEAREST)
	for y in range(48):
		for x in range(48):
			if base.get_pixel(x,y).a == 0 or rim.get_pixel(x,y).a > 0: continue
			# 人物、光球与环流收进圆盘；暗绿背景向边缘延伸。
			var sx := clampi(x-3,0,41)
			var sy := clampi(y-3,0,41)
			var c := source.get_pixel(sx,sy)
			var index := nearest(c)
			if index == 0: continue
			var pos := Vector2((sx+0.5)*48.0/42.0,(sy+0.5)*48.0/42.0)
			var group := subject(pos,index)
			var base_index: int = BASES[group]
			images[group+"_底色"].set_pixel(x,y,palette[base_index])
			if index != base_index: images[group+"_明暗"].set_pixel(x,y,palette[index])
	# 在人物原有脸部范围内补出眼睛与嘴，避免最近邻缩小抹掉表情。
	for p in [Vector2i(24,16),Vector2i(26,16),Vector2i(25,17)]:
		if images["人物_施法者与飘发_底色"].get_pixelv(p).a > 0:
			images["人物_施法者与飘发_明暗"].set_pixelv(p,Color("285c63"))
	# 未实际使用的明暗层不保留空壳。
	var nonempty: Array = []
	for item in layers:
		if not item[1].is_invisible(): nonempty.append(item)
	layers = nonempty
	var project = b.project_from_layers("震荡纹章_绿色光球施法者_待审",layers)
	assert(OpenSave.save_pxo_file(out+"crest_pulse_heal_color.pxo",false,project))
	var flat = b.blank()
	for item in layers: flat.blend_rect(item[1],Rect2i(0,0,48,48),Vector2i.ZERO)
	assert(flat.save_png(out+"crest_pulse_heal_color.png") == OK)
	flat.resize(576,576,Image.INTERPOLATE_NEAREST)
	assert(flat.save_png(out+"crest_pulse_heal_review.png") == OK)
	print("PULSE_HEAL_V1_SAVED layers=",layers.size())
