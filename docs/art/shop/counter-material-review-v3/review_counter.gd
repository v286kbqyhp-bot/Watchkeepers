extends SceneTree
## 独立审阅：读取 Pixelorama 原件导出的分件；不替换正式柜台或主场景。
const OUT = "/Users/a488/Documents/ChatGPT/16days/docs/art/shop/counter-material-review-v3"
const COUNTER = "/Users/a488/Documents/ChatGPT/16days/docs/art/shop/counter-v7"
const BOX = "/Users/a488/Documents/ChatGPT/16days/docs/art/shop/display-box-v4"
const SIZE = Vector2i(560,224)
const KEY = Vector3(-0.25,0.83,0.50)
var source_layers: Array[Dictionary] = []
var materials: Array[ShaderMaterial] = []
var anchors: Array[Vector2i] = []
var errors: Array[String] = []
var stage: SubViewport
var world: Node2D
var display: Sprite2D
var expected: Image
var normal_atlas: Image
var part_atlas: Image
var diagnostic_mode := 0
var live := false

func _initialize():
	run.call_deferred()

func check(ok: bool,message: String):
	if not ok:
		errors.append(message)
		push_error(message)

func add_source(directory: String,offset: Vector2i,is_box: bool):
	var manifest = JSON.parse_string(FileAccess.get_file_as_string(directory+"/manifest.json"))
	for entry in manifest.layers:
		if entry.visible_layer_index<0:continue
		var role = 5 if is_box else 1
		if is_box:
			if entry.key.ends_with("_pad"):role = 6
			elif entry.key.begins_with("hinge_") or entry.key.begins_with("lock_"):role = 7
		else:
			if entry.key=="tabletop":role = 2
			elif entry.key=="back_panel":role = 3
			elif entry.key in ["middle_shelf","lower_floor"]:role = 4
		var albedo = Image.load_from_file(directory+"/"+entry.layer)
		var normal = Image.load_from_file(directory+"/"+entry.normal)
		check(albedo.get_size()==normal.get_size(),"Matching source dimensions: "+entry.key)
		var source_rect = Rect2i(Vector2i.ZERO,albedo.get_size())
		expected.blend_rect(albedo,source_rect,offset)
		normal_atlas.blend_rect(normal,source_rect,offset)
		var id = source_layers.size()+1
		for y in albedo.get_height():
			for x in albedo.get_width():
				if albedo.get_pixel(x,y).a>0.5:
					part_atlas.set_pixelv(offset+Vector2i(x,y),Color(float(id)/255.0,float(role)/255.0,0.0,1.0))
		source_layers.append({"key":entry.key,"albedo":albedo,"normal":normal,"offset":offset,"role":role,"box":is_box})

func build_stage():
	stage = SubViewport.new()
	stage.size = SIZE
	stage.disable_3d = true
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	stage.transparent_bg = true
	root.add_child(stage)
	world = Node2D.new()
	world.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	stage.add_child(world)
	var shader = Shader.new()
	shader.code = FileAccess.get_file_as_string(OUT+"/pixel_material.gdshader")
	var normals = ImageTexture.create_from_image(normal_atlas)
	var geometry = ImageTexture.create_from_image(part_atlas)
	for source in source_layers:
		var canvas = CanvasTexture.new()
		canvas.diffuse_texture = ImageTexture.create_from_image(source.albedo)
		canvas.normal_texture = ImageTexture.create_from_image(source.normal)
		canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		canvas.specular_shininess = 1.0
		var material = ShaderMaterial.new()
		material.shader = shader
		material.set_shader_parameter("surface_normal",canvas.normal_texture)
		material.set_shader_parameter("scene_normal",normals)
		material.set_shader_parameter("scene_parts",geometry)
		material.set_shader_parameter("source_offset",Vector2(source.offset))
		material.set_shader_parameter("source_size",Vector2(source.albedo.get_size()))
		material.set_shader_parameter("role",source.role)
		material.set_shader_parameter("light_direction",KEY)
		var sprite = Sprite2D.new()
		sprite.name = source.key+"_%d"%materials.size()
		sprite.centered = false
		sprite.position = source.offset
		sprite.texture = canvas
		sprite.material = material
		world.add_child(sprite)
		materials.append(material)
	display = Sprite2D.new()
	display.centered = false
	display.position = Vector2(80,136)
	display.scale = Vector2(2,2)
	display.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	display.texture = stage.get_texture()
	root.add_child(display)

