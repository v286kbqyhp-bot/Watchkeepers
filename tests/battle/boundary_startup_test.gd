extends SceneTree
var failures := 0
var folder := "res://../docs/art/battle/boundary-startup-20261204"
func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)
func shot(name: String) -> Image:
	await process_frame
	RenderingServer.force_draw(false)
	var image := root.get_texture().get_image()
	image.save_png(folder.path_join(name+".png"))
	return image
func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	root.size = Vector2i(1280,720)
	var scene = load("res://battle/battle_scene.tscn").instantiate()
	root.add_child(scene)
	var world = scene.view.get_child(0)
	var ground = world.ground
	ground.set_process(false)
	check(ground.boundary_active and ground.boundary_progress == 0,"Formal runtime begins rising from ground")
	var initial := await shot("runtime-00")
	var middle: Image
	for frame in range(1,19):
		ground._process(.05)
		var current := await shot("rise-%02d" % frame)
		if frame == 6:
			middle = current
			check(ground.boundary_progress > 0 and ground.boundary_progress < 1,"Curtain has a genuine intermediate height")
	var raised := await shot("runtime-09")
	check(ground.boundary_progress == 1 and initial.get_data() != middle.get_data() and middle.get_data() != raised.get_data(),"Rise renders changing pixels and reaches full height")
	world._sync_phase()
	check(ground.boundary_progress == 1,"Phase refresh does not replay startup")
	scene.start_deployment()
	check(ground.boundary_active and ground.boundary_progress == 1,"Beginning deployment preserves raised curtain")
	# 隔离正式光幕，检查上射束头真实像素随时间向上移动。
	for child in world.get_children():
		if child != ground and child is CanvasItem: child.hide()
	for child in ground.get_children():
		if child.name not in ["LaserBoundaryRear","LaserBoundaryFront"]: child.hide()
	scene.get_node("AttackInteraction").hide()
	var heights: Array[float] = []
	for time in [.35,.58]:
		for material in ground.boundary_materials:
			material.set_shader_parameter("preview_time",time)
		await shot("beams-"+str(time))
		var image: Image = scene.view.get_texture().get_image()
		var total := 0.0
		var weight := 0.0
		for y in range(image.get_height()):
			for x in range(image.get_width()):
				var p: Vector2 = scene.view.canvas_transform.affine_inverse()*Vector2(x,y)
				# 后右边：y=68+(x-320)/2。排除地面光晕与角点。
				if p.x < 335 or p.x > 490: continue
				var height: float = 68+(p.x-320)*.5-p.y
				if height < 4 or height > 21: continue
				var color := image.get_pixel(x,y)
				# 束头偏紫，幕面偏粉；用蓝红差剔除灰底和静态幕面。
				if color.b-color.r > .025:
					var w := color.b-color.r
					total += height*w
					weight += w
		check(weight > 0,"Upward beam heads actually render")
		heights.append(total/maxf(.001,weight))
	check(heights[1] > heights[0]+1,"Beam pixels travel upward: %s" % str(heights))
	scene.free()
	var editor = load("res://level_editor/level_editor.tscn").instantiate()
	root.add_child(editor)
	var draft = editor.view.get_child(0).ground
	check(not draft.boundary_active,"Editor draft keeps boundary hidden")
	for attempt in range(2):
		editor.playtest()
		var live = editor.playtest_scene.view.get_child(0).ground
		live.set_process(false)
		check(live.boundary_active and live.boundary_progress == 0,"Every new playtest starts rising")
		live._process(.45)
		check(live.boundary_progress > 0 and live.boundary_progress < 1,"Playtest rise advances during deployment")
		await shot("playtest-"+str(attempt))
		live._process(.5)
		editor.stop_playtest()
		await process_frame
		check(not draft.boundary_active,"Returning to editor preserves draft boundary state")
	print("Boundary startup failures=",failures)
	quit(1 if failures else 0)
