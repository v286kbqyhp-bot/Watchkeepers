extends Node2D
## 唯一战场组装器：组合独立显示层，不继承水→沙→草→燃烧世界。
const Board = preload("res://battle/board/board_state.gd")
const Ground = preload("res://battle/terrain/base/landscape.gd")
const Grass = preload("res://battle/terrain/grass/grass_layer.gd")
const WaterField = preload("res://battle/terrain/water/water_field.gd")
const Deployment = preload("res://battle/presentation/deployment_overlay.gd")
const AttackIntent = preload("res://battle/presentation/attack_intent_overlay.gd")
const GroundCrack = preload("res://battle/terrain/cracks/ground_crack_effect.gd")
const RockView = preload("res://battle/obstacles/rock_view.gd")
const PitLayer = preload("res://battle/terrain/pit/pit_layer.gd")
const Sandstorm = preload("res://battle/terrain/sand/sandstorm_layer.gd")
const CrystalCollector = preload("res://battle/units/crystal_collector.gd")
var collectors: Dictionary = {}
var sandstorm: Node2D
var pits: Node2D
var world_objects: Node2D
var rocks: Dictionary = {}
var ground_crack: Node2D
var state: Resource
var ground: Node2D
var grass: Node2D
var deployment: Node2D
var attack_intent: Node2D
var ground_material: ShaderMaterial
var elapsed := 0.0
var water_cells: Array[Vector2i] = []
var grass_cells: Array[Vector2i] = []
var initialized := false
var refresh_pending := false

func _ready() -> void:
	if state == null:
		state = Board.new()
	ground = Ground.new()
	ground.name = "Ground"
	add_child(ground)
	ground_material = ground.get_node("ContinuousGround").material
	ground_material.shader = preload("res://battle/terrain/sand/ground_sand.gdshader")
	ground_material.set_shader_parameter("sand_color",preload("res://battle/art/terrain/sand/sand_color.jpg"))
	ground_material.set_shader_parameter("sand_height",preload("res://battle/art/terrain/sand/sand_height.jpg"))
	ground_material.set_shader_parameter("sand_normal",preload("res://battle/art/terrain/sand/sand_normal.jpg"))
	deployment = Deployment.new()
	deployment.name = "DeploymentOverlay"
	deployment.state = state
	deployment.z_index = -1
	add_child(deployment)
	attack_intent = AttackIntent.new()
	attack_intent.name = "AttackIntentOverlay"
	attack_intent.state = state
	attack_intent.z_index = 6
	add_child(attack_intent)
	ground_crack = GroundCrack.new()
	ground_crack.name = "GroundCrackEffect"
	add_child(ground_crack)
	world_objects = Node2D.new()
	world_objects.name = "WorldObjects"
	world_objects.y_sort_enabled = true
	add_child(world_objects)
	pits = PitLayer.new()
	pits.name = "PitLayer"
	add_child(pits)
	sandstorm = Sandstorm.new()
	sandstorm.name = "SandstormLayer"
	add_child(sandstorm)
	state.cell_changed.connect(_queue_refresh)
	state.deployment_changed.connect(_sync_phase)
	refresh()
	_sync_phase()

func _queue_refresh(_cell: Vector2i) -> void:
	# 同一帧批量改格只刷新一次。
	if not refresh_pending:
		refresh_pending = true
		refresh.call_deferred()

func refresh() -> void:
	refresh_pending = false
	var dusty: Array[Vector2i] = []
	for cell in state.flag_cells("sand_dust"):
		if state.get_cell(cell).get("surface", "plain") == "sand":
			dusty.append(cell)
	sandstorm.set_cells(dusty)
	pits.set_cells(state.surface_cells("pit"))
	var grass_ground := Image.create(12,12,false,Image.FORMAT_R8)
	grass_ground.fill(Color.BLACK)
	for cell in state.surface_cells("pit"):
		if state.get_cell(cell).get("pit_ground", "plain") == "grass":
			grass_ground.set_pixel(cell.x+2,cell.y+2,Color.WHITE)
	ground_material.set_shader_parameter("pit_grass_regions",ImageTexture.create_from_image(grass_ground))
	ground_material.set_shader_parameter("sand_regions",_region_texture("sand"))
	ground_material.set_shader_parameter("stone_regions",_region_texture("stone"))
	var next_water: Array[Vector2i] = state.surface_cells("water")
	if not initialized or next_water != water_cells:
		water_cells = next_water
		ground_material.set_shader_parameter("water_field",WaterField.build(water_cells))
		ground_material.set_shader_parameter("water_enabled",not water_cells.is_empty())
	var next_grass: Array[Vector2i] = state.surface_cells("grass")
	if not initialized or next_grass != grass_cells:
		grass_cells = next_grass
		if is_instance_valid(grass):
			remove_child(grass)
			grass.queue_free()
		grass = Grass.new()
		grass.name = "GrassLayer"
		grass.cells = grass_cells.duplicate()
		grass.burning_cells = _burning_grass()
		add_child(grass)
	else:
		grass.set_burning_cells(_burning_grass())
	_sync_rocks()
	_sync_collectors()
	deployment.queue_redraw()
	initialized = true

