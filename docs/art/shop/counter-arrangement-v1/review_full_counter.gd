extends "../display-box-v2/review_display_box.gd"
## 八格组合与柔和光照审阅；柜台和陈列盒原件保持不变。
const OUTPUT = "/Users/a488/Documents/ChatGPT/16days/docs/art/shop/counter-arrangement-v1"
const COUNTER_ART = "/Users/a488/Documents/ChatGPT/16days/docs/art/shop/counter-v5"
const PLACEMENTS = [
	Vector2i(34,37),Vector2i(155,37),Vector2i(277,37),Vector2i(398,37),
	Vector2i(34,104),Vector2i(155,104),Vector2i(277,104),Vector2i(398,104)]
const SOFT_AMBIENT = Color(0.56,0.57,0.60,1)
var boxes: Array[Node2D] = []
var soft_lights: Array[DirectionalLight2D] = []
var errors: Array[String] = []

func check(ok: bool,message: String):
	if not ok:
		errors.append(message)
		push_error(message)

func capture(name_: String,crop: Rect2i = Rect2i()) -> Image:
	await frames()
	var result = root.get_texture().get_image()
	result.convert(Image.FORMAT_RGBA8)
	if crop.has_area():result = result.get_region(crop)
	result.save_png(OUTPUT+"/"+name_)
	return result

func add_soft_light(world: Node2D,angle: float,energy_: float,height_: float,tint: Color):
	var light = DirectionalLight2D.new()
	light.rotation_degrees = angle
	light.energy = energy_
	light.height = height_
	light.color = tint
	light.shadow_enabled = false
	world.add_child(light)
	soft_lights.append(light)

func mismatch(a: Image,b: Image) -> int:
	if a.get_size()!=b.get_size():return -1
	var ar = a.get_data()
	var br = b.get_data()
	var count = 0
	for i in range(0,ar.size(),4):
		if ar.slice(i,i+4)!=br.slice(i,i+4):count += 1
	return count

func percentile_span(values: Array[float]) -> float:
	values.sort()
	return values[int((values.size()-1)*0.9)]-values[int((values.size()-1)*0.1)]

