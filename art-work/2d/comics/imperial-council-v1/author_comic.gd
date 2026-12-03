extends Node
const ROOT := "/Users/a488/Documents/ChatGPT/16days"
const WORK := ROOT + "/art-work/2d/comics/imperial-council-v1"
const OUT := ROOT + "/docs/art/comic/imperial-council-v1"
const SIZE := Vector2i(683,512)
const INK := Color("24211f")
const PAPER := Color("f4ecd9")
var entries: Array = []
var failures: Array[String] = []
var text_records: Array = []
var portrait_records: Array = []
var font: FontFile
var pixel_fallback: FontFile
var panel_records: Array = []
var panels := [Rect2i(8,8,324,496),Rect2i(340,8,335,178),Rect2i(340,194,163,310),Rect2i(511,194,164,310)]

func _ready() -> void:
	run.call_deferred()

func blank() -> Image:
	return Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)

func add_layer(name_: String, im: Image) -> void:
	var path := WORK + "/layers/%02d.png" % entries.size()
	im.save_png(path)
	entries.append({"name":name_,"image":im,"path":path})

func poly(im: Image, pts: Array, color: Color) -> void:
	var points := PackedVector2Array()
	var bounds := Rect2(Vector2(pts[0][0],pts[0][1]),Vector2.ZERO)
	for p in pts:
		var v := Vector2(p[0],p[1]); points.append(v); bounds = bounds.expand(v)
	for y in range(maxi(0,int(bounds.position.y)),mini(im.get_height(),int(ceil(bounds.end.y))+1)):
		for x in range(maxi(0,int(bounds.position.x)),mini(im.get_width(),int(ceil(bounds.end.x))+1)):
			if Geometry2D.is_point_in_polygon(Vector2(x+0.5,y+0.5),points): im.set_pixel(x,y,color)

func rect_outline(im: Image,r: Rect2i,thickness: int,color: Color) -> void:
	im.fill_rect(Rect2i(r.position,Vector2i(r.size.x,thickness)),color)
	im.fill_rect(Rect2i(r.position+Vector2i(0,r.size.y-thickness),Vector2i(r.size.x,thickness)),color)
	im.fill_rect(Rect2i(r.position,Vector2i(thickness,r.size.y)),color)
	im.fill_rect(Rect2i(r.position+Vector2i(r.size.x-thickness,0),Vector2i(thickness,r.size.y)),color)

func background(name_: String,file: String,r: Rect2i) -> void:
	var im := Image.load_from_file(WORK + "/assets/" + file)
	im.convert(Image.FORMAT_RGBA8)
	im.resize(r.size.x,r.size.y,Image.INTERPOLATE_NEAREST)
	var canvas := blank()
	canvas.blit_rect(im,Rect2i(Vector2i.ZERO,im.get_size()),r.position)
	add_layer(name_,canvas)

func portrait(id: String, pos: Vector2i, width_: int, silhouette: Array) -> void:
	var raw := Image.load_from_file(WORK + "/assets/" + id + "-original-lines.png")
	var target := Vector2i(width_, roundi(float(raw.get_height())*width_/raw.get_width()))
	var lines := raw.duplicate() as Image
	lines.resize(target.x,target.y,Image.INTERPOLATE_LANCZOS)
	# Preserve source line coordinates. No generative redraw, face replacement or warp.
	for y in target.y:
		for x in target.x:
			var c := lines.get_pixel(x,y)
			lines.set_pixel(x,y,INK if c.a > 0.13 else Color.TRANSPARENT)
	var fill := blank()
	var points := []
	for p in silhouette: points.append([pos.x+p[0]*target.x,pos.y+p[1]*target.y])
	poly(fill,points,Color("e7dac1"))
	add_layer(id + "／人物底色（原线稿轮廓内）",fill)
	var canvas := blank()
	canvas.blit_rect(lines,Rect2i(Vector2i.ZERO,target),pos)
	add_layer(id + "／作者原线稿（仅像素整理）",canvas)
	portrait_records.append({"id":id,"source":id+"-original-lines.png","position":[pos.x,pos.y],"size":[target.x,target.y],"transform":"uniform scale only; unchanged face/gesture strokes; alpha threshold 0.13"})

