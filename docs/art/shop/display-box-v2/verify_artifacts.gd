extends SceneTree
const ART = "/Users/a488/Documents/ChatGPT/16days/docs/art/shop/display-box-v2"
var errors: Array[String] = []
var worst_length_error := 0.0
var minimum_z := 1.0
var pair_results: Array = []
func check(ok: bool,message: String):
	if not ok:
		errors.append(message)
		push_error(message)
func verify_pair(color: Image,normal: Image,key: String):
	check(color.get_size()==Vector2i(128,80) and normal.get_size()==color.get_size(),"Matching canvas: "+key)
	var a = color.get_data()
	var b = normal.get_data()
	var alpha_errors = 0
	for i in range(0,a.size(),4):
		if a[i+3]!=b[i+3] or a[i+3] not in [0,255]:alpha_errors += 1
		if b[i+3]==0:continue
		var n = Vector3(b[i]/127.5-1.0,b[i+1]/127.5-1.0,b[i+2]/127.5-1.0)
		worst_length_error = maxf(worst_length_error,absf(n.length()-1.0))
		minimum_z = minf(minimum_z,n.z)
	check(alpha_errors==0,"Albedo/normal contour: "+key)
	pair_results.append({"key":key,"alpha_mismatches":alpha_errors})
func lobe_mean(image: Image,normal: Image,positive: bool) -> float:
	var sum_ = 0.0
	var count = 0
	for y in 80:
		for x in 128:
			var n = normal.get_pixel(x,y)
			if n.a<0.5:continue
			if (positive and n.r<0.7) or (not positive and n.r>0.3):continue
			var c = image.get_pixel(40+x*4,40+y*4)
			sum_ += (c.r+c.g+c.b)*85.0
			count += 1
	check(count>20,"Padded lid has side-facing surface samples")
	return sum_/maxi(1,count)
func mismatch(a: Image,b: Image) -> int:
	if a.get_size()!=b.get_size():return -1
	var ar = a.get_data()
	var br = b.get_data()
	var count = 0
	for i in range(0,ar.size(),4):
		if ar.slice(i,i+4)!=br.slice(i,i+4):count += 1
	return count
