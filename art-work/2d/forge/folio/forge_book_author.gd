extends Node
## Runs as a child of Pixelorama's own Main scene. All artwork is drawn on native pixel cels.
const BOOK := Vector2i(512, 320)
const CELL := Vector2i(64, 24)
const FOLD := 278
const STATES := ["normal", "hover", "pressed", "disabled", "selected", "focus"]
const FAMILIES := ["brass", "leather", "clasp", "wax", "bookmark", "annotation", "entry", "banner", "receipt", "hud", "rule", "socket", "mark", "focus", "navigation"]
const TOP := [[12,26],[28,21],[64,17],[111,13],[160,12],[200,13],[227,16],[249,20],[267,25],[276,31],[279,32],[289,26],[311,19],[345,13],[385,10],[429,10],[467,12],[490,16],[499,20]]
const FOOT := [[12,291],[31,290],[68,289],[104,287],[149,286],[189,287],[220,289],[244,292],[262,296],[276,302],[279,302],[290,297],[321,290],[357,286],[397,284],[442,285],[473,287],[495,290],[499,291]]
var work: String
var out: String
var problems: Array[String] = []
var layer_names: Array[String] = []
var layers: Array[Image] = []
var canvas_size := BOOK
var checks := {}
var restored: Array[Project] = []
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	run.call_deferred()

func layer(label: String) -> Image:
	var im := Image.create_empty(canvas_size.x, canvas_size.y, false, Image.FORMAT_RGBA8)
	layer_names.append(label)
	layers.append(im)
	return im

func pt(im: Image, x: int, y: int, color: Color) -> void:
	if x >= 0 and x < im.get_width() and y >= 0 and y < im.get_height():
		im.set_pixel(x, y, color)

func ln(im: Image, a: Vector2i, b: Vector2i, color: Color) -> void:
	for pixel in Geometry2D.bresenham_line(a, b):
		pt(im, pixel.x, pixel.y, color)

func path(im: Image, vertices: Array, color: Color, origin := Vector2i.ZERO, flip := Vector2i.ONE) -> void:
	for i in range(1, vertices.size()):
		var a := Vector2i(vertices[i - 1][0], vertices[i - 1][1])
		var b := Vector2i(vertices[i][0], vertices[i][1])
		ln(im, origin + a * flip, origin + b * flip, color)

func polygon(im: Image, points: Array, color: Color, origin := Vector2i.ZERO, flip := Vector2i.ONE) -> void:
	var outline := PackedVector2Array()
	var bounds := Rect2i(origin + Vector2i(points[0][0], points[0][1]) * flip, Vector2i.ONE)
	for pair: Array in points:
		var at := origin + Vector2i(pair[0], pair[1]) * flip
		outline.append(at)
		bounds = bounds.expand(at)
	for y in range(bounds.position.y, bounds.end.y + 1):
		for x in range(bounds.position.x, bounds.end.x + 1):
			if Geometry2D.is_point_in_polygon(Vector2(x, y), outline):
				pt(im, x, y, color)
	path(im, points + [points[0]], color, origin, flip)

func curve(points: Array, x: int) -> int:
	for i in range(1, points.size()):
		var a: Array = points[i - 1]
		var b: Array = points[i]
		if x <= int(b[0]):
			return roundi(lerpf(a[1], b[1], clampf(inverse_lerp(a[0], b[0], x), 0, 1)))
	return points[-1][1]

func leaf_corner(im: Image, pos: Vector2i, flip: Vector2i) -> void:
	var pen := Color("#ab986e")
	var tip := Color("#f5ebd1")
	path(im, [[0,15],[0,4],[2,2],[8,2],[13,0],[20,0]], pen, pos, flip)
	path(im, [[3,12],[3,8],[6,5],[10,5],[13,3]], pen, pos, flip)
	path(im, [[5,9],[8,8],[10,6],[8,6],[5,9]], pen, pos, flip)
	path(im, [[0,18],[1,16],[2,18],[1,20],[0,18]], pen, pos, flip)
	path(im, [[16,3],[17,2],[18,3],[17,4],[16,3]], pen, pos, flip)
	path(im, [[2,3],[7,3]], tip, pos, flip)

