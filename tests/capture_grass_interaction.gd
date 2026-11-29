extends SceneTree
func _initialize() -> void:
	call_deferred("capture")
func capture() -> void:
	root.size = Vector2i(1280,720)
	var scene = load("res://../tests/battle/grass/preview.tscn").instantiate()
	root.add_child(scene)
	await create_timer(1.).timeout
	var world = scene.view.get_child(0)
	var manager = world.grass_manager
	assert(manager.get_script().resource_path.begins_with("res://addons/dynamic_2d_grass/"))
	assert(manager.grass_material.shader.resource_path == "res://addons/dynamic_2d_grass/shaders/Grass2D.gdshader")
	assert(manager.density == 20 and manager.grass_sprite_size == Vector2(16,12))
	assert(world.effect_manager.get_terrain_texture() != null)
	assert(not world.has_node("FireEffects"))
	var path := ProjectSettings.globalize_path("res://../docs/art/battle/grass-original")
	DirAccess.make_dir_recursive_absolute(path)
	for frame in range(32):
		await create_timer(.10).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(path+"/frame-%02d.png" % frame)
	var map_image: Image = world.effect_manager.get_terrain_texture().get_image()
	map_image.save_png(path+"/interaction-mask.png")
	var red := 0
	var green := 0
	for y in range(map_image.get_height()):
		for x in range(map_image.get_width()):
			var color := map_image.get_pixel(x,y)
			red += int(color.r > .05)
			green += int(color.g > .5)
	assert(red > 0 and green > 0,"Original interaction and coverage channels must render")
	print("Original grass integration passed: tiles=",world.planting_tiles.get_used_cells().size()," red=",red," green=",green)
	quit()
