extends Node
## AI-assisted pixel draft made inside Pixelorama's native authoring environment.
## Perspective geometry controls the contour and occlusion. All face colours are flat.

const OUT := "/Users/a488/Documents/ChatGPT/16days/docs/art/shop/counter-v7"
const SIZE := Vector2i(560, 224)
const CAMERA := Vector3(0.0, -24.0, 2.65) ## 拉远绘制视点，减弱前后收缩；不是 Godot 场景相机。
const TARGET := Vector3(0.0, 0.75, 1.12)
const HEIGHT_GAIN := 0.40 ## 柜体绘图相对单位：中层抬高一半，上沿抬高全量，板材厚度保持。
const W := 6.8
const D := 1.5
const H := 1.77
const EDGE := Color("553a2b")
const MIRROR_KEYS := {
	"left_side": "right_side", "right_side": "left_side",
	"divider_1": "divider_3", "divider_3": "divider_1",
	"left_end_frame": "right_end_frame", "right_end_frame": "left_end_frame"
}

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


func raised_height(value: float) -> float:
	if value > 1.5:
		return value + HEIGHT_GAIN
	if value > 0.8:
		return value + HEIGHT_GAIN * 0.5
	return value


func box(owner: int, low: Vector3, high: Vector3) -> void:
	var x0 := low.x
	var y0 := low.y
	var z0 := raised_height(low.z)
	var x1 := high.x
	var y1 := high.y
	var z1 := raised_height(high.z)
	var quads: Array = [
		[Vector3(x0,y0,z0),Vector3(x1,y0,z0),Vector3(x1,y0,z1),Vector3(x0,y0,z1)],
		[Vector3(x1,y1,z0),Vector3(x0,y1,z0),Vector3(x0,y1,z1),Vector3(x1,y1,z1)],
		[Vector3(x1,y0,z0),Vector3(x1,y1,z0),Vector3(x1,y1,z1),Vector3(x1,y0,z1)],
		[Vector3(x0,y1,z0),Vector3(x0,y0,z0),Vector3(x0,y0,z1),Vector3(x0,y1,z1)],
		[Vector3(x0,y0,z1),Vector3(x1,y0,z1),Vector3(x1,y1,z1),Vector3(x0,y1,z1)],
		[Vector3(x0,y1,z0),Vector3(x1,y1,z0),Vector3(x1,y0,z0),Vector3(x0,y0,z0)]
	]
	for vertices: Array in quads:
		var normal: Vector3 = (vertices[1]-vertices[0]).cross(vertices[2]-vertices[0]).normalized()
		var center: Vector3 = (vertices[0]+vertices[1]+vertices[2]+vertices[3])*0.25
		if normal.dot(CAMERA-center) > 0.0:
			faces.append({"vertices":vertices,"normal":normal,"owner":owner})


func build_geometry() -> void:
	# Preserve the accepted cabinet; add the closed rear panel requested by the author.
	var base := piece("base", "底座 · 整块承托与前沿")
	box(base,Vector3(-3.47,-0.07,0.0),Vector3(3.47,D+0.02,0.14))
	var floor_board := piece("lower_floor", "下层底板 · 有深度的水平板")
	box(floor_board,Vector3(-3.4,-0.025,0.14),Vector3(3.4,D,0.23))
	var left := piece("left_side", "左侧板 · 完整厚板")
	box(left,Vector3(-3.4,0.0,0.23),Vector3(-3.28,D,1.68))
	for i in 3:
		var x := -1.7 + 1.7*i
		var divider := piece("divider_%d" % (i+1),"纵向隔板 · %d" % (i+1))
		box(divider,Vector3(x-0.042,0.0,0.23),Vector3(x+0.042,D,1.68))
	var right := piece("right_side", "右侧板 · 有厚度的端板")
	box(right,Vector3(3.28,0.0,0.23),Vector3(3.4,D,1.68))
	var middle := piece("middle_shelf", "中层板 · 前后贯通的板面")
	box(middle,Vector3(-3.4,-0.04,0.845),Vector3(3.4,D,0.925))
	var back := piece("back_support", "后横档 · 背板支撑")
	box(back,Vector3(-3.4,D-0.06,1.57),Vector3(3.4,D,1.68))
	var rear_panel := piece("back_panel", "背板 · 整面封闭木板", "back")
	box(rear_panel,Vector3(-3.4,D,0.14),Vector3(3.4,D+0.055,1.68))
	var front := piece("front_beam", "台面下横梁 · 木材厚度")
	box(front,Vector3(-3.43,-0.065,1.58),Vector3(3.43,0.055,1.68))
	for side: int in [-1,1]:
		var key := "left_end_frame" if side < 0 else "right_end_frame"
		var label := "左侧框 · 榫接边框" if side < 0 else "右侧框 · 榫接边框"
		var end_frame := piece(key,label)
		var x0 := -3.455 if side < 0 else 3.4
		var x1 := -3.4 if side < 0 else 3.455
		box(end_frame,Vector3(x0,0.0,0.23),Vector3(x1,0.11,1.68))
		box(end_frame,Vector3(x0,D-0.11,0.23),Vector3(x1,D,1.68))
		box(end_frame,Vector3(x0,0.11,0.23),Vector3(x1,D-0.11,0.34))
		box(end_frame,Vector3(x0,0.11,1.55),Vector3(x1,D-0.11,1.68))
	var top := piece("tabletop", "台面 · 整块厚木板", "top")
	box(top,Vector3(-3.56,-0.155,1.68),Vector3(3.56,D+0.12,H))
	var top_rim := piece("top_rim", "台面收边 · 下沿木线")
	box(top_rim,Vector3(-3.49,-0.115,1.635),Vector3(3.49,D+0.075,1.68))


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
	scale_px = minf((SIZE.x-20.0)/(high.x-low.x),(SIZE.y-20.0)/(high.y-low.y))
	offset_px = (Vector2(SIZE)-((high-low)*scale_px))*0.5-low*scale_px


