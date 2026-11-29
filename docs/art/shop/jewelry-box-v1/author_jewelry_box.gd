extends Node
## AI-assisted native Pixelorama pixel draft. Flat albedo only; no baked illumination.
const OUT := "/Users/a488/Documents/ChatGPT/16days/docs/art/shop/jewelry-box-v1"
const SIZE := Vector2i(128,80)
const CAMERA := Vector3(0,-24,2.65)
const TARGET := Vector3(0,0.3,0.28)
const EDGE := Color("553a2b")
const MIRROR_KEYS := {"box_left":"box_right","box_right":"box_left","velvet_left":"velvet_right","velvet_right":"velvet_left","hinge_left":"hinge_right","hinge_right":"hinge_left"}
const W := 1.32
const D := 0.62
const H := 0.13
const LID_ANGLE_DEGREES := 100.0
var forward: Vector3
var camera_right: Vector3
var camera_up: Vector3
var scale_px := 1.0
var offset_px := Vector2.ZERO
var pieces: Array[Dictionary] = []
var faces: Array[Dictionary] = []
var depth := PackedFloat32Array()
var ownership := PackedInt32Array()
var visible_images: Array[Image] = []
func _ready():
	build.call_deferred()
func piece(key:String,label:String,family:String="wood") -> int:
	pieces.append({"key":key,"label":label,"family":family})
	return pieces.size()-1
func place(point:Vector3,lid:bool) -> Vector3:
	if not lid:return point
	var lean := deg_to_rad(LID_ANGLE_DEGREES-90.0)
	return Vector3(point.x,D+point.y*sin(lean)-point.z*cos(lean),H+point.y*cos(lean)+point.z*sin(lean))
func face(owner:int,vertices:Array):
	var normal:Vector3=(vertices[1]-vertices[0]).cross(vertices[2]-vertices[0]).normalized()
	var center := Vector3.ZERO
	for v:Vector3 in vertices:center+=v/vertices.size()
	if normal.dot(CAMERA-center)>0.0:faces.append({"vertices":vertices,"normal":normal,"owner":owner})
func box(owner:int,lo:Vector3,hi:Vector3,lid:bool=false):
	var x0:=lo.x;var x1:=hi.x;var y0:=lo.y;var y1:=hi.y;var z0:=lo.z;var z1:=hi.z
	var quads:Array=[
		[Vector3(x0,y0,z0),Vector3(x1,y0,z0),Vector3(x1,y0,z1),Vector3(x0,y0,z1)],
		[Vector3(x1,y1,z0),Vector3(x0,y1,z0),Vector3(x0,y1,z1),Vector3(x1,y1,z1)],
		[Vector3(x1,y0,z0),Vector3(x1,y1,z0),Vector3(x1,y1,z1),Vector3(x1,y0,z1)],
		[Vector3(x0,y1,z0),Vector3(x0,y0,z0),Vector3(x0,y0,z1),Vector3(x0,y1,z1)],
		[Vector3(x0,y0,z1),Vector3(x1,y0,z1),Vector3(x1,y1,z1),Vector3(x0,y1,z1)],
		[Vector3(x0,y1,z0),Vector3(x1,y1,z0),Vector3(x1,y0,z0),Vector3(x0,y0,z0)]]
	for q:Array in quads:
		var points:Array=[]
		for v:Vector3 in q:points.append(place(v,lid))
		face(owner,points)
func cushion(owner:int,x0:float,x1:float,y0:float,y1:float,z0:float,z1:float,lid:bool=false):
	var c:=0.020
	var outline:Array[Vector2]=[Vector2(x0+c,y0),Vector2(x1-c,y0),Vector2(x1,y0+c),Vector2(x1,y1-c),Vector2(x1-c,y1),Vector2(x0+c,y1),Vector2(x0,y1-c),Vector2(x0,y0+c)]
	var top:Array=[]
	for p:Vector2 in outline:top.append(place(Vector3(p.x,p.y,z1),lid))
	face(owner,top)
	for i in outline.size():
		var a:=outline[i];var b:=outline[(i+1)%outline.size()]
		face(owner,[place(Vector3(a.x,a.y,z0),lid),place(Vector3(b.x,b.y,z0),lid),place(Vector3(b.x,b.y,z1),lid),place(Vector3(a.x,a.y,z1),lid)])
