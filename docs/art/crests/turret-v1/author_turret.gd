extends RefCounted
## Pixelorama 原生环境：已选图转为 48px 实色、语义分层的可编辑样稿。
const PALETTE = ["b5eff7","1c1c1c","30353d","41474b","5c5754","514137","705b4e","887264","a38c78","c3bba6","efeada","211914","613e39","89534a","344552","4b6172","698091","8d9597"]
const BASES = {"背景_残墙":14,"人物_衣领":15,"人物_头部与表情":6}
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
	var out := root+"/docs/art/crests/turret-v1/"
	var b = load("res://author_pins.gd").new()
	var maps = load("res://author_common.gd").new()
	maps.source = root+"/docs/art/crests/source/"
	var original: Array = maps.read_color_layers()
	var base: Image = original[0].duplicate()
	var rim: Image = original[1].duplicate()
	for y in range(48):
		for x in range(48):
			if base.get_pixel(x,y).a > 0: base.set_pixel(x,y,Color("b5eff7"))
			if rim.get_pixel(x,y).a > 0:
				match rim.get_pixel(x,y).to_html(false):
					"c3d3c5": rim.set_pixel(x,y,Color("effeff"))
					"9db5ae": rim.set_pixel(x,y,Color("89c8d2"))
					"78938f": rim.set_pixel(x,y,Color("558992"))
					_: rim.set_pixel(x,y,Color("35565e"))
	for x in range(20,28): rim.set_pixel(x,46,Color("35565e"))
	layers = [["圆盘_浅蓝底色",base],["圆盘_高光阴影",rim]]
	for name in BASES:
		for suffix in ["_底色","_明暗"]:
			var im = b.blank()
			layers.append([name+suffix,im])
			images[name+suffix] = im
	for hex in PALETTE: palette.append(Color(hex))
	var source := Image.load_from_file(out+"reference-pixel.png")
	assert(source != null)
	source.resize(44,44,Image.INTERPOLATE_NEAREST)
	for y in range(48):
		for x in range(48):
			if base.get_pixel(x,y).a == 0 or rim.get_pixel(x,y).a > 0: continue
			# 保留参考的大头呐喊表情，浅蓝天空延伸至圆盘内缘。
			var sx := clampi(x-2,0,43)
			var sy := clampi(y-2,0,43)
			var c := source.get_pixel(sx,sy)
			var index := nearest(c)
			if index == 0: continue
			var pos := Vector2((sx+0.5)*48.0/44.0,(sy+0.5)*48.0/44.0)
			var group := "人物_头部与表情"
			# 蓝灰衣领与左侧残墙共用颜色，按真实构图分开归层。
			if index in [14,15,16,17]:
				group = "人物_衣领" if pos.y > 43.0 or (pos.x > 37.0 and pos.y > 33.0) else "背景_残墙"
			elif index in [1,2,3] and pos.x < 12 and pos.y > 27:
				group = "人物_衣领" if pos.y > 44 else "背景_残墙"
			# 残墙中偏暖的灰色碎块也属于背景，不随肤色误归头部。
			if pos.y > 26 and pos.x < 10.5+(pos.y-26)*0.28:
				group = "人物_衣领" if pos.y > 43 else "背景_残墙"
			var base_index: int = BASES[group]
			images[group+"_底色"].set_pixel(x,y,palette[base_index])
			if index != base_index: images[group+"_明暗"].set_pixel(x,y,palette[index])
	var project = b.project_from_layers("重炮纹章_烟灰呐喊肖像_待审",layers)
	assert(OpenSave.save_pxo_file(out+"crest_turret_color.pxo",false,project))
	var flat = b.blank()
	for item in layers: flat.blend_rect(item[1],Rect2i(0,0,48,48),Vector2i.ZERO)
	assert(flat.save_png(out+"crest_turret_color.png") == OK)
	flat.resize(576,576,Image.INTERPOLATE_NEAREST)
	assert(flat.save_png(out+"crest_turret_review.png") == OK)
	print("TURRET_V1_SAVED layers=",layers.size())
