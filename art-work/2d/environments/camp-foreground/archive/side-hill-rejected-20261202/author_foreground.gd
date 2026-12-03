extends Node
## 在 Pixelorama 1.2.4 原生 Project/PixelLayer/Frame 中绘制、导出、回读。
## 用户 2026-12-02 授权：截图右前方背影、暗坡与花草，非纯黑，轻微呼吸。
const ROOT := "/Users/a488/Documents/ChatGPT/16days"
const WORK := ROOT + "/art-work/2d/environments/camp-foreground"
const OUT := ROOT + "/game/camp/art/foreground"
var errors: Array[String] = []
var reports: Array = []
func _ready() -> void: run.call_deferred()
func blank(sz: Vector2i) -> Image: return Image.create(sz.x,sz.y,false,Image.FORMAT_RGBA8)
func poly(im: Image, coords: Array, color: String) -> void:
	var points := PackedVector2Array()
	for pair in coords: points.append(Vector2(pair[0],pair[1]))
	for y in im.get_height():
		for x in im.get_width():
			if Geometry2D.is_point_in_polygon(Vector2(x+0.5,y+0.5),points): im.set_pixel(x,y,Color(color))
func line(im: Image, a: Vector2i, b: Vector2i, col: Color) -> void:
	var steps := maxi(absi(b.x-a.x),absi(b.y-a.y))
	for n in range(steps+1):
		var v := Vector2i(Vector2(a).lerp(Vector2(b),float(n)/maxi(1,steps)).round())
		if Rect2i(Vector2i.ZERO,im.get_size()).has_point(v): im.set_pixelv(v,col)
func person_layers() -> Array:
	var body := blank(Vector2i(160,300))
	# 背对营地、左侧略偏头；肩线、颈、头与外套轮廓取用户黑影概念。
	poly(body,[[24,93],[31,85],[43,83],[52,77],[99,78],[110,84],[122,85],[131,94],[135,118],[133,151],[129,189],[127,248],[129,282],[28,282],[30,255],[26,205],[22,155]],"#18171b")
	poly(body,[[24,96],[36,90],[41,123],[37,170],[33,226],[31,277],[28,282],[27,220],[22,153]],"#29272d")
	poly(body,[[43,96],[54,87],[96,88],[110,100],[116,147],[118,194],[116,254],[122,282],[38,282],[42,258],[43,211],[45,160]],"#201e24")
	poly(body,[[117,96],[125,98],[131,121],[129,172],[124,226],[126,276],[129,282],[117,282],[115,245],[119,191]],"#121216")
	# 双脚与袍摆分开，脚底 y294；同一坡顶真实 alpha 支撑。
	poly(body,[[48,279],[65,279],[65,290],[61,294],[44,294],[44,290]],"#121216")
	poly(body,[[91,279],[107,279],[110,288],[117,290],[118,294],[94,294]],"#151419")
	var folds := blank(Vector2i(160,300))
	poly(folds,[[38,95],[47,87],[56,92],[53,99],[47,134],[44,175],[35,221],[40,164],[42,124]],"#36333a")
	poly(folds,[[56,93],[97,90],[109,103],[93,98],[72,100]],"#3b373f")
	poly(folds,[[100,112],[105,145],[100,182],[103,230],[114,275],[107,260],[96,226],[95,184]],"#2a272e")
	poly(folds,[[64,143],[59,186],[61,228],[51,277],[47,291],[54,241],[53,192]],"#151419")
	var head := blank(Vector2i(160,300))
	poly(head,[[47,61],[53,57],[92,57],[101,69],[98,85],[87,91],[65,88],[51,80]],"#1c1a20")
	poly(head,[[42,30],[48,18],[57,9],[66,5],[77,8],[86,17],[96,21],[104,29],[107,45],[104,61],[98,72],[86,80],[66,78],[53,70],[48,58],[45,46]],"#17161b")
	# 头发以少量成簇轮廓交代，不新增面部或身份饰物。
	poly(head,[[39,28],[47,19],[56,12],[64,4],[73,2],[84,9],[95,18],[108,21],[105,27],[114,31],[108,37],[111,47],[104,55],[99,45],[95,32],[82,28],[72,21],[58,28],[51,37],[42,42]],"#242128")
	poly(head,[[46,25],[60,12],[68,7],[74,8],[83,14],[74,12],[67,13],[59,21],[50,28]],"#3b363d")
	poly(head,[[46,35],[53,31],[50,47],[53,60],[55,67],[49,61],[46,49]],"#302c34")
	return [body,folds,head]