func build_geometry():
	box(piece("box_bottom","盒身 · 底板"),Vector3(-W/2,0,0),Vector3(W/2,D,0.035))
	box(piece("box_back","盒壁 · 后壁"),Vector3(-W/2,D-0.035,0.035),Vector3(W/2,D,H))
	box(piece("box_left","盒壁 · 左壁"),Vector3(-W/2,0.035,0.035),Vector3(-W/2+0.035,D-0.035,H))
	box(piece("box_right","盒壁 · 右壁"),Vector3(W/2-0.035,0.035,0.035),Vector3(W/2,D-0.035,H))
	cushion(piece("velvet_floor","红绒 · 底部软垫","velvet"),-W/2+0.05,W/2-0.05,0.05,D-0.05,0.045,H+0.006)
	box(piece("velvet_left","红绒 · 左内壁","velvet"),Vector3(-W/2+0.035,0.04,0.05),Vector3(-W/2+0.043,D-0.04,H-0.014))
	box(piece("velvet_right","红绒 · 右内壁","velvet"),Vector3(W/2-0.043,0.04,0.05),Vector3(W/2-0.035,D-0.04,H-0.014))
	box(piece("box_front","盒身 · 前壁与口沿"),Vector3(-W/2,0,0.035),Vector3(W/2,0.035,H))
	box(piece("lid_wood","盒盖 · 木框与厚度"),Vector3(-W/2,0,0),Vector3(W/2,D,0.035),true)
	cushion(piece("lid_velvet","红绒 · 盒盖软垫","velvet"),-W/2+0.055,W/2-0.055,0.055,D-0.055,0.035,0.047,true)
	box(piece("hinge_left","连接件 · 左合页","brass"),Vector3(-0.43,D-0.054,H-0.008),Vector3(-0.34,D-0.005,H+0.008))
	box(piece("hinge_right","连接件 · 右合页","brass"),Vector3(0.34,D-0.054,H-0.008),Vector3(0.43,D-0.005,H+0.008))

func project(point: Vector3) -> Vector3:
	var local := point-CAMERA
	var z := local.dot(forward)
	return Vector3(local.dot(camera_right)/z,-local.dot(camera_up)/z,z)


func configure_projection() -> void:
	forward = (TARGET-CAMERA).normalized()
	camera_right = forward.cross(Vector3(0,0,1)).normalized()
	camera_up = camera_right.cross(forward).normalized()
	var low := Vector2(INF,INF)
	var high := Vector2(-INF,-INF)
	for face: Dictionary in faces:
		for p: Vector3 in face.vertices:
			var q := project(p)
			low = low.min(Vector2(q.x,q.y))
			high = high.max(Vector2(q.x,q.y))
	scale_px = minf(104.0/(high.x-low.x),54.0/(high.y-low.y))
	offset_px = (Vector2(SIZE)-((high-low)*scale_px))*0.5-low*scale_px


func screen_point(point: Vector3) -> Vector3:
	var q := project(point)
	return Vector3(q.x*scale_px+offset_px.x,q.y*scale_px+offset_px.y,q.z)


func material(face:Dictionary,position:Vector3) -> Color:
	var family:String=pieces[face.owner].family
	if family=="velvet":
		# Tiny pigment/fibre variation, independent of face normal and light direction.
		var sx:=int(floor(absf(position.x)*210.0))
		var sy:=int(floor((position.y+position.z)*190.0))
		var mark:=(sx*17+sy*31+sx*sy)%71
		if mark==0:return Color("91364a")
		if mark==5:return Color("862c40")
		return Color("8c3044")
	if family=="brass":return Color("a08048")
	var n:Vector3=face.normal
	if absf(n.x)>0.5:return Color("835338")
	if n.z>0.5:return Color("9a6847")
	return Color("925d3d")

func cross_2d(a: Vector2,b: Vector2) -> float:
	return a.x*b.y-a.y*b.x


func triangle(face: Dictionary, a: Vector3,b: Vector3,c: Vector3, use_local_depth := false, local_depth := PackedFloat32Array(), image: Image = null) -> void:
	var pa := screen_point(a)
	var pb := screen_point(b)
	var pc := screen_point(c)
	var p0 := Vector2(pa.x,pa.y)
	var p1 := Vector2(pb.x,pb.y)
	var p2 := Vector2(pc.x,pc.y)
	var area := cross_2d(p1-p0,p2-p0)
	if absf(area) < 0.0001:return
	var lo := p0.min(p1).min(p2).floor()
	var hi := p0.max(p1).max(p2).ceil()
	for y in range(maxi(0,int(lo.y)),mini(SIZE.y,int(hi.y)+1)):
		for x in range(maxi(0,int(lo.x)),mini(SIZE.x,int(hi.x)+1)):
			var p := Vector2(x+0.5,y+0.5)
			var wb := cross_2d(p-p0,p2-p0)/area
			var wc := cross_2d(p1-p0,p-p0)/area
			var wa := 1.0-wb-wc
			if minf(wa,minf(wb,wc)) < -0.000001:continue
			var reciprocal := wa/pa.z+wb/pb.z+wc/pc.z
			var z := 1.0/reciprocal
			var index := y*SIZE.x+x
			if use_local_depth:
				if z >= local_depth[index]:continue
				local_depth[index] = z
			else:
				if z >= depth[index]:continue
				depth[index] = z
				ownership[index] = face.owner
			var position := (a*(wa/pa.z)+b*(wb/pb.z)+c*(wc/pc.z))/reciprocal
			var target: Image = image if use_local_depth else visible_images[face.owner]
			target.set_pixel(x,y,material(face,position))