func screen_point(point: Vector3) -> Vector3:
	var q := project(point)
	return Vector3(q.x*scale_px+offset_px.x,q.y*scale_px+offset_px.y,q.z)


func material(face: Dictionary, position: Vector3) -> Color:
	# Low-contrast wood pigment only. No directional lighting, AO or painted highlights.
	var key: String = pieces[face.owner].key
	var family: String = pieces[face.owner].family
	var colour := Color("a56b42")
	if family == "top":colour = Color("b47b47")
	elif family == "back":colour = Color("99643e")
	var n: Vector3 = face.normal
	var along := absf(position.x)
	var across := position.z
	var seed := float(piece_index(key)%5)*0.61
	# Uprights and rear boards have vertical fibres; rails and horizontal surfaces follow their boards.
	if family=="back" or (key.begins_with("divider_") or key in ["left_side","right_side","left_end_frame","right_end_frame"]):
		along = position.z
		across = absf(position.x) if absf(n.y)>0.5 else position.y
	elif absf(n.z)>0.5:
		across = position.y
	elif absf(n.x)>0.5:
		along = position.z
		across = position.y
	for i in 22:
		var row := float(i)*0.168+0.035
		var curve := row+0.014*sin(along*3.2+seed+i*1.7)+0.008*sin(along*7.3+i*0.9)
		var stretch := sin(along*3.4+seed+float(i)*2.7)+0.38*sin(along*7.7+i*0.6)
		var distance := absf(across-curve)
		if distance<0.0068 and stretch>0.06:
			return colour.lerp(Color("70452f"),0.36)
		# A short neighbouring fibre makes a small coherent cluster rather than scattered dots.
		if absf(across-curve-0.019)<0.0052 and stretch>0.72:
			return colour.lerp(Color("7c4c32"),0.25)
		if absf(across-curve+0.018)<0.0048 and stretch>1.05:
			return colour.lerp(Color("bf8550"),0.17)
	return colour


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
			var view_normal := Vector3(n.dot(camera_right),n.dot(camera_up),n.dot(-forward)).normalized()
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
	if key in ["right_side","divider_3","right_end_frame"]:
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
		triangle(face,v[0],v[1],v[2])
		triangle(face,v[0],v[2],v[3])
	for owner in pieces.size():
		for y in SIZE.y:
			for x in SIZE.x:
				if ownership[y*SIZE.x+x] != owner:
					visible_images[owner].set_pixel(x,y,Color.TRANSPARENT)
					visible_normals[owner].set_pixel(x,y,Color.TRANSPARENT)
	# All contact shade and exposed edge light are computed by the Godot shader.
	align_visible_symmetry()
	for folder in ["parts","normals","complete-parts","complete-normals"]:DirAccess.make_dir_recursive_absolute(OUT.path_join(folder))
	var doc := Project.new([],"柜台 · 封闭背板",SIZE)
	var frame := Frame.new()
	var normal_doc := Project.new([],"柜台 · OpenGL 法线原层",SIZE)
	var normal_frame := Frame.new()
	var complete_doc := Project.new([],"柜台 · 完整部件原件",SIZE)
	var complete_frame := Frame.new()
	var complete_normal_doc := Project.new([],"柜台 · 完整部件法线",SIZE)
	var complete_normal_frame := Frame.new()
	var originals: Array[Image] = []
	var original_normals: Array[Image] = []
	var inventory: Array = []
	var contact := Image.create(592,pieces.size()*128+16,false,Image.FORMAT_RGBA8)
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
			triangle(face,v[0],v[1],v[2],true,local_depth,complete,complete_normal)
			triangle(face,v[0],v[2],v[3],true,local_depth,complete,complete_normal)
		complete = align_complete_symmetry(complete,i,originals)
		complete_normal = align_complete_symmetry(complete_normal,i,original_normals,true)
		originals.append(complete);original_normals.append(complete_normal)
		complete.save_png(OUT+"/complete-parts/"+entry.key+".png")
		complete_normal.save_png(OUT+"/complete-normals/"+entry.key+"_normal.png")
		add_native_layer(complete_doc,complete_frame,entry.label,complete,entry.key=="tabletop")
		add_native_layer(complete_normal_doc,complete_normal_frame,"法线 · "+entry.label,complete_normal,entry.key=="tabletop")
		for variant in 2:
			var thumb := Image.new();thumb.copy_from(complete if variant==0 else complete_normal)
			thumb.resize(280,112,Image.INTERPOLATE_NEAREST)
			contact.blend_rect(thumb,Rect2i(0,0,280,112),Vector2i(8+variant*296,8+i*128))
		inventory.append({"name":entry.label,"key":entry.key,"visible_layer_index":visible_index,"layer":"parts/"+entry.key+".png","normal":"normals/"+entry.key+"_normal.png","complete":"complete-parts/"+entry.key+".png","complete_normal":"complete-normals/"+entry.key+"_normal.png"})
	contact.save_png(OUT+"/layer-review.png")
	doc.frames.append(frame);normal_doc.frames.append(normal_frame)
	complete_doc.frames.append(complete_frame);complete_normal_doc.frames.append(complete_normal_frame)
	var composed := doc.new_empty_image();DrawingAlgos.blend_layers(composed,frame,Vector2i.ZERO,doc)
	var composed_normal := normal_doc.new_empty_image();DrawingAlgos.blend_layers(composed_normal,normal_frame,Vector2i.ZERO,normal_doc)
	composed.save_png(OUT+"/counter.png");composed_normal.save_png(OUT+"/counter_normal.png")
	for variant in 2:
		var enlarged := Image.new();enlarged.copy_from(composed if variant==0 else composed_normal)
		enlarged.resize(SIZE.x*2,SIZE.y*2,Image.INTERPOLATE_NEAREST)
		var board := Image.create(SIZE.x*2+48,SIZE.y*2+48,false,Image.FORMAT_RGBA8);board.fill(Color("343238"))
		board.blend_rect(enlarged,Rect2i(Vector2i.ZERO,enlarged.get_size()),Vector2i(24,24))
		board.save_png(OUT+("/counter-review-2x.png" if variant==0 else "/normal-review-2x.png"))
	var ok := save_native(doc,"counter.pxo")
	var normal_ok := save_native(normal_doc,"counter-normal.pxo")
	var complete_ok := save_native(complete_doc,"counter-complete-parts.pxo")
	var complete_normal_ok := save_native(complete_normal_doc,"counter-complete-normals.pxo")
	var front_span := absf(screen_point(Vector3(3.4,0.0,raised_height(0.845))).x-screen_point(Vector3(-3.4,0.0,raised_height(0.845))).x)
	var back_span := absf(screen_point(Vector3(3.4,D,raised_height(0.845))).x-screen_point(Vector3(-3.4,D,raised_height(0.845))).x)
	var file := FileAccess.open(OUT+"/manifest.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"size":[SIZE.x,SIZE.y],"rows":2,"columns":4,"view":"front, horizontal rails, reduced perspective, bilateral symmetry","rear_structure":"closed independent back panel","mirror_pairs":MIRROR_KEYS,"camera":str(CAMERA),"target":str(TARGET),"height_gain":HEIGHT_GAIN,"cabinet_relative_height":raised_height(H),"rear_width_ratio":back_span/front_span,"layers":inventory,"lighting":"material pigment only; no painted outlines, AO or highlights; all illumination is runtime","normal_format":"OpenGL +X +Y +Z, camera-space surface normals, geometry-derived; not generated from albedo brightness","normal_transparency":"exactly matches each albedo layer","previous_source":"counter-v6","status":"restrained_wood_grain_user_review_pending","revision_scope":"Low contrast board-direction texture only; original cabinet geometry and normals preserved","game_asset_adoption":false},"\t"));file.close()
	OpenSave.open_pxo_file(OUT+"/counter.pxo",false,true)
	await get_tree().create_timer(0.5).timeout
	for camera in get_tree().get_nodes_in_group("CanvasCameras"):
		if camera.has_method("fit_to_frame"):camera.fit_to_frame(SIZE)
	await get_tree().create_timer(0.5).timeout
	get_viewport().get_texture().get_image().save_png(OUT+"/pixelorama-source-editor.png")
	print("COUNTER_V7_SAVED ",ok," normal=",normal_ok," complete=",complete_ok," full_normals=",complete_normal_ok," layers=",doc.layers.size()," parts=",pieces.size())
	get_tree().quit(0 if ok and normal_ok and complete_ok and complete_normal_ok else 1)
