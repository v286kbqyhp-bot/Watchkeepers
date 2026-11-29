extends "res://battle/terrain/grass/world.gd"
## 仅视觉状态：0正常、1持续燃烧；不定义熄灭、烧尽或蔓延规则。
var burn_progress := 0.0
var burn_clock := 0.0
var ignition_time := 0.0
var igniting := true
var flame_material: ShaderMaterial
var flame_layer: Node2D
var original_material: ShaderMaterial
var burn_material: ShaderMaterial
const BURN_CELLS := [Vector2i(6,2),Vector2i(7,2)]

func _ready() -> void:
	super._ready()
	auto_walk = false
	foot_cell = Vector2(6.8,3.8)
	actor.position = to_world(foot_cell)
	original_material = grass_manager.grass_material
	burn_material = original_material.duplicate() as ShaderMaterial
	burn_material.shader = preload("res://battle/terrain/burning/burn_grass.gdshader")
	var image := Image.create(8,8,false,Image.FORMAT_R8)
	image.fill(Color.BLACK)
	for cell in BURN_CELLS:
		image.set_pixel(cell.x,cell.y,Color.WHITE)
	burn_material.set_shader_parameter("burn_cells",ImageTexture.create_from_image(image))
	flame_material = burn_material.duplicate() as ShaderMaterial
	flame_material.set_shader_parameter("fire_only",true)
	flame_layer = Node2D.new()
	flame_layer.name = "LeafFlameOverlay"
	flame_layer.z_index = 2
	add_child(flame_layer)
	# 共用原版每簇草的位置和实例数据，火光依附实际草叶，不放火球贴纸。
	for source in grass_manager._pool:
		var overlay := MultiMeshInstance2D.new()
		overlay.multimesh = source.multimesh
		overlay.material = flame_material
		overlay.visible = false
		flame_layer.add_child(overlay)
	set_burn_progress(0.)

func set_burn_progress(value: float) -> void:
	burn_progress = clampf(value,0.,1.)
	var current := original_material if burn_progress == 0. else burn_material
	for source in grass_manager._pool:
		source.material = current
	flame_layer.visible = burn_progress > 0.
	burn_material.set_shader_parameter("burn_progress",burn_progress)
	flame_material.set_shader_parameter("burn_progress",burn_progress)

func _process(delta: float) -> void:
	super._process(delta)
	if not burn_material or paused:
		return
	burn_clock += delta
	if igniting:
		ignition_time += delta
		set_burn_progress(clampf((ignition_time-1.)/4.,0.,1.))
		if burn_progress >= 1.:
			igniting = false
	sync_burn_visuals()

func sync_burn_visuals() -> void:
	for mat in [burn_material,flame_material]:
		# 原版交互遮罩实时更新，燃烧变体仍保留脚步拨草功能。
		mat.set_shader_parameter("terrain_data_texture",original_material.get_shader_parameter("terrain_data_texture"))
		mat.set_shader_parameter("terrain_bounds",original_material.get_shader_parameter("terrain_bounds"))
		mat.set_shader_parameter("displacement_enabled",original_material.get_shader_parameter("displacement_enabled"))
		mat.set_shader_parameter("burn_clock",burn_clock)
	for i in range(grass_manager._pool.size()):
		flame_layer.get_child(i).visible = grass_manager._pool[i].visible

func handle_key(key: int) -> void:
	match key:
		KEY_R:
			ignition_time = 0.
			igniting = true
			set_burn_progress(0.)
		KEY_0:
			igniting = false
			set_burn_progress(0.)
		KEY_1:
			igniting = false
			set_burn_progress(1.)
		_: super.handle_key(key)
