extends SceneTree
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	root.size = Vector2i(1280, 720)
	var scene = load("res://battle/battle_scene.tscn").instantiate()
	scene.show_attack_interaction = true
	root.add_child(scene)
	await create_timer(0.5).timeout
	var world = scene.view.get_child(0)
	var interaction = scene.get_node("AttackInteraction")
	assert(interaction != null and is_instance_valid(interaction.actor))
	# 使用正式精灵角色站入沙格测试，不使用矩形占位。
	interaction.source_cell = Vector2i(2, 4)
	interaction.actor.position = world.Board.to_world(Vector2(2, 4))
	if interaction.has_method("refresh_moves"):
		interaction.refresh_moves()
	var folder := ProjectSettings.globalize_path("res://../docs/art/battle/sandstorm-rekiex-patches")
	DirAccess.make_dir_recursive_absolute(folder)
	assert(not world.trigger_sand_dust(Vector2i(-1, 0)))
	assert(not world.trigger_sand_dust(Vector2i(0, 0)))
	for i in range(72):
		if i == 8:
			assert(world.trigger_sand_dust(Vector2i(2, 4)))
		if i == 24:
			world.trigger_sand_dust(Vector2i(2, 5))
			world.trigger_sand_dust(Vector2i(3, 5))
		if i == 52:
			interaction.source_cell = Vector2i(1, 4)
			interaction.actor.position = world.Board.to_world(Vector2(1, 4))
			if interaction.has_method("refresh_moves"):
				interaction.refresh_moves()
		await create_timer(0.08).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(folder + "/frame-%02d.png" % i)
	world.sandstorm.advance(600.0)
	world.trigger_sand_dust(Vector2i(2, 4))
	await process_frame
	assert(world.sandstorm.ages.size() == 3)
	assert(world.sandstorm.ages[Vector2i(2, 4)] == world.sandstorm.RISE_SECONDS)
	assert(world.state.get_cell(Vector2i(2, 4)).sand_dust)
	assert(world.sandstorm.z_index > world.world_objects.z_index)
	world.state.set_cell(Vector2i(2, 4), {"surface": "plain"})
	await process_frame
	await process_frame
	assert(not world.sandstorm.ages.has(Vector2i(2, 4)))
	print("Sandstorm passed: real elf unit, trigger validation, persistence 600s, no restart, layer order, terrain replacement")
	quit()