func _burning_grass() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for cell in state.flag_cells("burning"):
		if cell in grass_cells:
			result.append(cell)
	return result

func _region_texture(surface: String) -> ImageTexture:
	var image := Image.create(12,12,false,Image.FORMAT_R8)
	image.fill(Color.BLACK)
	for cell in state.surface_cells(surface):
		var coverage: float = state.get_cell(cell).get("stone_coverage",1.) if surface == "stone" else 1.
		image.set_pixel(cell.x+2,cell.y+2,Color(coverage,0,0,1))
	return ImageTexture.create_from_image(image)

func _sync_phase() -> void:
	ground.get_node("LaserBoundaryRear").visible = not state.deploying
	ground.get_node("LaserBoundaryFront").visible = not state.deploying
	deployment.queue_redraw()

func hover_at(point: Vector2) -> void:
	var cell := Board.from_world(point)
	if deployment.hovered != cell:
		deployment.hovered = cell
		deployment.queue_redraw()

func _process(delta: float) -> void:
	elapsed += delta
	pits.set_time(elapsed)
	ground_material.set_shader_parameter("clock",elapsed)

func play_ground_crack(cell: Vector2i) -> bool:
	# 本轮仅验证普通地面的视觉，不据此决定正式出怪合法性。
	if not Board.inside(cell) or state.get_cell(cell).get("surface", "plain") != "plain":
		return false
	ground_crack.play(cell,cell.x*31+cell.y*79+11)
	return true

func _sync_rocks() -> void:
	var wanted: Array[Vector2i] = []
	for y in range(8):
		for x in range(8):
			var cell := Vector2i(x,y)
			if state.get_cell(cell).get("obstacle", "") == "rock":
				wanted.append(cell)
	for cell in rocks.keys():
		if cell not in wanted:
			world_objects.remove_child(rocks[cell])
			rocks[cell].queue_free()
			rocks.erase(cell)
	for cell in wanted:
		if not rocks.has(cell):
			var rock := RockView.new()
			rock.variant = wanted.find(cell) % 4
			rock.name = "Rock_%d_%d" % [cell.x,cell.y]
			rock.position = Board.to_world(Vector2(cell))
			world_objects.add_child(rock)
			rocks[cell] = rock

func _sync_collectors() -> void:
	var wanted: Array[Vector2i] = state.flag_cells("collector")
	for cell in collectors.keys():
		if cell not in wanted:
			world_objects.remove_child(collectors[cell])
			collectors[cell].queue_free()
			collectors.erase(cell)
	for cell in wanted:
		if not collectors.has(cell):
			var collector := CrystalCollector.new()
			collector.name = "CrystalCollector_%d_%d" % [cell.x,cell.y]
			collector.position = Board.to_world(Vector2(cell))
			world_objects.add_child(collector)
			collectors[cell] = collector
		collectors[cell].set_visual_state(state.get_cell(cell).get("collector_state", "working"))

func trigger_sand_dust(cell: Vector2i) -> bool:
	if not Board.inside(cell) or state.get_cell(cell).get("surface", "plain") != "sand":
		return false
	return state.set_cell(cell,{"sand_dust":true})

func attach_water_contact(actor: Node2D) -> Node2D:
	if actor.has_node("WaterContact"):
		return actor.get_node("WaterContact")
	var contact := preload("res://battle/terrain/water/unit_water_contact.gd").new()
	contact.name = "WaterContact"
	contact.state = state
	contact.ground_material = ground_material
	actor.add_child(contact)
	return contact
