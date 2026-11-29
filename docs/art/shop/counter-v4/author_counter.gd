extends Node
## AI-assisted pixel draft made inside Pixelorama's native authoring environment.
## Perspective geometry controls the contour and occlusion. All face colours are flat.

const OUT := "/Users/a488/Documents/ChatGPT/16days/docs/art/shop/counter-v4"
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
	# The back remains open, matching the author's selected Scott Landon reference.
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
	var back := piece("back_support", "后横档 · 开放柜背支撑")
	box(back,Vector3(-3.4,D-0.06,1.57),Vector3(3.4,D,1.68))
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
	var n: Vector3 = face.normal
	var family: String = pieces[face.owner].family
	var colour := Color("88583c")
	if n.z > 0.5:
		colour = Color("9a6847")
	elif n.z < -0.5:
		colour = Color("785137")
	elif absf(n.x) > 0.5:
		colour = Color("835338")
	elif n.y < -0.5:
		colour = Color("925d3d")
	if family == "top":
		if n.z > 0.5: colour = Color("a1704b")
		elif n.y < -0.5: colour = Color("986441")
	# Minimal board seams and low contrast fibres. No light direction, AO or gradients.
	var seam := false
	var fibre := false
	var grain_x := absf(position.x)
	if absf(n.z) > 0.5:
		for y in [0.29,0.72,1.13]:
			if absf(position.y-y) < 0.009: seam = true
		for y in [0.17,0.49,0.94,1.33]:
			var curve: float = y+0.018*sin(grain_x*2.4+y*8.0)+0.006*sin(grain_x*6.5)
			if absf(position.y-curve) < 0.0045 and int((grain_x+3.6)*7.0)%9 < 4:
				fibre = true
	elif absf(n.x) > 0.5:
		for y in [0.38,0.78,1.13]:
			if absf(position.y-y) < 0.007: seam = true
		for y in [0.23,0.56,0.96,1.3]:
			var curve: float = y+0.008*sin(position.z*9.0+y*3.0)
			if absf(position.y-curve) < 0.0035 and int(position.z*15.0)%9 < 4:
				fibre = true
	elif n.y < -0.5 and position.z < 0.15:
		fibre = absf(position.z-(0.072+0.004*sin(grain_x*4.0))) < 0.004
	if seam:return colour.lerp(Color("65442e"),0.55)
	if fibre:return colour.lerp(Color("765036"),0.4)
	return colour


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


func piece_index(key: String) -> int:
	for i in pieces.size():
		if pieces[i].key == key:
			return i
	return -1


func align_visible_symmetry() -> void:
	# Mirror pixels into the corresponding physical layer, preserving layer ownership.
	var aligned: Array[Image] = []
	for _i in pieces.size():
		aligned.append(Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8))
	for y in SIZE.y:
		for x in range(SIZE.x / 2):
			var owner := ownership[y*SIZE.x+x]
			if owner < 0:
				continue
			var colour := visible_images[owner].get_pixel(x,y)
			var key: String = pieces[owner].key
			var paired := piece_index(MIRROR_KEYS.get(key,key))
			assert(paired >= 0)
			aligned[owner].set_pixel(x,y,colour)
			aligned[paired].set_pixel(SIZE.x-1-x,y,colour)
	visible_images = aligned


func align_complete_symmetry(image: Image, index: int, originals: Array[Image]) -> Image:
	var key: String = pieces[index].key
	if key in ["right_side","divider_3","right_end_frame"]:
		var left_index := piece_index(MIRROR_KEYS[key])
		assert(left_index >= 0 and left_index < originals.size())
		var mirrored := Image.new()
		mirrored.copy_from(originals[left_index])
		mirrored.flip_x()
		return mirrored
	if not MIRROR_KEYS.has(key):
		for y in SIZE.y:
			for x in range(SIZE.x / 2):
				image.set_pixel(SIZE.x-1-x,y,image.get_pixel(x,y))
	return image


