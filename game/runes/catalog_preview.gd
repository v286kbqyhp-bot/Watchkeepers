extends Control

const RUNE_SCENES := [
	preload("res://runes/types/rune_sharp.tscn"),
	preload("res://runes/types/rune_value.tscn"),
	preload("res://runes/types/rune_tough.tscn"),
	preload("res://runes/types/rune_flame.tscn"),
	preload("res://runes/types/rune_xi.tscn"),
]

var runes: Array[Node3D] = []
var labels: Array[Label] = []
var viewport: SubViewport
var camera: Camera3D

func _ready() -> void:
	viewport = SubViewport.new()
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.msaa_3d = Viewport.MSAA_4X
	add_child(viewport)
	var world := Node3D.new()
	viewport.add_child(world)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color(0.025, 0.035, 0.055)
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color(0.6, 0.7, 0.8)
	environment.environment.ambient_light_energy = 0.45
	world.add_child(environment)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-50, -25, 0)
	key.light_energy = 1.1
	world.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(35, 110, 0)
	rim.light_energy = 0.8
	world.add_child(rim)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	world.add_child(camera)
	camera.position = Vector3(0, 4.5, 3.2)
	camera.look_at(Vector3.ZERO)
	var display := TextureRect.new()
	display.texture = viewport.get_texture()
	display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	display.stretch_mode = TextureRect.STRETCH_SCALE
	var glow := ShaderMaterial.new()
	glow.shader = preload("res://runes/glow_study/glow.gdshader")
	display.material = glow
	add_child(display)
	display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for index in RUNE_SCENES.size():
		var rune: Node3D = RUNE_SCENES[index].instantiate()
		rune.position.x = (index - 2) * 2.4
		rune.motion_phase = index * 0.6
		world.add_child(rune)
		runes.append(rune)
		var label := Label.new()
		label.text = rune.display_name
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 24)
		label.add_theme_color_override("font_color", Color(0.83, 0.87, 0.93))
		label.size = Vector2(160, 40)
		add_child(label)
		labels.append(label)
	resized.connect(update_layout)
	update_layout()

func update_layout() -> void:
	viewport.size = Vector2i(maxi(int(size.x), 1), maxi(int(size.y), 1))
	var aspect := float(viewport.size.x) / viewport.size.y
	camera.size = maxf(5.2, 12.4 / aspect)
	for index in runes.size():
		labels[index].position = camera.unproject_position(runes[index].position + Vector3(0, -1.2, 0)) - Vector2(80, -28)