func metal_corner(im: Image, pos: Vector2i, flip: Vector2i) -> void:
	polygon(im, [[0,2],[2,0],[18,0],[16,3],[7,5],[4,8],[2,16],[0,18]], Color("#443722"), pos, flip)
	polygon(im, [[1,2],[3,1],[16,1],[13,3],[5,5],[3,13],[1,15]], Color("#9c8152"), pos, flip)
	path(im, [[1,8],[1,3],[3,1],[11,1]], Color("#e2c58b"), pos, flip)
	path(im, [[3,8],[4,6],[7,4],[10,3]], Color("#69512e"), pos, flip)
	pt(im, pos.x + flip.x * 4, pos.y + flip.y * 3, Color("#fbdfa1"))
	pt(im, pos.x + flip.x * 5, pos.y + flip.y * 4, Color("#564526"))

func draw_book() -> void:
	var leather := layer("封皮 · 苔绿皮革与外轮廓")
	var silhouette := [[2,25],[5,18],[14,14],[57,10],[109,6],[156,5],[202,6],[230,9],[253,14],[269,18],[282,18],[304,12],[345,6],[397,4],[448,4],[492,9],[504,12],[509,18],[509,292],[507,303],[499,306],[465,303],[409,302],[365,302],[326,304],[300,309],[282,315],[266,315],[244,308],[217,305],[164,302],[112,303],[56,305],[11,307],[4,305],[2,300]]
	polygon(leather, silhouette, Color("#24221a"))
	polygon(leather, [[5,23],[12,17],[115,9],[168,8],[226,11],[270,22],[280,23],[309,16],[377,7],[440,7],[499,13],[506,19],[506,298],[498,302],[408,298],[346,299],[299,305],[279,312],[269,312],[243,305],[166,298],[77,300],[9,303],[5,299]], Color("#4d573c"))
	path(leather, [[4,28],[4,299],[7,303],[14,304],[75,301],[156,299],[216,301],[245,306],[267,313],[281,314],[304,307],[352,301],[418,300],[499,303],[507,300],[508,292]], Color("#323a2a"))
	var fittings := layer("包角 · 黄铜、铆钉与皮边缝线")
	for x in range(19, 494, 6):
		var bottom := curve(FOOT, x)
		ln(fittings, Vector2i(x, bottom + 10), Vector2i(x + 2, bottom + 10), Color("#899070"))
	for y in range(36, 282, 7):
		ln(fittings, Vector2i(7,y), Vector2i(7,y+2), Color("#83856a"))
		ln(fittings, Vector2i(504,y), Vector2i(504,y+2), Color("#83856a"))
	metal_corner(fittings, Vector2i(5,19), Vector2i(1,1))
	metal_corner(fittings, Vector2i(506,15), Vector2i(-1,1))
	metal_corner(fittings, Vector2i(5,302), Vector2i(1,-1))
	metal_corner(fittings, Vector2i(505,300), Vector2i(-1,-1))
	var stack := layer("书口 · 装订厚度与逐叠纸边")
	for x in range(10, 502):
		var top := curve(TOP, x)
		var foot := curve(FOOT, x)
		var inner := mini(abs(x-FOLD), mini(x-9, 502-x))
		var weight := clampi(inner,0,3)
		ln(stack, Vector2i(x,top+4), Vector2i(x,foot+8), Color("#614e39"))
		ln(stack, Vector2i(x,top+5), Vector2i(x,foot+6), Color("#ae9671") if weight>1 else Color("#8b7456"))
		for k in [2,4,6]:
			if posmod(x + k * 7, 39) < 31:
				pt(stack, x, foot + k, Color("#cfb995") if k<6 else Color("#bca681"))
	var paper := layer("双页 · 暖米原纸与纸面起伏")
	var foldshade := [Color("#776446"),Color("#927a56"),Color("#ac9370"),Color("#c2aa88"),Color("#d0bb98"),Color("#d9c6a7")]
	for x in range(12, 500):
		var t := curve(TOP, x)
		var b := curve(FOOT, x)
		var dx := absi(x-FOLD)
		var col := Color("#e3d2b6") if x <= FOLD else Color("#eee2c9")
		if dx < 20:
			col = foldshade[clampi(roundi(dx*0.29),0,5)]
		elif dx < 33:
			col = Color("#ddcaab") if x < FOLD else Color("#e8d9bc")
		elif x < 19 or x > 493:
			col = Color("#dbc7a4") if x < FOLD else Color("#e6d4b5")
		ln(paper, Vector2i(x,t), Vector2i(x,b), col)
		pt(paper,x,t,Color("#b9a480"))
		pt(paper,x,t+1,Color("#f6ecd5"))
		pt(paper,x,b,Color("#b49f7c"))
		if dx>8:
			pt(paper,x,b-1,Color("#ebdbc1"))
	var tooth := layer("纸纹 · 细纤维、卷角与磨痕")
	rng.seed = 241129
	for i in 3400:
		var x := rng.randi_range(14,497)
		var y := rng.randi_range(curve(TOP,x)+3,curve(FOOT,x)-3)
		var base := paper.get_pixel(x,y)
		var color := base.darkened(0.035) if i%3 else base.lightened(0.13)
		ln(tooth, Vector2i(x,y), Vector2i(x + (1 if i%4 else 2),y),color)
	# Small deckle cracks and paper lifts stay in the margins of the writing area.
	for mark in [[18,65,1],[16,198,1],[495,86,-1],[497,228,-1],[35,285,1],[470,286,-1]]:
		var at := Vector2i(mark[0],mark[1])
		var flip := Vector2i(mark[2],1)
		path(tooth,[[0,2],[3,1],[5,1],[7,0]],Color("#aa926f"),at,flip)
		path(tooth,[[1,3],[5,2]],Color("#f5e9cc"),at,flip)
	polygon(tooth,[[477,16],[495,20],[495,34],[491,31],[487,27]],Color("#c2ab81"))
	polygon(tooth,[[478,16],[495,20],[495,30],[492,28]],Color("#f8ecd1"))
	path(tooth,[[478,16],[486,24],[495,32]],Color("#b59b75"))
	var pen := layer("页眉与页脚 · 植纹墨线")
	leaf_corner(pen, Vector2i(21,30), Vector2i(1,1))
	leaf_corner(pen, Vector2i(489,282), Vector2i(-1,-1))
	# Two indented blind rules on the front edges, away from text and icons.
	for x in range(26,258):
		if x < 74 or x > 235:
			pt(pen, x, curve(FOOT,x)-7, Color("#c1ac86"))
	for x in range(307,476):
		if x < 335 or x > 449:
			pt(pen, x, curve(TOP,x)+6, Color("#cbbb99"))
	var binding := layer("书脊 · 线装针脚与书签")
	for y in [52,112,172,232,285]:
		path(binding, [[-4,0],[-2,1],[1,2],[4,0]], Color("#796548"),Vector2i(FOLD,y))
		path(binding, [[-3,-1],[0,0],[3,-1]], Color("#d0b987"),Vector2i(FOLD,y))
		pt(binding,FOLD-4,y,Color("#665439"))
	polygon(binding, [[303,291],[315,288],[313,316],[308,312],[302,318]], Color("#2c3529"))
	polygon(binding, [[305,292],[313,290],[312,313],[307,309],[304,313]], Color("#576548"))
	path(binding, [[306,296],[305,308]], Color("#939675"))
	path(binding, [[311,294],[310,309]], Color("#798268"))

