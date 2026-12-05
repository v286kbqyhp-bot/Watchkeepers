extends "res://forge_book_author.gd"
## 在 Pixelorama 的独立图层里绘制散纸、单封皮配方页及露出纸边的武器耳签。
const SHEET_CANVAS := Vector2i(472, 300)
const INK_CANVAS := Vector2i(256, 152)
const SLIPS := Vector2i(0, 50)
const RECIPE := Vector2i(236, 0)
const TAB_ORIGIN := Vector2i(0, 259)
const SIDE_ORIGIN := Vector2i(90, 259)
const PAPER := Color("#e3d2b6")
const CREAM := Color("#f1e4c9")
const MOSS := Color("#465640")
const PAPER_EDGE := Color("#9d8c6b")
const PAPER_LIGHT := Color("#fff1d4")

# 三张纸各自使用固定的台阶和纸口。纹理中部可平铺，缩放窗口时四角保持原像素密度。
func paper_leaf(im: Image, origin: Vector2i, w: int, h: int, edge: Color, fill: Color) -> void:
	var contour := [[0,3],[1,3],[1,1],[3,1],[3,0],[w-4,0],[w-4,1],[w-2,1],[w-2,2],[w-1,2],[w-1,h-4],[w-2,h-4],[w-2,h-2],[w-4,h-2],[w-4,h-1],[3,h-1],[3,h-2],[1,h-2],[1,h-4],[0,h-4]]
	polygon(im,contour,fill,origin)
	path(im,contour+[contour[0]],edge,origin)

func draw_stack() -> void:
	var stack := layer("左 · 三张错位散纸的纸口")
	paper_leaf(stack,SLIPS+Vector2i(3,10),214,176,Color("#76694e"),Color("#baa680"))
	paper_leaf(stack,SLIPS+Vector2i(9,7),212,175,Color("#97815d"),Color("#d3bd96"))
	var page := layer("左 · 符文便笺与折角")
	paper_leaf(page,SLIPS+Vector2i(5,3),211,171,Color("#bbaa88"),PAPER)
	path(page,[[9,20],[9,9],[11,7],[26,7]],CREAM,SLIPS)
	polygon(page,[[201,171],[212,160],[212,166],[207,171]],Color("#c6b18a"),SLIPS)
	path(page,[[200,169],[203,169],[203,167],[205,167],[205,165],[207,165],[207,163],[210,163]],Color("#f8e9c9"),SLIPS)

func draw_cover() -> void:
	var leather := layer("右 · 单封皮与黄铜包角")
	paper_leaf(leather,RECIPE+Vector2i(1,3),228,282,Color("#2c3428"),Color("#48543e"))
	metal_corner(leather,RECIPE+Vector2i(225,281),Vector2i(-1,-1))
	metal_corner(leather,RECIPE+Vector2i(5,281),Vector2i(1,-1))
	var stock := layer("右 · 书口与独立配方页")
	paper_leaf(stock,RECIPE+Vector2i(6,9),215,270,Color("#a18d6a"),Color("#c7b289"))
	paper_leaf(stock,RECIPE+Vector2i(6,6),214,269,Color("#baa982"),CREAM)
	path(stock,[[10,22],[10,13],[12,11],[26,11]],Color("#ddcba5"),RECIPE)
	var detail := layer("纸面 · 短纤维与卷脚")
	path(detail,[[202,271],[206,271],[206,269],[209,269],[209,266],[212,266],[212,263],[215,263]],Color("#c1ad83"),RECIPE)
	rng.seed = 125041
	for spec in [[SLIPS,PAPER,203,156],[RECIPE,CREAM,202,259]]:
		for i in 108:
			var xy := Vector2i(rng.randi_range(15,spec[2]),rng.randi_range(15,spec[3]))
			var base: Color = spec[1]
			pt(detail, spec[0].x+xy.x, spec[0].y+xy.y,base.darkened(0.027) if i%2 else base.lightened(0.09))