func set_debug(mode: int):
	diagnostic_mode = mode
	for material in materials:material.set_shader_parameter("debug_mode",mode)

func set_key(value: Vector3):
	for material in materials:material.set_shader_parameter("light_direction",value)

func frames():
	for i in 6:await process_frame
	await RenderingServer.frame_post_draw

func capture(name_: String) -> Image:
	await frames()
	var image = stage.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	image.save_png(OUT+"/"+name_)
	return image

func mismatch(a: Image,b: Image) -> int:
	if a.get_size()!=b.get_size():return -1
	var aa = a.get_data()
	var bb = b.get_data()
	var count = 0
	for i in range(0,aa.size(),4):
		# Ignore RGB of transparent pixels, which are not an authored surface.
		if aa[i+3]==0 and bb[i+3]==0:continue
		if aa.slice(i,i+4)!=bb.slice(i,i+4):count += 1
	return count

func check_box_support(box: Image) -> int:
	var allowed = Image.load_from_file(COUNTER+"/parts/back_panel.png")
	for key in ["middle_shelf","lower_floor"]:
		var normal = Image.load_from_file(COUNTER+"/normals/"+key+"_normal.png")
		for y in SIZE.y:
			for x in SIZE.x:
				var n = normal.get_pixel(x,y)
				if n.a>0.5 and n.g>0.95:allowed.set_pixel(x,y,Color.WHITE)
	var overlap = 0
	for anchor in anchors:
		for y in box.get_height():
			for x in box.get_width():
				if box.get_pixel(x,y).a<0.5:continue
				if allowed.get_pixelv(anchor+Vector2i(x,y)).a<0.5:overlap += 1
	return overlap

func padding_response(left: Image,right: Image) -> Dictionary:
	var pad = Image.load_from_file(BOX+"/normals/lid_pad_normal.png")
	var sums = [0.0,0.0,0.0,0.0]
	var counts = [0,0]
	for y in pad.get_height():
		for x in pad.get_width():
			var n = pad.get_pixel(x,y)
			if n.a<0.5 or (n.r>0.3 and n.r<0.7):continue
			var side = 0 if n.r<0.3 else 1
			var a = left.get_pixelv(anchors[0]+Vector2i(x,y))
			var b = right.get_pixelv(anchors[0]+Vector2i(x,y))
			sums[side*2] += (a.r+a.g+a.b)*85.0
			sums[side*2+1] += (b.r+b.g+b.b)*85.0
			counts[side] += 1
	for side in 2:
		check(counts[side]>20,"Curved padded lid contains side-facing normal samples")
		for index in 2:sums[side*2+index] /= maxi(1,counts[side])
	check(sums[0]>sums[1]+1.0,"Left-facing velvet responds more to the left light")
	check(sums[3]>sums[2]+1.0,"Right-facing velvet responds more to the right light")
	return {"left_facing_left_light":sums[0],"left_facing_right_light":sums[1],"right_facing_left_light":sums[2],"right_facing_right_light":sums[3]}