func text_layer(name_: String, content: String, pos: Vector2i, max_width: int, color:=INK) -> void:
	var viewport := SubViewport.new()
	viewport.size = SIZE
	viewport.transparent_bg = true
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	var label := Label.new()
	label.position = pos
	label.text = content
	label.add_theme_font_override("font",font)
	label.add_theme_font_size_override("font_size",12)
	label.add_theme_color_override("font_color",color)
	label.add_theme_constant_override("line_spacing",-1)
	label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	viewport.add_child(label)
	var widths := []
	for line in content.split("\n"):
		var w := font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x
		widths.append(w)
		if w > max_width: failures.append(name_ + " text overflow " + str(w))
	for ch in content:
		if ch != "\n" and not font.has_char(ch.unicode_at(0)) and not pixel_fallback.has_char(ch.unicode_at(0)): failures.append(name_ + " missing glyph " + ch)
	await get_tree().process_frame
	RenderingServer.force_draw()
	var im := viewport.get_texture().get_image()
	im.convert(Image.FORMAT_RGBA8)
	var box_by_name := {
		"王都时间地点／像素文字":Rect2i(24,24,108,42),
		"台词1／像素文字":Rect2i(24,390,292,98),
		"台词2／像素文字":Rect2i(350,18,205,63),
		"台词3／像素文字":Rect2i(475,98,80,43),
		"说明5／像素文字":Rect2i(565,18,100,156),
		"台词6／像素文字":Rect2i(350,222,143,88),
		"台词7／像素文字":Rect2i(521,242,144,54)
	}
	var ink_bounds := im.get_used_rect()
	if ink_bounds.size == Vector2i.ZERO: failures.append(name_ + " empty text image")
	if box_by_name.has(name_) and not (box_by_name[name_] as Rect2i).grow(-2).encloses(ink_bounds): failures.append(name_ + " glyph pixels leave the bubble " + str(ink_bounds))
	add_layer(name_,im)
	text_records.append({"layer":name_,"text":content,"line_widths":widths,"max_width":max_width,"font_size":12,"position":[pos.x,pos.y],"ink_bounds":str(ink_bounds)})
	viewport.queue_free()

func bubble(name_: String,r: Rect2i,tail: Array = []) -> void:
	var canvas := blank()
	if not tail.is_empty():
		poly(canvas,tail,INK)
		var inset := []
		var center := Vector2.ZERO
		for p in tail: center += Vector2(p[0],p[1])/tail.size()
		for p in tail:
			var q := Vector2(p[0],p[1]).move_toward(center,2)
			inset.append([q.x,q.y])
		poly(canvas,inset,PAPER)
	canvas.fill_rect(r,PAPER)
	rect_outline(canvas,r,1,INK)
	if not tail.is_empty():
		var seam_x := mini(int(tail[0][0]),int(tail[1][0]))+1
		var seam_width := absi(int(tail[1][0])-int(tail[0][0]))-2
		canvas.fill_rect(Rect2i(seam_x,r.end.y-1,seam_width,1),PAPER)
	add_layer(name_,canvas)

