extends RefCounted
## 在 Pixelorama 原生环境制作；依据作者选定的正面骑枪冲锋参考。
var b
var layers: Array = []
const INK = Color("293b4d")
const STEEL = Color("a8becb")
const LIGHT = Color("f2f2df")
const SHADE = Color("617d93")

func layer(name: String) -> void:
	b.im = b.blank()
	layers.append([name,b.im])

func p(points: Array, color: Color) -> void:
	b.poly(points,color)

func box(x: int,y: int,w: int,h: int,color: Color) -> void:
	b.box(x,y,w,h,color)

func run() -> void:
	var root := OS.get_environment("CREST_REPO_ROOT").trim_suffix("/")
	var out := root + "/docs/art/crests/vanguard-v3/"
	b = load("res://author_pins.gd").new()
	var maps = load("res://author_common.gd").new()
	maps.source = root + "/docs/art/crests/source/"
	var original: Array = maps.read_color_layers()
	var base: Image = original[0].duplicate()
	var rim: Image = original[1].duplicate()
	for y in range(48):
		for x in range(48):
			if base.get_pixel(x,y).a > 0: base.set_pixel(x,y,Color("578cb7"))
			if rim.get_pixel(x,y).a > 0:
				match rim.get_pixel(x,y).to_html(false):
					"c3d3c5": rim.set_pixel(x,y,Color("dce9e6"))
					"9db5ae": rim.set_pixel(x,y,Color("adc9d2"))
					"78938f": rim.set_pixel(x,y,Color("64859e"))
					_: rim.set_pixel(x,y,Color("354f69"))
	for x in range(20,28): rim.set_pixel(x,46,Color("354f69"))
	layers = [["圆盘_蓝天底色",base],["圆盘_高光阴影",rim]]
	layer("背景_鱼眼弧形白云")
	p([[3,21],[6,15],[10,10],[16,7],[23,6],[31,7],[36,10],[41,16],[44,24],[41,20],[38,15],[34,12],[29,10],[22,9],[16,10],[11,13],[8,17],[6,22]],Color("b9d6df"))
	p([[6,16],[9,12],[13,9],[18,7],[21,7],[17,9],[13,11],[10,14]],LIGHT)
	p([[33,9],[37,12],[40,17],[38,16],[35,13],[32,12]],LIGHT)
	layer("背景_弧形地面")
	p([[2,32],[8,28],[16,26],[25,25],[35,27],[43,32],[46,39],[40,45],[10,46],[3,39]],Color("918c75"))
	p([[3,35],[10,31],[18,29],[28,29],[38,32],[44,37],[38,45],[12,45],[6,40]],Color("c7b58d"))
	layer("骑士_披风与红缨底色")
	p([[24,16],[19,13],[13,12],[9,13],[5,16],[9,16],[6,20],[13,18],[10,23],[16,21],[14,27],[23,23],[28,19]],Color("923b4b"))
	p([[24,9],[26,7],[24,4],[20,3],[16,4],[12,6],[16,7],[21,5],[23,6],[23,9]],Color("923b4b"))
	layer("骑士_披风与红缨明暗")
	p([[7,16],[13,14],[18,14],[22,17],[17,16],[11,17]],Color("de6b5d"))
	p([[10,20],[16,17],[21,19],[17,20],[16,24],[22,22],[23,23],[14,27],[16,21]],Color("582c41"))
	p([[15,5],[19,4],[23,4],[24,6],[21,5],[18,5]],Color("de6b5d"))
	layer("战马_躯干与奔跑前腿")
	p([[25,25],[35,24],[40,29],[40,35],[37,38],[36,42],[32,45],[28,43],[28,40],[30,36],[27,33],[25,37],[21,40],[18,39],[19,36],[23,33],[22,29]],INK)
	p([[28,27],[34,26],[38,30],[38,34],[35,37],[34,40],[31,43],[29,42],[30,39],[33,35],[29,32],[25,34],[23,37],[20,38],[20,36],[24,32]],Color("d8ded6"))
	layer("战马_躯干前腿明暗")
	p([[34,32],[37,32],[36,36],[33,40],[30,41],[32,37]],LIGHT)
	p([[26,29],[29,30],[26,33],[25,35],[22,37],[20,37],[24,33]],Color("96acb5"))
	box(29,42,3,2,INK)
	box(19,37,3,2,INK)
	layer("骑士_胸甲双臂与骑乘腿")
	p([[20,15],[27,15],[32,17],[36,21],[35,24],[32,24],[30,21],[29,27],[26,30],[26,34],[22,37],[19,36],[20,32],[22,29],[19,27],[15,23],[14,20],[16,17]],INK)
	p([[19,16],[22,17],[22,20],[20,23],[17,23],[15,21],[16,18]],STEEL)
	p([[27,17],[30,17],[33,19],[35,22],[33,23],[30,20],[28,20]],STEEL)
	p([[22,18],[27,18],[29,20],[28,26],[25,29],[22,27],[22,23],[20,21]],Color("923b4b"))
	p([[23,28],[26,29],[25,33],[22,35],[20,35],[22,32]],STEEL)
	layer("骑士_盔甲高光暗部")
	p([[17,18],[19,17],[21,18],[19,19],[16,20]],LIGHT)
	b.stroke([[16,21],[18,22],[20,21]],SHADE,1)
	b.stroke([[29,18],[31,19],[33,21]],LIGHT,1)
	b.stroke([[23,29],[24,30],[22,33]],LIGHT,1)
	box(22,34,2,1,SHADE)
	box(24,21,2,4,Color("d5b67e"))
	box(23,22,4,1,Color("d5b67e"))
	layer("骑士_头盔与面甲")
	p([[23,7],[27,7],[29,9],[30,13],[29,16],[26,19],[23,18],[20,15],[20,11],[21,9]],INK)
	p([[23,8],[26,8],[28,10],[29,13],[26,14],[22,13],[21,11]],STEEL)
	p([[22,14],[25,15],[28,14],[28,16],[26,18],[23,17]],STEEL)
	layer("骑士_头盔高光与眼缝")
	p([[23,9],[25,8],[26,8],[26,12],[24,13],[22,12]],LIGHT)
	box(21,13,3,1,INK)
	box(26,13,3,1,INK)
	box(24,13,1,4,LIGHT)
	box(27,15,1,2,SHADE)
	box(22,15,1,1,SHADE)
	layer("战马_飞扬白鬃")
	p([[31,22],[29,19],[27,20],[28,23],[26,23],[27,27],[25,28],[28,32],[31,30],[34,25],[35,21]],INK)
	p([[31,23],[29,21],[30,25],[28,24],[29,28],[27,28],[29,30],[32,27]],LIGHT)
	layer("战马_正面耳朵与白马头")
	p([[29,24],[28,19],[29,18],[32,22],[34,22],[36,18],[37,19],[37,24],[39,27],[38,30],[37,33],[37,36],[35,38],[31,38],[29,36],[29,33],[27,29],[27,26]],INK)
	p([[29,20],[31,23],[30,24]],Color("c5cfc9"))
	p([[36,20],[36,24],[34,24]],LIGHT)
	p([[30,24],[35,24],[37,26],[37,29],[35,33],[36,35],[34,37],[31,36],[30,33],[29,30],[28,27]],Color("d8ded6"))
	layer("战马_马脸高光与暗部")
	p([[32,24],[34,24],[35,27],[34,30],[35,33],[33,35],[32,32],[31,29]],LIGHT)
	p([[28,27],[30,29],[31,33],[31,35],[34,36],[34,37],[31,36],[30,33],[29,30]],Color("96acb5"))
	box(31,34,4,2,Color("b5bcb5"))
	layer("战马_眼睛鼻孔与缰绳")
	box(29,28,1,1,INK)
	box(35,28,1,1,INK)
	box(31,34,1,1,INK)
	box(34,34,1,1,INK)
	b.stroke([[29,31],[31,32],[35,32],[37,30]],Color("75584c"),1)
	b.stroke([[36,30],[39,28],[35,23]],Color("75584c"),1)
	layer("骑枪_后柄与握柄")
	p([[19,19],[21,19],[22,26],[19,26]],INK)
	box(20,20,1,5,Color("ab896e"))
	layer("骑士_握住手柄的手甲")
	p([[17,22],[20,22],[22,23],[22,25],[19,26],[17,25]],INK)
	p([[18,23],[20,23],[21,24],[20,25],[18,24]],STEEL)
	box(18,23,2,1,LIGHT)
	layer("骑枪_杯形护手")
	p([[18,25],[22,25],[24,27],[24,29],[22,30],[18,30],[16,28],[16,27]],INK)
	p([[18,26],[22,26],[23,27],[23,28],[21,29],[18,29],[17,28],[17,27]],STEEL)
	b.stroke([[18,26],[21,26],[22,27]],LIGHT,1)
	layer("骑枪_迎面银白长锥枪身")
	# 同一竖向轴线：柄 x20、护手中心 x20、近处尖端 x20。
	# 保留纵深缩短；枪尖在骑士近前，禁止恢复指向左下角的侧向长枪。
	p([[17,28],[23,28],[23,31],[22,37],[21,41],[20,44],[19,41],[18,37],[17,31]],INK)
	p([[18,28],[22,28],[22,32],[21,39],[20,42],[19,38],[18,32]],STEEL)
	layer("骑枪_锥面高光与暗部")
	p([[18,29],[20,28],[20,40],[19,37],[18,32]],LIGHT)
	p([[21,29],[22,29],[22,32],[21,39],[20,42],[20,39]],SHADE)
	box(20,41,1,1,LIGHT)
	# 主体明暗仅覆盖各自实体，不在透明区遗留描画像素。
	var shade_pairs := {
		"骑士_披风与红缨明暗":"骑士_披风与红缨底色",
		"战马_躯干前腿明暗":"战马_躯干与奔跑前腿",
		"骑士_盔甲高光暗部":"骑士_胸甲双臂与骑乘腿",
		"骑士_头盔高光与眼缝":"骑士_头盔与面甲",
		"战马_马脸高光与暗部":"战马_正面耳朵与白马头",
		"骑枪_锥面高光与暗部":"骑枪_迎面银白长锥枪身"
	}
	var by_name := {}
	for item in layers: by_name[item[0]] = item[1]
	for shade_name in shade_pairs:
		for y in range(48):
			for x in range(48):
				if by_name[shade_pairs[shade_name]].get_pixel(x,y).a == 0:
					by_name[shade_name].set_pixel(x,y,Color.TRANSPARENT)
	# 按语义定位边框并约束所有非圆盘图层；底端补齐像素只属于阴影层。
	var rim_index := -1
	for i in range(layers.size()):
		if layers[i][0] == "圆盘_高光阴影": rim_index = i
	assert(rim_index >= 0)
	for i in range(1,layers.size()):
		if i == rim_index: continue
		for y in range(48):
			for x in range(48):
				if base.get_pixel(x,y).a == 0 or layers[rim_index][1].get_pixel(x,y).a > 0:
					layers[i][1].set_pixel(x,y,Color.TRANSPARENT)
	var project = b.project_from_layers("先锋纹章_正面骑枪冲锋_v3_待审",layers)
	assert(OpenSave.save_pxo_file(out+"crest_vanguard_color.pxo",false,project))
	var flat: Image = b.blank()
	for item in layers: flat.blend_rect(item[1],Rect2i(0,0,48,48),Vector2i.ZERO)
	assert(flat.save_png(out+"crest_vanguard_color.png") == OK)
	flat.resize(576,576,Image.INTERPOLATE_NEAREST)
	assert(flat.save_png(out+"crest_vanguard_review.png") == OK)
	print("VANGUARD_V3_SAVED layers=",layers.size())
