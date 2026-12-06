extends SceneTree
const Unit = preload("res://battle/presentation/animated_battle_unit.gd")
const Ghost = preload("res://battle/presentation/unit_preview_ghost.gd")
var failures := 0
var folder := "res://../docs/art/battle/goblin-archer-idle-20261204"
var capture_dir := OS.get_environment("GOBLIN_ARCHER_CAPTURE_DIR")
func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)
func capture(view: SubViewport) -> Image:
	await process_frame
	RenderingServer.force_draw(false)
	return view.get_texture().get_image()

func silhouette_distance(first: Image, second: Image) -> int:
	var changed := 0
	for y in first.get_height():
		for x in first.get_width():
			if (first.get_pixel(x,y).a > 0.8) != (second.get_pixel(x,y).a > 0.8):
				changed += 1
	return changed

func check_shot(view: SubViewport, unit: Unit, facing: Vector2i) -> void:
	unit.elapsed = 0
	unit._process(0)
	var idle := await capture(view)
	idle.resize(80, 80, Image.INTERPOLATE_NEAREST)
	var events := {"impact":0, "finish":0}
	unit.play_attack("weapon_bow", facing, Vector2i.ZERO,
		func(): events.impact += 1,
		func(): events.finish += 1)
	var previous_frame := -1
	var distances: Array[int] = []
	for tick in range(1, 306):
		unit._process(1.0 / 60.0)
		if tick == 215: check(events.impact == 0, "No hit before the bowstring releases")
		if tick == 216: check(events.impact == 1, "The original release sample still hits")
		if not unit.clip_playing or unit.sprite.frame == previous_frame: continue
		previous_frame = unit.sprite.frame
		var source_frame: int = unit.clips.bow.frames[previous_frame]
		if source_frame < 129 and (capture_dir.is_empty() or source_frame < 99): continue
		var pose := await capture(view)
		if not capture_dir.is_empty():
			pose.save_png(capture_dir.path_join("bow_%s_%s_%03d.png" % [facing.x, facing.y, source_frame]))
		if source_frame >= 129:
			pose.resize(80, 80, Image.INTERPOLATE_NEAREST)
			distances.append(silhouette_distance(pose, idle))
	check(events.impact == 1 and events.finish == 1 and unit.clip_name == "idle",
		"One shot hits and finishes once, then stays in carry idle")
	check(distances.size() == 6, "All recovery samples play at the original speed")
	if distances.size() == 6:
		for i in range(1, distances.size()):
			check(distances[i] <= distances[i-1] + 4, "Recovered bow continues toward carry idle")
		check(distances[-1] <= 20, "Last pose matches the carry silhouette without a snap")

func run() -> void:
	if not capture_dir.is_empty():
		folder = capture_dir
		DirAccess.make_dir_recursive_absolute(folder)
	root.size = Vector2i(640,480)
	var view := SubViewport.new()
	view.size = Vector2i(320,320)
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var stage := Node2D.new()
	view.add_child(stage)
	view.canvas_transform = Transform2D(0,Vector2(4,4),0,Vector2(160,280))
	var unit := Unit.new()
	unit.character_id = "goblin_archer"
	unit.equipped_weapon = "weapon_bow"
	stage.add_child(unit)
	unit.set_process(false)
	check(unit.clips.idle.loop and unit.clips.idle.frames.size() == 18,"Authored idle is an eighteen-frame loop")
	for facing in [Vector2i.LEFT,Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN]:
		unit.set_facing_dir(facing)
		unit.elapsed = 0
		unit._process(0)
		var first := await capture(view)
		check(not first.is_invisible(),"Idle renders in every direction")
		unit._process(.6)
		var later := await capture(view)
		check(unit.sprite.frame > 0 and first.get_data() != later.get_data(),"Idle changes actual pixels in every direction")
		later.save_png(folder.path_join("game-idle-%s-%s.png" % [facing.x,facing.y]))
		unit.elapsed = 0
		unit._process(18.0/10.8+.001)
		check(unit.sprite.frame == 0,"Idle loops back without holding its last frame")
		await check_shot(view, unit, facing)
	unit.walk_along_cells([Vector2i.ZERO,Vector2i.RIGHT])
	unit._process(2)
	check(unit.anim_state == "idle" and unit._active_clip_name() == "idle","Walking returns to authored idle")
	unit.play_reaction(false)
	unit._process(10)
	check(unit.anim_state == "idle" and unit.clip_name == "idle","Hit reaction returns to authored idle")
	unit._process(.4)
	check(unit.sprite.frame != 0,"Returned idle keeps animating")
	for yellow in [false,true]:
		var ghost := Ghost.create(unit,stage,yellow)
		Ghost.place(ghost,unit,Vector2i.ZERO)
		view.canvas_transform = Transform2D(0,Vector2(4,4),0,Vector2(160,280)-ghost.position*4)
		unit.hide()
		var first := await capture(view)
		await create_timer(.4).timeout
		var later := await capture(view)
		check(not first.is_invisible() and first.get_data() == later.get_data() and ghost.sprite.frame == 0,"Movement and push ghosts stay static")
		ghost.free()
	print("Goblin archer idle failures=",failures)
	quit(1 if failures else 0)