func run() -> void:
	await get_tree().create_timer(1).timeout
	var main := get_tree().current_scene
	if is_instance_valid(main.get("splash_dialog")): main.get("splash_dialog").hide()
	font = FontFile.new()
	font.load_dynamic_font(ROOT + "/art-library/sources/2d/fonts/ark-pixel-font-12px/extracted/ark-pixel-12px-proportional-zh_hans.ttf")
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	font.hinting = TextServer.HINTING_NONE
	font.allow_system_fallback = false
	pixel_fallback = FontFile.new()
	pixel_fallback.load_dynamic_font(ROOT + "/art-library/sources/2d/fonts/fusion-pixel-font-12px/extracted/fusion-pixel-12px-proportional-zh_hans.ttf")
	pixel_fallback.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	pixel_fallback.hinting = TextServer.HINTING_NONE
	pixel_fallback.allow_system_fallback = false
	font.fallbacks = [pixel_fallback]
	var paper := blank(); paper.fill(PAPER); add_layer("纸面与格间留白",paper)
	background("第1格／王都背景（认可生成背景）","castle-background.png",panels[0])
	background("第2格／会议全景（认可生成背景）","council-background.png",panels[1])
	background("第3格／国王会议室背景（单独生成）","king-room.png",panels[2])
	background("第4格／男爵会议室背景（单独生成）","baron-room.png",panels[3])
	portrait("king",Vector2i(342,361),159,[
		[0.50,0.003],[0.42,0.02],[0.35,0.08],[0.31,0.17],[0.31,0.27],[0.30,0.31],
		[0.34,0.35],[0.35,0.40],[0.34,0.43],[0.39,0.47],[0.43,0.48],[0.42,0.55],
		[0.35,0.62],[0.29,0.70],[0.28,0.86],[0.26,0.85],[0.25,0.73],[0.22,0.65],
		[0.18,0.63],[0.15,0.67],[0.12,0.66],[0.12,0.71],[0,0.73],[0,0.77],
		[0.11,0.77],[0.09,0.82],[0.09,0.85],[0.15,0.88],[0.16,0.91],[0.15,1.01],
		[1,1.01],[1,0.68],[0.96,0.58],[0.91,0.53],[0.84,0.49],[0.75,0.45],
		[0.72,0.37],[0.72,0.30],[0.70,0.25],[0.69,0.19],[0.66,0.10],[0.62,0.05],[0.56,0.02]])
	portrait("baron",Vector2i(514,335),159,[
		[0.43,0.01],[0.56,0],[0.64,0.04],[0.68,0.13],[0.68,0.20],[0.71,0.18],
		[0.73,0.20],[0.71,0.25],[0.70,0.33],[0.66,0.39],[0.67,0.43],
		[0.80,0.47],[0.88,0.52],[0.95,0.62],[1,0.74],[1,1.02],
		[0,1.02],[0.00,0.85],[0.04,0.70],[0.09,0.58],[0.14,0.51],[0.35,0.43],
		[0.38,0.43],[0.39,0.40],[0.36,0.32],[0.33,0.25],[0.33,0.20],[0.35,0.17],
		[0.38,0.18],[0.38,0.12]])
	for i in panels.size():
		var border := blank(); rect_outline(border,panels[i],2,INK)
		add_layer("第%d格／独立方正边框" % (i+1),border)
	# All copy and bubble shapes stay separate from pictures and from each other.
	bubble("王都时间地点／底框",Rect2i(24,24,108,42))
	await text_layer("王都时间地点／像素文字","公元1778年\n王都",Vector2i(34,32),90)
	bubble("台词1／独立对话框",Rect2i(24,390,292,98))
	await text_layer("台词1／像素文字","陛下，革命刚刚结束，\n王国百废待兴。\n重建需要钱，国库却已空虚，\n还背着尚未偿清的外债。",Vector2i(36,409),268)
	bubble("台词2／独立对话框",Rect2i(350,18,205,63),[[386,81],[405,81],[398,103]])
	await text_layer("台词2／像素文字","陛下，东边的地精领地里，\n发现了一批水晶。\n或许能解眼下的燃眉之急。",Vector2i(360,29),185)
	bubble("台词3／独立对话框",Rect2i(475,98,80,43),[[488,141],[506,141],[478,154]])
	await text_layer("台词3／像素文字","水晶？\n详细说说。",Vector2i(485,108),60)
	# The fourth numbered source placeholder is an image, not dialogue.
	bubble("水晶说明／独立底框",Rect2i(565,18,100,156))
	var crystal_src := Image.load_from_file(ROOT + "/docs/art/comic/crystal-review-20261203/crystal-concept-v1.png")
	var crystal := crystal_src.get_region(Rect2i(110,50,470,775))
	crystal.convert(Image.FORMAT_RGBA8)
	crystal.resize(47,77,Image.INTERPOLATE_NEAREST)
	for y in crystal.get_height():
		for x in crystal.get_width():
			var c := crystal.get_pixel(x,y)
			if c.g < c.r+0.06 or c.b < c.r+0.04: crystal.set_pixel(x,y,Color.TRANSPARENT)
	var crystal_layer := blank()
	crystal_layer.blend_rect(crystal,Rect2i(Vector2i.ZERO,crystal.get_size()),Vector2i(592,24))
	add_layer("插图4／已选青蓝水晶（独立）",crystal_layer)
	await text_layer("说明5／像素文字","它可以驱动\n大型魔法机械，\n也可以直接作为\n货币进行交易。",Vector2i(573,104),84)
	bubble("台词6／独立对话框",Rect2i(350,222,143,88),[[380,310],[399,310],[405,347]])
	await text_layer("台词6／像素文字","这是好事。\n哈克南良男爵，\n就由你派人前往，\n设法取得这些水晶。",Vector2i(361,237),121)
	bubble("台词7／独立对话框",Rect2i(521,242,144,54),[[568,296],[587,296],[588,324]])
	await text_layer("台词7／像素文字","遵命，陛下。\n我这就去安排。",Vector2i(534,254),118)
	await save_verify()

