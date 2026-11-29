extends Node2D
## Independent review: all visible assets are editable 2D pigment/normal parts.
## Light/shadow data is evaluated by Godot, never stored in those parts.
const BASE := "res://shop/background_review"
const NATIVE := Vector2i(640, 360)
const AMBIENT := Color(0.60, 0.56, 0.54)
var stage: SubViewport
var content: Node2D
var preview: Sprite2D
var ambient: CanvasModulate
var background_materials: Array[ShaderMaterial] = []
var counter_materials: Array[ShaderMaterial] = []
var fire_materials: Array[ShaderMaterial] = []
var fire_nodes: Array[CanvasItem] = []
var real_lights: Array[PointLight2D] = []
var occluders: Array[LightOccluder2D] = []
var source_counter_layers: Array[Dictionary] = []
var source_expected: Image
var source_normals: Image
var unlit_expected: Image
var scene_time := 0.0
var animate := true
var diagnostic := 0
var shadows_enabled := true
var light_offset := Vector2.ZERO
var layout: Dictionary
var assembly_errors: Array[String] = []
var shader: Shader
var noise := FastNoiseLite.new()
var source_cache := {}

func pigment(path: String) -> Image:
 if not source_cache.has(path):
  var loaded := Image.new()
  var result := loaded.load_png_from_buffer(FileAccess.get_file_as_bytes(path))
  if result != OK: assembly_errors.append("Missing or invalid PNG: " + path)
  source_cache[path] = loaded
 return source_cache[path]

func shader_file(path: String) -> Shader:
 var result := Shader.new()
 result.code = FileAccess.get_file_as_string(path)
 return result

func _ready() -> void:
 get_window().size = Vector2i(1280, 720)
 get_window().title = "商店 · 连续货架与实时烛光审阅"
 layout = JSON.parse_string(FileAccess.get_file_as_string(BASE + "/layout.json"))
 noise.seed = 6131
 noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
 noise.frequency = 0.9
 stage = SubViewport.new()
 stage.size = NATIVE
 stage.disable_3d = true
 stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
 add_child(stage)
 content = Node2D.new()
 content.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
 stage.add_child(content)
 ambient = CanvasModulate.new()
 ambient.color = AMBIENT
 content.add_child(ambient)
 var backdrop := ColorRect.new()
 backdrop.name = "Backdrop"
 backdrop.size = NATIVE
 backdrop.color = Color(layout.clear_color)
 backdrop.light_mask = 1
 content.add_child(backdrop)
 unlit_expected = Image.create(NATIVE.x, NATIVE.y, false, Image.FORMAT_RGBA8)
 unlit_expected.fill(backdrop.color)
 shader = shader_file(BASE + "/surface.gdshader")
 for item in layout.layers: add_background(item)
 build_counter()
 build_candles()
 build_lights()
 reserve_ui()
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

func add_surface(key: String, image: Image, normal: Image, offset: Vector2i, mask: int, is_counter := false) -> Sprite2D:
 if image.get_size() != normal.get_size(): assembly_errors.append(key + ": mismatched normal dimensions")
 var texture := CanvasTexture.new()
 texture.diffuse_texture = ImageTexture.create_from_image(image)
 texture.normal_texture = ImageTexture.create_from_image(normal)
 texture.specular_color = Color.BLACK
 texture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
 var material := ShaderMaterial.new()
 material.shader = shader
 var sprite := Sprite2D.new()
 sprite.name = key
 sprite.centered = false
 sprite.position = offset
 sprite.texture = texture
 sprite.material = material
 sprite.light_mask = mask
 content.add_child(sprite)
 if is_counter: counter_materials.append(material)
 else: background_materials.append(material)
 unlit_expected.blend_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), offset)
 return sprite

func add_caster(key: String, image: Image, offset: Vector2i, mask: int) -> void:
 var bitmap := BitMap.new()
 bitmap.create_from_image_alpha(image, 0.5)
 for contour in bitmap.opaque_to_polygons(Rect2i(Vector2i.ZERO, image.get_size()), 0.7):
  if contour.size() < 3: continue
  var polygon := OccluderPolygon2D.new()
  polygon.polygon = contour
  polygon.cull_mode = OccluderPolygon2D.CULL_DISABLED
  var occluder := LightOccluder2D.new()
  occluder.name = key + "_Shadow"
  occluder.occluder = polygon
  occluder.position = offset
  occluder.occluder_light_mask = mask
  content.add_child(occluder)
  occluders.append(occluder)

func add_background(item: Dictionary) -> void:
 var id: String = item.asset
 var image := pigment(BASE + "/sprites/" + id + ".png")
 var normal := pigment(BASE + "/sprites/" + id + "_normal.png")
 var offset := Vector2i(item.position[0], item.position[1])
 var mask := 2 if item.role == 2 or item.role == 3 else (16 if id == "Ceiling" else 1)
 if item.role == 2: add_caster(item.key, image, offset, 1)
 add_surface(item.key, image, normal, offset, mask)

func counter_source(directory: String, offset: Vector2i, is_box: bool, prefix: String) -> void:
 var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(directory + "/manifest.json"))
 for entry in manifest.layers:
  if entry.visible_layer_index < 0: continue
  var image := pigment(directory + "/" + entry.layer)
  var normal := pigment(directory + "/" + entry.normal)
  source_expected.blend_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), offset)
  source_normals.blend_rect(normal, Rect2i(Vector2i.ZERO, normal.get_size()), offset)
  source_counter_layers.append({"key": prefix + entry.key, "image": image, "normal": normal, "box": is_box, "offset": offset})

