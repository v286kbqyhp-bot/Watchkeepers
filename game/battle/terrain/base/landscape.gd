@tool
extends Node2D
const Board = preload("res://battle/board/board_state.gd")
## 底图、外围装饰与光幕组件；格子分布由统一战场数据注入。
## 光幕高度为原生像素；显示按当前整数倍率放大。
@export_range(4.0,30.0,1.0) var boundary_height := 22.0
@export_range(0.0,1.0,0.01) var boundary_strength := 0.82
const BOUNDARY_RISE_SECONDS := 0.9
var boundary_active := false
var boundary_elapsed := 0.0
var boundary_progress := 0.0
var boundary_materials: Array[ShaderMaterial] = []
var river_material: ShaderMaterial
func _ready() -> void:
	var ground := Polygon2D.new()
	ground.name = "ContinuousGround"
	ground.z_index = -10
	ground.polygon = PackedVector2Array([Vector2(-8192,-8192),Vector2(8192,-8192),Vector2(8192,8192),Vector2(-8192,8192)])
	var mat := ShaderMaterial.new()
	mat.shader = load("res://battle/terrain/base/patch_ground.gdshader")
	for key in ["dirt","grass","stone"]:
		mat.set_shader_parameter(key+"_tex",load("res://battle/art/terrain/ground/"+key+".png"))
	mat.set_shader_parameter("blend_breakup",load("res://battle/art/terrain/ground/blend_breakup.png"))
	ground.material = mat
	add_child(ground)
	_build_exterior_flowers()
	_build_laser_boundary()
	set_boundary_active(false)
	var grass_layer := Node2D.new()
	grass_layer.name = "ExteriorGrass"
	grass_layer.z_index = -2
	add_child(grass_layer) # 按作者要求暂为空，等待长条草造型确认。

func add_backdrop(texture: Texture2D, river_field: Texture2D = null) -> void:
	var backdrop := Sprite2D.new()
	backdrop.name = "LevelBackdrop"
	backdrop.texture = texture
	backdrop.position = Board.CENTER
	backdrop.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	backdrop.z_index = -9 # 紧贴原地表，低于断层、部署、预告和单位。
	add_child(backdrop)
	if river_field != null:
		var river := Sprite2D.new()
		river.name = "ExteriorRiver"
		river.texture = river_field
		river.show_behind_parent = true
		river_material = ShaderMaterial.new()
		river_material.shader = preload("res://battle/terrain/water/exterior_river.gdshader")
		river_material.set_shader_parameter("water_field", river_field)
		river_material.set_shader_parameter("dirt_tex", preload("res://battle/art/terrain/ground/dirt.png"))
		river_material.set_shader_parameter("grass_tex", preload("res://battle/art/terrain/ground/grass.png"))
		river.material = river_material
		backdrop.add_child(river)

func _build_exterior_flowers() -> void:
	var layer := Node2D.new()
	layer.name = "ExteriorFlowers"
	layer.z_index = -1
	add_child(layer)
	# 格内 [-0.5,7.5]² 不放装饰。未来由关卡状态指定草/花。
	# 片区形状和距离不同，不沿整个棋盘均匀围一圈。
	var groups := [
		[Vector2(-1.10,2.10),[Vector2(0,0),Vector2(-.12,.25),Vector2(.05,.46),Vector2(-.24,.60)],0],
		[Vector2(-1.03,5.00),[Vector2(0,0),Vector2(-.16,.16)],1],
		[Vector2(3.40,-1.05),[Vector2(0,0),Vector2(.20,-.16),Vector2(.43,.03),Vector2(.58,-.20),Vector2(.78,-.08)],2],
		[Vector2(8.12,2.70),[Vector2(0,0),Vector2(.12,.20),Vector2(-.03,.41)],0],
		[Vector2(2.40,8.14),[Vector2(0,0),Vector2(.19,.10),Vector2(.47,-.03),Vector2(.59,.15)],1],
	]
	for group in groups:
		for i in range(group[1].size()):
			var p: Vector2 = group[0]+group[1][i]
			assert(p.x < -.7 or p.x > 7.7 or p.y < -.7 or p.y > 7.7)
			var spr := Sprite2D.new()
			spr.name = "OutsideFlower"
			spr.set_meta("ground_cell",p)
			var shape: int = [4,2,3,1,0][i%5]
			spr.texture = load("res://battle/art/terrain/flowers/flower-%d-%d.png" % [shape,group[2]])
			var mat := CanvasItemMaterial.new()
			mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
			spr.material = mat
			spr.centered = false
			spr.offset = Vector2(-8,-10)
			spr.position = Board.to_world(p).round()
			spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			layer.add_child(spr)
			_validate_exterior_pixels(spr)

