extends SceneTree
const Board = preload("res://battle/board/board_state.gd")
var failures := 0
var output: String

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func capture(view: SubViewport) -> Image:
	await process_frame
	await RenderingServer.frame_post_draw
	return view.get_texture().get_image()

func run() -> void:
	output = ProjectSettings.globalize_path("res://../docs/art/battle/shore-wading")
	DirAccess.make_dir_recursive_absolute(output)
	root.size = Vector2i(1280,720)
	var scene = load("res://battle/battle_scene.tscn").instantiate()
	root.add_child(scene)
	await create_timer(.4).timeout
	var ui = scene.get_node("AttackInteraction")
	var actor = ui.actor
	# 固定水面与角色时间，逐像素对照原图和涉水图；只隔离阴影、外部波纹。
	scene.view.process_mode = Node.PROCESS_MODE_DISABLED
	actor.set_process(false)
	actor.shadow_node.hide()
	actor.water_ripple_node.hide()
	actor.back_fx.hide()
	actor.front_fx.hide()
	var field: Image = actor.water_mask_tex.get_image()
	var total_wet_changes := 0
	for mode in ["idle", "walk"]:
		for cell in [Vector2i(2,3), Vector2i(3,4)]:
			for dir in [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]:
				ui.move_actor_to_cell(cell)
				actor.anim_state = mode
				actor.anim_frame = 0
				actor.set_facing_dir(dir)
				actor.back_fx.hide()
				actor.front_fx.hide()
				actor.sprite.material.set_shader_parameter("water_immersion", 0.0)
				var dry: Image = await capture(scene.view)
				actor.sprite.material.set_shader_parameter("water_immersion", 1.0)
				var wet: Image = await capture(scene.view)
				actor.sprite.hide()
				var background: Image = await capture(scene.view)
				actor.sprite.show()
				var dry_changes := 0
				var wet_changes := 0
				var origin: Vector2 = scene.view.canvas_transform * actor.position
				for y in range(int(origin.y)-12,int(origin.y)+5):
					for x in range(int(origin.x)-20,int(origin.x)+20):
						if dry.get_pixel(x,y).is_equal_approx(wet.get_pixel(x,y)): continue
						var world: Vector2 = scene.view.canvas_transform.affine_inverse()*Vector2(x+.5,y+.5)
						var fp := Vector2i((world-Board.BOUNDS.position).floor())
						if field.get_pixelv(fp).r < .5: dry_changes += 1
						else: wet_changes += 1
				check(dry_changes == 0, "Shore preserves dry body pixels: cell=%s dir=%s changed=%d" % [cell,dir,dry_changes])
				total_wet_changes += wet_changes
				actor.water_immersion = 1.0
				actor.water_ripple_node.show()
				actor.water_ripple_node.queue_redraw()
				var ripples: Image = await capture(scene.view)
				var covered_body := 0
				for y in range(int(origin.y)-12,int(origin.y)+5):
					for x in range(int(origin.x)-20,int(origin.x)+20):
						if not wet.get_pixel(x,y).is_equal_approx(background.get_pixel(x,y)) and not wet.get_pixel(x,y).is_equal_approx(ripples.get_pixel(x,y)):
							covered_body += 1
				check(covered_body == 0, "Ripples stay behind visible legs: cell=%s dir=%s pixels=%d" % [cell,dir,covered_body])
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(output.path_join("shore-%s-%d-%d-facing-%d-%d.png" % [mode,cell.x,cell.y,dir.x,dir.y]))
				actor.water_ripple_node.hide()
	check(total_wet_changes > 0, "Water still occludes submerged pixels")
	print("Shore wading failures=",failures)
	quit(failures)