func build_counter() -> void:
 source_expected = Image.create(560, 224, false, Image.FORMAT_RGBA8)
 source_normals = Image.create(560, 224, false, Image.FORMAT_RGBA8)
 counter_source(BASE + "/counter", Vector2i.ZERO, false, "Counter_")
 var box_composite := Image.create(128, 80, false, Image.FORMAT_RGBA8)
 var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(BASE + "/box/manifest.json"))
 for entry in manifest.layers:
  if entry.visible_layer_index >= 0:
   var image := pigment(BASE + "/box/" + entry.layer)
   box_composite.blend_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), Vector2i.ZERO)
 var origin := Vector2i(layout.counter_position[0], layout.counter_position[1])
 for row in 2:
  for column in 4:
   var offset := Vector2i([34, 155, 277, 398][column], [50, 117][row])
   add_caster("Box_%d_%d" % [row, column], box_composite, origin + offset, 4)
   counter_source(BASE + "/box", offset, true, "Box_%d_%d_" % [row, column])
 for source in source_counter_layers:
  add_surface(source.key, source.image, source.normal, origin + source.offset, 8 if source.box else 4, true)

func build_candles() -> void:
 var fire_shader := shader_file(BASE + "/flame.gdshader")
 var field := NoiseTexture2D.new()
 field.width = 64
 field.height = 64
 field.seamless = true
 field.noise = noise
 for index in layout.flames.size():
  var tip: Array = layout.flames[index]
  var flame := ColorRect.new()
  flame.name = "CandleFlame_%02d" % index
  flame.position = Vector2(tip[0] - 2, tip[1] - 7)
  flame.size = Vector2(5, 8)
  flame.mouse_filter = Control.MOUSE_FILTER_IGNORE
  var material := ShaderMaterial.new()
  material.shader = fire_shader
  material.set_shader_parameter("phase", index * 1.713)
  material.set_shader_parameter("noise_texture", field)
  flame.material = material
  content.add_child(flame)
  fire_materials.append(material)
  fire_nodes.append(flame)

func build_lights() -> void:
 var gradient := Gradient.new()
 gradient.offsets = PackedFloat32Array([0.0, 0.45, 0.75, 1.0])
 gradient.colors = PackedColorArray([Color.WHITE, Color(0.76, 0.76, 0.76), Color(0.32, 0.32, 0.32), Color(0.0, 0.0, 0.0)])
 var falloff := GradientTexture2D.new()
 falloff.width = 1024
 falloff.height = 1024
 falloff.fill = GradientTexture2D.FILL_RADIAL
 falloff.fill_from = Vector2(0.5, 0.5)
 falloff.fill_to = Vector2(0.5, 1.0)
 falloff.gradient = gradient
 for mask in [1, 2, 4, 8, 16]:
  var light := PointLight2D.new()
  light.name = "CandleLight_Mask%d" % mask
  light.texture = falloff
  light.height = 180.0
  light.color = Color(1.0, 0.91, 0.78)
  light.energy = 0.68
  light.range_item_cull_mask = mask
  light.shadow_item_cull_mask = mask
  light.shadow_enabled = mask == 1 or mask == 4
  light.shadow_color = Color(0.16, 0.12, 0.11, 0.22)
  light.shadow_filter = Light2D.SHADOW_FILTER_PCF13
  light.shadow_filter_smooth = 3.0
  content.add_child(light)
  real_lights.append(light)

func reserve_ui() -> void:
 for entry in layout.ui_reserved:
  var area := Control.new()
  area.name = entry.key
  area.position = Vector2(entry.rect[0], entry.rect[1])
  area.size = Vector2(entry.rect[2], entry.rect[3])
  area.mouse_filter = Control.MOUSE_FILTER_IGNORE
  content.add_child(area)

func set_shadows(value: bool) -> void:
 shadows_enabled = value
 for light in real_lights:
  light.shadow_enabled = value and light.range_item_cull_mask in [1, 4]

func set_diagnostic(mode: int) -> void:
 diagnostic = mode
 for material in background_materials + counter_materials: material.set_shader_parameter("diagnostic", mode)
 for flame in fire_nodes: flame.visible = mode == 0
 for light in real_lights: light.enabled = mode == 0
 ambient.color = AMBIENT if mode == 0 else Color.WHITE

func set_time(value: float) -> void:
 scene_time = value
 for material in fire_materials: material.set_shader_parameter("scene_time", value)
 var flicker := noise.get_noise_1d(value * 3.0) * 0.045 + noise.get_noise_1d(value * 8.0 + 113.0) * 0.012
 var shift := Vector2(noise.get_noise_1d(value * 2.6 + 24.0) * 1.1, noise.get_noise_1d(value * 3.7 + 71.0) * 0.45)
 for light in real_lights:
  light.energy = 0.68 + flicker
  light.position = Vector2(layout.light_origin[0], layout.light_origin[1]) + shift + light_offset

func _process(delta: float) -> void:
 if animate: set_time(scene_time + delta)

func _unhandled_key_input(event: InputEvent) -> void:
 if not event is InputEventKey or not event.pressed: return
 if event.keycode == KEY_SPACE: animate = not animate
 elif event.keycode == KEY_1: set_diagnostic(1)
 elif event.keycode == KEY_N: set_diagnostic(2)
 elif event.keycode == KEY_0: set_diagnostic(0)
 elif event.keycode == KEY_S: set_shadows(not shadows_enabled)