func save_verify() -> void:
	var doc := Project.new([],"御前会议 · 原线稿保留样稿 v1",SIZE)
	var frame := Frame.new()
	for entry in entries:
		var layer := PixelLayer.new(doc,entry.name)
		layer.index = doc.layers.size(); doc.layers.append(layer)
		frame.cels.append(layer.new_cel_from_image(entry.image))
	doc.frames.append(frame); doc.include_blended_images = true
	Global.projects.append(doc); Global.current_project_index = Global.projects.size()-1
	var pxo := WORK + "/御前会议-v1.pxo"
	if not OpenSave.save_pxo_file(pxo,false,doc): failures.append("PXO save failed")
	var composite := doc.new_empty_image()
	DrawingAlgos.blend_layers(composite,frame,Vector2i.ZERO,doc)
	composite.save_png(OUT + "/comic-native.png")
	var enlarged := composite.duplicate() as Image
	enlarged.resize(1366,1024,Image.INTERPOLATE_NEAREST)
	enlarged.save_png(OUT + "/御前会议-v1.png")
	for i in panels.size():
		var panel := composite.get_region(panels[i])
		panel.resize(panel.get_width()*3,panel.get_height()*3,Image.INTERPOLATE_NEAREST)
		panel.save_png(OUT + "/panel-%d.png" % (i+1))
	OpenSave.open_pxo_file(pxo,false,true)
	await get_tree().process_frame
	var loaded: Project = Global.current_project
	if loaded.layers.size() != entries.size(): failures.append("Layer count differs")
	for i in loaded.layers.size():
		var cel: PixelCel = loaded.frames[0].cels[i]
		var im := blank(); im.blit_rect(cel.image,Rect2i(Vector2i.ZERO,cel.image.get_size()),cel.offset)
		if loaded.layers[i].name != entries[i].name: failures.append("Layer name differs " + str(i))
		if im.get_data() != (entries[i].image as Image).get_data(): failures.append("Layer pixels differ " + str(i))
	var readback := loaded.new_empty_image()
	DrawingAlgos.blend_layers(readback,loaded.frames[0],Vector2i.ZERO,loaded)
	if readback.get_data() != composite.get_data(): failures.append("Composite mismatch")
	for i in panels.size():
		await save_panel(i)
	OpenSave.open_pxo_file(pxo,false,true)
	await get_tree().process_frame
	var names := []
	for entry in entries: names.append(entry.name)
	FileAccess.open(WORK + "/validation.json",FileAccess.WRITE).store_string(JSON.stringify({"software":"Pixelorama 1.2.4 native runtime","layers":names,"panels":panel_records,"texts":text_records,"portraits":portrait_records,"failures":failures,"size":[SIZE.x,SIZE.y],"original_source_layers_preserved_in":"source-import.pxo","generative_portrait_repaint":false},"  "))
	for camera in get_tree().get_nodes_in_group("CanvasCameras"):
		if camera.has_method("fit_to_frame"): camera.fit_to_frame(SIZE)
	await get_tree().create_timer(0.5).timeout
	get_viewport().get_texture().get_image().save_png(OUT + "/pixelorama-editor.png")
	print("COMIC_REVIEW failures=",failures.size()," layers=",loaded.layers.size())
	if OS.get_environment("COMIC_KEEP_OPEN") != "1": get_tree().quit(0 if failures.is_empty() else 1)

func save_panel(index: int) -> void:
	var rect: Rect2i = panels[index]
	var doc := Project.new([],"御前会议 · 第%d格" % (index+1),rect.size)
	var frame := Frame.new()
	var expected := []
	for entry in entries:
		var crop: Image = entry.image.get_region(rect)
		if crop.is_invisible(): continue
		var layer := PixelLayer.new(doc,entry.name)
		layer.index = doc.layers.size(); doc.layers.append(layer)
		frame.cels.append(layer.new_cel_from_image(crop))
		expected.append(crop)
	doc.frames.append(frame); doc.include_blended_images = true
	Global.projects.append(doc); Global.current_project_index = Global.projects.size()-1
	var path := WORK + "/第%d格.pxo" % (index+1)
	if not OpenSave.save_pxo_file(path,false,doc): failures.append("Panel save failed " + str(index))
	OpenSave.open_pxo_file(path,false,true)
	await get_tree().process_frame
	var read: Project = Global.current_project
	if read.layers.size() != expected.size(): failures.append("Panel layer count differs " + str(index))
	for j in read.layers.size():
		var cel: PixelCel = read.frames[0].cels[j]
		var canvas := Image.create(rect.size.x,rect.size.y,false,Image.FORMAT_RGBA8)
		canvas.blit_rect(cel.image,Rect2i(Vector2i.ZERO,cel.image.get_size()),cel.offset)
		if canvas.get_data() != (expected[j] as Image).get_data(): failures.append("Panel pixels differ " + str(index) + "/" + str(j))
	panel_records.append({"file":path,"layers":read.layers.size(),"size":[rect.size.x,rect.size.y]})