func draw_index_tabs() -> void:
	var tabs_layer := layer("纸间页签 · 苔绿与土金两色")
	for i in 2:
		var tone := Color("#9aab93") if i==0 else Color("#bf9a5f")
		var top := [[1,26],[1,4],[2,4],[2,2],[4,2],[4,1],[31,1],[31,2],[33,2],[33,4],[34,4],[34,26]]
		var side := [[35,1],[4,1],[4,2],[2,2],[2,4],[1,4],[1,18],[2,18],[2,20],[4,20],[4,21],[35,21]]
		polygon(tabs_layer,top,tone,TAB_ORIGIN+Vector2i(i*36,0))
		polygon(tabs_layer,side,tone,SIDE_ORIGIN+Vector2i(i*36,0))

func export_paper_layers(project: Project) -> void:
	var parts: Array[Image] = []
	for group in [["左 · 三张错位散纸的纸口"],["左 · 符文便笺与折角","纸面 · 短纤维与卷脚"]]:
		var result := Image.create_empty(224,190,false,Image.FORMAT_RGBA8)
		for i in project.layers.size():
			if not group.has(project.layers[i].name): continue
			var cel: PixelCel = project.frames[0].cels[i]
			result.blend_rect(cel.image,Rect2i(SLIPS-cel.offset,Vector2i(224,190)),Vector2i.ZERO)
		parts.append(result)
	var stems := ["forge-rune-papers-back","forge-rune-papers-front"]
	for i in parts.size():
		var path := out.path_join(stems[i]+".png")
		if parts[i].save_png(path)!=OK: problems.append(stems[i])
	var merged := parts[0].duplicate() as Image
	merged.blend_rect(parts[1],Rect2i(0,0,224,190),Vector2i.ZERO)
	var flat := Image.load_from_file(out.path_join("forge-workbook.png")).get_region(Rect2i(SLIPS,Vector2i(224,190)))
	if merged.get_data()!=flat.get_data(): problems.append("Loose paper layers differ from the master")
func run() -> void:
	await get_tree().create_timer(0.6).timeout
	var repo := OS.get_environment("FORGE_BOOK_ROOT")
	if repo.is_empty():
		get_tree().quit(1)
		return
	work = repo.path_join("art-work/2d/forge/folio")
	out = repo.path_join("game/forge/art/folio")
	canvas_size = SHEET_CANVAS
	var window := get_window()
	get_parent().splash_dialog.hide()
	if OS.get_environment("FORGE_BOOK_LEAVE_OPEN") == "1":
		var usable := DisplayServer.screen_get_usable_rect(window.current_screen)
		window.size = Vector2i(Vector2(usable.size)*0.88)
		window.position = usable.position+(usable.size-window.size)/2
		window.content_scale_factor = minf(window.content_scale_factor,1.25)
	draw_stack()
	draw_cover()
	draw_index_tabs()
	await save_doc("锻造工坊 · 散纸、单封皮与武器页签","forge-workbook",1)
	export_paper_layers(restored[0])
	canvas_size = INK_CANVAS
	draw_illustrations()
	await save_doc("锻造工坊 · 武器图解与功能图标","forge-illustrations",1)
	canvas_size = Vector2i(STATES.size(), FAMILIES.size()) * CELL
	draw_atlas()
	await save_doc("锻造手册 · 像素控件与导航","forge-controls",1)
	var report := {"control_cell":[64,24],"control_scale":1,"control_families":FAMILIES,"control_states":STATES,"glyph_stride":18,"density":1,"weapon_cell":[64,128],"glyph_cell":[16,16],"glyph_y":134,"application":"Pixelorama 1.2.4","documents":checks,"errors":problems,"slips":[0,50,224,190],"recipe":[236,0,232,290],"tabs":[0,259,36,27],"tab_states":["normal","selected"],"side_tabs":[90,259,36,23]}
	FileAccess.open(work.path_join("workbook-readback.json"),FileAccess.WRITE).store_string(JSON.stringify(report,"  ")+"\n")
	Global.tabs.current_tab = Global.projects.find(restored[1])
	await get_tree().process_frame
	await get_tree().process_frame
	for camera in get_tree().get_nodes_in_group("CanvasCameras"):
		if camera.has_method("fit_to_frame"): camera.fit_to_frame(INK_CANVAS)
	print("Pixelorama workbook readback: ",checks.size()," document(s), errors=",problems)
	if OS.get_environment("FORGE_BOOK_LEAVE_OPEN") != "1": get_tree().quit(problems.size())


