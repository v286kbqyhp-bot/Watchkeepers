extends Node
## Selected A display case, original padded lid and floor, authored in native Pixelorama.
## Flat albedo is separate from the geometric soft-padding normal map. No baked illumination.

const OUT := "/Users/a488/Documents/ChatGPT/16days/docs/art/shop/display-box-v4"
const SIZE := Vector2i(128, 80)
const CAMERA := Vector3(0.0, -24.0, 2.65) ## 拉远绘制视点，减弱前后收缩；不是 Godot 场景相机。
const TARGET := Vector3(0.0, 0.35, 0.40)
const W := 2.10
const D := 0.90
const H := 0.14
const EDGE := Color("4e3528")
const POSE_DEGREES := 14.0 ## 参考 A 可支起斜放的盒身；正面无左右偏转。
const LID_OPEN_DEGREES := 176.0
const LID_PAD_RISE := 0.11 ## 软包中央相对边缘的鼓起量，绘图相对单位。
const FLOOR_PAD_RISE := 0.065
const MIRROR_KEYS := {"body_left":"body_right","body_right":"body_left","hinge_left":"hinge_right","hinge_right":"hinge_left","foot_left":"foot_right","foot_right":"foot_left"}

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
var visible_normals: Array[Image] = []


func _ready() -> void:
	build.call_deferred()


func piece(key: String, label: String, family := "walnut") -> int:
	pieces.append({"key": key, "label": label, "family": family})
	return pieces.size() - 1


func posed(p: Vector3) -> Vector3:
	var angle := deg_to_rad(POSE_DEGREES)
	return Vector3(p.x,p.y*cos(angle)-p.z*sin(angle),p.y*sin(angle)+p.z*cos(angle))


func positioned(p: Vector3,lid := false) -> Vector3:
	if not lid:return posed(p)
	var lean := deg_to_rad(LID_OPEN_DEGREES-90.0)
	return posed(Vector3(p.x,D+p.y*sin(lean)-p.z*cos(lean),H+p.y*cos(lean)+p.z*sin(lean)))


func add_face(owner: int,points: Array,normals_: Array = []):
	var normal: Vector3 = (points[1]-points[0]).cross(points[2]-points[0]).normalized()
	var center := Vector3.ZERO
	for p: Vector3 in points:center += p/points.size()
	if normal.dot(CAMERA-center) <= 0.0:return
	var entry := {"owner":owner,"vertices":points,"normal":normal}
	if not normals_.is_empty():entry["smooth_normals"]=normals_
	faces.append(entry)


func box(owner: int,low: Vector3,high: Vector3,lid := false):
	var x0:=low.x;var x1:=high.x;var y0:=low.y;var y1:=high.y;var z0:=low.z;var z1:=high.z
	var quads: Array = [
		[Vector3(x0,y0,z0),Vector3(x1,y0,z0),Vector3(x1,y0,z1),Vector3(x0,y0,z1)],
		[Vector3(x1,y1,z0),Vector3(x0,y1,z0),Vector3(x0,y1,z1),Vector3(x1,y1,z1)],
		[Vector3(x1,y0,z0),Vector3(x1,y1,z0),Vector3(x1,y1,z1),Vector3(x1,y0,z1)],
		[Vector3(x0,y1,z0),Vector3(x0,y0,z0),Vector3(x0,y0,z1),Vector3(x0,y1,z1)],
		[Vector3(x0,y0,z1),Vector3(x1,y0,z1),Vector3(x1,y1,z1),Vector3(x0,y1,z1)],
		[Vector3(x0,y1,z0),Vector3(x1,y1,z0),Vector3(x1,y0,z0),Vector3(x0,y0,z0)]]
	for q: Array in quads:
		var points: Array = []
		for p: Vector3 in q:points.append(positioned(p,lid))
		add_face(owner,points)


