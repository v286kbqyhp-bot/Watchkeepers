extends SceneTree
## 产物回读：不以画面能运行代替可编辑原件、法线轮廓与图层归属检查。
const OUT = "/Users/a488/Documents/ChatGPT/16days/docs/art/shop/counter-material-review-v3"
const ROOT = "/Users/a488/Documents/ChatGPT/16days/docs/art/shop"
var errors: Array[String] = []
var details: Array[Dictionary] = []
var hashes = {}
var worst_normal_error := 0.0
var revision_scope = {}

func check(ok: bool,message: String):
	if not ok:
		errors.append(message)
		push_error(message)

func verify_pair(color: Image,normal: Image,label_: String):
	check(color.get_size()==normal.get_size(),"Matching source canvas: "+label_)
	var a = color.get_data()
	var b = normal.get_data()
	var alpha_errors = 0
	for i in range(0,a.size(),4):
		if a[i+3]!=b[i+3] or a[i+3] not in [0,255]:alpha_errors += 1
		if b[i+3]==0:continue
		var n = Vector3(b[i]/127.5-1.0,b[i+1]/127.5-1.0,b[i+2]/127.5-1.0)
		worst_normal_error = maxf(worst_normal_error,absf(n.length()-1.0))
	check(alpha_errors==0,"Matching binary transparency: "+label_)

func verify(directory: String,prefix: String):
	var folder = ROOT+"/"+directory
	var manifest = JSON.parse_string(FileAccess.get_file_as_string(folder+"/manifest.json"))
	var size_ = Vector2i(manifest.size[0],manifest.size[1])
	var archives = {}
	for suffix in ["","-normal","-complete-parts","-complete-normals"]:
		var zip = ZIPReader.new()
		check(zip.open(folder+"/"+prefix+suffix+".pxo")==OK,"Native project opens: "+directory+suffix)
		var data = JSON.parse_string(zip.read_file("data.json").get_string_from_utf8())
		check(data.reference_images.is_empty(),"No reference bitmap embedded in native art: "+directory+suffix)
		archives[suffix] = {"zip":zip,"data":data}
		hashes[directory+"/"+prefix+suffix+".pxo"] = FileAccess.get_sha256(folder+"/"+prefix+suffix+".pxo")
	var composed = Image.create(size_.x,size_.y,false,Image.FORMAT_RGBA8)
	var composed_n = Image.create(size_.x,size_.y,false,Image.FORMAT_RGBA8)
	var visible = 0
	for i in manifest.layers.size():
		var entry = manifest.layers[i]
		var color = Image.load_from_file(folder+"/"+entry.layer)
		var normal = Image.load_from_file(folder+"/"+entry.normal)
		var full = Image.load_from_file(folder+"/"+entry.complete)
		var full_n = Image.load_from_file(folder+"/"+entry.complete_normal)
		verify_pair(color,normal,directory+"/"+entry.key)
		verify_pair(full,full_n,directory+"/complete/"+entry.key)
		check(full.get_data()==archives["-complete-parts"].zip.read_file("image_data/frames/1/layer_%d"%(i+1)),"Complete source equals native layer: "+entry.key)
		check(full_n.get_data()==archives["-complete-normals"].zip.read_file("image_data/frames/1/layer_%d"%(i+1)),"Complete normal equals native layer: "+entry.key)
		for key in ["layer","normal","complete","complete_normal"]:
			hashes[directory+"/"+entry[key]] = FileAccess.get_sha256(folder+"/"+entry[key])
		if entry.visible_layer_index<0:continue
		var index = int(entry.visible_layer_index)
		check(archives[""].data.layers[index].name==entry.name,"Semantic color layer: "+entry.key)
		check(archives["-normal"].data.layers[index].name=="法线 · "+entry.name,"Semantic normal layer: "+entry.key)
		check(color.get_data()==archives[""].zip.read_file("image_data/frames/1/layer_%d"%(index+1)),"Visible source equals native layer: "+entry.key)
		check(normal.get_data()==archives["-normal"].zip.read_file("image_data/frames/1/layer_%d"%(index+1)),"Visible normal equals native layer: "+entry.key)
		composed.blend_rect(color,Rect2i(Vector2i.ZERO,size_),Vector2i.ZERO)
		composed_n.blend_rect(normal,Rect2i(Vector2i.ZERO,size_),Vector2i.ZERO)
		visible += 1
	var color_name = prefix+".png"
	var normal_name = "counter_normal.png" if prefix=="counter" else "display_box_normal.png"
	check(composed.get_data()==Image.load_from_file(folder+"/"+color_name).get_data(),"Composite equals color exports: "+directory)
	check(composed_n.get_data()==Image.load_from_file(folder+"/"+normal_name).get_data(),"Composite equals normal exports: "+directory)
	check(composed.get_data()==archives[""].zip.read_file("image_data/final_images/1"),"Native merged source equals export: "+directory)
	check(composed_n.get_data()==archives["-normal"].zip.read_file("image_data/final_images/1"),"Native merged normal equals export: "+directory)
	var reflected = Image.new()
	reflected.copy_from(composed)
	reflected.flip_x()
	check(reflected.get_data()==composed.get_data(),"Bilateral source silhouette and material symmetry: "+directory)
	if prefix=="counter":
		var previous = Image.load_from_file(ROOT+"/counter-v5/counter_normal.png")
		check(previous.get_data()==composed_n.get_data(),"Approved cabinet structure and normal directions are unchanged")
	details.append({"directory":directory,"visible_layers":visible,"complete_parts":manifest.layers.size(),"size":[size_.x,size_.y],"used_rect":str(composed.get_used_rect()),"native_layer_names_verified":true})

