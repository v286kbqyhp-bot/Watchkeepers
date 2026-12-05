extends SceneTree
const Board = preload("res://battle/board/board_state.gd")
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var scene = load("res://battle/battle_scene.tscn").instantiate()
	scene.show_attack_interaction = false
	root.add_child(scene)
	await create_timer(.3).timeout
	var world = scene.view.get_child(0)
	world.set_process(false)
	world.ground_material.set_shader_parameter("clock",0.)
	await process_frame
	await RenderingServer.frame_post_draw
	var first: Image = scene.view.get_texture().get_image()
	world.ground_material.set_shader_parameter("clock",1.)
	await process_frame
	await RenderingServer.frame_post_draw
	var second: Image = scene.view.get_texture().get_image()
	var mask: Image = world.ground_material.get_shader_parameter("water_field").get_image()
	var changed := 0
	for y in range(first.get_height()):
		for x in range(first.get_width()):
			var p: Vector2 = scene.view.canvas_transform.affine_inverse()*Vector2(x+.5,y+.5)
			var m := Vector2i(p.floor())-Vector2i(Board.BOUNDS.position)
			if not Rect2i(Vector2i.ZERO,mask.get_size()).has_point(m):
				continue
			if mask.get_pixelv(m).r > .5 and first.get_pixel(x,y) != second.get_pixel(x,y):
				changed += 1
	assert(changed > 40,"Water must visibly change over one second without actors")
	# 独立透明视口只渲染岸边水圈，逐像素验证其不会落在水域外。
	var view := SubViewport.new()
	view.size = Vector2i(640,360)
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var actor := Node2D.new()
	actor.position = Board.to_world(Vector2(2,2))
	view.add_child(actor)
	var contact = world.attach_water_contact(actor)
	contact.set_process(false)
	contact.immersion = 1.
	var visible_pixels := 0
	for time in [0.,.5,1.,1.5]:
		contact.clock = time
		contact.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var frame: Image = view.get_texture().get_image()
		for y in range(frame.get_height()):
			for x in range(frame.get_width()):
				if frame.get_pixel(x,y).a < .01:
					continue
				visible_pixels += 1
				var m := Vector2i(x,y) - Vector2i(Board.BOUNDS.position)
				assert(Rect2i(Vector2i.ZERO,mask.get_size()).has_point(m))
				assert(mask.get_pixelv(m).r > .5,"Ripple leaked onto land")
	assert(visible_pixels > 20,"Mask must not hide every ripple")
	print("Water motion/mask passed: changed water pixels=",changed,", clipped ripple pixels=",visible_pixels)
	quit()