func _initialize():
	var manifest = JSON.parse_string(FileAccess.get_file_as_string(ART+"/manifest.json"))
	var archives = {}
	for name_ in ["display-box","display-box-normal","display-box-complete-parts","display-box-complete-normals"]:
		var zip = ZIPReader.new()
		check(zip.open(ART+"/"+name_+".pxo")==OK,"Native file opens: "+name_)
		var data = JSON.parse_string(zip.read_file("data.json").get_string_from_utf8())
		check(data.reference_images.is_empty(),"No flattened reference embedded: "+name_)
		archives[name_] = {"zip":zip,"data":data}
	var composite = Image.create(128,80,false,Image.FORMAT_RGBA8)
	var normal_composite = Image.create(128,80,false,Image.FORMAT_RGBA8)
	var checked_layers = 0
	var lid_normal: Image
	var lid_palette = {}
	var normal_directions = {}
	for i in manifest.layers.size():
		var entry = manifest.layers[i]
		var color = Image.load_from_file(ART+"/"+entry.layer)
		var normal = Image.load_from_file(ART+"/"+entry.normal)
		var full = Image.load_from_file(ART+"/"+entry.complete)
		var full_normal = Image.load_from_file(ART+"/"+entry.complete_normal)
		verify_pair(full,full_normal,entry.key+"/complete")
		verify_pair(color,normal,entry.key+"/visible")
		check(full.get_data()==archives["display-box-complete-parts"].zip.read_file("image_data/frames/1/layer_%d"%(i+1)),"Full color native readback: "+entry.key)
		check(full_normal.get_data()==archives["display-box-complete-normals"].zip.read_file("image_data/frames/1/layer_%d"%(i+1)),"Full normal native readback: "+entry.key)
		if entry.visible_layer_index<0:continue
		var index = int(entry.visible_layer_index)
		check(archives["display-box"].data.layers[index].name==entry.name,"Semantic color layer: "+entry.key)
		check(archives["display-box-normal"].data.layers[index].name=="法线 · "+entry.name,"Semantic normal layer: "+entry.key)
		check(color.get_data()==archives["display-box"].zip.read_file("image_data/frames/1/layer_%d"%(index+1)),"Visible color native readback: "+entry.key)
		check(normal.get_data()==archives["display-box-normal"].zip.read_file("image_data/frames/1/layer_%d"%(index+1)),"Visible normal native readback: "+entry.key)
		composite.blend_rect(color,Rect2i(0,0,128,80),Vector2i.ZERO)
		normal_composite.blend_rect(normal,Rect2i(0,0,128,80),Vector2i.ZERO)
		checked_layers += 1
		if entry.key=="lid_pad":
			lid_normal = normal
			for y in 80:
				for x in 128:
					if color.get_pixel(x,y).a<0.5:continue
					lid_palette[color.get_pixel(x,y).to_html()] = true
					normal_directions[normal.get_pixel(x,y).to_html()] = true
	check(composite.get_data()==Image.load_from_file(ART+"/display-box.png").get_data(),"Composite color equals native layers")
	check(normal_composite.get_data()==Image.load_from_file(ART+"/display_box_normal.png").get_data(),"Composite normal equals native layers")
	check(composite.get_data()==archives["display-box"].zip.read_file("image_data/final_images/1"),"Native flattened color equals PNG")
	check(normal_composite.get_data()==archives["display-box-normal"].zip.read_file("image_data/final_images/1"),"Native flattened normal equals PNG")
	check(lid_palette.size()<=3,"Velvet albedo contains pigment colors, without a painted light gradient")
	check(normal_directions.size()>100,"Lid uses curved padding normals")
	check(worst_length_error<0.015 and minimum_z>=-0.005,"Quantized normal lengths and visible hemisphere")
	check(composite.get_used_rect().size.y<=54,"Single box fits the cabinet opening height")
	var mirrored = Image.new()
	mirrored.copy_from(composite)
	mirrored.flip_x()
	check(mismatch(composite,mirrored)==0,"Box silhouette and albedo remain horizontally symmetric")
	var actual = Image.load_from_file(ART+"/godot-one-box-unlit-1280.png")
	var expected = Image.create(560,224,false,Image.FORMAT_RGBA8)
	expected.fill(Color("343238"))
	expected.blend_rect(Image.load_from_file("/Users/a488/Documents/ChatGPT/16days/docs/art/shop/counter-v5/counter.png"),Rect2i(0,0,560,224),Vector2i.ZERO)
	expected.blend_rect(composite,Rect2i(0,0,128,80),Vector2i(34,37))
	expected.resize(1120,448,Image.INTERPOLATE_NEAREST)
	var full_expected = Image.create(1280,720,false,Image.FORMAT_RGBA8)
	full_expected.fill(Color("343238"))
	full_expected.blend_rect(expected,Rect2i(0,0,1120,448),Vector2i(80,136))
	var unlit_errors = mismatch(actual,full_expected)
	check(unlit_errors==0,"Godot unlit composition exactly matches the cabinet and draft source")
	var left = Image.load_from_file(ART+"/godot-box-light-left.png")
	var right = Image.load_from_file(ART+"/godot-box-light-right.png")
	var positive_left = lobe_mean(left,lid_normal,true)
	var positive_right = lobe_mean(right,lid_normal,true)
	var negative_left = lobe_mean(left,lid_normal,false)
	var negative_right = lobe_mean(right,lid_normal,false)
	check(positive_right>positive_left+4.0,"Raised lid +X side responds to the right light")
	check(negative_left>negative_right+4.0,"Raised lid -X side responds to the left light")
	var report = {"date":"2026-11-29","failures":errors,"visible_native_layers":checked_layers,"complete_native_parts":manifest.layers.size(),"native_contours":pair_results,"worst_normal_length_error":worst_length_error,"minimum_normal_z":minimum_z,"lid_albedo_palette_size":lid_palette.size(),"lid_normal_directions":normal_directions.size(),"used_pixel_rect":str(composite.get_used_rect()),"godot_unlit_pixel_mismatches":unlit_errors,"runtime_light_response":{"positive_x_left":positive_left,"positive_x_right":positive_right,"negative_x_left":negative_left,"negative_x_right":negative_right},"lighting_grid":"native texel resolution then nearest upscaling","visual_review":"pending_user","formal_game_asset_adoption":false}
	var output = FileAccess.open(ART+"/validation.json",FileAccess.WRITE)
	output.store_string(JSON.stringify(report,"\t"))
	print("DISPLAY_BOX_V2_VERIFY failures=",errors.size()," normal_error=",worst_length_error," unlit_pixel_mismatches=",unlit_errors," lid_normals=",normal_directions.size())
	quit(0 if errors.is_empty() else 1)
