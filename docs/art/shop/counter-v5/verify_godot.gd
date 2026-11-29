extends SceneTree
## 真实图形渲染核对：底色组合、对称，以及法线对左右/上下移动光的响应。
const ART = "/Users/a488/Documents/ChatGPT/16days/docs/art/shop/counter-v5"
var errors: Array[String] = []
var normal_import_failures := 0
func _initialize():
	run.call_deferred()
func check(ok: bool, message: String):
	if not ok:
		errors.append(message)
		push_error(message)
func frames():
	for i in 8: await process_frame
	await RenderingServer.frame_post_draw
func current_image() -> Image:
	var image = root.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	return image
func image_mismatches(a: Image, b: Image) -> int:
	if a.get_size() != b.get_size(): return -1
	var ar = a.get_data()
	var br = b.get_data()
	var total = 0
	for i in range(0,ar.size(),4):
		if ar.slice(i,i+4) != br.slice(i,i+4): total += 1
	return total
func mean_on_normals(image: Image, normal_map: Image, channel: int, positive: bool) -> float:
	var total = 0.0
	var count = 0
	for y in normal_map.get_height():
		for x in normal_map.get_width():
			var normal = normal_map.get_pixel(x,y)
			if normal.a < 0.5: continue
			var component = normal.r if channel == 0 else normal.g
			if (positive and component < 0.95) or (not positive and component > 0.05): continue
			var pixel = image.get_pixel(80+x*2,136+y*2)
			total += (pixel.r + pixel.g + pixel.b) * 85.0
			count += 1
	check(count > 10,"Directional response requires visible surface samples")
	return total / max(count,1)
func run():
	var manifest = JSON.parse_string(FileAccess.get_file_as_string(ART+"/manifest.json"))
	var preview = load("res://shop/counter_preview.tscn").instantiate()
	root.add_child(preview)
	await frames()
	var counter = preview.get_node("Counter")
	check(counter.get_child_count() == 14,"14 cabinet layers must be loaded")
	check(counter.scale == Vector2(2,2) and counter.position == Vector2(80,136),"Accepted integer display scale and anchor remain")
	for entry in manifest.layers:
		if entry.visible_layer_index < 0: continue
		var sprite = counter.get_node(entry.key)
		check(sprite.texture is CanvasTexture,"Per-part CanvasTexture: "+entry.key)
		check(sprite.texture.normal_texture != null,"Normal bound for part: "+entry.key)
		check(sprite.material == null,"No extra appearance shader: "+entry.key)
		var imported_normal = sprite.texture.normal_texture.get_image()
		imported_normal.convert(Image.FORMAT_RGBA8)
		var imported_exact = imported_normal.get_data() == Image.load_from_file(ART+"/"+entry.normal).get_data()
		if not imported_exact: normal_import_failures += 1
		check(imported_exact,"Imported normal equals source PNG: "+entry.key)
	var actual = current_image()
	actual.save_png(ART+"/godot-preview-1280.png")
	var expected = Image.create(1280,720,false,Image.FORMAT_RGBA8)
	expected.fill(Color("343238"))
	var source = Image.load_from_file(ART+"/counter.png")
	source.resize(1120,448,Image.INTERPOLATE_NEAREST)
	expected.blend_rect(source,Rect2i(0,0,1120,448),Vector2i(80,136))
	var mismatch = image_mismatches(actual,expected)
	check(mismatch == 0,"Unlit runtime equals source composition")
	var mirrored = Image.new()
	mirrored.copy_from(actual)
	mirrored.flip_x()
	var mirror_errors = image_mismatches(actual,mirrored)
	check(mirror_errors == 0,"Unlit cabinet remains horizontally symmetric")
	preview.queue_free()
	await frames()
	var lit = load("res://shop/counter_normal_preview.tscn").instantiate()
	lit.animate_light = false
	root.add_child(lit)
	var light = lit.get_node("MovingLight")
	light.position = Vector2(280,160)
	await frames()
	var left = current_image()
	left.save_png(ART+"/godot-light-left.png")
	light.position = Vector2(1000,160)
	await frames()
	var right = current_image()
	right.save_png(ART+"/godot-light-right.png")
	var normal_map = Image.load_from_file(ART+"/counter_normal.png")
	var x_positive_left = mean_on_normals(left,normal_map,0,true)
	var x_positive_right = mean_on_normals(right,normal_map,0,true)
	var x_negative_left = mean_on_normals(left,normal_map,0,false)
	var x_negative_right = mean_on_normals(right,normal_map,0,false)
	check(x_positive_right > x_positive_left+4.0,"+X faces receive stronger light from the right")
	check(x_negative_left > x_negative_right+4.0,"-X faces receive stronger light from the left")
	light.position = Vector2(640,80)
	await frames()
	var top = current_image()
	top.save_png(ART+"/godot-light-top.png")
	light.position = Vector2(640,640)
	await frames()
	var bottom = current_image()
	var y_positive_top = mean_on_normals(top,normal_map,1,true)
	var y_positive_bottom = mean_on_normals(bottom,normal_map,1,true)
	check(y_positive_top > y_positive_bottom+4.0,"OpenGL +Y faces receive stronger light from above")
	var report = {"engine":Engine.get_version_info().string,"failures":errors,"unlit_pixel_mismatches":mismatch,"unlit_horizontal_mismatched_pixels":mirror_errors,"normal_import_matches_source":normal_import_failures==0,"canvas_texture_parts":14,"directional_response":{"positive_x_left":x_positive_left,"positive_x_right":x_positive_right,"negative_x_left":x_negative_left,"negative_x_right":x_negative_right,"positive_y_top":y_positive_top,"positive_y_bottom":y_positive_bottom},"visual_review":"pending_user","shadows":"not_part_of_this_normal_check"}
	var output = FileAccess.open(ART+"/godot-validation.json",FileAccess.WRITE)
	output.store_string(JSON.stringify(report,"\t"))
	print("COUNTER_V5_GODOT failures=",errors.size()," unlit_mismatches=",mismatch," x+ ",x_positive_left," -> ",x_positive_right," x- ",x_negative_left," -> ",x_negative_right," y+ ",y_positive_top," / ",y_positive_bottom)
	quit(0 if errors.is_empty() else 1)
