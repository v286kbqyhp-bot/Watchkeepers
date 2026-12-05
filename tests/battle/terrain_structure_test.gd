extends SceneTree
const Board = preload("res://battle/board/board_state.gd")
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
func settle() -> void:
	await process_frame
	await process_frame
	await process_frame
func run() -> void:
	root.size = Vector2i(1280,720)
	var scene = load("res://battle/battle_scene.tscn").instantiate()
	root.add_child(scene)
	await settle()
	var world = scene.view.get_child(0)
	var state = world.state
	check(scene.view.get_child_count() == 1,"One battle world")
	check(world.ground.get_node("LaserBoundaryFront").visible,"Runtime boundary is visible during deployment")
	var original = state.get_cell(Vector2i(1,4))
	var leaked = state.get_cell(Vector2i(1,4))
	leaked.surface = "water"
	check(state.get_cell(Vector2i(1,4)) == original,"Reads must not mutate authoritative state")
	check(not state.set_cell(Vector2i(-1,0),{"surface":"water"}),"Reject outside grid")
	check(not state.set_cell(Vector2i(0,0),{"surface":"invalid"}),"Reject invalid terrain")
	var water_before = world.ground_material.get_shader_parameter("water_field")
	state.set_cell(Vector2i(1,4),{"deployable":false})
	await settle()
	check(world.ground_material.get_shader_parameter("water_field") == water_before,"UI changes must not rebake water")
	state.set_cell(Vector2i(0,0),{"surface":"water"})
	await settle()
	var field: Image = world.ground_material.get_shader_parameter("water_field").get_image()
	check(field.get_pixelv(Vector2i(Board.ORIGIN - Board.BOUNDS.position)).r > .5,"Water renders at newly assigned cell")
	state.set_cell(Vector2i(0,0),{"surface":"sand"})
	await settle()
	field = world.ground_material.get_shader_parameter("water_field").get_image()
	check(field.get_pixelv(Vector2i(Board.ORIGIN - Board.BOUNDS.position)).r < .5,"Old water removed when surface changes")
	check(world.ground_material.get_shader_parameter("terrain_regions").get_image().get_pixel(2,2).r > .5,"Sand gets same cell")
	state.set_cell(Vector2i(0,0),{"surface":"grass","burning":true})
	await settle()
	check(Vector2i(0,0) in world.grass.cells,"Grass accepts arbitrary cell")
	check(world.grass.flame_material.get_shader_parameter("burn_cells").get_image().get_pixel(0,0).r > .5,"Fire follows cell state")
	for cell in state.flag_cells("burning"):
		state.set_cell(cell,{"burning":false})
	await settle()
	check(not world.grass.flame_layer.visible,"Removing burn restores normal grass")
	check(world.grass.grass_manager._pool[0].material == world.grass.original_material,"Normal material restored")
	for cell in state.surface_cells("grass"):
		state.set_cell(cell,{"surface":"plain"})
	await settle()
	check(world.grass.cells.is_empty(),"Empty grass layout supported")
	# The bottom cell is below the old 192-pixel water field and grass planting area.
	var last := Vector2i(Board.SIDE-1,Board.SIDE-1)
	var foot := Board.to_world(Vector2(last))
	state.set_cell(last,{"surface":"water"})
	await settle()
	field = world.ground_material.get_shader_parameter("water_field").get_image()
	check(field.get_size() == Vector2i(Board.BOUNDS.size) and field.get_pixelv(Vector2i(foot-Board.BOUNDS.position)).r > 0.5,"Water reaches the lowest cell")
	state.set_cell(last,{"surface":"grass"})
	await settle()
	var planting: TileMapLayer = world.grass.planting_tiles
	check(planting.get_cell_source_id(planting.local_to_map(foot)) >= 0,"Grass navigation mask reaches the lowest cell")
	state.deploying = false
	check(world.ground.get_node("LaserBoundaryFront").visible,"Curtain follows phase")
	for dimensions in [Vector2i(1,1),Vector2i(640,360),Vector2i(1280,720)]:
		scene.size = Vector2(dimensions)
		scene._fit()
		check(scene.view.size.x >= 2 and scene.view.size.y >= 2,"Valid viewport size")
	scene.queue_free()
	await process_frame
	scene = load("res://battle/battle_scene.tscn").instantiate()
	root.add_child(scene)
	await settle()
	world = scene.view.get_child(0)
	check(world.state.get_cell(Vector2i(1,4)).get("deployable",false),"Independent state on reload")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var folder := ProjectSettings.globalize_path("res://../docs/art/battle/unified-structure")
		DirAccess.make_dir_recursive_absolute(folder)
		check(root.get_texture().get_image().save_png(folder+"/deployment.png") == OK,"Save deployment image")
		world.state.deploying = false
		await settle()
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(folder+"/battle.png") == OK,"Save battle image")
	print("Terrain structure failures=",failures)
	quit(failures)