func hill_layers() -> Array:
	var hill := blank(Vector2i(640,360))
	var ridge := [[221,360],[263,339],[298,322],[326,300],[354,284],[374,271],[396,257],[418,247],[443,240],[470,235],[490,235],[520,235],[535,237],[554,251],[587,279],[615,302],[640,313],[640,360]]
	poly(hill,ridge,"#25271e")
	hill.save_png(OUT+"/hillside-support.png")
	var soil := blank(Vector2i(640,360))
	poly(soil,[[265,340],[305,325],[342,302],[381,279],[414,266],[448,265],[482,278],[515,296],[554,310],[598,326],[640,332],[640,360],[260,360]],"#302c23")
	poly(soil,[[303,347],[355,323],[398,306],[435,303],[475,311],[511,329],[574,349],[640,354],[640,360],[300,360]],"#1d2019")
	var moss := blank(Vector2i(640,360))
	poly(moss,[[269,336],[299,320],[328,298],[355,283],[375,269],[397,255],[420,246],[444,239],[470,234],[491,234],[520,234],[536,236],[556,252],[544,248],[531,245],[505,242],[475,243],[452,246],[430,253],[407,260],[386,272],[369,285],[348,295],[321,313],[301,328]],"#303d27")
	poly(moss,[[542,242],[556,252],[587,278],[615,300],[640,313],[640,320],[615,309],[584,289],[551,264]],"#2c3824")
	var plants := blank(Vector2i(640,360))
	# 成簇草叶保留坡面支撑，不悬空；小花复用正式战场现成图，不创作新花型。
	for tuft in [[295,323],[324,303],[354,286],[379,270],[404,254],[438,242],[472,237],[535,239],[568,266],[603,294],[627,310]]:
		var a := Vector2i(tuft[0],tuft[1])
		for k in 5:
			var tip := a + Vector2i((k-2)*3,-7-(k%3)*3)
			line(plants,a,tip,Color("#35452b") if k%2==0 else Color("#263720"))
		line(plants,a+Vector2i(-4,1),a+Vector2i(-9,-6),Color("#405035"))
	# 从现有泥土地表取纹理并压暗，仅落在土层内部。
	var dirt := Image.load_from_file(ROOT+"/game/battle/art/terrain/ground/dirt.png")
	for y in soil.get_height():
		for x in soil.get_width():
			if soil.get_pixel(x,y).a<0.5: continue
			var c := dirt.get_pixel(x%dirt.get_width(),y%dirt.get_height())
			var value := (c.r+c.g+c.b)/3.0
			var shade := Color("#302c23") if value>0.4 else Color("#27271e")
			soil.set_pixel(x,y,shade)
	var flower := Image.load_from_file(ROOT+"/game/battle/art/terrain/flowers/flower-0-0.png")
	flower.convert(Image.FORMAT_RGBA8)
	for y in flower.get_height():
		for x in flower.get_width():
			var c := flower.get_pixel(x,y)
			if c.a > 0:
				var l := (c.r+c.g+c.b)/3.0
				var shade := Color("#677055") if l>0.55 else Color("#3b4b31")
				shade.a = c.a
				flower.set_pixel(x,y,shade)
	flower = flower.get_region(flower.get_used_rect())
	flower.resize(flower.get_width()*3,flower.get_height()*3,Image.INTERPOLATE_NEAREST)
	for a in [Vector2i(342,282),Vector2i(404,245),Vector2i(447,233),Vector2i(555,252),Vector2i(583,276)]:
		plants.blend_rect(flower,Rect2i(Vector2i.ZERO,flower.get_size()),a)
	return [hill,soil,moss,plants]
func shifted_breath(source: Image, frame: int) -> Image:
	var result := blank(source.get_size())
	var breath := (1.0-cos(TAU*float(frame)/12.0))*0.5
	for y in source.get_height():
		for x in source.get_width():
			var c := source.get_pixel(x,y)
			if c.a==0: continue
			var dy := int(round(breath*1.5*clampf((260.0-y)/180.0,0.0,1.0)))
			result.set_pixel(x,maxi(0,y-dy),c)
	return result
