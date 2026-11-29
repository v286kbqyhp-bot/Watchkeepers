extends Node2D
## Visual review only. The scene is composed from 2D pigment/normal/depth textures.
const BASE := "res://../art-work/2d/environments/shop-background-v1/runtime-v1"
const NATIVE := Vector2i(640, 360)
var stage: SubViewport
var content: Node2D
var preview: Sprite2D
var background_materials: Array[ShaderMaterial] = []
var counter_materials: Array[ShaderMaterial] = []
var fire_materials: Array[ShaderMaterial] = []
var fire_nodes: Array[CanvasItem] = []
var source_counter_layers: Array[Dictionary] = []
var source_expected: Image
var source_normals: Image
var source_ids: Image
var unlit_expected: Image
var scene_time := 0.0
var animate := true
var diagnostic := 0
var layout: Dictionary
var assembly_errors: Array[String] = []

func pigment(path: String) -> Image:
	var image := Image.load_from_file(path)
	if image == null: assembly_errors.append("Missing image: " + path)
	return image

func shader_file(path: String) -> Shader:
	var result := Shader.new()
	result.code = FileAccess.get_file_as_string(path)
	return result

func _ready() -> void:
	get_window().size = Vector2i(1280, 720)
	get_window().title = "商店 · 货架背景与柜台组合审阅"
	layout = JSON.parse_string(FileAccess.get_file_as_string(BASE + "/layout.json"))
	stage = SubViewport.new()
	stage.size = NATIVE
	stage.disable_3d = true
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(stage)
	content = Node2D.new()
	content.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	stage.add_child(content)
	var backdrop := ColorRect.new()
	backdrop.size = NATIVE
	backdrop.color = Color(layout.clear_color)
	content.add_child(backdrop)
	unlit_expected = Image.create(NATIVE.x, NATIVE.y, false, Image.FORMAT_RGBA8)
	unlit_expected.fill(backdrop.color)
	var surface := shader_file(BASE + "/surface.gdshader")
	for item in layout.layers: add_background(item, surface)
	build_counter()
	build_candles()
	preview = Sprite2D.new()
	preview.centered = false
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	preview.texture = stage.get_texture()
	add_child(preview)
	fit_preview()
	get_window().size_changed.connect(fit_preview)
	set_time(0.0)

func fit_preview() -> void:
	var factor := maxf(1.0, floorf(minf(float(get_window().size.x) / NATIVE.x, float(get_window().size.y) / NATIVE.y)))
	preview.scale = Vector2.ONE * factor
	preview.position = ((Vector2(get_window().size) - Vector2(NATIVE) * factor) * 0.5).floor()

func add_background(item: Dictionary, shader: Shader) -> void:
	var id: String = item.asset
	var image := pigment(BASE + "/sprites/" + id + ".png")
	var normal := pigment(BASE + "/sprites/" + id + "_normal.png")
	var depth := pigment(BASE + "/sprites/" + id + "_depth.png")
	if image.get_size() != normal.get_size() or image.get_size() != depth.get_size():
		assembly_errors.append(id + ": pigment/normal/depth dimensions differ")
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("surface_normal", ImageTexture.create_from_image(normal))
	material.set_shader_parameter("geometry_depth", ImageTexture.create_from_image(depth))
	material.set_shader_parameter("source_size", Vector2(image.get_size()))
	material.set_shader_parameter("source_position", Vector2(item.position[0], item.position[1]))
	material.set_shader_parameter("surface_type", item.role)
	material.set_shader_parameter("glass", id.contains("Potion") or id.contains("Bottle"))
	var sprite := Sprite2D.new()
	sprite.name = item.key
	sprite.centered = false
	sprite.position = Vector2(item.position[0], item.position[1])
	sprite.texture = ImageTexture.create_from_image(image)
	sprite.material = material
	content.add_child(sprite)
	background_materials.append(material)
	unlit_expected.blend_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), Vector2i(sprite.position))

