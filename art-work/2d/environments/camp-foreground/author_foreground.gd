extends Node
## 在 Pixelorama 1.2.4 原生 Project/PixelLayer/Frame 中绘制、导出、回读。
## 营地近景的像素原稿。宽圆帽顶和肩领表现旧黑袍的转向，布面遮住整个头颈。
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
# 袍子的肩、腰、下摆沿用原站姿和半身构图。帽兜是一整块蒙住头颈的布。
const COAT_REST := [[24,93],[31,85],[43,83],[52,77],[99,78],[110,84],[122,85],[131,94],[135,118],[139,160],[145,218],[153,294],[160,400],[0,400],[5,290],[13,210],[18,155]]
const COAT_TURN := [[41,105],[45,97],[54,91],[65,83],[93,78],[100,79],[109,83],[116,91],[121,117],[123,161],[131,217],[145,294],[159,400],[0,400],[8,290],[20,209],[32,151]]
const COAT_NEAR := [[27,105],[34,96],[46,90],[62,83],[96,78],[109,79],[122,82],[131,90],[134,117],[137,159],[143,217],[152,294],[159,400],[0,400],[6,290],[14,209],[21,155]]
const MANTLE_REST := [[28,92],[44,83],[54,77],[72,80],[95,77],[110,84],[122,87],[129,99],[126,118],[107,127],[86,130],[58,132],[35,126],[26,115]]
const MANTLE_TURN := [[41,103],[48,94],[63,85],[78,83],[93,78],[103,80],[111,84],[117,94],[120,114],[108,125],[92,131],[70,141],[45,139],[39,125]]
const MANTLE_NEAR := [[26,105],[39,94],[58,85],[78,83],[96,78],[112,79],[126,86],[133,96],[133,113],[118,121],[98,128],[66,139],[34,139],[25,127]]
# 闭合 Bézier 轮廓。每三个控制点画一段，第一段与末段沿冠顶共享水平切线。
# 背面下缘的布量落在右肩，斜向离场时由左上帽背连到近侧肩领。
const HOOD_REST := [
	[72,7], [86,7],[96,11],[102,21], [109,32],[108,44],[109,55],
	[110,64],[112,71],[110,78], [108,83],[103,87],[95,89],
	[84,92],[65,91],[57,85], [51,81],[48,77],[46,72],
	[44,65],[43,56],[41,47], [38,34],[40,24],[46,17],
	[52,10],[59,7],[72,7],
]
const HOOD_TURN := [
	[84,8], [97,8],[105,14],[110,24], [115,34],[116,43],[115,54],
	[115,63],[112,71],[109,77], [107,83],[103,87],[96,89],
	[85,92],[68,91],[61,86], [55,83],[52,80],[50,75],
	[48,68],[48,59],[49,50], [49,37],[50,27],[56,19],
	[62,11],[72,8],[84,8],
]
const HOOD_NEAR := [
	[92,14], [106,14],[114,20],[118,30], [122,40],[122,49],[121,59],
	[121,69],[118,77],[114,85], [111,91],[105,95],[97,96],
	[82,98],[62,94],[52,88], [47,85],[44,82],[45,77],
	[46,68],[51,59],[53,50], [53,39],[54,31],[60,24],
	[67,17],[79,14],[92,14],
]

func rounded_hood(controls: Array) -> Array:
	var outline: Array = []
	for i in range(0,controls.size()-1,3):
		var start: Vector2 = controls[i]
		for step in 10:
			outline.append(start.bezier_interpolate(controls[i+1],controls[i+2],controls[i+3],step/10.0))
	return outline

func paint_silhouette(image: Image, outline: Array) -> void:
	# 以像素中心扫描。曲线端点只归一条边，水平线穿过顶点时仍能填实整段布面。
	for y in image.get_height():
		var row := y+0.5
		var cuts := PackedFloat64Array()
		var previous: Vector2 = outline.back()
		for point: Vector2 in outline:
			if (previous.y <= row and row < point.y) or (point.y <= row and row < previous.y):
				cuts.append(lerpf(previous.x,point.x,(row-previous.y)/(point.y-previous.y)))
			previous = point
		cuts.sort()
		for i in range(0,cuts.size()-1,2):
			var left := clampi(ceili(cuts[i]-0.5),0,image.get_width())
			var right := clampi(ceili(cuts[i+1]-0.5),0,image.get_width())
			if right > left: image.fill_rect(Rect2i(left,y,right-left,1),Color.BLACK)

func turn_outline(back: Array, crossing: Array, near_pose: Array, amount: float) -> Array:
	var result: Array = []
	for i in back.size():
		var a := Vector2(back[i][0],back[i][1])
		var b := Vector2(crossing[i][0],crossing[i][1])
		var c := Vector2(near_pose[i][0],near_pose[i][1])
		# 两段在肩膀交叠时共享切线，动作连续穿过中间姿态。
		if amount < 0.5:
			result.append(a.cubic_interpolate(b,a,c,amount*2.0))
		else:
			result.append(b.cubic_interpolate(c,a,c,amount*2.0-1.0))
	return result

