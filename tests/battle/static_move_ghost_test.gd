extends SceneTree
const Ghost = preload("res://battle/presentation/unit_preview_ghost.gd")
const Board = preload("res://battle/board/board_state.gd")
var failures := 0
func _initialize() -> void: run.call_deferred()
func check(value: bool, label: String) -> void:
	if not value:
		failures += 1
		push_error(label)
func capture(view: SubViewport) -> Image:
	await process_frame
	RenderingServer.force_draw(false)
	return view.get_texture().get_image()
func run() -> void:
	root.size = Vector2i(1280,720)
	var scene = load("res://battle/battle_scene.tscn").instantiate()
	root.add_child(scene)
	for i in range(4): await process_frame
	var ui = scene.get_node("AttackInteraction")
	ui.set_process(false)
	ui.set_process_input(false)
	ui.actor.set_process(false)
	var world = scene.view.get_child(0)
	var source_cell := Vector2i(2,3)
	var dry := Vector2i(2,2)
	var wet := Vector2i(3,3)
	world.state.set_cell(dry,{"surface":"plain","obstacle":""})
	world.state.set_cell(source_cell,{"surface":"plain","obstacle":""})
	world.state.set_cell(wet,{"surface":"water","obstacle":""})
	ui.move_actor_to_cell(source_cell)
	ui.actor._process(.3)
	ui.selected = true
	ui.moves_left = 1
	ui.refresh_moves()
	for cell in [wet,dry,wet]:
		ui.update_move_preview(ui._screen_point(Board.to_world(Vector2(cell))))
		check(ui.move_ghost.visible,"Reachable cell shows real-character ghost")
		await create_timer(.12).timeout
		check(ui.move_ghost.sprite.frame == 0 and ui.move_ghost.water_immersion == 0.0,"Hover keeps dry standing frame")
		check(ui.move_ghost.flip_root.position.y == 0.0 and ui.move_ghost.elapsed == 0.0,"No sinking or animation clock")
	check(is_equal_approx(ui.move_ghost.modulate.a,.35),"Keep movement ghost opacity")
	# 隔离背景水波，逐像素比较虚影本身；仍用正式创建／定位组件。
	var view := SubViewport.new()
	view.size = Vector2i(240,240)
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var container := Node2D.new()
	view.add_child(container)
	var folder := ProjectSettings.globalize_path("res://../docs/art/battle/static-move-ghost")
	DirAccess.make_dir_recursive_absolute(folder)
	for yellow in [false,true]:
		var ghost = Ghost.create(ui.actor,container,yellow)
		for cell in [wet,dry,wet]:
			Ghost.place(ghost,ui.actor,cell,Vector2i.RIGHT)
			view.canvas_transform = Transform2D(0,Vector2(3,3),0,Vector2(120,200)-ghost.position*3)
			var first := await capture(view)
			check(not first.is_invisible(),"Static ghost actually renders")
			for delay in [.08,.25]:
				await create_timer(delay).timeout
				var later := await capture(view)
				check(first.get_data() == later.get_data(),"Ghost pixels identical after hovering: %s %s" % [cell,delay])
			first.save_png(folder.path_join("%s-%s.png" % ["push" if yellow else "move","water" if cell == wet else "land"]))
		ghost.free()
	# 注入正式点击事件，真实角色仍先行走、途中逐步下沉，最终涉水。
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = ui._screen_point(Board.to_world(Vector2(wet)))
	ui._input(click)
	check(ui.actor.anim_state == "walk" and ui.actor.water_immersion == 0.0,"Confirm starts actual walk without instant sinking")
	var gradual := false
	for i in range(90):
		ui.actor._process(1.0/60.0)
		if ui.actor.water_immersion > 0.0 and ui.actor.water_immersion < 1.0: gradual = true
	check(gradual and ui.actor.water_immersion == 1.0,"Real actor retains gradual immersion")
	check(ui.actor.anim_state == "idle" and ui.actor.visual_world_pos == ui.actor.position,"Actual walk completes in water")
	ui.update_move_preview(click.position)
	check(not ui.move_ghost.visible,"Spent movement clears ghost")
	print("Static move ghost failures=",failures)
	quit(1 if failures else 0)