func verify_revision_scope():
	var old_box = ROOT+"/display-box-v3"
	var new_box = ROOT+"/display-box-v4"
	var before = JSON.parse_string(FileAccess.get_file_as_string(old_box+"/manifest.json"))
	var unchanged_parts = []
	for entry in before.layers:
		if entry.key.begins_with("hinge_"):continue
		for file in [entry.complete,entry.complete_normal]:
			check(Image.load_from_file(old_box+"/"+file).get_data()==Image.load_from_file(new_box+"/"+file).get_data(),"Existing complete box part retained: "+file)
		unchanged_parts.append(entry.key)
	var hardware = {}
	for key in ["hinge_left","hinge_right","lock_front"]:
		var image = Image.load_from_file(new_box+"/parts/"+key+".png")
		var normal = Image.load_from_file(new_box+"/normals/"+key+"_normal.png")
		var pixels = 0
		var directions = {}
		for y in image.get_height():
			for x in image.get_width():
				if image.get_pixel(x,y).a<0.5:continue
				pixels += 1
				directions[normal.get_pixel(x,y).to_html()] = true
		check(pixels>=20,"Hardware is visible at native size: "+key)
		check(directions.size()>=4,"Hardware has surface normal detail: "+key)
		hardware[key] = {"pixels":pixels,"normal_directions":directions.size(),"bounds":str(image.get_used_rect())}
	var old_counter = Image.load_from_file(ROOT+"/counter-v6/counter.png")
	var new_counter = Image.load_from_file(ROOT+"/counter-v7/counter.png")
	var changed = 0
	var contour_errors = 0
	var a = old_counter.get_data()
	var b = new_counter.get_data()
	for i in range(0,a.size(),4):
		if a[i+3]!=b[i+3]:contour_errors += 1
		if a.slice(i,i+4)!=b.slice(i,i+4):changed += 1
	check(contour_errors==0,"Cabinet texture revision preserves the original outline")
	check(changed>100,"Cabinet pigment texture changed in the exported source")
	revision_scope = {"unchanged_complete_box_parts":unchanged_parts,"hardware":hardware,"counter_changed_albedo_pixels":changed,"counter_outline_mismatches":contour_errors,"counter_geometry_normals_unchanged":true}

func _initialize():
	verify("counter-v7","counter")
	verify("display-box-v4","display-box")
	verify_revision_scope()
	check(worst_normal_error<0.015,"Normal vectors are unit length within 8-bit precision")
	var report = {"date":"2026-11-29","failures":errors,"artifacts":details,"revision_scope":revision_scope,"worst_normal_length_error":worst_normal_error,"native_png_semantic_readback":true,"source_sha256":hashes,"visual_approval":"pending_user"}
	FileAccess.open(OUT+"/native-validation.json",FileAccess.WRITE).store_string(JSON.stringify(report,"\t"))
	print("NATIVE_ARTIFACT_READBACK failures=",errors.size()," normal_error=",worst_normal_error)
	quit(0 if errors.is_empty() else 1)