func hooded_pose(turn := 0.0, stride := 0.0) -> Array:
	var hood_angle := smoothstep(0.0,0.92,turn)
	var shoulders := smoothstep(0.08,0.98,turn)
	var coat := turn_outline(COAT_REST,COAT_TURN,COAT_NEAR,shoulders)
	var hips := turn_outline(COAT_REST,COAT_TURN,COAT_NEAR,smoothstep(0.22,1.0,turn))
	for i in coat.size():
		var top: Vector2 = coat[i]
		coat[i] = top.lerp(hips[i],smoothstep(125.0,255.0,top.y))
	var mantle := turn_outline(MANTLE_REST,MANTLE_TURN,MANTLE_NEAR,shoulders)
	var hood := rounded_hood(turn_outline(HOOD_REST,HOOD_TURN,HOOD_NEAR,hood_angle))
	# 转身最后四分之一将重心交给支撑脚，下一帧直接接同一支撑相的下坡第一步。
	var load_weight := smoothstep(0.72,1.0,turn)
	var gait := stride-0.69
	var sway := sin(gait)*load_weight
	var dip := (1.0-cos(2.0*gait))*load_weight
	var pivot := -2.6*sin(PI*turn)
	for outline in [coat,mantle]:
		for i in outline.size():
			var p: Vector2 = outline[i]
			var upper := 1.0-smoothstep(120.0,310.0,p.y)
			var shoulder_side := clampf((p.x-77.0)/48.0,-1.0,1.0)
			var hem := (1.0-upper)*(1.0-smoothstep(295.0,400.0,p.y))
			p.x += upper*(pivot+2.3*sway) + hem*sin(gait-0.60)*load_weight*2.2
			p.y += upper*(dip+2.35*sway*shoulder_side)
			outline[i] = p
	for i in hood.size(): hood[i] += Vector2(pivot+1.8*sway,0.86*dip)
	var robe := blank(Vector2i(160,400))
	var shoulders_layer := blank(Vector2i(160,400))
	var closed_hood := blank(Vector2i(160,400))
	paint_silhouette(robe,coat)
	paint_silhouette(shoulders_layer,mantle)
	paint_silhouette(closed_hood,hood)
	return [robe,shoulders_layer,closed_hood]

func image_luma_span(im: Image) -> Vector2:
	var low:=1.0
	var high:=0.0
	for y in im.get_height():
		for x in im.get_width():
			var c:=im.get_pixel(x,y)
			var lum:=(c.r+c.g+c.b)/3.0
			low=minf(low,lum)
			high=maxf(high,lum)
	return Vector2(low,maxf(low+0.01,high))