func run():
	root.size = Vector2i(1280,720)
	root.min_size = root.size
	root.title = "柜台 · 铰链、锁扣与轻木纹审阅"
	RenderingServer.set_default_clear_color(Color("343238"))
	expected = Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)
	normal_atlas = Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)
	part_atlas = Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)
	add_source(COUNTER,Vector2i.ZERO,false)
	var box = Image.load_from_file(BOX+"/display-box.png")
	var bounds = box.get_used_rect()
	for row in 2:
		for column in 4:
			var x = [34,155,277,398][column]
			var y = (110 if row==0 else 177)-bounds.end.y
			var anchor = Vector2i(x,y)
			anchors.append(anchor)
			add_source(BOX,anchor,true)
	var frame_overlap = check_box_support(box)
	check(frame_overlap==0,"Every box stays in its compartment and on the shelf top")
	build_stage()
	normal_atlas.save_png(OUT+"/runtime-normal-debug.png")
	part_atlas.save_png(OUT+"/runtime-part-ids-debug.png")
	set_debug(1)
	var unlit = await capture("godot-unlit-native.png")
	var unlit_mismatch = mismatch(unlit,expected)
	check(unlit_mismatch==0,"Shader bypass reproduces the native pigment sources")
	set_debug(2)
	var bands = await capture("godot-four-bands-native.png")
	var used_bands = {}
	for y in SIZE.y:
		for x in SIZE.x:
			var p = bands.get_pixel(x,y)
			if p.a>0.5:used_bands[p.to_html()] = true
	check(used_bands.size()==4,"Runtime lighting has exactly four discrete levels")
	set_debug(0)
	var shaded = await capture("godot-full-native.png")
	var screenshot = root.get_texture().get_image()
	screenshot.convert(Image.FORMAT_RGBA8)
	screenshot.save_png(OUT+"/godot-full-1280.png")
	var enlarged = Image.new()
	enlarged.copy_from(shaded)
	enlarged.resize(1120,448,Image.INTERPOLATE_NEAREST)
	var screen_expected = Image.create(1280,720,false,Image.FORMAT_RGBA8)
	screen_expected.fill(Color("343238"))
	screen_expected.blend_rect(enlarged,Rect2i(0,0,1120,448),Vector2i(80,136))
	var grid_mismatch = mismatch(screenshot,screen_expected)
	check(grid_mismatch==0,"Output is an exact integer enlargement of the native pixel grid")
	var detail = shaded.get_region(Rect2i(43,43,112,70))
	detail.resize(672,420,Image.INTERPOLATE_NEAREST)
	detail.save_png(OUT+"/godot-box-detail.png")
	var no_contact: Image
	for material in materials:material.set_shader_parameter("contact_enabled",false)
	no_contact = await capture("godot-without-contact-native.png")
	for material in materials:material.set_shader_parameter("contact_enabled",true)
	var contact_changed = mismatch(shaded,no_contact)
	check(contact_changed>100,"Runtime contact edges are present and removable")
	set_key(Vector3(-0.7,0.5,0.5))
	var left = await capture("godot-light-left-native.png")
	set_key(Vector3(0.7,0.5,0.5))
	var right = await capture("godot-light-right-native.png")
	var response = mismatch(left,right)
	check(response>500,"Light direction changes the normal-mapped surfaces")
	var padding_light = padding_response(left,right)
	set_key(KEY)
	await frames()
	var anchor_list = []
	for a in anchors:anchor_list.append([a.x,a.y])
	var report = {"date":"2026-11-29","engine":Engine.get_version_info().string,"failures":errors,"box_count":anchors.size(),"anchors":anchor_list,"box_visible_bounds":str(bounds),"box_frame_overlap_pixels":frame_overlap,"native_resolution":[560,224],"nearest_grid_pixel_mismatches":grid_mismatch,"unlit_source_pixel_mismatches":unlit_mismatch,"light_bands":used_bands.keys(),"contact_changed_pixels":contact_changed,"directional_light_changed_pixels":response,"padding_directional_response":padding_light,"source_layer_count":source_layers.size(),"source_albedo_has_baked_lighting":false,"runtime_atlas_content":"normal directions and semantic part IDs only, no illumination image","visual_review":"pending_user","formal_game_asset_adoption":false}
	FileAccess.open(OUT+"/validation.json",FileAccess.WRITE).store_string(JSON.stringify(report,"\t"))
	print("COUNTER_MATERIAL_REVIEW failures=",errors.size()," boxes=",anchors.size()," unlit=",unlit_mismatch," bands=",used_bands.size()," contact=",contact_changed," response=",response)
	live = OS.has_environment("COUNTER_MATERIAL_LIVE")
	if not live:quit(0 if errors.is_empty() else 1)

func _input(event: InputEvent):
	if not live or not event is InputEventKey or not event.pressed:return
	if event.keycode==KEY_LEFT:set_key(Vector3(-0.7,0.5,0.5))
	elif event.keycode==KEY_RIGHT:set_key(Vector3(0.7,0.5,0.5))
	elif event.keycode==KEY_0:
		set_debug(0)
		set_key(KEY)
	elif event.keycode==KEY_1:set_debug(1)
	elif event.keycode==KEY_2:set_debug(2)
	elif event.keycode==KEY_3:set_debug(3)