func edge_line(face: Dictionary,a: Vector3,b: Vector3) -> void:
	var p0 := screen_point(a)
	var p1 := screen_point(b)
	var steps := maxi(1,ceili(Vector2(p1.x-p0.x,p1.y-p0.y).length()*1.5))
	for i in range(steps+1):
		var t := float(i)/steps
		var p := Vector2i(roundi(lerpf(p0.x,p1.x,t)),roundi(lerpf(p0.y,p1.y,t)))
		if p.x < 0 or p.x >= SIZE.x or p.y < 0 or p.y >= SIZE.y:continue
		var index := p.y*SIZE.x+p.x
		if ownership[index] != face.owner:continue
		var z := 1.0/lerpf(1.0/p0.z,1.0/p1.z,t)
		if z > depth[index]+0.015:continue
		visible_images[face.owner].set_pixelv(p,EDGE)


func index_of(key:String) -> int:
	for i in pieces.size():
		if pieces[i].key==key:return i
	return -1
func mirror_visible():
	var aligned:Array[Image]=[]
	for _i in pieces.size():aligned.append(Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8))
	for y in SIZE.y:
		for x in range(SIZE.x/2):
			var owner:=ownership[y*SIZE.x+x]
			if owner<0:continue
			var target:=index_of(MIRROR_KEYS.get(pieces[owner].key,pieces[owner].key))
			var colour:=visible_images[owner].get_pixel(x,y)
			aligned[owner].set_pixel(x,y,colour)
			aligned[target].set_pixel(SIZE.x-1-x,y,colour)
	visible_images=aligned
func complete_symmetry(img:Image,i:int,originals:Array[Image]) -> Image:
	var key:String=pieces[i].key
	if key in ["box_right","velvet_right","hinge_right"]:
		var copy:=Image.new();copy.copy_from(originals[index_of(MIRROR_KEYS[key])]);copy.flip_x();return copy
	if not MIRROR_KEYS.has(key):
		for y in SIZE.y:
			for x in range(SIZE.x/2):img.set_pixel(SIZE.x-1-x,y,img.get_pixel(x,y))
	return img
func raster_faces(owner:int=-1,complete:Image=null,local_depth:PackedFloat32Array=PackedFloat32Array()):
	for f:Dictionary in faces:
		if owner>=0 and f.owner!=owner:continue
		var v:Array=f.vertices
		for i in range(1,v.size()-1):triangle(f,v[0],v[i],v[i+1],owner>=0,local_depth,complete)