func hill_layers() -> Array:
	var ground := blank(Vector2i(640,360))
	# 右下镜头前的连续地表，向左上远缘收窄；不是侧视拱顶与横向地层带。
	var outline := [[215,360],[259,341],[306,316],[350,288],[382,263],[404,244],[423,234],[447,232],[477,237],[512,246],[551,258],[590,271],[640,284],[640,360]]
	poly(ground,outline,"#1d2419")
	ground.save_png(OUT+"/hillside-support.png")
	var soil := blank(Vector2i(640,360))
	var moss := blank(Vector2i(640,360))
	var plants := blank(Vector2i(640,360))
	var dirt := Image.load_from_file(ROOT+"/game/battle/art/terrain/ground/dirt.png")
	var grass := Image.load_from_file(ROOT+"/game/battle/art/terrain/ground/grass.png")
	var dirt_span:=image_luma_span(dirt)
	var grass_span:=image_luma_span(grass)
	for y in ground.get_height():
		for x in ground.get_width():
			if ground.get_pixel(x,y).a<0.5: continue
			# 地表采样随深度远密近疏；纹理铺在上表面，指向远端而非沿轮廓画条带。
			var depth := clampf((y-230.0)/130.0,0,1)
			var perspective := lerpf(0.5,2.8,depth)
			var tx := posmod(int((x-435)/perspective),dirt.get_width())
			var ty := posmod(int(110.0/(depth+0.38)),dirt.get_height())
			var c := dirt.get_pixel(tx,ty)
			var lum := inverse_lerp(dirt_span.x,dirt_span.y,(c.r+c.g+c.b)/3.0)
			var shade := Color("#292c20") if lum>0.38 else Color("#20251b")
			if lum>0.70: shade=Color("#343525")
			soil.set_pixel(x,y,shade.darkened(depth*0.16))
			var g := grass.get_pixel(posmod(tx,grass.get_width()),posmod(ty,grass.get_height()))
			var green_luma:=inverse_lerp(grass_span.x,grass_span.y,(g.r+g.g+g.b)/3.0)
			if g.g>g.r*1.12 and green_luma>0.62:
				moss.set_pixel(x,y,Color("#2b3522").darkened(depth*0.12))
	# 草丛分布于整个坡面，近处更大、疏，远处更细密；不沿轮廓等距排队。
	for tuft in [[420,241,5],[443,246,5],[397,264,7],[457,266,8],[502,278,8],[372,291,10],[425,302,11],[566,299,10],[329,326,13],[478,337,14],[597,339,15]]:
		var a := Vector2i(tuft[0],tuft[1])
		var h := int(tuft[2])
		for k in 5:
			var tip := a + Vector2i((k-2)*h/4,-h+(k%2)*h/3)
			line(plants,a,tip,Color("#35432a") if k%2==0 else Color("#283520"))
		line(plants,a+Vector2i(-3,1),a+Vector2i(-h,-h/2),Color("#3b4830"))
	var flower := Image.load_from_file(ROOT+"/game/battle/art/terrain/flowers/flower-0-0.png")
	flower.convert(Image.FORMAT_RGBA8)
	flower=flower.get_region(flower.get_used_rect())
	for y in flower.get_height():
		for x in flower.get_width():
			var c:=flower.get_pixel(x,y)
			if c.a>0:
				var shade:=Color("#77745a")
				shade.a=c.a
				flower.set_pixel(x,y,shade)
	for spec in [[402,256,2],[449,251,2],[377,286,3],[425,300,3],[340,323,4],[566,303,4]]:
		var bloom:=flower.duplicate()
		bloom.resize(flower.get_width()*spec[2],flower.get_height()*spec[2],Image.INTERPOLATE_NEAREST)
		plants.blend_rect(bloom,Rect2i(Vector2i.ZERO,bloom.get_size()),Vector2i(spec[0],spec[1]))
	return [ground,soil,moss,plants]
func sample_deformation(source: Image, lateral: float, vertical: float, fade_start: float, fade_span: float) -> Image:
	# 输出像素反向取样，避免逐源像素前推时，取整跃迁把目标行留空。
	# 原位移曲线仍为 y_out=y_src+vertical*weight(y_src)，x同理。
	# 曲线斜率接近1；4次固定点迭代后以最近邻采样，保持硬像素、原色与透明轮廓。
	var result:=blank(source.get_size())
	for y in source.get_height():
		var source_y:=float(y)
		for iteration in 4:
			var weight:=clampf((fade_start-source_y)/fade_span,0,1)
			source_y=float(y)-vertical*weight
		var sample_y:=int(round(source_y))
		if sample_y<0 or sample_y>=source.get_height(): continue
		var weight:=clampf((fade_start-source_y)/fade_span,0,1)
		for x in source.get_width():
			var sample_x:=int(round(float(x)-lateral*weight))
			if sample_x<0 or sample_x>=source.get_width(): continue
			result.set_pixel(x,y,source.get_pixel(sample_x,sample_y))
	return result
func shifted_walk(source: Image, frame: int) -> Image:
	var phase:=TAU*frame/12.0
	return sample_deformation(source,sin(phase)*1.7,(1-cos(phase*2))*0.8,330,240)
func shifted_breath(source: Image, frame: int) -> Image:
	var breath:=(1.0-cos(TAU*float(frame)/12.0))*0.5
	return sample_deformation(source,0,-breath*1.5,260,180)