# 材料依次是外沿、常态、悬停、按下。选择框与按钮用同一原生格和四角。
const COPPER_FACE := ["#76603a", "#d6c38b", "#e7d5a4", "#c5ad72"]
const CLOTH_FACE := ["#7e896e", "#344331", "#42513c", "#293626"]
const PAPER_FACE := ["#948163", "#e8d8b8", "#f4e8ce", "#d7c49f"]
const SAGE_FACE := ["#687354", "#d4d8bc", "#e8e7cb", "#cbd1b1"]
const SEAL_FACE := ["#542f27", "#793f34", "#895044", "#68372f"]

func inside_frame(x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= CELL.x or y >= CELL.y:
		return false
	var dx := mini(x, CELL.x - 1 - x)
	var dy := mini(y, CELL.y - 1 - y)
	return dx + dy >= 4

func paint_frame(edge: Image, surface: Image, at: Vector2i, rim: Color, fill: Color) -> void:
	for y in CELL.y:
		for x in CELL.x:
			if not inside_frame(x, y):
				continue
			var p := at + Vector2i(x, y)
			if inside_frame(x-1,y) and inside_frame(x+1,y) and inside_frame(x,y-1) and inside_frame(x,y+1):
				surface.set_pixelv(p, fill)
			else:
				edge.set_pixelv(p, rim)

func draw_focus_corners(marks: Image, at: Vector2i, ink: Color) -> void:
	for x in range(2, 8):
		for y in range(2, 8):
			if not (x+y == 7 or (y == 2 and x >= 5) or (x == 2 and y >= 5)):
				continue
			for px in [x, CELL.x-1-x]:
				for py in [y, CELL.y-1-y]:
					marks.set_pixelv(at+Vector2i(px,py), ink)

func draw_navigation(marks: Image, at: Vector2i) -> void:
	# 箭头在相邻的两个 16 像素格内，两尖沿水平方向严格互为镜像。
	var rows := ["................","................","................",".......##.......","......##........",".....##.........","....##..........","...##########...","...##########...","....##..........",".....##.........","......##........",".......##.......","................","................","................"]
	for y in rows.size():
		for x in 16:
			if rows[y][x] == "#":
				marks.set_pixelv(at + Vector2i(x,y+4), Color("#52422c"))
				marks.set_pixelv(at + Vector2i(16+15-x,y+4), Color("#52422c"))

func draw_atlas() -> void:
	var edge := layer("边框 · 四角镜像与单像素墨线")
	var surface := layer("底色 · 纸、苔布、铜与封蜡")
	var marks := layer("标记 · 进退箭头与页内线")
	var focus := layer("焦点 · 四角内框")
	for row in FAMILIES.size():
		var family: String = FAMILIES[row]
		for column in STATES.size():
			var state: String = STATES[column]
			var at := Vector2i(column, row) * CELL
			match family:
				"navigation":
					if column == 0:
						draw_navigation(marks, at)
					continue
				"rule", "mark":
					var tone := Color("#b3a180") if family == "rule" else Color("#657451")
					ln(marks, at+Vector2i(1,12), at+Vector2i(62,12), tone)
					continue
				"focus":
					draw_focus_corners(focus, at, Color("#f0dfb4") if state == "selected" else Color("#59482f"))
					continue
				"socket":
					continue
			var material: Array = PAPER_FACE
			match family:
				"brass": material = COPPER_FACE
				"leather", "bookmark", "banner", "hud": material = CLOTH_FACE
				"wax": material = SEAL_FACE
				"entry":
					if state in ["normal","disabled"]:
						continue
					material = SAGE_FACE if state in ["selected","focus"] else PAPER_FACE
			if state == "disabled":
				paint_frame(edge,surface,at,Color("#a89a80"),Color("#dbd0b6"))
			else:
				var fill_index := 2 if state == "hover" else (3 if state == "pressed" else 1)
				paint_frame(edge,surface,at,Color(material[0]),Color(material[fill_index]))

func save_doc(title: String, stem: String, scale_factor: int) -> void:
	var doc := Project.new([],title,canvas_size)
	doc.export_profile.directory_path = out
	var frame := Frame.new()
	for i in layers.size():
		var l := PixelLayer.new(doc,layer_names[i])
		l.index=doc.layers.size()
		doc.layers.append(l)
		frame.cels.append(l.new_cel_from_image(layers[i]))
	doc.frames.append(frame)
	doc.order_layers()
	doc.include_blended_images=true
	Global.projects.append(doc)
	Global.current_project_index=Global.projects.size()-1
	await get_tree().process_frame
	await get_tree().process_frame
	var pxo := work.path_join(stem+".pxo")
	if not OpenSave.save_pxo_file(pxo,false,doc):
		problems.append("Save: "+stem)
		return
	var comp := doc.new_empty_image()
	DrawingAlgos.blend_layers(comp,frame,Vector2i.ZERO,doc)
	OpenSave.open_pxo_file(pxo,false,true)
	await get_tree().process_frame
	await get_tree().process_frame
	var back: Project = Global.current_project
	restored.append(back)
	if back.layers.size()!=layer_names.size(): problems.append("Layers: "+stem)
	for i in mini(back.layers.size(),layer_names.size()):
		var cel: PixelCel = back.frames[0].cels[i]
		var im := back.new_empty_image()
		im.blit_rect(cel.image,Rect2i(Vector2i.ZERO,cel.image.get_size()),cel.offset)
		if back.layers[i].name!=layer_names[i] or im.get_data()!=layers[i].get_data(): problems.append("Layer: "+layer_names[i])
	var reloaded := back.new_empty_image()
	DrawingAlgos.blend_layers(reloaded,back.frames[0],Vector2i.ZERO,back)
	if reloaded.get_data()!=comp.get_data(): problems.append("Composite: "+stem)
	if scale_factor!=1: reloaded.resize(canvas_size.x*scale_factor,canvas_size.y*scale_factor,Image.INTERPOLATE_NEAREST)
	var png := out.path_join(stem+".png")
	if reloaded.save_png(png)!=OK or Image.load_from_file(png).get_data()!=reloaded.get_data(): problems.append("Runtime PNG: "+stem)
	checks[stem]={"canvas":[canvas_size.x,canvas_size.y],"layers":layer_names.duplicate(),"pxo_sha256":FileAccess.get_sha256(pxo),"png_sha256":FileAccess.get_sha256(png)}
	if doc != back and Global.projects.has(doc):
		Global.tabs.delete_tab(Global.projects.find(doc))
		await get_tree().process_frame
		await get_tree().process_frame
	layers.clear()
	layer_names.clear()

func run() -> void:
	await get_tree().create_timer(0.6).timeout
	var repo := OS.get_environment("FORGE_BOOK_ROOT")
	if repo.is_empty():
		push_error("Set FORGE_BOOK_ROOT to the Watchkeepers project.")
		get_tree().quit(1)
		return
	work=repo.path_join("art-work/2d/forge/folio")
	out=repo.path_join("game/forge/art/folio")
	if OS.get_environment("FORGE_BOOK_LEAVE_OPEN") == "1":
		get_parent().splash_dialog.hide()
		var window := get_window()
		var usable := DisplayServer.screen_get_usable_rect(window.current_screen)
		window.size = Vector2i(Vector2(usable.size) * 0.88)
		window.position = usable.position + (usable.size - window.size) / 2
		window.content_scale_factor = minf(window.content_scale_factor, 1.25)
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(work)
	DirAccess.make_dir_recursive_absolute(out)
	draw_book()
	await save_doc("锻造手册 · 装帧双页","forge-folio",1)
	canvas_size=Vector2i(STATES.size()*CELL.x,FAMILIES.size()*CELL.y)
	draw_atlas()
	await save_doc("锻造手册 · 像素控件与导航","forge-controls",1)
	var report := {"application":"Pixelorama 1.2.4","documents":checks,"fold_x":FOLD,"cell":[64,24],"export_zoom":1,"rows":FAMILIES,"columns":STATES,"errors":problems}
	FileAccess.open(work.path_join("readback.json"),FileAccess.WRITE).store_string(JSON.stringify(report,"  ")+"\n")
	Global.tabs.current_tab = Global.projects.find(restored[0])
	await get_tree().process_frame
	await get_tree().process_frame
	for camera in get_tree().get_nodes_in_group("CanvasCameras"):
		if camera.has_method("fit_to_frame"): camera.fit_to_frame(BOOK)
	print("Pixelorama forge book layers verified: ",checks.size()," | errors=",problems)
	if OS.get_environment("FORGE_BOOK_LEAVE_OPEN") != "1": get_tree().quit(problems.size())