func build():
	await get_tree().create_timer(1.5).timeout
	var main:=get_tree().current_scene
	if is_instance_valid(main.get("splash_dialog")):(main.get("splash_dialog") as Window).hide()
	build_geometry();configure_projection()
	depth.resize(SIZE.x*SIZE.y);depth.fill(INF)
	ownership.resize(SIZE.x*SIZE.y);ownership.fill(-1)
	for _i in pieces.size():visible_images.append(Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8))
	raster_faces()
	for i in pieces.size():
		for y in SIZE.y:
			for x in SIZE.x:
				if ownership[y*SIZE.x+x]!=i:visible_images[i].set_pixel(x,y,Color.TRANSPARENT)
	# Wood outlines describe joints, rather than a cast shadow around the velvet.
	for f:Dictionary in faces:
		if pieces[f.owner].family=="velvet":continue
		var v:Array=f.vertices
		for i in v.size():edge_line(f,v[i],v[(i+1)%v.size()])
	mirror_visible()
	DirAccess.make_dir_recursive_absolute(OUT+"/parts")
	DirAccess.make_dir_recursive_absolute(OUT+"/complete-parts")
	var doc:=Project.new([],"红绒珠宝盒 · 空盒样稿",SIZE)
	var frame:=Frame.new()
	var full_doc:=Project.new([],"红绒珠宝盒 · 完整部件原件",SIZE)
	var full_frame:=Frame.new()
	var inventory:Array=[]
	var originals:Array[Image]=[]
	for i in pieces.size():
		var item:Dictionary=pieces[i]
		var visible_index:=-1
		if visible_images[i].get_used_rect().size!=Vector2i.ZERO:
			visible_index=doc.layers.size()
			var layer:=PixelLayer.new(doc,item.label);layer.index=visible_index;doc.layers.append(layer)
			frame.cels.append(layer.new_cel_from_image(visible_images[i]))
		visible_images[i].save_png(OUT+"/parts/"+item.key+".png")
		var original:=Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)
		var local_depth:=PackedFloat32Array();local_depth.resize(SIZE.x*SIZE.y);local_depth.fill(INF)
		raster_faces(i,original,local_depth)
		original=complete_symmetry(original,i,originals);originals.append(original)
		original.save_png(OUT+"/complete-parts/"+item.key+".png")
		var original_layer:=PixelLayer.new(full_doc,item.label);original_layer.index=i;original_layer.visible=item.key=="lid_wood"
		full_doc.layers.append(original_layer);full_frame.cels.append(original_layer.new_cel_from_image(original))
		inventory.append({"key":item.key,"name":item.label,"family":item.family,"visible_layer_index":visible_index,"layer":"parts/"+item.key+".png","complete":"complete-parts/"+item.key+".png"})
	doc.frames.append(frame);doc.include_blended_images=true
	full_doc.frames.append(full_frame);full_doc.include_blended_images=true
	Global.projects.append(full_doc);Global.current_project_index=Global.projects.size()-1
	var full_ok:=OpenSave.save_pxo_file(OUT+"/jewelry-box-complete-parts.pxo",false,full_doc)
	Global.projects.append(doc);Global.current_project_index=Global.projects.size()-1
	var composite:=doc.new_empty_image();DrawingAlgos.blend_layers(composite,frame,Vector2i.ZERO,doc)
	composite.save_png(OUT+"/jewelry-box.png")
	var enlarged:=Image.new();enlarged.copy_from(composite);enlarged.resize(512,320,Image.INTERPOLATE_NEAREST)
	var review:=Image.create(560,368,false,Image.FORMAT_RGBA8);review.fill(Color("343238"))
	review.blend_rect(enlarged,Rect2i(0,0,512,320),Vector2i(24,24));review.save_png(OUT+"/box-review-4x.png")
	var contact:=Image.create(552,((pieces.size()+1)/2)*184+16,false,Image.FORMAT_RGBA8);contact.fill(Color("343238"))
	for i in originals.size():
		var view:=Image.new();view.copy_from(originals[i]);view.resize(256,160,Image.INTERPOLATE_NEAREST)
		contact.blend_rect(view,Rect2i(0,0,256,160),Vector2i(12+(i%2)*276,12+(i/2)*184))
	contact.save_png(OUT+"/layer-review.png")
	var ok:=OpenSave.save_pxo_file(OUT+"/jewelry-box.pxo",false,doc)
	var f:=FileAccess.open(OUT+"/manifest.json",FileAccess.WRITE)
	f.store_string(JSON.stringify({"size":[SIZE.x,SIZE.y],"view":"front, weak perspective, bilateral symmetry","lid_open_degrees":LID_ANGLE_DEGREES,"layers":inventory,"mirror_pairs":MIRROR_KEYS,"lighting":"flat albedo only; no baked lighting, AO, cast shadows or gradients","status":"independent_draft_visual_review_pending","reference":"Sullivans Auctions, vintage inlaid jewellery box: open lid and red padded lining structure only","normal_maps":"pending_visual_approval","runtime_integration":"not_adopted"},"\t"));f.close()
	OpenSave.open_pxo_file(OUT+"/jewelry-box.pxo",false,true)
	await get_tree().create_timer(0.5).timeout
	for camera in get_tree().get_nodes_in_group("CanvasCameras"):
		if camera.has_method("fit_to_frame"):camera.fit_to_frame(SIZE)
	await get_tree().create_timer(0.5).timeout
	get_viewport().get_texture().get_image().save_png(OUT+"/pixelorama-source-editor.png")
	print("JEWELRY_BOX_NATIVE_SAVED ",ok," full=",full_ok," assembly_layers=",doc.layers.size()," complete_parts=",pieces.size()," bounds=",composite.get_used_rect())
	get_tree().quit(0 if ok and full_ok else 1)