func save_project(title: String, layers: Array, names: Array, frame_count: int, file_base: String) -> void:
	var sz: Vector2i = layers[0].get_size()
	var doc := Project.new([],title,sz)
	var downhill := file_base in ["observer-turn-right","observer-walking-right"]
	var columns := 15 if downhill else frame_count
	var rows := ceili(float(frame_count)/columns)
	var reference_frames := PackedInt32Array()
	var reference_count := mini(12,frame_count)
	for i in reference_count:
		reference_frames.append(roundi(float(i)*(frame_count-1)/maxi(1,reference_count-1)))
	var initial_errors := errors.size()
	doc.fps=30 if downhill else (6 if "walking" in file_base else 3)
	for layer_name in names:
		var layer := PixelLayer.new(doc,layer_name)
		layer.index=doc.layers.size()
		doc.layers.append(layer)
	var sheet := blank(sz*Vector2i(columns,rows))
	var expected: Array = []
	for f in frame_count:
		var frame := Frame.new()
		var images: Array = []
		var source_layers := layers
		if file_base=="observer-turn-right":
			source_layers=hooded_pose(float(f)/(frame_count-1))
		elif file_base=="observer-walking-right":
			source_layers=hooded_pose(1.0,TAU*float(f)/frame_count)
		for i in layers.size():
			var im: Image = source_layers[i]
			if file_base in ["observer-walking","observer-breathing"]:
				im = shifted_walk(im,f) if "walking" in file_base else shifted_breath(im,f)
			frame.cels.append(doc.layers[i].new_cel_from_image(im))
			images.append(im)
		doc.frames.append(frame)
		expected.append(images)
		var composite := doc.new_empty_image()
		DrawingAlgos.blend_layers(composite,frame,Vector2i.ZERO,doc)
		sheet.blit_rect(composite,Rect2i(Vector2i.ZERO,sz),sz*Vector2i(f%columns,f/columns))
		var reference := reference_frames.find(f)
		if reference >= 0: composite.save_png(WORK+"/"+file_base+"-%02d.png"%reference)
	if frame_count>1: doc.animation_tags.append(AnimationTag.new("Turn right" if file_base=="observer-turn-right" else ("Walking" if "walking" in file_base else "Breathing"),Color("#819266"),1,frame_count))
	doc.order_layers()
	doc.include_blended_images=true
	Global.projects.append(doc)
	Global.current_project_index=Global.projects.size()-1
	var path := WORK+"/"+file_base+".pxo"
	if not OpenSave.save_pxo_file(path,false,doc): errors.append("save: "+path)
	var atlas_path := OUT+"/"+file_base+".png"
	if sheet.save_png(atlas_path)!=OK: errors.append("export: "+atlas_path)
	var exported := Image.load_from_file(atlas_path)
	if exported == null or exported.get_size() != sheet.get_size():
		errors.append("atlas size: "+atlas_path)
		return
	exported.convert(Image.FORMAT_RGBA8)
	OpenSave.open_pxo_file(path,false,true)
	await get_tree().process_frame
	var loaded: Project=Global.current_project
	if loaded.layers.size()!=names.size() or loaded.frames.size()!=frame_count or loaded.fps!=doc.fps: errors.append("structure: "+file_base)
	for f in frame_count:
		for i in names.size():
			var cel: PixelCel=loaded.frames[f].cels[i]
			var im:=blank(sz)
			im.blend_rect(cel.image,Rect2i(Vector2i.ZERO,cel.image.get_size()),cel.offset)
			if loaded.layers[i].name!=names[i] or im.get_data()!=expected[f][i].get_data(): errors.append("pixels: %s/%d/%d"%[file_base,f,i])
		var flat:=loaded.new_empty_image()
		DrawingAlgos.blend_layers(flat,loaded.frames[f],Vector2i.ZERO,loaded)
		var cell := Rect2i(sz*Vector2i(f%columns,f/columns),sz)
		if flat.get_data()!=exported.get_region(cell).get_data(): errors.append("composite: %s/%d"%[file_base,f])
	reports.append({"file":path,"frames":frame_count,"fps":doc.fps,"columns":columns,"rows":rows,"reference_frames":Array(reference_frames),"layers":names,"pixel_and_composite_readback":errors.size()==initial_errors})
func run() -> void:
	await get_tree().create_timer(1.0).timeout
	var main:=get_tree().current_scene
	if is_instance_valid(main.get("splash_dialog")): main.get("splash_dialog").hide()
	var actor_only := OS.get_environment("CAMP_AUTHOR_ACTOR_ONLY") == "1"
	if not actor_only:
		await save_project("Camp foreground hillside",hill_layers(),["透视地表轮廓","纵深土面纹理","地表苔草","远小近大的草叶与同源花点"],1,"hillside")
	var back := hooded_pose()
	var names := ["黑袍","肩披","圆顶封闭帽兜"]
	await save_project("Camp observer - approaching",back,names,12,"observer-walking")
	await save_project("Camp observer - resting",back,names,12,"observer-breathing")
	await save_project("Camp observer - turning downhill",back,names,45,"observer-turn-right")
	await save_project("Camp observer - walking downhill",back,names,60,"observer-walking-right")
	for camera in get_tree().get_nodes_in_group("CanvasCameras"):
		if camera.has_method("fit_to_frame"): camera.fit_to_frame(Vector2i(160,400))
	Global.animation_timeline.play_animation(true,true)
	await get_tree().create_timer(1.0).timeout
	get_viewport().get_texture().get_image().save_png(WORK+("/departure-editor.png" if actor_only else "/pixelorama-editor.png"))
	FileAccess.open(WORK+("/departure-validation.json" if actor_only else "/validation.json"),FileAccess.WRITE).store_string(JSON.stringify({"software":"Pixelorama 1.2.4 native runtime","documents":reports,"failures":errors},"  "))
	print("CAMP_PIXELORAMA failures=",errors.size())
	# 留在实际编辑器中供作者查看、播放和继续编辑，批处理可通过参数关闭。
	if OS.get_environment("CAMP_AUTHOR_BATCH")=="1": get_tree().quit(0 if errors.is_empty() else 1)