func save_project(title: String, layers: Array, names: Array, frame_count: int, file_base: String) -> void:
	var sz: Vector2i = layers[0].get_size()
	var doc := Project.new([],title,sz)
	doc.fps=3
	for layer_name in names:
		var layer := PixelLayer.new(doc,layer_name)
		layer.index=doc.layers.size()
		doc.layers.append(layer)
	var sheet := blank(Vector2i(sz.x*frame_count,sz.y))
	var expected: Array = []
	for f in frame_count:
		var frame := Frame.new()
		var images: Array = []
		for i in layers.size():
			var im: Image = shifted_breath(layers[i],f) if frame_count>1 else layers[i]
			frame.cels.append(doc.layers[i].new_cel_from_image(im))
			images.append(im)
		doc.frames.append(frame)
		expected.append(images)
		var composite := doc.new_empty_image()
		DrawingAlgos.blend_layers(composite,frame,Vector2i.ZERO,doc)
		sheet.blit_rect(composite,Rect2i(Vector2i.ZERO,sz),Vector2i(f*sz.x,0))
		composite.save_png(WORK+"/"+file_base+"-%02d.png"%f)
	if frame_count>1: doc.animation_tags.append(AnimationTag.new("Breathing",Color("#819266"),1,frame_count))
	doc.order_layers()
	doc.include_blended_images=true
	Global.projects.append(doc)
	Global.current_project_index=Global.projects.size()-1
	var path := WORK+"/"+file_base+".pxo"
	if not OpenSave.save_pxo_file(path,false,doc): errors.append("save: "+path)
	sheet.save_png(OUT+"/"+file_base+".png")
	OpenSave.open_pxo_file(path,false,true)
	await get_tree().process_frame
	var loaded: Project=Global.current_project
	if loaded.layers.size()!=names.size() or loaded.frames.size()!=frame_count: errors.append("structure: "+file_base)
	for f in frame_count:
		for i in names.size():
			var cel: PixelCel=loaded.frames[f].cels[i]
			var im:=blank(sz)
			im.blend_rect(cel.image,Rect2i(Vector2i.ZERO,cel.image.get_size()),cel.offset)
			if loaded.layers[i].name!=names[i] or im.get_data()!=expected[f][i].get_data(): errors.append("pixels: %s/%d/%d"%[file_base,f,i])
		var flat:=loaded.new_empty_image()
		DrawingAlgos.blend_layers(flat,loaded.frames[f],Vector2i.ZERO,loaded)
		if flat.get_data()!=sheet.get_region(Rect2i(f*sz.x,0,sz.x,sz.y)).get_data(): errors.append("composite: %s/%d"%[file_base,f])
	reports.append({"file":path,"frames":frame_count,"layers":names,"pixel_and_composite_readback":true})
func run() -> void:
	await get_tree().create_timer(1.0).timeout
	var main:=get_tree().current_scene
	if is_instance_valid(main.get("splash_dialog")): main.get("splash_dialog").hide()
	await save_project("Camp foreground hillside",hill_layers(),["暗坡基底","土层阴影","坡缘苔草","前景草叶与同源小花"],1,"hillside")
	await save_project("Camp foreground observer - breathing",person_layers(),["外套背影","布料暗部与肩线","头发与头颈"],12,"observer-breathing")
	for camera in get_tree().get_nodes_in_group("CanvasCameras"):
		if camera.has_method("fit_to_frame"): camera.fit_to_frame(Vector2i(160,300))
	Global.animation_timeline.play_animation(true,true)
	await get_tree().create_timer(1.0).timeout
	get_viewport().get_texture().get_image().save_png(WORK+"/pixelorama-editor.png")
	FileAccess.open(WORK+"/validation.json",FileAccess.WRITE).store_string(JSON.stringify({"software":"Pixelorama 1.2.4 native runtime","documents":reports,"failures":errors},"  "))
	print("CAMP_PIXELORAMA failures=",errors.size())
	# 留在实际编辑器中供作者查看、播放和继续编辑，批处理可通过参数关闭。
	if OS.get_environment("CAMP_AUTHOR_BATCH")=="1": get_tree().quit(0 if errors.is_empty() else 1)