func counter_source(directory: String, offset: Vector2i, is_box: bool) -> void:
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(directory + "/manifest.json"))
	for entry in manifest.layers:
		if entry.visible_layer_index < 0: continue
		var role := 5 if is_box else 1
		if is_box:
			if entry.key.ends_with("_pad"): role = 6
			elif entry.key.begins_with("hinge_") or entry.key.begins_with("lock_"): role = 7
		else:
			if entry.key == "tabletop": role = 2
			elif entry.key == "back_panel": role = 3
			elif entry.key in ["middle_shelf", "lower_floor"]: role = 4
		var image := pigment(directory + "/" + entry.layer)
		var normal := pigment(directory + "/" + entry.normal)
		source_expected.blend_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), offset)
		source_normals.blend_rect(normal, Rect2i(Vector2i.ZERO, normal.get_size()), offset)
		var id := source_counter_layers.size() + 1
		for y in image.get_height():
			for x in image.get_width():
				if image.get_pixel(x, y).a > 0.5:
					source_ids.set_pixelv(offset + Vector2i(x, y), Color(float(id) / 255.0, float(role) / 255.0, 0.0, 1.0))
		source_counter_layers.append({"key": entry.key, "image": image, "normal": normal, "role": role, "offset": offset})

func build_counter() -> void:
	source_expected = Image.create(560, 224, false, Image.FORMAT_RGBA8)
	source_normals = Image.create(560, 224, false, Image.FORMAT_RGBA8)
	source_ids = Image.create(560, 224, false, Image.FORMAT_RGBA8)
	counter_source(BASE + "/counter", Vector2i.ZERO, false)
	for row in 2:
		for column in 4:
			counter_source(BASE + "/box", Vector2i([34, 155, 277, 398][column], [50, 117][row]), true)
	var view := SubViewport.new()
	view.size = Vector2i(560, 224)
	view.disable_3d = true
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var world := Node2D.new()
	world.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	view.add_child(world)
	var shader := shader_file(BASE + "/counter_material.gdshader")
	var normals := ImageTexture.create_from_image(source_normals)
	var ids := ImageTexture.create_from_image(source_ids)
	for source in source_counter_layers:
		var texture := CanvasTexture.new()
		texture.diffuse_texture = ImageTexture.create_from_image(source.image)
		texture.normal_texture = ImageTexture.create_from_image(source.normal)
		texture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		texture.specular_shininess = 1.0
		var material := ShaderMaterial.new()
		material.shader = shader
		material.set_shader_parameter("surface_normal", texture.normal_texture)
		material.set_shader_parameter("scene_normal", normals)
		material.set_shader_parameter("scene_parts", ids)
		material.set_shader_parameter("source_offset", Vector2(source.offset))
		material.set_shader_parameter("source_size", Vector2(source.image.get_size()))
		material.set_shader_parameter("role", source.role)
		material.set_shader_parameter("light_direction", Vector3(-0.25, 0.83, 0.50))
		var sprite := Sprite2D.new()
		sprite.centered = false
		sprite.position = source.offset
		sprite.texture = texture
		sprite.material = material
		world.add_child(sprite)
		counter_materials.append(material)
	var display := Sprite2D.new()
	display.name = "ApprovedCounterAndEightEmptyBoxes"
	display.centered = false
	display.position = Vector2(layout.counter_position[0], layout.counter_position[1])
	display.texture = view.get_texture()
	content.add_child(display)
	unlit_expected.blend_rect(source_expected, Rect2i(0, 0, 560, 224), Vector2i(display.position))

func build_candles() -> void:
	var shader := shader_file(BASE + "/flame.gdshader")
	for index in layout.flames.size():
		var tip: Array = layout.flames[index]
		var flame := ColorRect.new()
		flame.name = "CandleFlame_%02d" % index
		flame.position = Vector2(tip[0] - 2, tip[1] - 7)
		flame.size = Vector2(5, 8)
		flame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var material := ShaderMaterial.new()
		material.shader = shader
		material.set_shader_parameter("phase", index * 1.713)
		flame.material = material
		content.add_child(flame)
		fire_materials.append(material)
		fire_nodes.append(flame)

func set_diagnostic(mode: int) -> void:
	diagnostic = mode
	for material in background_materials: material.set_shader_parameter("diagnostic", mode)
	for material in counter_materials: material.set_shader_parameter("debug_mode", 1 if mode == 1 else (3 if mode == 2 else 0))
	for flame in fire_nodes: flame.visible = mode == 0

func set_time(value: float) -> void:
	scene_time = value
	for material in background_materials: material.set_shader_parameter("scene_time", value)
	for material in fire_materials: material.set_shader_parameter("scene_time", value)

func _process(delta: float) -> void:
	if animate: set_time(scene_time + delta)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed: return
	if event.keycode == KEY_SPACE: animate = not animate
	elif event.keycode == KEY_1: set_diagnostic(1)
	elif event.keycode == KEY_N: set_diagnostic(2)
	elif event.keycode == KEY_0: set_diagnostic(0)