func _validate_exterior_pixels(spr: Sprite2D) -> void:
	# 不只检查根部：每个可见像素都不得投进8×8棋盘。
	var image := spr.texture.get_image()
	if image.is_compressed():
		image.decompress()
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			if image.get_pixel(x,y).a < .1:
				continue
			var cell := Board.cell_coordinates(spr.position+spr.offset+Vector2(x+.5,y+.5))
			assert(cell.x < -.5 or cell.x > 7.5 or cell.y < -.5 or cell.y > 7.5,"Exterior vegetation overlaps board")


func _build_laser_boundary() -> void:
	var white_image := Image.create(1,1,false,Image.FORMAT_RGBA8)
	white_image.fill(Color.WHITE)
	var white := ImageTexture.create_from_image(white_image)
	# 8×8 外沿：格心 -0.5 到 7.5，四角分别上、右、下、左。
	var corners := Board.diamond(Board.CENTER,Board.SIDE)
	var rear := Node2D.new()
	rear.name = "LaserBoundaryRear"
	rear.z_index = -3
	add_child(rear)
	var front := Node2D.new()
	front.name = "LaserBoundaryFront"
	front.z_index = 30
	add_child(front)
	for i in range(4):
		var a := corners[i]
		var b := corners[(i+1)%4]
		var is_front := i in [1,2]
		var strength := boundary_strength
		var height := boundary_height
		var layer := front if is_front else rear
		var wall := Polygon2D.new()
		wall.name = "Curtain%d" % i
		wall.texture = white
		wall.polygon = PackedVector2Array([a,b,b-Vector2(0,height),a-Vector2(0,height)])
		wall.uv = PackedVector2Array([Vector2(0,1),Vector2(1,1),Vector2(1,0),Vector2(0,0)])
		wall.material = _laser_material(strength,false,a.distance_to(b),height)
		wall.material.set_shader_parameter("edge_seed",float(i))
		layer.add_child(wall)
		var halo := Polygon2D.new()
		halo.name = "GroundGlow%d" % i
		halo.texture = white
		var normal := (b-a).normalized().orthogonal()*4.0
		halo.polygon = PackedVector2Array([a-normal,b-normal,b+normal,a+normal])
		halo.uv = PackedVector2Array([Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)])
		halo.material = _laser_material(strength,true,a.distance_to(b),height)
		layer.add_child(halo)

func _laser_material(strength: float,ground: bool,length_px: float,height: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://battle/terrain/base/laser_boundary.gdshader")
	mat.set_shader_parameter("strength",strength)
	mat.set_shader_parameter("ground_glow",ground)
	mat.set_shader_parameter("edge_length",length_px)
	mat.set_shader_parameter("wall_height",height)
	boundary_materials.append(mat)
	return mat

func set_boundary_active(active: bool) -> void:
	if boundary_active != active:
		boundary_active = active
		boundary_elapsed = 0.0
		boundary_progress = 0.0
	get_node("LaserBoundaryRear").visible = active
	get_node("LaserBoundaryFront").visible = active
	_sync_boundary_animation()

func _process(delta: float) -> void:
	if not boundary_active: return
	boundary_elapsed += delta
	boundary_progress = smoothstep(0.0,BOUNDARY_RISE_SECONDS,boundary_elapsed)
	_sync_boundary_animation()

func _sync_boundary_animation() -> void:
	for material in boundary_materials:
		material.set_shader_parameter("rise_progress",boundary_progress)
		material.set_shader_parameter("animation_time",boundary_elapsed)