func pad_point(u: float,v: float,rect: Rect2,base: float,rise: float,lid: bool) -> Vector3:
	var half := rect.size*0.5
	var center := rect.position+half
	var radius := minf(0.06,half.y*0.2)
	var y := v*half.y
	var half_width := half.x
	if absf(y)>half.y-radius:
		var corner_y := absf(y)-(half.y-radius)
		half_width = half.x-radius+sqrt(maxf(0.0,radius*radius-corner_y*corner_y))
	var dome := sqrt(maxf(0.0,(1.0-pow(u,4.0))*(1.0-pow(v,4.0))))
	var corner_fold := exp(-pow((absf(u)-0.83)/0.14,2.0)-pow((absf(v)-0.81)/0.17,2.0))
	var crease := -0.004*corner_fold*pow(sin((absf(u)-absf(v))*14.0),2.0)
	return positioned(Vector3(center.x+u*half_width,center.y+y,base+rise*dome+crease),lid)


func pad_normal(u: float,v: float,rect: Rect2,base: float,rise: float,lid: bool) -> Vector3:
	const E := 0.0015
	var du := pad_point(minf(u+E,1.0),v,rect,base,rise,lid)-pad_point(maxf(u-E,-1.0),v,rect,base,rise,lid)
	var dv := pad_point(u,minf(v+E,1.0),rect,base,rise,lid)-pad_point(u,maxf(v-E,-1.0),rect,base,rise,lid)
	return du.cross(dv).normalized()


func padded_surface(owner: int,rect: Rect2,base: float,rise: float,lid: bool):
	const COLS := 64
	const ROWS := 40
	var points: Array[Vector3] = []
	var normals_: Array[Vector3] = []
	for row in ROWS+1:
		var v := -1.0+2.0*row/ROWS
		for col in COLS+1:
			var u := -1.0+2.0*col/COLS
			points.append(pad_point(u,v,rect,base,rise,lid))
			normals_.append(pad_normal(u,v,rect,base,rise,lid))
	for row in ROWS:
		for col in COLS:
			var a := row*(COLS+1)+col
			var b := a+1
			var c := a+COLS+2
			var d := a+COLS+1
			add_face(owner,[points[a],points[b],points[c]],[normals_[a],normals_[b],normals_[c]])
			add_face(owner,[points[a],points[c],points[d]],[normals_[a],normals_[c],normals_[d]])


func wedge_foot(owner: int,x0: float,x1: float):
	var y0 := 0.12
	var y1 := D*cos(deg_to_rad(POSE_DEGREES))-0.06
	var h0 := y0*tan(deg_to_rad(POSE_DEGREES))
	var h1 := y1*tan(deg_to_rad(POSE_DEGREES))
	var a:=Vector3(x0,y0,0);var b:=Vector3(x1,y0,0);var c:=Vector3(x1,y1,0);var d:=Vector3(x0,y1,0)
	var e:=Vector3(x0,y0,h0);var f:=Vector3(x1,y0,h0);var g:=Vector3(x1,y1,h1);var h:=Vector3(x0,y1,h1)
	for q: Array in [[a,b,f,e],[b,c,g,f],[c,d,h,g],[d,a,e,h],[e,f,g,h]]:add_face(owner,q)


func hinge_barrel(owner: int,x0: float,x1: float,y: float,z: float,radius: float):
	# Horizontal cylinder around the hinge pin; normals come from its actual curved surface.
	for i in 20:
		var a := TAU*float(i)/20.0
		var b := TAU*float(i+1)/20.0
		var na := Vector3(0,cos(a),sin(a))
		var nb := Vector3(0,cos(b),sin(b))
		var p0 := posed(Vector3(x1,y+radius*cos(a),z+radius*sin(a)))
		var p1 := posed(Vector3(x0,y+radius*cos(a),z+radius*sin(a)))
		var p2 := posed(Vector3(x0,y+radius*cos(b),z+radius*sin(b)))
		var p3 := posed(Vector3(x1,y+radius*cos(b),z+radius*sin(b)))
		add_face(owner,[p0,p1,p2],[posed(na),posed(na),posed(nb)])
		add_face(owner,[p0,p2,p3],[posed(na),posed(nb),posed(nb)])


func mounted_hinge(key: String,label_: String,center: float):
	var owner := piece(key,label_,"brass")
	box(owner,Vector3(center-0.11,D-0.080,H+0.004),Vector3(center+0.11,D-0.002,H+0.017))
	box(owner,Vector3(center-0.11,0.008,0.041),Vector3(center+0.11,0.105,0.052),true)
	hinge_barrel(owner,center-0.12,center+0.12,D-0.005,H+0.027,0.034)