# 每个字符对应原稿的一个像素。明暗由连续色簇构成，小图标单独画，避免缩小大图时断线。
const PALETTE := {
	"k":"#30382f", "d":"#616853", "m":"#81836d", "s":"#aaa489", "l":"#c5c6a6", "w":"#e5dfc4",
	"b":"#765738", "a":"#ab864b", "g":"#d5b36a", "h":"#f0d89a",
	"p":"#594a65", "v":"#88709b", "u":"#bba4ca", "r":"#9c5043", "e":"#ce8270",
	"j":"#447868", "t":"#70a58a", "c":"#a6d2ab", "f":"#dbcba7"
}

const COIN_COLORS := {"g":"#d4a65b", "h":"#f3d99a", "a":"#bc8b49", "b":"#9b6e3d"}
const DUST_COLORS := {"t":"#75b0a3", "c":"#b5daca", "j":"#4b827c"}
const COIN_CELL := Rect2i(127,134,16,16)
const DUST_CELL := Rect2i(145,134,16,16)

func stamp(im: Image, origin: Vector2i, rows: Array, colors := PALETTE) -> void:
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			var mark := row.substr(x,1)
			if colors.has(mark):
				pt(im,origin.x+x,origin.y+y,Color(colors[mark]))

func draw_illustrations() -> void:
	var weapons := layer("武器图解 · 四件侧视像素原画")
	var highlights := layer("武器图解 · 刃脊、弓弦、晶簇与铸纹")
	var at := Vector2i.ZERO
	# 固定在 x=15.5 的中轴上，金属亮面独立于两侧等宽的轮廓。
	var sword_rows := ["kk","ss","smd","lsmd","wlsmmd","wlsmmd"]
	for y in range(2,40):
		var band := "lsmmmd"
		if y < 8:
			band = sword_rows[mini(y-2,sword_rows.size()-1)]
		elif y < 15:
			band = "wlsmmd"
		elif y < 18:
			band = "llsmmd"
		elif y < 27:
			band = "lsmmdd"
		elif y < 32:
			band = "lssmdd"
		elif y > 36:
			band = "smmd"
		centered_plate(weapons,at,y,band)
	var guard := ["gg....ghhg....gg","agggggghhgggggga","abggghhhhgggggba","bbaaggghhggggaab","bb....aggg....bb","gggg","ab"]
	for i in guard.size(): centered_plate(weapons,at,40+i,guard[i])
	for y in range(47,58):
		centered_plate(weapons,at,y,["gaab","abbb","bbag","bagb"][(y-47)%4])
	for i in 5: centered_plate(weapons,at,58+i,["agggga","aghhga","bagggb","baab","aa"][i])

	# 弓梢反曲。弦单独归层，保留从上弦扣至下弦扣连续的一像素线。
	at = Vector2i(32,0)
	polygon(weapons,[[6,2],[9,3],[10,6],[15,8],[20,12],[23,17],[24,23],[26,26],[26,33],[24,37],[23,43],[18,51],[12,56],[10,60],[7,62],[5,61],[6,57],[9,53],[13,50],[17,44],[19,38],[20,32],[20,25],[19,19],[15,13],[11,10],[8,9],[6,6]],Color(PALETTE.k),at)
	path(weapons,[[8,4],[10,7],[15,10],[18,13],[21,18],[22,24]],Color(PALETTE.a),at)
	path(highlights,[[9,7],[13,9],[17,13],[20,18]],Color(PALETTE.g),at)
	path(weapons,[[23,37],[21,44],[17,49],[11,54],[8,59]],Color(PALETTE.a),at)
	path(highlights,[[19,46],[16,50],[11,54]],Color(PALETTE.g),at)
	stamp(weapons,at+Vector2i(19,24),[".kagkk",".kbaak","kaggak","kbbabk","kabbak","kaggak","kbbabk","kabbak",".kagkk"])
	ln(highlights,at+Vector2i(7,7),at+Vector2i(7,57),Color(PALETTE.d))
	stamp(highlights,at+Vector2i(6,5),["gg","hg"])
	stamp(highlights,at+Vector2i(6,57),["hg","ag"])
	# 法杖，叉枝托住原有紫晶。小簇的亮面集中在左上。
	at = Vector2i(64,0)
	var crown := ["pp","pvvp","pvuvvp","pvuuuvvp","pvuuwuvvvp","pvwwuuvvvp","pvuuvvvvvp","ppvvvvvvpp","ppvvvvpp","ppvvpp","pppp"]
	for i in crown.size(): centered_plate(weapons,at,2+i,crown[i])
	var tines := ["aa..........aa","ba..........ab","bag........gab","bbaa......aabb","baag....gaab","bbag..gabb","bbaggggabb","bagggaab","aaghhgaa","bagggaab","bgaagb","bgaagb"]
	for i in tines.size(): centered_plate(weapons,at,8+i,tines[i])
	for y in range(20,57):
		var band := "baab"
		if y < 24: band = "bghgab" if y % 2 == 0 else "aaggba"
		elif y in [32,33,46,47]: band = "bagb"
		centered_plate(weapons,at,y,band)
	for i in 6: centered_plate(weapons,at,57+i,["bgaagb","bagggb","bghhgb","baggab","baab","bb"][i])
	# 锤头用成片的冷灰铁色，锤柄与刃面分开，避免缩成一条线。
	at = Vector2i(96,0)
	stamp(weapons,at+Vector2i(1,4),[
		"..kkkkkk.....kkk","..ksssskk...kggak","kkllllssk...khgak....kkk","klsmmmsskkkakggakkkkksdk",
		"klssmmmsmmmdkggadmmmsdk","klssmmmddmmdkggaddmsdk","klssmmdkdmmdkggaaddk","klssmmdkkdddkggadkk",
		"klssmmdk.kddkggak","kkssmdkk..kkkggak",".kdddkk....kagak","..kkkk......kkk"])
	for y in range(16,46): stamp(weapons,at+Vector2i(12,y),["kbabk"])
	stamp(highlights,at+Vector2i(12,16),["kggak","kahgk","kkabk"])
	stamp(weapons,at+Vector2i(11,43),[".kggak","kaggaak","kbbabkk","kbaagkk","kaggbkk","kbbabkk","kbaagkk","kaggbkk","kbbabkk","kbaagkk","kaggbkk","kbbabkk","kagggak",".kggak","..kkk"])
	var glyphs := layer("页签 · 四枚独立的 16 像素武器图标")
	var functions := layer("属性与货币 · 生命、攻击、移动、硬币、水晶")
	var sockets := layer("符文 · 镶口和类别印记")
	enlarge_weapon_ink(weapons,highlights)
	draw_marks(glyphs,functions,sockets)
	outline_plates()
	finish_wood_and_iron()

