extends Node2D
var show_boundary_during_deployment := false
## 唯一战场组装器：组合独立显示层，不继承水→沙→草→燃烧世界。
const Board = preload("res://battle/board/board_state.gd")
const Ground = preload("res://battle/terrain/base/landscape.gd")
const Grass = preload("res://battle/terrain/grass/grass_layer.gd")
const WaterField = preload("res://battle/terrain/water/water_field.gd")
const Deployment = preload("res://battle/presentation/deployment_overlay.gd")
const AttackIntent = preload("res://battle/presentation/attack_intent_overlay.gd")
const GroundCrack = preload("res://battle/terrain/cracks/ground_crack_effect.gd")
const CrystalCollector = preload("res://battle/units/crystal_collector.gd")
const TreasureChest := preload("res://battle/units/treasure_chest.gd")
const CRYSTAL_DEPOSIT := preload("res://battle/art/terrain/crystal-deposit.png")
const CRYSTAL_DEPOSIT_FOOT := Vector2(16, 26)
var collectors: Dictionary = {}
var chest_views: Dictionary[Vector2i, TreasureChest] = {}
var collector_deposits: Dictionary[Vector2i, Sprite2D] = {}
const RockView = preload("res://battle/obstacles/rock_view.gd")
const PitLayer = preload("res://battle/terrain/pit/pit_layer.gd")
const Sandstorm = preload("res://battle/terrain/sand/sandstorm_layer.gd")
var sandstorm: Node2D
var pits: Node2D
var chasm: Polygon2D
var world_objects: Node2D
var rocks: Dictionary = {}
var ground_crack: Node2D
var state: Resource
var ground: Node2D
var grass: Node2D
var deployment: Node2D
var attack_intent: Node2D
var ground_material: ShaderMaterial
static var sand_detail_texture: Texture2DArray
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
	# 原混合噪声放到 CanvasItem 基础纹理槽；只在 fragment 内读取。
	var plane: Polygon2D = ground.get_node("ContinuousGround")
	plane.texture = preload("res://battle/art/terrain/ground/blend_breakup.png")
	plane.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	plane.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	ground_material.set_shader_parameter("blend_breakup",null)
	ground_material.set_shader_parameter("sand_color",preload("res://battle/art/terrain/sand/sand_color.jpg"))
	ground_material.set_shader_parameter("sand_details",_sand_details())
	chasm = Polygon2D.new()
	chasm.name = "ChasmWalls"
	chasm.z_index = -6
	chasm.polygon = Board.diamond(Board.CENTER, Board.SIDE)
	var wall_material := ShaderMaterial.new()
	wall_material.shader = preload("res://battle/terrain/chasm/chasm_walls.gdshader")
	wall_material.set_shader_parameter("rock_faces", preload("res://battle/art/terrain/chasm/basalt_faces.png"))
	wall_material.set_shader_parameter("earth", preload("res://battle/art/terrain/ground/dirt.png"))
	wall_material.set_shader_parameter("breakup", plane.texture)
	chasm.material = wall_material
	add_child(chasm)
	deployment = Deployment.new()
	deployment.name = "DeploymentOverlay"
	deployment.state = state
	deployment.z_index = -1
	add_child(deployment)
	attack_intent = AttackIntent.new()
	attack_intent.name = "AttackIntentOverlay"
	attack_intent.state = state
	attack_intent.z_index = -1 # 贴地预告：地面之上、所有角色和障碍物之下。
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
	state.chest_changed.connect(_sync_chest)
	for cell: Vector2i in state.chests: _sync_chest(cell)
	state.deployment_changed.connect(_sync_phase)
	refresh()
	_sync_phase()

func _sync_chest(cell: Vector2i) -> void:
	if state.chests.has(cell):
		if chest_views.has(cell): return
		var chest := TreasureChest.new()
		chest.position = Board.to_world(cell)
		world_objects.add_child(chest)
		chest_views[cell] = chest
	elif chest_views.has(cell):
		chest_views[cell].hide()
		chest_views[cell].queue_free()
		chest_views.erase(cell)