func build() -> void:
	await get_tree().create_timer(1.5).timeout
	var main := get_tree().current_scene
	if is_instance_valid(main.get("splash_dialog")):
		(main.get("splash_dialog") as Window).hide()
	build_geometry()
	configure_projection()
	depth.resize(SIZE.x*SIZE.y)
	depth.fill(INF)
	ownership.resize(SIZE.x*SIZE.y)
	ownership.fill(-1)
	for _i in pieces.size():visible_images.append(Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8))
	for face: Dictionary in faces:
		var v: Array = face.vertices
		triangle(face,v[0],v[1],v[2])
		triangle(face,v[0],v[2],v[3])
	# Keep native layers semantically separate; retain only globally visible pixels in the assembly.
	for owner in pieces.size():
		for y in SIZE.y:
			for x in SIZE.x:
				if ownership[y*SIZE.x+x] != owner:
					visible_images[owner].set_pixel(x,y,Color.TRANSPARENT)
	for face: Dictionary in faces:
		var v: Array = face.vertices
		for i in 4:edge_line(face,v[i],v[(i+1)%4])
	align_visible_symmetry()
	DirAccess.make_dir_recursive_absolute(OUT.path_join("parts"))
	DirAccess.make_dir_recursive_absolute(OUT.path_join("complete-parts"))
	var doc := Project.new([],"柜台 · 左右对称修正",SIZE)
	var frame := Frame.new()
	var inventory: Array = []
	var complete_doc := Project.new([],"柜台 · 完整部件原件",SIZE)
	var complete_frame := Frame.new()
	var originals: Array[Image] = []
	for i in pieces.size():
		var entry: Dictionary = pieces[i]
		var visible_index := -1
		if visible_images[i].get_used_rect().size != Vector2i.ZERO:
			visible_index = doc.layers.size()
			var native_layer := PixelLayer.new(doc,entry.label)
			native_layer.index = visible_index
			doc.layers.append(native_layer)
			frame.cels.append(native_layer.new_cel_from_image(visible_images[i]))
		visible_images[i].save_png(OUT.path_join("parts").path_join(entry.key+".png"))
		# Also retain each full part before occlusion by the rest of the cabinet.
		var complete := Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)
		var local_depth := PackedFloat32Array()
		local_depth.resize(SIZE.x*SIZE.y)
		local_depth.fill(INF)
		for face: Dictionary in faces:
			if face.owner != i:continue
			var v: Array = face.vertices
			triangle(face,v[0],v[1],v[2],true,local_depth,complete)
			triangle(face,v[0],v[2],v[3],true,local_depth,complete)
		complete = align_complete_symmetry(complete,i,originals)
		originals.append(complete)
		complete.save_png(OUT.path_join("complete-parts").path_join(entry.key+".png"))
		var original_layer := PixelLayer.new(complete_doc,entry.label)
		original_layer.index = i
		original_layer.visible = entry.key == "tabletop"
		complete_doc.layers.append(original_layer)
		complete_frame.cels.append(original_layer.new_cel_from_image(complete))
		inventory.append({"name":entry.label,"key":entry.key,"visible_layer_index":visible_index,"layer":"parts/"+entry.key+".png","complete":"complete-parts/"+entry.key+".png"})
	doc.frames.append(frame)
	doc.include_blended_images = true
	complete_doc.frames.append(complete_frame)
	complete_doc.include_blended_images = true
	Global.projects.append(doc)
	Global.current_project_index = Global.projects.size()-1
	var composed := doc.new_empty_image()
	DrawingAlgos.blend_layers(composed,frame,Vector2i.ZERO,doc)
	composed.save_png(OUT.path_join("counter.png"))
	var enlarged := Image.new()
	enlarged.copy_from(composed)
	enlarged.resize(SIZE.x*2,SIZE.y*2,Image.INTERPOLATE_NEAREST)
	var board := Image.create(SIZE.x*2+48,SIZE.y*2+48,false,Image.FORMAT_RGBA8)
	board.fill(Color("343238"))
	board.blend_rect(enlarged,Rect2i(Vector2i.ZERO,enlarged.get_size()),Vector2i(24,24))
	board.save_png(OUT.path_join("counter-review-2x.png"))
	Global.projects.append(complete_doc)
	Global.current_project_index = Global.projects.size()-1
	var complete_ok := OpenSave.save_pxo_file(OUT.path_join("counter-complete-parts.pxo"),false,complete_doc)
	Global.current_project_index = Global.projects.find(doc)
	var ok := OpenSave.save_pxo_file(OUT.path_join("counter.pxo"),false,doc)
	var file := FileAccess.open(OUT.path_join("manifest.json"),FileAccess.WRITE)
	var front_span := absf(screen_point(Vector3(3.4,0.0,raised_height(0.845))).x-screen_point(Vector3(-3.4,0.0,raised_height(0.845))).x)
	var back_span := absf(screen_point(Vector3(3.4,D,raised_height(0.845))).x-screen_point(Vector3(-3.4,D,raised_height(0.845))).x)
	file.store_string(JSON.stringify({"size":[SIZE.x,SIZE.y],"rows":2,"columns":4,"view":"front, horizontal rails, reduced perspective, bilateral symmetry","mirror_pairs":MIRROR_KEYS,"camera":str(CAMERA),"target":str(TARGET),"height_gain":HEIGHT_GAIN,"cabinet_relative_height":raised_height(H),"rear_width_ratio":back_span/front_span,"layers":inventory,"lighting":"flat face colours, no baked illumination","reference":"Scott Landon Antiques, 1890 Mercantil General Store Counter","previous_source":"counter-v3","status":"visual_review_pending"},"\t"))
	file.close()
	OpenSave.open_pxo_file(OUT.path_join("counter.pxo"),false,true)
	await get_tree().create_timer(0.5).timeout
	for camera in get_tree().get_nodes_in_group("CanvasCameras"):
		if camera.has_method("fit_to_frame"):camera.fit_to_frame(SIZE)
	await get_tree().create_timer(0.5).timeout
	get_viewport().get_texture().get_image().save_png(OUT.path_join("pixelorama-source-editor.png"))
	print("COUNTER_V4_SAVED ",ok," layers=",doc.layers.size()," complete_parts=",pieces.size()," faces=",faces.size())
	get_tree().quit(0 if ok and complete_ok else 1)