# 32 格的构图稿只决定比例。把四向相邻的转角收成一级台阶，再在 64×128 原稿上画金属刻面和木纹。
func enlarge_weapon_ink(weapons: Image, highlights: Image) -> void:
	var draft := weapons.duplicate() as Image
	draft.blend_rect(highlights,Rect2i(0,0,128,64),Vector2i.ZERO)
	weapons.fill(Color.TRANSPARENT)
	highlights.fill(Color.TRANSPARENT)
	for y in 64:
		for x in 128:
			var e := draft.get_pixel(x,y)
			var north := draft.get_pixel(x,maxi(0,y-1))
			var south := draft.get_pixel(x,mini(63,y+1))
			var west := draft.get_pixel(maxi(0,x-1),y)
			var east := draft.get_pixel(mini(127,x+1),y)
			var quad := [e,e,e,e]
			if north.a != south.a and west.a != east.a:
				if west.a == north.a: quad[0] = west
				if north.a == east.a: quad[1] = east
				if west.a == south.a: quad[2] = west
				if south.a == east.a: quad[3] = east
			for i in 4:
				weapons.set_pixel(2*x+i%2,2*y+floori(i/2.0),quad[i])
	# 这些色簇落在已有形内，沿游戏岩石的灰绿阴面向暖灰亮面过渡。
	var detail := Image.create_empty(canvas_size.x,canvas_size.y,false,Image.FORMAT_RGBA8)
	for y in range(7,80):
		var half := mini(7,1+floori((y-5)/2.0))
		if y > 72: half = 6
		for x in range(32-half,32+half):
			var local := x-32
			var tone: String = "m"
			if local < -3: tone = "l" if y < 42 else "s"
			elif local < -1: tone = "s"
			elif local == -1: tone = "l"
			elif local == 0: tone = "m"
			elif local > 2: tone = "d"
			if (y+x in range(44,49) or y+x in range(71,75)) and local < 0: tone = "w" if local < -3 else "l"
			if y+x in range(97,104) and local > 0: tone = "m"
			weapons.set_pixel(x,y,Color(PALETTE[tone]))
	# 刃芯两处断开的高光、黄铜护手的切面和斜缠握把。
	path(detail,[[29,17],[29,26],[28,28]],Color(PALETTE.w))
	path(detail,[[35,40],[35,55],[34,58]],Color(PALETTE.m))
	for pos in [[17,84],[21,85],[39,84],[44,83]]:
		stamp(detail,Vector2i(pos[0],pos[1]),["gg","hg"])
	for y in range(96,114,5): stamp(detail,Vector2i(28,y),["..ag","ggba","ab"])
	# 弓身中央留一片暖木色，细亮沿只落在朝光的一面。
	path(detail,[[91,20],[98,25],[104,33],[108,44]],Color(PALETTE.g))
	path(detail,[[109,74],[107,82],[101,93],[95,101]],Color(PALETTE.a))
	for pos in [[104,51],[104,58],[103,65]]:
		stamp(detail,Vector2i(pos[0],pos[1]),[".aag","gga","ab"])
	# 紫晶的上左切面、两翼下方的木质凹面共用侧光，左右轮廓保持同轴。
	polygon(detail,[[154,10],[157,6],[160,5],[158,13],[154,16]],Color(PALETTE.u))
	path(detail,[[156,10],[158,7]],Color(PALETTE.w))
	polygon(detail,[[161,11],[166,8],[164,16],[159,22]],Color(PALETTE.v))
	path(detail,[[159,51],[158,68],[159,76]],Color(PALETTE.a))
	for y in [40,44,114,119]: stamp(detail,Vector2i(156,y),[".hgg","gabb"])
	# 锤面有一大片灰绿中间色、一处钢口高光和靠近柄托的投影。
	polygon(detail,[[198,21],[203,17],[212,17],[211,23],[205,25],[199,24]],Color(PALETTE.s))
	polygon(detail,[[199,22],[205,19],[210,19],[204,22]],Color(PALETTE.l))
	path(detail,[[199,26],[202,27],[209,27]],Color(PALETTE.m))
	path(detail,[[218,42],[218,69],[217,76]],Color(PALETTE.a))
	for y in range(88,109,5): stamp(detail,Vector2i(216,y),["..aag","ggaab","ab"])
	for y in 128:
		for x in 256:
			if weapons.get_pixel(x,y).a > 0 and detail.get_pixel(x,y).a > 0:
				highlights.set_pixel(x,y,detail.get_pixel(x,y))