func chest_at(point: Vector2) -> Vector2i:
	var nearest := Vector2i(-1, -1)
	var front_y := -INF
	for cell: Vector2i in chest_views:
		var chest := chest_views[cell]
		if chest.visible and chest.position.y >= front_y and chest.sprite.is_pixel_opaque(chest.sprite.to_local(point)):
			nearest = cell
			front_y = chest.position.y
	return nearest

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
	# RGB 仍保存沙、石、原地洞草底。A 为现存地面，塌陷时清零。
	var regions := Image.create(12,12,false,Image.FORMAT_RGBA8)
	regions.fill(Color.BLACK)
	var has_chasm := false
	for y in range(8):
		for x in range(8):
			var cell := Vector2i(x,y)
			var data: Dictionary = state.get_cell(cell)
			var surface: String = data.get("surface","plain")
			has_chasm = has_chasm or surface == "chasm"
			regions.set_pixel(x+2,y+2,Color(
				1. if surface == "sand" else 0.,
				data.get("stone_coverage",1.) if surface == "stone" else 0.,
				1. if surface == "pit" and data.get("pit_ground","plain") == "grass" else 0.,
				0. if surface == "chasm" else 1.))
	var region_texture := ImageTexture.create_from_image(regions)
	ground_material.set_shader_parameter("terrain_regions",region_texture)
	chasm.visible = has_chasm
	if has_chasm:
		chasm.material.set_shader_parameter("terrain_regions", region_texture)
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

static func _sand_details() -> Texture2DArray:
	if sand_detail_texture == null:
		# 两张现有 1K 数据贴图共用一个 sampler；无重绘、缩放或颜色调整。
		var images: Array[Image] = []
		for texture in [preload("res://battle/art/terrain/sand/sand_normal.jpg"),preload("res://battle/art/terrain/sand/sand_height.jpg")]:
			var image: Image = texture.get_image()
			image.convert(Image.FORMAT_RGB8)
			images.append(image)
		sand_detail_texture = Texture2DArray.new()
		var error := sand_detail_texture.create_from_images(images)
		assert(error == OK,"原沙地法线／高度纹理数组创建失败")
	return sand_detail_texture

func _sync_phase() -> void:
	ground.set_boundary_active(not state.deploying or show_boundary_during_deployment)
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
	if ground.river_material != null:
		ground.river_material.set_shader_parameter("clock", elapsed)

func play_ground_crack(cell: Vector2i) -> bool:
	# 本轮仅验证普通地面的视觉，不据此决定正式出怪合法性。
	if not Board.inside(cell) or state.get_cell(cell).get("surface", "plain") != "plain":
		return false
	ground_crack.play(cell, GroundCrack.seed_for_cell(cell))
	return true

func _sync_rocks() -> void:
	var wanted: Array[Vector2i] = []
	for y in range(8):
		for x in range(8):
			var cell := Vector2i(x,y)
			if state.terrain_kind(cell) == "rock":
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
		rocks[cell].cracked = state.terrain_health(cell) == 1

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

func _sync_collectors() -> void:
	var wanted: Array[Vector2i] = state.flag_cells("collector")
	for cell in collectors.keys():
		if cell not in wanted:
			for node: Node2D in [collectors[cell], collector_deposits[cell]]:
				world_objects.remove_child(node)
				node.queue_free()
			collectors.erase(cell)
			collector_deposits.erase(cell)
	for cell in wanted:
		if not collectors.has(cell):
			var center := Board.to_world(Vector2(cell))
			# 矿晶属于格子，放在建筑下层，用同一个格心接地。
			var deposit := Sprite2D.new()
			deposit.name = "CrystalDeposit_%d_%d" % [cell.x,cell.y]
			deposit.texture = CRYSTAL_DEPOSIT
			deposit.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			deposit.centered = false
			deposit.offset = -CRYSTAL_DEPOSIT_FOOT
			deposit.position = center
			deposit.z_index = -1
			world_objects.add_child(deposit)
			collector_deposits[cell] = deposit
			var collector := CrystalCollector.new()
			collector.name = "CrystalCollector_%d_%d" % [cell.x,cell.y]
			collector.position = center
			world_objects.add_child(collector)
			collectors[cell] = collector
		collectors[cell].set_visual_state(state.get_cell(cell).get("collector_state", "working"))
