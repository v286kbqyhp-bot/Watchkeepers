extends SceneTree
const Unit = preload("res://battle/presentation/animated_battle_unit.gd")
const Ghost = preload("res://battle/presentation/unit_preview_ghost.gd")
var failures := 0
var folder := "res://../docs/art/battle/goblin-archer-idle-20261204"
func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)
func capture(view: SubViewport) -> Image:
	await process_frame
	RenderingServer.force_draw(false)
	return view.get_texture().get_image()
func run() -> void:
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
	unit.walk_along_cells([Vector2i.ZERO,Vector2i.RIGHT])
	unit._process(2)
	check(unit.anim_state == "idle" and unit._active_clip_name() == "idle","Walking returns to authored idle")
	unit.play_attack("weapon_bow",Vector2i(2,0),Vector2i.RIGHT,func(): pass,func(): pass)
	check(unit.clip_name == "bow","Attack still uses existing bow animation")
	unit._process(10)
	check(unit.anim_state == "idle" and unit.clip_name == "idle","Shooting returns to authored idle")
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