func centered_plate(im: Image, origin: Vector2i, y: int, row: String) -> void:
	# 偶数格中轴。碰到奇数宽的手绘行，在中线复制其中心格。
	var centered := row
	if centered.length()%2 == 1:
		var mid := floori(centered.length()/2.0)
		centered = centered.left(mid)+centered.substr(mid,1)+centered.substr(mid)
	stamp(im,origin+Vector2i((32-centered.length())/2,y),[centered])

func outline_plates() -> void:
	var art := layers.duplicate()
	var ink := layer("外轮廓 · 单像素墨边")
	var mask := Image.create_empty(canvas_size.x,canvas_size.y,false,Image.FORMAT_RGBA8)
	for im: Image in art: mask.blend_rect(im,Rect2i(Vector2i.ZERO,canvas_size),Vector2i.ZERO)
	var outline_ink := Color(PALETTE.k)
	var inside_dark := Color(PALETTE.d)
	for y in canvas_size.y:
		for x in canvas_size.x:
			var at := Vector2i(x,y)
			if mask.get_pixelv(at).a == 0: continue
			var edge := false
			for delta: Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
				var n := at+delta
				if not Rect2i(Vector2i.ZERO,canvas_size).has_point(n) or mask.get_pixelv(n).a == 0:
					edge = true
					break
			if edge:
				var rim := outline_ink
				if COIN_CELL.has_point(at):
					rim = Color("#674c2d")
				elif DUST_CELL.has_point(at):
					rim = Color("#354d4b")
				ink.set_pixelv(at,rim)
			else:
				for im: Image in art:
					if im.get_pixelv(at).to_rgba32() == outline_ink.to_rgba32(): im.set_pixelv(at,inside_dark)
