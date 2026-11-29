@tool
extends "res://battle/forest_battle_world.gd"
## 仅本地对照：原作派生贴图，来源见本目录 PROVENANCE.json。
var ground_material: ShaderMaterial
var _ground_signature := ""
func _build_continuous_ground() -> void:
	super._build_continuous_ground()
	ground_material = ShaderMaterial.new()
	ground_material.shader = load("res://../tests/battle/archive/source_ground_trial/ground.gdshader")
	ground_material.set_shader_parameter("dirt_tex",load("res://battle/art/terrain/ground/dirt.png"))
	ground_material.set_shader_parameter("grass_tex",load("res://battle/art/terrain/ground/grass.png"))
	ground_material.set_shader_parameter("stone_tex",load("res://battle/art/terrain/ground/stone.png"))
	ground_material.set_shader_parameter("blend_breakup",load("res://battle/art/terrain/ground/blend_breakup.png"))
	get_node("ContinuousForestGround").material = ground_material
	get_node("BoundaryFog").hide()
func _process(delta: float) -> void:
	super._process(delta)
	_update_ground_mask()
func _update_ground_mask() -> void:
	if ground_material == null:
		return
	var signature := str(data.terrain_grid) + str(data.burning_cells)
	if signature == _ground_signature:
		return
	_ground_signature = signature
	var mask := Image.create(10,10,false,Image.FORMAT_R8)
	mask.fill(Color.BLACK)
	for y in range(8):
		for x in range(8):
			var cell := Vector2i(x,y)
			if data.get_terrain(cell) == BattleData.Terrain.GRASS and not data.burning_cells.get(cell,false):
				mask.set_pixel(x+1,y+1,Color.WHITE)
	ground_material.set_shader_parameter("grass_mask",ImageTexture.create_from_image(mask))
func _refresh_single_tile(cell: Vector2i) -> void:
	super._refresh_single_tile(cell)
	if data.get_terrain(cell) == BattleData.Terrain.GRASS and not data.burning_cells.get(cell,false):
		_tile_sprites[cell].hide()
