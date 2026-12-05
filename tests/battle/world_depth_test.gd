extends SceneTree
const Level = preload("res://levels/level_data.gd")
const Board = preload("res://battle/board/board_state.gd")
const Planner = preload("res://battle/ai/goblin_planner.gd")
var failures := 0
var scene
var ui
var world
var unit
var obstacle
var folder := "res://../docs/art/battle/world-depth-20261203"
func _initialize() -> void: run.call_deferred()
func check(ok: bool, message: String) -> void:
	if not ok: failures += 1; push_error(message)
func setup(template: String, collector := false) -> void:
	if is_instance_valid(scene): scene.queue_free(); await process_frame
	var level := Level.new()
	level.cells = {Vector2i(3,3): {"collector":true} if collector else {"obstacle":"rock"}}
	level.units.assign([{"template":template,"cell":Vector2i(2,2)}])
	scene = load("res://battle/battle_scene.tscn").instantiate(); scene.level = level
	root.add_child(scene)
	for i in range(4): await process_frame
	ui = scene.get_node("AttackInteraction"); ui.hide(); ui.set_process(false)
	world = scene.view.get_child(0); world.process_mode = Node.PROCESS_MODE_DISABLED
	unit = ui.roster.records.keys()[0]
	unit.clip_time = 0.0
	unit.elapsed = 0.0
	if unit._uses_clip(): unit._apply_clip_frame()
	obstacle = world.collectors[Vector2i(3,3)] if collector else world.rocks[Vector2i(3,3)]
	for node in [world.ground,world.grass,world.deployment,world.attack_intent,world.pits,world.sandstorm,world.ground_crack]: node.hide()
	scene.view.transparent_bg = true
func capture() -> Image:
	RenderingServer.force_draw(false)
	return scene.view.get_texture().get_image()
func compare_depth(label: String, foreground: bool, require_overlap := true) -> int:
	unit.show(); obstacle.show()
	var both := capture()
	unit.hide()
	var only_obstacle := capture()
	unit.show(); obstacle.hide()
	var only_unit := capture()
	obstacle.show()
	var overlap := 0
	var wrong := 0
	var area := only_unit.get_used_rect().intersection(only_obstacle.get_used_rect())
	for y in range(area.position.y,area.end.y):
		for x in range(area.position.x,area.end.x):
			if only_unit.get_pixel(x,y).a < .999 or only_obstacle.get_pixel(x,y).a < .999: continue
			overlap += 1
			var expected := only_unit.get_pixel(x,y) if foreground else only_obstacle.get_pixel(x,y)
			if not both.get_pixel(x,y).is_equal_approx(expected): wrong += 1
	if require_overlap: check(overlap > 4,"Visible overlap exists: "+label)
	check(wrong == 0,"Opaque pixels follow actual feet depth: %s (%d/%d wrong)" % [label,wrong,overlap])
	both.save_png(folder.path_join(label+".png"))
	return overlap
func run() -> void:
	root.size = Vector2i(1280,720)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	for template in ["elf","druid","eirvanna","goblin_raider","goblin_archer","dragon"]:
		await setup(template)
		# Wings and carried weapons can clear one neighbouring tile entirely.
		var rear_pixels := 0
		var front_pixels := 0
		for facing in [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]:
			unit.set_facing_dir(facing)
			for rear in [Vector2(2,3),Vector2(3,2),Vector2(2,2.5),Vector2(2.5,2)]:
				unit.position = Board.to_world(Vector2(rear)); unit.snap_to_cell()
				rear_pixels += compare_depth(template+"-behind-"+str(rear)+"-"+str(facing),false,false)
			unit.position = Board.to_world(Vector2(3,4)); unit.snap_to_cell()
			front_pixels += compare_depth(template+"-front-"+str(facing),true,false)
		check(rear_pixels > 4 and front_pixels > 4,"%s overlap along the four facings: rear=%d front=%d" % [template,rear_pixels,front_pixels])

	await setup("goblin_raider")
	var paths: Dictionary = Planner.reachable(Vector2i(2,3),ui.roster.records[unit],world.state,ui.roster.occupied())
	check(not paths.has(Vector2i(3,3)),"Rock is not traversable")
	for path in paths.values(): check(Vector2i(3,3) not in path,"Every candidate path avoids rock")
	var route: Array[Vector2i] = [Vector2i(2,3),Vector2i(2,4),Vector2i(3,4)]
	unit.position = Board.to_world(Vector2(3,4))
	unit.walk_along_cells(route)
	compare_depth("walk-start-logical-destination-in-front",false)
	for step in range(16):
		unit._process(.045)
		var foot_y: float = unit.visual_root.global_position.y
		if not is_equal_approx(foot_y,obstacle.global_position.y):
			compare_depth("walk-%02d" % step,foot_y > obstacle.global_position.y,false)
	unit._process(4.0)
	compare_depth("walk-finish",true)
	unit.position = Board.to_world(Vector2(2,3)); unit.slide_from(Board.to_world(Vector2(3,4)))
	compare_depth("push-start-logical-destination-behind",true)
	unit._process(.24)
	compare_depth("push-finish",false)
	await setup("goblin_raider",true)
	# The blue tank clears the stationary rear goblin. Their silhouettes cross during an ordinary rear step.
	unit.position = Board.to_world(Vector2(2,3))
	var rear_step: Array[Vector2i] = [Vector2i(2,2),Vector2i(2,3)]
	unit.walk_along_cells(rear_step)
	var rear_overlap := 0
	for sample in range(5):
		unit._process(0.05)
		rear_overlap += compare_depth("goblin-behind-collector-%d" % sample,false,false)
	check(rear_overlap > 4,"Walking behind the collector crosses its visible silhouette")
	unit.position = Board.to_world(Vector2(3,4)); unit.snap_to_cell()
	compare_depth("goblin-front-collector",true)
	# 红格必须画在脚底平面之上、身体之下，切换预告不改变身体的不透明像素。
	obstacle.hide()
	await process_frame
	await RenderingServer.frame_post_draw
	var clean := capture()
	var threatened: Array[Vector2i] = [Vector2i(3,4)]
	world.attack_intent.show()
	world.attack_intent.set_runtime_cells(threatened)
	world.attack_intent.pulse_time = .9
	world.attack_intent.queue_redraw()
	await process_frame
	var marked := capture()
	var changed_body := 0
	var ground_pixels := 0
	for y in range(clean.get_height()):
		for x in range(clean.get_width()):
			if clean.get_pixel(x,y).a > .999 and not clean.get_pixel(x,y).is_equal_approx(marked.get_pixel(x,y)): changed_body += 1
			if clean.get_pixel(x,y).a == 0.0 and marked.get_pixel(x,y).a > .1: ground_pixels += 1
	check(changed_body == 0 and ground_pixels > 20,"Threatened tile is under body: changed=%d, ground=%d" % [changed_body,ground_pixels])
	marked.save_png(folder.path_join("intent-under-feet.png"))
	print("World depth failures=",failures)
	quit(1 if failures else 0)
