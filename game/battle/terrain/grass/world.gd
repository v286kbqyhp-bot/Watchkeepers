extends "res://battle/terrain/sand/world.gd"
## 原版 Dynamic 2D Grass 组件；这里只接线、提供种植边界与预览角色。
const GRASS_CELLS := [Vector2i(6,1),Vector2i(6,2),Vector2i(7,2),Vector2i(6,3),Vector2i(7,3),Vector2i(7,4)]
var actor: Sprite2D
var grass_manager: Node2D
var effect_manager: Node
var effect_camera: Camera2D
var auto_walk := true
var demo_time := 0.0
var foot_cell := Vector2(6.4,0.3)
var last_foot := Vector2.ZERO
var planting_tiles: TileMapLayer

func to_world(c: Vector2) -> Vector2:
	return Vector2(320,80)+Vector2((c.x-c.y)*24,(c.x+c.y)*12)

func _ready() -> void:
	super._ready()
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
	actor = Sprite2D.new()
	actor.name = "PreviewActor"
	actor.texture = preload("res://battle/art/terrain/grass/preview_warden.png")
	actor.offset = Vector2(0,-float(actor.texture.get_height())*.5)
	actor.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	actor.z_index = 1
	var actor_mat := CanvasItemMaterial.new()
	actor_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	actor.material = actor_mat
	add_child(actor)
	actor.position = to_world(foot_cell)
	last_foot = actor.position
	var effector = preload("res://addons/dynamic_2d_grass/scripts/GrassEffector2D.gd").new()
	effector.name = "OriginalGrassEffector"
	effector.texture = preload("res://battle/art/terrain/grass/displace.png")
	effector.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	effector.position = Vector2(1,0) # 当前占位角色原点在脚底，原Demo原点在人物中心。
	effector.scale = Vector2(2.465,2.465)
	actor.add_child(effector)
	effect_camera = Camera2D.new()
	effect_camera.name = "GrassCoverageCamera"
	effect_camera.enabled = false # 仅供原版交互遮罩定位，不接管现有等轴画面。
	effect_camera.position = Vector2(320,164)
	add_child(effect_camera)
	effect_manager = preload("res://addons/dynamic_2d_grass/scripts/GrassEffectManager2D.gd").new()
	effect_manager.name = "OriginalGrassEffectManager"
	effect_manager.chunk_manager = grass_manager
	effect_manager.camera = effect_camera
	add_child(effect_manager)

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
	var image := Image.create(256,256,false,Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	var atlas := TileSetAtlasSource.new()
	atlas.texture = ImageTexture.create_from_image(image)
	atlas.texture_region_size = Vector2i(16,16)
	tiles.add_source(atlas,0)
	map.tile_set = tiles
	map.navigation_enabled = false
	var tile_index := 0
	for y in range(4,18):
		for x in range(8,33):
			var center := Vector2(x*16+8,y*16+8)
			var box := PackedVector2Array([center+Vector2(-8,-8),center+Vector2(8,-8),center+Vector2(8,8),center+Vector2(-8,8)])
			var vertices := PackedVector2Array()
			var polygons: Array[PackedInt32Array] = []
			for c in GRASS_CELLS:
				var origin := to_world(Vector2(c))
				var diamond := PackedVector2Array([origin+Vector2(0,-12),origin+Vector2(24,0),origin+Vector2(0,12),origin+Vector2(-24,0)])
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

func _process(delta: float) -> void:
	super._process(delta)
	if not actor or paused:
		return
	demo_time += delta
	var move := Vector2(float(Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_LEFT)),float(Input.is_physical_key_pressed(KEY_DOWN))-float(Input.is_physical_key_pressed(KEY_UP)))
	if move.length_squared() > 0.:
		auto_walk = false
		var screen := move.normalized()*38.*delta
		foot_cell = (foot_cell+Vector2(screen.x/48.+screen.y/24.,-screen.x/48.+screen.y/24.)).clamp(Vector2(5.6,-.1),Vector2(7.3,4.4))
	elif auto_walk:
		foot_cell = Vector2(6.55+.25*sin(demo_time*.9),2.+2.2*sin(demo_time*.55-PI*.5))
	var foot := to_world(foot_cell)
	actor.position = foot.round()
	actor.flip_h = foot.x < last_foot.x
	last_foot = foot

func handle_key(key: int) -> void:
	match key:
		KEY_ENTER: auto_walk = not auto_walk
		KEY_G: grass_manager.visible = not grass_manager.visible
		_: super.handle_key(key)