# 苔藓岩石只提供明暗关系。弓和锤柄的色阶取自木料，铁头使用等值 RGB。
func finish_wood_and_iron() -> void:
	var timber := {
		"k":"#433328","d":"#654a35","m":"#826044","s":"#a17b53","l":"#bd9462","w":"#ead3a9",
		"b":"#705039","a":"#96704b","g":"#b68a58","h":"#d6b27c"
	}
	var iron := {
		"k":"#373737","d":"#5a5a5a","m":"#777777","s":"#9f9f9f","l":"#bfbfbf","w":"#dedede",
		"b":"#565656","a":"#777777","g":"#a3a3a3","h":"#cccccc"
	}
	var warm := {}
	var grey := {}
	for key in timber:
		var source := Color(PALETTE[key]).to_rgba32()
		warm[source]=Color(timber[key])
		grey[source]=Color(iron[key])
	for spec in [[Rect2i(64,0,64,128),false,false],[Rect2i(192,0,64,128),true,false],[Rect2i(19,134,16,16),false,true],[Rect2i(55,134,16,16),true,true]]:
		var rect: Rect2i = spec[0]
		var hammer: bool = spec[1]
		var small: bool = spec[2]
		for im: Image in layers:
			for y in rect.size.y:
				for x in rect.size.x:
					var position := rect.position+Vector2i(x,y)
					var color := im.get_pixelv(position)
					if color.a==0: continue
					var metal := hammer and (x-y>=2 if small else y<=35)
					var tones := grey if metal else warm
					var value := color.to_rgba32()
					if hammer and value==Color(PALETTE.k).to_rgba32(): im.set_pixelv(position,Color(iron.k))
					elif tones.has(value): im.set_pixelv(position,tones[value])

# 每一站沿左下至右上的剑脊前进一格。只落半边笔，再镜像同一 RGBA。
func diagonal_sword(im: Image, at: Vector2i) -> void:
	var widths := [0,1,2,1,2,1,2,1,2,5,6,5,2,3,2,3,2,3,2,3,2,3,2,3,2,1,0]
	for y in 16:
		for x in 16:
			var station := x-y
			var cross := x+y-15
			if cross < 0 or absi(station)>13 or cross>int(widths[station+13]):
				continue
			var tone := "s"
			if station <= -10: tone = "h" if cross==0 else "a"
			elif station <= -5: tone = "g" if station%3==0 else "b"
			elif station <= -2: tone = "h" if cross<=2 else "a"
			elif cross<=1: tone = "l" if station<7 else "w"
			var color := Color(PALETTE[tone])
			pt(im,at.x+x,at.y+y,color)
			pt(im,at.x+15-y,at.y+15-x,color)

