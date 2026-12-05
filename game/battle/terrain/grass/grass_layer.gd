extends Node2D
## 只渲染给定格子的草和燃烧；不拥有地图、角色、输入或战斗规则。
const Board = preload("res://battle/board/board_state.gd")
var cells: Array[Vector2i] = []
var burning_cells: Array[Vector2i] = []
var grass_manager: Node2D
var effect_manager: Node
var effect_camera: Camera2D
var planting_tiles: TileMapLayer
var original_material: ShaderMaterial
var burn_material: ShaderMaterial
var flame_material: ShaderMaterial
var flame_layer: Node2D
var burn_progress := 0.0
var burn_clock := 0.0

func _ready() -> void:
	# 草叶在洞口(-5)上方。叶尖火光相对提高两层，仍低于地面预告(-1)与采集器(0)。
	z_index = -4
	planting_tiles = _make_planting_map()
	add_child(planting_tiles)
	grass_manager = preload("res://addons/dynamic_2d_grass/scripts/GrassChunkManager2D.gd").new()
	grass_manager.name = "OriginalGrassChunkManager"
	grass_manager.tile_map = planting_tiles
	# 原版 Demo2D 的两个显式参数，其他使用原版脚本默认值。
	grass_manager.density = 20
	grass_manager.grass_sprite_size = Vector2(16,12)
	grass_manager.grass_material = preload("res://addons/dynamic_2d_grass/materials/grass_2d_material.tres").duplicate()
	# ViewportTexture 必须绑定本场景，由原版 EffectManager 在就绪时赋值。
	grass_manager.grass_material.set_shader_parameter("terrain_data_texture",null)
	grass_manager.grass_texture = preload("res://battle/art/terrain/grass/leaves_02_out.tres")
	grass_manager.accent_texture_1 = preload("res://battle/art/terrain/grass/leaves_01_out.tres")
	grass_manager.accent_texture_2 = grass_manager.grass_texture
	add_child(grass_manager)
	effect_camera = Camera2D.new()
	effect_camera.name = "GrassCoverageCamera"
	effect_camera.enabled = false # 仅供原版交互遮罩定位，不接管现有等轴画面。
	effect_camera.position = Board.CENTER
	add_child(effect_camera)
	effect_manager = preload("res://addons/dynamic_2d_grass/scripts/GrassEffectManager2D.gd").new()
	effect_manager.name = "OriginalGrassEffectManager"
	effect_manager.chunk_manager = grass_manager
	effect_manager.camera = effect_camera
	add_child(effect_manager)
	original_material = grass_manager.grass_material
	burn_material = original_material.duplicate() as ShaderMaterial
	burn_material.shader = preload("res://battle/terrain/burning/burn_grass.gdshader")
	var image := Image.create(8,8,false,Image.FORMAT_R8)
	image.fill(Color.BLACK)
	for cell in burning_cells:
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
	set_burn_progress(1. if not burning_cells.is_empty() else 0.)

func _make_planting_map() -> TileMapLayer:
	# 原版支持用每块的导航多边形作覆盖边界。将等轴草区裁进原版16×16方块。
	var map := TileMapLayer.new()
	map.name = "OriginalGrassPlantingMask"
	var tiles := TileSet.new()
	tiles.tile_size = Vector2i(16,16)
	tiles.add_custom_data_layer()
	tiles.set_custom_data_layer_name(0,"is_grass")
	tiles.set_custom_data_layer_type(0,TYPE_BOOL)
	tiles.add_navigation_layer()
	var first := Vector2i((Board.BOUNDS.position / 16.0).floor())
	var end := Vector2i((Board.BOUNDS.end / 16.0).ceil())
	var rows := ceili(float((end - first).x * (end - first).y) / 16.0)
	var image := Image.create(256,16 * rows,false,Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	var atlas := TileSetAtlasSource.new()
	atlas.texture = ImageTexture.create_from_image(image)
	atlas.texture_region_size = Vector2i(16,16)
	tiles.add_source(atlas,0)
	map.tile_set = tiles
	map.navigation_enabled = false
	var tile_index := 0
	for y in range(first.y,end.y):
		for x in range(first.x,end.x):
			var center := Vector2(x*16+8,y*16+8)
			var box := PackedVector2Array([center+Vector2(-8,-8),center+Vector2(8,-8),center+Vector2(8,8),center+Vector2(-8,8)])
			var vertices := PackedVector2Array()
			var polygons: Array[PackedInt32Array] = []
			for c in cells:
				var diamond := Board.diamond(Board.to_world(Vector2(c)))
				for cut in Geometry2D.intersect_polygons(box,diamond):
					var indices := PackedInt32Array()
					for v in cut:
						indices.append(vertices.size())
						vertices.append(v-center)
					polygons.append(indices)
			if polygons.is_empty():
				continue
			var nav := NavigationPolygon.new()
			nav.vertices = vertices
			for poly in polygons:
				nav.add_polygon(poly)
			var id := Vector2i(tile_index%16,tile_index/16)
			atlas.create_tile(id)
			var data := atlas.get_tile_data(id,0)
			data.set_custom_data("is_grass",true)
			data.set_navigation_polygon(0,nav)
			map.set_cell(Vector2i(x,y),0,id)
			tile_index += 1
	return map

func set_burn_progress(value: float) -> void:
	burn_progress = clampf(value,0.,1.)
	var current := original_material if burn_progress == 0. else burn_material
	for source in grass_manager._pool:
		source.material = current
	flame_layer.visible = burn_progress > 0.
	burn_material.set_shader_parameter("burn_progress",burn_progress)
	flame_material.set_shader_parameter("burn_progress",burn_progress)

func sync_burn_visuals() -> void:
	for mat in [burn_material,flame_material]:
		# 原版交互遮罩实时更新，燃烧变体仍保留脚步拨草功能。
		mat.set_shader_parameter("terrain_data_texture",original_material.get_shader_parameter("terrain_data_texture"))
		mat.set_shader_parameter("terrain_bounds",original_material.get_shader_parameter("terrain_bounds"))
		mat.set_shader_parameter("displacement_enabled",original_material.get_shader_parameter("displacement_enabled"))
		mat.set_shader_parameter("burn_clock",burn_clock)
	for i in range(grass_manager._pool.size()):
		flame_layer.get_child(i).visible = grass_manager._pool[i].visible

func set_burning_cells(value: Array[Vector2i]) -> void:
	burning_cells = value.duplicate()
	var image := Image.create(8,8,false,Image.FORMAT_R8)
	image.fill(Color.BLACK)
	for cell in burning_cells:
		image.set_pixel(cell.x,cell.y,Color.WHITE)
	var texture := ImageTexture.create_from_image(image)
	burn_material.set_shader_parameter("burn_cells",texture)
	flame_material.set_shader_parameter("burn_cells",texture)
	set_burn_progress(1. if not value.is_empty() else 0.)

func _process(delta: float) -> void:
	burn_clock += delta
	sync_burn_visuals()