func lock_point(x: float,z: float) -> Vector3:
	var border := minf(0.132-absf(x),minf(z-0.010,0.158-z))
	return posed(Vector3(x,-0.006-minf(maxf(border,0.0),0.018),z))


func lock_normal(x: float,z: float) -> Vector3:
	const E := 0.001
	var du := lock_point(x+E,z)-lock_point(x-E,z)
	var dv := lock_point(x,z+E)-lock_point(x,z-E)
	return du.cross(dv).normalized()


func front_lock():
	# Simple brass key escutcheon, seated on the existing front lip. The keyhole is a real cutout.
	var owner := piece("lock_front","锁扣 · 前沿黄铜锁板与锁孔","brass")
	const COLS := 40
	const ROWS := 22
	for row in ROWS:
		var z0 := lerpf(0.010,0.158,float(row)/ROWS)
		var z1 := lerpf(0.010,0.158,float(row+1)/ROWS)
		for col in COLS:
			var x0 := lerpf(-0.132,0.132,float(col)/COLS)
			var x1 := lerpf(-0.132,0.132,float(col+1)/COLS)
			var x := (x0+x1)*0.5
			var z := (z0+z1)*0.5
			if absf(x)>0.114 and (z<0.028 or z>0.140):continue
			if Vector2(x,z-0.111).length()<0.033 or (absf(x)<0.013 and z>0.0525 and z<0.111):continue
			var a := lock_point(x0,z0)
			var b := lock_point(x1,z0)
			var c := lock_point(x1,z1)
			var d := lock_point(x0,z1)
			var na := lock_normal(x0,z0)
			var nb := lock_normal(x1,z0)
			var nc := lock_normal(x1,z1)
			var nd := lock_normal(x0,z1)
			add_face(owner,[a,b,c],[na,nb,nc])
			add_face(owner,[a,c,d],[na,nc,nd])


func build_geometry():
	box(piece("body_bottom","盒身 · 底板"),Vector3(-W/2,0,0),Vector3(W/2,D,0.035))
	box(piece("body_back","盒壁 · 后壁"),Vector3(-W/2,D-0.04,0.035),Vector3(W/2,D,H))
	box(piece("body_left","盒壁 · 左壁"),Vector3(-W/2,0.04,0.035),Vector3(-W/2+0.04,D-0.04,H))
	box(piece("body_right","盒壁 · 右壁"),Vector3(W/2-0.04,0.04,0.035),Vector3(W/2,D-0.04,H))
	padded_surface(piece("floor_pad","红绒软包 · 盒底","velvet"),Rect2(-W/2+0.05,0.05,W-0.10,D-0.10),0.075,FLOOR_PAD_RISE,false)
	box(piece("body_front","盒身 · 前壁与口沿"),Vector3(-W/2,0,0.035),Vector3(W/2,0.04,H))
	box(piece("lid_wood","盒盖 · 木框与背板"),Vector3(-W/2,0,0),Vector3(W/2,D,0.04),true)
	padded_surface(piece("lid_pad","红绒软包 · 凸起上盖","velvet"),Rect2(-W/2+0.055,0.055,W-0.11,D-0.11),0.042,LID_PAD_RISE,true)
	mounted_hinge("hinge_left","连接件 · 左铰链叶片与转轴",-0.58)
	mounted_hinge("hinge_right","连接件 · 右铰链叶片与转轴",0.58)
	front_lock()
	wedge_foot(piece("foot_left","支脚 · 左侧楔脚"),-W/2+0.08,-W/2+0.17)
	wedge_foot(piece("foot_right","支脚 · 右侧楔脚"),W/2-0.17,W/2-0.08)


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
	scale_px = minf(100.0/(high.x-low.x),54.0/(high.y-low.y))
	offset_px = (Vector2(SIZE)-((high-low)*scale_px))*0.5-low*scale_px


func screen_point(point: Vector3) -> Vector3:
	var q := project(point)
	return Vector3(q.x*scale_px+offset_px.x,q.y*scale_px+offset_px.y,q.z)