func draw_marks(index: Image, functions: Image, sockets: Image) -> void:
	diagonal_sword(index,Vector2i(1,134))
	stamp(index,Vector2i(19,134),[".kk....kkk",".kgkkkkgakk","..kgghhgaakk","...dk....kagk","....d.....kagk",".....d.....kgk","......d....kgk",".......d...kgk","........d..kak",".........dkgak","..........kakk","..........kgk",".........kgk","........kgk","........kk"])
	stamp(index,Vector2i(37,134),[".......pp","......puvp",".....pvuvvp","....apwuvvpa","....abvvvvba",".....baggab","......agga","......ghha","......babb","......baab","......bbab","......baab","......babb","......aggb",".......gg"])
	stamp(index,Vector2i(55,134),[".......kkk","......klssk",".....klsmskk",".....ksmmkgkk","......kdkaggakk",".......kagkdmkk","......kbak.kdkk",".....kbak...kk","....kbak","...kbak","..kbak",".kgak",".kgk","..k"])
	stamp(functions,Vector2i(73,134),["","...ree....eer","..reeee..eerrr",".rewweeeeeeerrr",".reeweeeeeerrrr",".reeeeeeerrrrrr","..reeeeerrrrrr","...reeerrrrrr","....reerrrrr",".....rerrrr","......rrrr",".......rr"])
	diagonal_sword(functions,Vector2i(91,134))
	stamp(functions,Vector2i(109,134),["","...kkkkkkk","...kgaaaak","...khggaak","....kbabk","....kggbk","....kbabk","...kggbak","...kbbbakk","..kaabbbaakk",".kgaaaaaagggkk",".kagggggggggak",".kdddddddddddk","..kkkkkkkkkkk"])
	# 方孔铜币：正面十四像素币身，方孔内外两圈均由实际轮廓层描边。
	stamp(functions,Vector2i(127,134),[
		"................",".....gggggg.....","...gghhhhgggg...","..gghhhhggggaa..",
		"..ghhhgggggaaa..",".ghhhggggggaaab.",".ghhgg....gaaab.",".ghhgg....gaaab.",
		".ghggg....gaaab.",".ggggg....gaabb.",".agggggggaaaabb.","..agggggaaaabb..",
		"..baggaaaaabbb..","...bbbaaaaabb...",".....bbbbbb.....","................"],COIN_COLORS)
	# 粉尘：三颗相接的晶砂构成低而宽的剪影，亮面与阴面各自连成色块。
	stamp(functions,Vector2i(145,134),[
		"................","................","................",".........tt.....",
		"....tt...ccj....","...tctt.tccj....","...cttj.tcjj.tt.","..tcttjtcjjjtct.",
		"..cttjtttjjtctj.",".tcttjjtccttjjj.",".ttjjtttctjjjtj.",".jjttccttjjttjj.",
		"..ctttjjjjjtjj..","...jjjjtttjjj...","................","................"],DUST_COLORS)
	stamp(sockets,Vector2i(163,134),[".....bbbbbb","...bbffffffbb","..bffggggggffb",".bffgffffffgffb",".bfgffffffffgfb","bfggffffffffggfb","bfgffffffffffgfb","bfgffffffffffgfb","bfgffffffffffgfb","bfgffffffffffgfb","bfggffffffffggfb",".bfgffffffffgfb",".bffgffffffgffb","..bffggggggffb","...bbffffffbb",".....bbbbbb"])
	stamp(sockets,Vector2i(181,134),[".......kk","......ktsk",".....ktsmtk","....ktsmmtjk","...ktsmmmtjjk","..ktsmlsmmjjjk",".ktsmlklmmmjjjk","..ktsmlsmmjjjk","...ktsmmmtjjk","....ktsmmtjk",".....ktsmtk","......ktjk",".......kk"])
