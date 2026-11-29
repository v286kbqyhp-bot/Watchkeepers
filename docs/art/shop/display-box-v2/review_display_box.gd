extends SceneTree
## 单件样稿审阅。读取原件 PNG，不把未通过的样稿加入正式商店资源。
const ART = "/Users/a488/Documents/ChatGPT/16days/docs/art/shop/display-box-v2"
var stages: Array[Dictionary] = []
var manifest: Dictionary
var elapsed := 0.0
var live := false
var closeup_mode := false

func _initialize():
	run.call_deferred()

func make_stage(size_: Vector2i,scale_: int,position_: Vector2i,cabinet: bool) -> Dictionary:
	var viewport = SubViewport.new()
	viewport.size = size_
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var world = Node2D.new()
	world.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	viewport.add_child(world)
	if cabinet:
		world.add_child(load("res://shop/counter.tscn").instantiate())
	var box_node = Node2D.new()
	box_node.position = Vector2(34,37) if cabinet else Vector2.ZERO
	world.add_child(box_node)
	for entry in manifest.layers:
		if entry.visible_layer_index < 0:continue
		var canvas = CanvasTexture.new()
		canvas.diffuse_texture = ImageTexture.create_from_image(Image.load_from_file(ART+"/"+entry.layer))
		canvas.normal_texture = ImageTexture.create_from_image(Image.load_from_file(ART+"/"+entry.normal))
		canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		canvas.specular_shininess = 1.0
		var sprite = Sprite2D.new()
		sprite.name = entry.key
		sprite.centered = false
		sprite.texture = canvas
		box_node.add_child(sprite)
	var ambient = CanvasModulate.new()
	ambient.color = Color(0.45,0.45,0.45,1)
	world.add_child(ambient)
	var gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0,0.8,1.0])
	gradient.colors = PackedColorArray([Color.WHITE,Color.WHITE,Color(1,1,1,0)])
	var light_texture = GradientTexture2D.new()
	light_texture.gradient = gradient
	light_texture.width = 512
	light_texture.height = 512
	light_texture.fill = GradientTexture2D.FILL_RADIAL
	light_texture.fill_from = Vector2(0.5,0.5)
	light_texture.fill_to = Vector2(0.5,1.0)
	var light = PointLight2D.new()
	light.texture = light_texture
	light.texture_scale = 4.0
	light.height = 180.0 if cabinet else 75.0
	light.energy = 0.65
	light.position = Vector2(110,-5) if cabinet else Vector2(30,-24)
	world.add_child(light)
	var display = Sprite2D.new()
	display.centered = false
	display.texture = viewport.get_texture()
	display.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	display.scale = Vector2.ONE*scale_
	display.position = position_
	root.add_child(display)
	return {"viewport":viewport,"display":display,"light":light,"ambient":ambient,"box":box_node}

func frames():
	for i in 8:await process_frame
	await RenderingServer.frame_post_draw

func set_mode(closeup: bool):
	closeup_mode = closeup
	stages[0].display.visible = not closeup
	stages[1].display.visible = closeup
	root.title = "陈列盒 · 红绒软包近景" if closeup else "陈列盒 · 柜格内单件审阅"

func capture(name_: String,crop: Rect2i = Rect2i()) -> Image:
	await frames()
	var result = root.get_texture().get_image()
	result.convert(Image.FORMAT_RGBA8)
	if crop.has_area():result = result.get_region(crop)
	result.save_png(ART+"/"+name_)
	return result

func run():
	root.size = Vector2i(1280,720)
	root.min_size = Vector2i(1280,720)
	RenderingServer.set_default_clear_color(Color("343238"))
	manifest = JSON.parse_string(FileAccess.get_file_as_string(ART+"/manifest.json"))
	stages.append(make_stage(Vector2i(560,224),2,Vector2i(80,136),true))
	stages.append(make_stage(Vector2i(128,80),4,Vector2i(384,200),false))
	if OS.has_environment("DISPLAY_BOX_LIVE"):
		set_mode(OS.has_environment("DISPLAY_BOX_CLOSEUP"))
		if closeup_mode:
			root.min_size = Vector2i(640,400)
			root.size = Vector2i(768,512)
			stages[1].display.position = Vector2(128,96)
		live = true
		return
	set_mode(false)
	await capture("godot-one-box-1280.png")
	set_mode(true)
	var crop = Rect2i(344,160,592,400)
	await capture("godot-box-padded-4x.png",crop)
	stages[1].light.position = Vector2(-40,-10)
	await capture("godot-box-light-left.png",crop)
	stages[1].light.position = Vector2(168,-10)
	await capture("godot-box-light-right.png",crop)
	stages[1].light.position = Vector2(30,-24)
	for stage in stages:
		stage.light.enabled = false
		stage.ambient.color = Color.WHITE
	await capture("godot-box-unlit-4x.png",crop)
	set_mode(false)
	await capture("godot-one-box-unlit-1280.png")
	for stage in stages:
		stage.light.enabled = true
		stage.ambient.color = Color(0.45,0.45,0.45,1)
	print("DISPLAY_BOX_REVIEW captured; native light grid; per-part normals; no specular")
	quit()

func _process(delta: float) -> bool:
	if not live:return false
	elapsed += delta
	var wave = sin(elapsed*TAU/6.0)
	stages[0].light.position = Vector2(110+wave*150,-5)
	stages[1].light.position = Vector2(64+wave*100,-24)
	return false