func material(face: Dictionary,position: Vector3) -> Color:
	var family: String = pieces[face.owner].family
	if family == "velvet":
		# Two-pixel fibre clusters in a deep wine pigment; shading stays in Godot.
		var fx := int(floor(absf(position.x)*32.0))
		var fy := int(floor((position.y+position.z)*30.0))
		var fibre := posmod(fx*19+fy*31+fx*fy,131)
		if fibre < 2:return Color("7e243b")
		if fibre == 13:return Color("701a31")
		return Color("782039")
	if family == "brass":return Color("b18b4a")
	var grain := position.z if absf(face.normal.y)>0.5 else position.y
	for i in 4:
		var curve := i*0.27+0.12+0.012*sin(absf(position.x)*4.0+i*1.7)
		if absf(grain-curve)<0.006 and sin(absf(position.x)*7.0+i)>0.3:return Color("774a30")
	return Color("8d5833")


func cross_2d(a: Vector2,b: Vector2) -> float:
	return a.x*b.y-a.y*b.x


func triangle(face: Dictionary, a: Vector3,b: Vector3,c: Vector3, use_local_depth := false, local_depth := PackedFloat32Array(), image: Image = null, normal_image: Image = null) -> void:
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
			var normal_target: Image = normal_image if use_local_depth else visible_normals[face.owner]
			var n: Vector3 = face.normal
			if face.has("smooth_normals"):
				var sn: Array = face.smooth_normals
				n = ((sn[0]*(wa/pa.z)+sn[1]*(wb/pb.z)+sn[2]*(wc/pc.z))/reciprocal).normalized()
			var view_normal := Vector3(n.dot(camera_right),n.dot(camera_up),n.dot(-forward)).normalized()
			if pieces[face.owner].family == "velvet":
				var fx := int(floor(absf(position.x)*145.0))
				var fy := int(floor((position.y+position.z)*150.0))
				var fibre_x := 0.0
				var fibre_y := 0.0
				# At the rolled silhouette, keep the 2D normal on the visible hemisphere.
				view_normal.z = maxf(view_normal.z,0.003)
				view_normal = (view_normal+Vector3(fibre_x,fibre_y,0)).normalized()
			normal_target.set_pixel(x,y,Color(view_normal.x*0.5+0.5,view_normal.y*0.5+0.5,view_normal.z*0.5+0.5,1.0))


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


func piece_index(key: String) -> int:
	for i in pieces.size():
		if pieces[i].key == key:
			return i
	return -1


func reflect_normal(colour: Color) -> Color:
	if colour.a == 0.0:return colour
	var red := 0.5 if absf(colour.r-0.5)<0.003 else 1.0-colour.r
	return Color(red,colour.g,colour.b,colour.a)


func align_visible_symmetry() -> void:
	var aligned: Array[Image] = []
	var aligned_normals: Array[Image] = []
	for _i in pieces.size():
		aligned.append(Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8))
		aligned_normals.append(Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8))
	for y in SIZE.y:
		for x in range(SIZE.x / 2):
			var owner := ownership[y*SIZE.x+x]
			if owner < 0:continue
			var paired := piece_index(MIRROR_KEYS.get(pieces[owner].key,pieces[owner].key))
			assert(paired >= 0)
			var colour := visible_images[owner].get_pixel(x,y)
			var normal := visible_normals[owner].get_pixel(x,y)
			aligned[owner].set_pixel(x,y,colour)
			aligned[paired].set_pixel(SIZE.x-1-x,y,colour)
			aligned_normals[owner].set_pixel(x,y,normal)
			aligned_normals[paired].set_pixel(SIZE.x-1-x,y,reflect_normal(normal))
	visible_images = aligned
	visible_normals = aligned_normals


func align_complete_symmetry(image: Image, index: int, originals: Array[Image], is_normal := false) -> Image:
	var key: String = pieces[index].key
	if key in ["body_right","hinge_right","foot_right"]:
		var left_index := piece_index(MIRROR_KEYS[key])
		assert(left_index >= 0 and left_index < originals.size())
		var mirrored := Image.new()
		mirrored.copy_from(originals[left_index])
		mirrored.flip_x()
		if is_normal:
			for y in SIZE.y:
				for x in SIZE.x:mirrored.set_pixel(x,y,reflect_normal(mirrored.get_pixel(x,y)))
		return mirrored
	if not MIRROR_KEYS.has(key):
		for y in SIZE.y:
			for x in range(SIZE.x / 2):
				var colour := image.get_pixel(x,y)
				image.set_pixel(SIZE.x-1-x,y,reflect_normal(colour) if is_normal else colour)
	return image


