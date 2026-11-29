extends SceneTree
## Independent review only: reads draft files without importing them as adopted game assets.
const ART = "/Users/a488/Documents/ChatGPT/16days/docs/art/shop/jewelry-box-v1"
var box_node: Node2D
var errors: Array[String] = []
func _initialize():
	run.call_deferred()
func run():
	root.title = "珠宝盒样稿 · 单件结构审阅"
	root.size = Vector2i(1280,720)
	root.min_size = Vector2i(1280,720)
	RenderingServer.set_default_clear_color(Color("343238"))
	var assembly = Node2D.new()
	assembly.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	assembly.scale = Vector2(2,2)
	assembly.position = Vector2(80,136)
	root.add_child(assembly)
	var cabinet = load("res://shop/counter.tscn").instantiate()
	assembly.add_child(cabinet)
	box_node = Node2D.new()
	box_node.position = Vector2(34,37)
	assembly.add_child(box_node)
	var manifest = JSON.parse_string(FileAccess.get_file_as_string(ART + "/manifest.json"))
	var expected_box = Image.create(128,80,false,Image.FORMAT_RGBA8)
	for entry in manifest.layers:
		if entry.visible_layer_index < 0: continue
		var image = Image.load_from_file(ART + "/" + entry.layer)
		expected_box.blend_rect(image,Rect2i(0,0,128,80),Vector2i.ZERO)
		var sprite = Sprite2D.new()
		sprite.name = entry.key
		sprite.centered = false
		sprite.texture = ImageTexture.create_from_image(image)
		box_node.add_child(sprite)
	var source = Image.load_from_file(ART + "/jewelry-box.png")
	if expected_box.get_data() != source.get_data(): errors.append("Native draft layers must match draft composite")
	for i in 8: await process_frame
	await RenderingServer.frame_post_draw
	var actual = root.get_texture().get_image()
	actual.convert(Image.FORMAT_RGBA8)
	actual.save_png(ART + "/godot-one-box-1280.png")
	var expected = Image.create(560,224,false,Image.FORMAT_RGBA8)
	expected.fill(Color("343238"))
	var cabinet_image = Image.load_from_file("/Users/a488/Documents/ChatGPT/16days/docs/art/shop/counter-v4/counter.png")
	expected.blend_rect(cabinet_image,Rect2i(0,0,560,224),Vector2i.ZERO)
	expected.blend_rect(source,Rect2i(0,0,128,80),Vector2i(34,37))
	expected.resize(1120,448,Image.INTERPOLATE_NEAREST)
	var viewport_expected = Image.create(1280,720,false,Image.FORMAT_RGBA8)
	viewport_expected.fill(Color("343238"))
	viewport_expected.blend_rect(expected,Rect2i(0,0,1120,448),Vector2i(80,136))
	var mismatches = 0
	var data = actual.get_data()
	var reference = viewport_expected.get_data()
	if data.size() != reference.size(): errors.append("Viewport dimensions must remain 1280 x 720")
	else:
		for i in range(0,data.size(),4):
			if data.slice(i,i+4) != reference.slice(i,i+4): mismatches += 1
	if mismatches > 0: errors.append("Runtime composition differs from source: %d pixels" % mismatches)
	var f = FileAccess.open(ART + "/godot-validation.json",FileAccess.WRITE)
	f.store_string(JSON.stringify({"engine":Engine.get_version_info().string,"failures":errors,"reference_pixel_mismatches":mismatches,"draft_layer_count":box_node.get_child_count(),"box_canvas_position":[34,37],"source_pixel_scale":2,"adopted_game_asset":false,"visual_approval":"pending_user"},"\t"))
	print("JEWELRY_BOX_REVIEW failures=",errors.size()," pixel_mismatches=",mismatches)
	if not OS.has_environment("JEWELRY_BOX_REVIEW_LIVE"):
		quit(0 if errors.is_empty() else 1)