func run():
	root.size = Vector2i(1280,720)
	root.min_size = Vector2i(1280,720)
	root.title = "八格陈列盒 · 柔和光照预览"
	RenderingServer.set_default_clear_color(Color("343238"))
	manifest = JSON.parse_string(FileAccess.get_file_as_string(ART+"/manifest.json"))
	var stage = make_stage(Vector2i(560,224),2,Vector2i(80,136),true)
	var first: Node2D = stage.box
	var world: Node2D = first.get_parent()
	for i in PLACEMENTS.size():
		var box_node: Node2D = first if i==0 else first.duplicate()
		if i>0:world.add_child(box_node)
		box_node.name = "DisplayBox_%d_%d"%[i/4+1,i%4+1]
		box_node.position = PLACEMENTS[i]
		boxes.append(box_node)
	check(boxes.size()==8,"Exactly eight display boxes are present")
	var visible_layers = 0
	for entry in manifest.layers:
		if entry.visible_layer_index>=0:visible_layers += 1
	for box_node in boxes:
		check(box_node.get_child_count()==visible_layers,"Every box keeps all original visible layers")
		check(box_node.scale==Vector2.ONE and box_node.rotation==0.0,"All box instances keep their original size and angle")
		for child in box_node.get_children():
			check(child.texture is CanvasTexture and child.texture.normal_texture!=null,"Normal map remains bound per component")
			check(child.texture.specular_shininess==1.0,"No concentrated specular reflection on velvet")
	var source = Image.load_from_file(ART+"/display-box.png")
	var counter = Image.load_from_file(COUNTER_ART+"/counter.png")
	var panel = Image.load_from_file(COUNTER_ART+"/parts/back_panel.png")
	var allowed = Image.new()
	allowed.copy_from(panel)
	for key in ["middle_shelf","lower_floor"]:
		var normal = Image.load_from_file(COUNTER_ART+"/normals/"+key+"_normal.png")
		for y in 224:
			for x in 560:
				var pixel = normal.get_pixel(x,y)
				if pixel.a>0.5 and pixel.g>0.95:allowed.set_pixel(x,y,Color.WHITE)
	var box_mask = Image.create(560,224,false,Image.FORMAT_RGBA8)
	var frame_overlap_pixels = 0
	var expected_native = Image.new()
	expected_native.copy_from(counter)
	for anchor in PLACEMENTS:
		expected_native.blend_rect(source,Rect2i(0,0,128,80),anchor)
		box_mask.blend_rect(source,Rect2i(0,0,128,80),anchor)
		for y in 80:
			for x in 128:
				if source.get_pixel(x,y).a<0.5:continue
				if allowed.get_pixelv(anchor+Vector2i(x,y)).a<0.5:frame_overlap_pixels += 1
	check(frame_overlap_pixels==0,"Boxes stay inside the open compartments and shelf top surfaces")
	var hard = await capture("godot-full-test-light.png")
	stage.light.enabled = false
	stage.ambient.color = SOFT_AMBIENT
	for angle in [25.0,45.0,65.0]:add_soft_light(world,angle,0.12,0.75,Color(1.0,0.94,0.86,1))
	add_soft_light(world,225.0,0.04,0.85,Color(0.90,0.94,1.0,1))
	var soft = await capture("godot-full-soft-light.png")
	var soft_native: Image = stage.viewport.get_texture().get_image()
	soft_native.convert(Image.FORMAT_RGBA8)
	soft_native.save_png(OUTPUT+"/godot-full-soft-native.png")
	var detail = soft_native.get_region(Rect2i(48,44,104,66))
	detail.resize(416,264,Image.INTERPOLATE_NEAREST)
	detail.save_png(OUTPUT+"/godot-soft-box-detail.png")
	var scaled_soft = Image.new()
	scaled_soft.copy_from(soft_native)
	scaled_soft.resize(1120,448,Image.INTERPOLATE_NEAREST)
	var expected_soft = Image.create(1280,720,false,Image.FORMAT_RGBA8)
	expected_soft.fill(Color("343238"))
	expected_soft.blend_rect(scaled_soft,Rect2i(0,0,1120,448),Vector2i(80,136))
	var pixel_grid_errors = mismatch(soft,expected_soft)
	check(pixel_grid_errors==0,"Lighting is rendered on the original pixel grid")
	var pad = Image.load_from_file(ART+"/parts/lid_pad.png")
	var hard_values: Array[float] = []
	var soft_values: Array[float] = []
	for y in 80:
		for x in 128:
			if pad.get_pixel(x,y).a<0.5:continue
			var location = Vector2i(80,136)+(PLACEMENTS[0]+Vector2i(x,y))*2
			var a = hard.get_pixelv(location)
			var b = soft.get_pixelv(location)
			hard_values.append((a.r+a.g+a.b)*85.0)
			soft_values.append((b.r+b.g+b.b)*85.0)
	var hard_span = percentile_span(hard_values)
	var soft_span = percentile_span(soft_values)
	check(soft_span<hard_span*0.85,"Velvet illumination contrast is reduced without repainting its source")
	var board_values: Array[float] = []
	for y in 224:
		for x in 560:
			if panel.get_pixel(x,y).a<0.5 or box_mask.get_pixel(x,y).a>0.5:continue
			var c = soft_native.get_pixel(x,y)
			board_values.append((c.r+c.g+c.b)*85.0)
	var board_span = percentile_span(board_values)
	check(board_span<=2.0,"Flat back boards keep stable illumination")
	for light in soft_lights:light.enabled = false
	stage.ambient.color = Color.WHITE
	var unlit = await capture("godot-full-unlit.png")
	var full_expected = Image.create(1280,720,false,Image.FORMAT_RGBA8)
	full_expected.fill(Color("343238"))
	expected_native.resize(1120,448,Image.INTERPOLATE_NEAREST)
	full_expected.blend_rect(expected_native,Rect2i(0,0,1120,448),Vector2i(80,136))
	var unlit_errors = mismatch(unlit,full_expected)
	check(unlit_errors==0,"Eight-box composition equals the unchanged original assets")
	for light in soft_lights:light.enabled = true
	stage.ambient.color = SOFT_AMBIENT
	var anchors: Array = []
	for anchor in PLACEMENTS:anchors.append([anchor.x,anchor.y])
	var report = {"date":"2026-11-29","engine":Engine.get_version_info().string,"failures":errors,"box_count":boxes.size(),"box_layers_each":visible_layers,"anchors":anchors,"box_frame_overlap_pixels":frame_overlap_pixels,"unlit_source_pixel_mismatches":unlit_errors,"native_lighting_grid_pixel_mismatches":pixel_grid_errors,"velvet_brightness_span_p90_p10":{"previous_test_light":hard_span,"soft_light":soft_span},"flat_back_board_brightness_span":board_span,"lighting":{"animated":false,"ambient":str(SOFT_AMBIENT),"key":"three weak directional samples, 25/45/65 degrees, energy 0.12 each, height 0.75","fill":"225 degrees, energy 0.04, height 0.85","specular":"disabled"},"visual_review":"pending_user"}
	var file = FileAccess.open(OUTPUT+"/validation.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"\t"))
	print("FULL_COUNTER_REVIEW failures=",errors.size()," boxes=",boxes.size()," overlap=",frame_overlap_pixels," unlit_mismatches=",unlit_errors," contrast=",hard_span," -> ",soft_span)
	if OS.has_environment("DISPLAY_FULL_LIVE") and errors.is_empty():return
	quit(0 if errors.is_empty() else 1)

func _process(_delta: float) -> bool:
	return false