func add_native_layer(doc: Project, frame: Frame, name_: String, image: Image, visible_ := true):
	var layer := PixelLayer.new(doc,name_)
	layer.index = doc.layers.size()
	layer.visible = visible_
	doc.layers.append(layer)
	frame.cels.append(layer.new_cel_from_image(image))


func save_native(doc: Project, path_: String) -> bool:
	Global.projects.append(doc)
	Global.current_project_index = Global.projects.size()-1
	doc.include_blended_images = true
	return OpenSave.save_pxo_file(OUT.path_join(path_),false,doc)


func build() -> void:
	await get_tree().create_timer(1.5).timeout
	var main := get_tree().current_scene
	if is_instance_valid(main.get("splash_dialog")):(main.get("splash_dialog") as Window).hide()
	build_geometry()
	configure_projection()
	depth.resize(SIZE.x*SIZE.y);depth.fill(INF)
	ownership.resize(SIZE.x*SIZE.y);ownership.fill(-1)
	for _i in pieces.size():
		visible_images.append(Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8))
		visible_normals.append(Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8))
	for face: Dictionary in faces:
		var v: Array = face.vertices
		for j in range(1,v.size()-1):triangle(face,v[0],v[j],v[j+1])
	for owner in pieces.size():
		for y in SIZE.y:
			for x in SIZE.x:
				if ownership[y*SIZE.x+x] != owner:
					visible_images[owner].set_pixel(x,y,Color.TRANSPARENT)
					visible_normals[owner].set_pixel(x,y,Color.TRANSPARENT)
	# No dark outline is painted into the source. Godot derives contact edges.
	align_visible_symmetry()
	for folder in ["parts","normals","complete-parts","complete-normals"]:DirAccess.make_dir_recursive_absolute(OUT.path_join(folder))
	var doc := Project.new([],"陈列盒 · 红绒软包样稿",SIZE)
	var frame := Frame.new()
	var normal_doc := Project.new([],"陈列盒 · 软包法线原层",SIZE)
	var normal_frame := Frame.new()
	var complete_doc := Project.new([],"陈列盒 · 完整部件原件",SIZE)
	var complete_frame := Frame.new()
	var complete_normal_doc := Project.new([],"陈列盒 · 完整部件法线",SIZE)
	var complete_normal_frame := Frame.new()
	var originals: Array[Image] = []
	var original_normals: Array[Image] = []
	var inventory: Array = []
	var contact := Image.create(552,pieces.size()*176+16,false,Image.FORMAT_RGBA8)
	contact.fill(Color("343238"))
	for i in pieces.size():
		var entry: Dictionary = pieces[i]
		var visible_index := -1
		if visible_images[i].get_used_rect().size != Vector2i.ZERO:
			visible_index = doc.layers.size()
			add_native_layer(doc,frame,entry.label,visible_images[i])
			add_native_layer(normal_doc,normal_frame,"法线 · "+entry.label,visible_normals[i])
		visible_images[i].save_png(OUT+"/parts/"+entry.key+".png")
		visible_normals[i].save_png(OUT+"/normals/"+entry.key+"_normal.png")
		var complete := Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)
		var complete_normal := Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)
		var local_depth := PackedFloat32Array();local_depth.resize(SIZE.x*SIZE.y);local_depth.fill(INF)
		for face: Dictionary in faces:
			if face.owner != i:continue
			var v: Array = face.vertices
			for j in range(1,v.size()-1):triangle(face,v[0],v[j],v[j+1],true,local_depth,complete,complete_normal)
		complete = align_complete_symmetry(complete,i,originals)
		complete_normal = align_complete_symmetry(complete_normal,i,original_normals,true)
		originals.append(complete);original_normals.append(complete_normal)
		complete.save_png(OUT+"/complete-parts/"+entry.key+".png")
		complete_normal.save_png(OUT+"/complete-normals/"+entry.key+"_normal.png")
		add_native_layer(complete_doc,complete_frame,entry.label,complete,entry.key=="lid_wood")
		add_native_layer(complete_normal_doc,complete_normal_frame,"法线 · "+entry.label,complete_normal,entry.key=="lid_wood")
		for variant in 2:
			var thumb := Image.new();thumb.copy_from(complete if variant==0 else complete_normal)
			thumb.resize(256,160,Image.INTERPOLATE_NEAREST)
			contact.blend_rect(thumb,Rect2i(0,0,256,160),Vector2i(8+variant*280,8+i*176))
		inventory.append({"name":entry.label,"key":entry.key,"visible_layer_index":visible_index,"layer":"parts/"+entry.key+".png","normal":"normals/"+entry.key+"_normal.png","complete":"complete-parts/"+entry.key+".png","complete_normal":"complete-normals/"+entry.key+"_normal.png"})
	contact.save_png(OUT+"/layer-review.png")
	doc.frames.append(frame);normal_doc.frames.append(normal_frame)
	complete_doc.frames.append(complete_frame);complete_normal_doc.frames.append(complete_normal_frame)
	var composed := doc.new_empty_image();DrawingAlgos.blend_layers(composed,frame,Vector2i.ZERO,doc)
	var composed_normal := normal_doc.new_empty_image();DrawingAlgos.blend_layers(composed_normal,normal_frame,Vector2i.ZERO,normal_doc)
	composed.save_png(OUT+"/display-box.png");composed_normal.save_png(OUT+"/display_box_normal.png")
	for variant in 2:
		var enlarged := Image.new();enlarged.copy_from(composed if variant==0 else composed_normal)
		enlarged.resize(SIZE.x*4,SIZE.y*4,Image.INTERPOLATE_NEAREST)
		var board := Image.create(SIZE.x*4+48,SIZE.y*4+48,false,Image.FORMAT_RGBA8);board.fill(Color("343238"))
		board.blend_rect(enlarged,Rect2i(Vector2i.ZERO,enlarged.get_size()),Vector2i(24,24))
		board.save_png(OUT+("/box-albedo-4x.png" if variant==0 else "/box-normal-4x.png"))
	var ok := save_native(doc,"display-box.pxo")
	var normal_ok := save_native(normal_doc,"display-box-normal.pxo")
	var complete_ok := save_native(complete_doc,"display-box-complete-parts.pxo")
	var complete_normal_ok := save_native(complete_normal_doc,"display-box-complete-normals.pxo")
	var file := FileAccess.open(OUT+"/manifest.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"size":[SIZE.x,SIZE.y],"view":"front, no yaw, weak perspective","selected_reference":"A / London Fine 18.7200-8; solid padded velvet lid replaces glass at author request","pose_degrees":POSE_DEGREES,"lid_open_degrees":LID_OPEN_DEGREES,"lid_padding_rise":LID_PAD_RISE,"floor_padding_rise":FLOOR_PAD_RISE,"padding":"rounded rectangular dome, corner compression; smooth geometric padding normals; fibre pigment clusters are separate from illumination","layers":inventory,"mirror_pairs":MIRROR_KEYS,"lighting":"flat albedo pigment only, all illumination calculated in Godot","normal_format":"OpenGL +X +Y +Z, smooth geometric pillow normals","status":"hinges_and_lock_user_review_pending","revision_scope":"Only paired hinges and front lock; existing body, padding and lid pose retained","user_structure_choice":"Keep A flip-lid padded case, widen and recline lid; 2026-11-29","game_asset_adoption":false,"author_date":"2026-11-29"},"\t"));file.close()
	OpenSave.open_pxo_file(OUT+"/display-box.pxo",false,true)
	await get_tree().create_timer(0.5).timeout
	for camera in get_tree().get_nodes_in_group("CanvasCameras"):
		if camera.has_method("fit_to_frame"):camera.fit_to_frame(SIZE)
	await get_tree().create_timer(0.5).timeout
	get_viewport().get_texture().get_image().save_png(OUT+"/pixelorama-source-editor.png")
	print("DISPLAY_BOX_V4_SAVED ",ok," normal=",normal_ok," complete=",complete_ok," full_normals=",complete_normal_ok," layers=",doc.layers.size()," parts=",pieces.size())
	get_tree().quit(0 if ok and normal_ok and complete_ok and complete_normal_ok else 1)
