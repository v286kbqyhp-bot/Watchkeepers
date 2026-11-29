extends SceneTree
## 回读原生文件与 PNG；以部件语义映射核对底色、法线及其透明边界。
const SOURCE = "/Users/a488/Documents/ChatGPT/16days/docs/art/shop/counter-v5"
var errors: Array[String] = []
func check(ok: bool, message: String):
	if not ok:
		errors.append(message)
		push_error(message)
func _initialize():
	var report = JSON.parse_string(FileAccess.get_file_as_string(SOURCE+"/validation.json"))
	for path_ in report.geometry_snapshot_file_sha256:
		check(FileAccess.get_sha256(SOURCE+"/"+path_) == report.geometry_snapshot_file_sha256[path_],"Geometry verification snapshot matches current file: "+path_)
	var manifest = JSON.parse_string(FileAccess.get_file_as_string(SOURCE + "/manifest.json"))
	var archives = {}
	for name_ in ["counter","counter-normal","counter-complete-parts","counter-complete-normals"]:
		var zip = ZIPReader.new()
		check(zip.open(SOURCE+"/"+name_+".pxo") == OK,"Native file opens: "+name_)
		archives[name_] = zip
	var color_native = JSON.parse_string(archives.counter.read_file("data.json").get_string_from_utf8())
	var normal_native = JSON.parse_string(archives["counter-normal"].read_file("data.json").get_string_from_utf8())
	var assembled = Image.create(560,224,false,Image.FORMAT_RGBA8)
	var normals = Image.create(560,224,false,Image.FORMAT_RGBA8)
	for i in manifest.layers.size():
		var entry = manifest.layers[i]
		for pair in [["complete","counter-complete-parts"],["complete_normal","counter-complete-normals"]]:
			var image = Image.load_from_file(SOURCE+"/"+entry[pair[0]])
			check(image.get_size() == Vector2i(560,224),"Complete dimensions: "+entry.key)
			check(image.get_data() == archives[pair[1]].read_file("image_data/frames/1/layer_%d"%(i+1)),"Complete PNG equals native layer: "+entry.key+"/"+pair[0])
		if entry.visible_layer_index < 0: continue
		var index = int(entry.visible_layer_index)
		check(color_native.layers[index].name == entry.name,"Native albedo semantic layer: "+entry.key)
		check(normal_native.layers[index].name == "法线 · "+entry.name,"Native normal semantic layer: "+entry.key)
		var color_image = Image.load_from_file(SOURCE+"/"+entry.layer)
		var normal_image = Image.load_from_file(SOURCE+"/"+entry.normal)
		check(color_image.get_data() == archives.counter.read_file("image_data/frames/1/layer_%d"%(index+1)),"Albedo PNG equals native layer: "+entry.key)
		check(normal_image.get_data() == archives["counter-normal"].read_file("image_data/frames/1/layer_%d"%(index+1)),"Normal PNG equals native layer: "+entry.key)
		assembled.blend_rect(color_image,Rect2i(0,0,560,224),Vector2i.ZERO)
		normals.blend_rect(normal_image,Rect2i(0,0,560,224),Vector2i.ZERO)
	check(assembled.get_data() == Image.load_from_file(SOURCE+"/counter.png").get_data(),"Albedo composite equals native layers")
	check(normals.get_data() == Image.load_from_file(SOURCE+"/counter_normal.png").get_data(),"Normal composite equals native layers")
	check(assembled.get_data() == archives.counter.read_file("image_data/final_images/1"),"Native albedo flattened image matches PNG")
	check(normals.get_data() == archives["counter-normal"].read_file("image_data/final_images/1"),"Native normal flattened image matches PNG")
	report["native_png_readback_failures"] = errors
	report["all_native_layers_match_exported_png"] = errors.is_empty()
	var output = FileAccess.open(SOURCE+"/validation.json",FileAccess.WRITE)
	output.store_string(JSON.stringify(report,"\t"))
	print("COUNTER_V5_NATIVE_READBACK failures=",errors.size())
	quit(0 if errors.is_empty() else 1)
