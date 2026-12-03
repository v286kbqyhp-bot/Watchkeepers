extends SceneTree
const Level = preload("res://levels/level_data.gd")
const Board = preload("res://battle/board/board_state.gd")
const Ghost = preload("res://battle/presentation/unit_preview_ghost.gd")
var failures := 0
var scene
var ui
var unit
var folder := "res://../docs/art/battle/eirvanna-integration"
func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
	if not ok: failures += 1; push_error(label)
func settle() -> void:
	for i in range(4): await process_frame
func click(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new(); motion.position = point
	root.push_input(motion,true)
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = point; event.button_index = MOUSE_BUTTON_LEFT; event.pressed = down
		root.push_input(event,true)
func shot(name: String) -> void:
	ui.update_status_icons(); ui.queue_redraw()
	await settle()
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png(folder.path_join(name+".png"))
func run() -> void:
	Engine.time_scale = 12
	root.size = Vector2i(1280,720)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var level := Level.new()
	scene = load("res://level_editor/level_editor.tscn").instantiate(); scene.level = level
	root.add_child(scene); await settle()
	ui = scene.interaction
	check(scene.editor_panel.unit_buttons.has("eirvanna"),"White robe has a real placement icon")
	click(scene.editor_panel.unit_buttons.eirvanna.get_global_rect().get_center()); await settle()
	click(ui._screen_point(Board.to_world(Vector2(2,3)))); await settle()
	unit = ui.roster.unit_at(Vector2i(2,3))
	check(unit != null and unit.character_id == "eirvanna","Icon places white robe, never goblin fallback")
	check(ui.roster.records[unit].health == 3 and ui.roster.records[unit].movement_power == 3,"Uses confirmed player base values")
	scene.editor_panel.set_tool("select"); scene.editor_panel.inspect(unit)
	unit.set_process(false); ui.set_process(false)
	check(unit.clips.size() == 13,"Ground and air clips are all loaded")
	await shot("placed")
	scene.editor_panel.set_editing(false); scene.editor_panel.hide()
	ui._update_end_turn_button()
	for airborne in [false,true]:
		ui.roster.edit(unit,"unit_type","空中" if airborne else "陆地")
		var prefix := "air_" if airborne else ""
		check(unit.clip_name == prefix+"idle","Unit type chooses matching idle")
		unit.elapsed = 0.0; unit._process(.4)
		check(unit.sprite.frame > 0,"Existing breathing/hover idle loops")
		for direction in [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]:
			unit.set_facing_dir(direction)
			await shot(prefix+"idle-%d-%d" % [direction.x,direction.y])
		for direction in [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]:
			var path: Array[Vector2i] = [Vector2i(3,3)-direction,Vector2i(3,3)]
			unit.position = Board.to_world(Vector2(3,3)); unit.walk_along_cells(path); unit._process(.15)
			check(unit._active_clip_name() == ("air_idle" if airborne else "walk"),"Movement uses corresponding existing action")
			await shot(prefix+"walk-%d-%d" % [direction.x,direction.y])
			unit._process(2.0)
		for weapon in ["staff","sword","bow"]:
			ui.roster.edit(unit,"weapon","weapon_"+weapon)
			var calls := {"impact":0,"finish":0}
			unit.play_attack("weapon_"+weapon,Vector2i(5,3),Vector2i(3,3),func(): calls.impact+=1,func(): calls.finish+=1)
			check(unit.clip_name == prefix+weapon,"Matching ground/air weapon clip selected")
			var contact := 2.9 if weapon == "sword" else 3.2
			unit._process(contact-.05)
			check(calls.impact == 0,"Weapon does not hit before authored release")
			unit._process(.15)
			if weapon == "staff":
				check(calls.impact == 0 and unit.spell_active,"White robe staff releases existing projectile before impact")
				unit._process(.36)
			check(calls.impact == 1,"Weapon hits exactly once on release")
			await shot(prefix+weapon+"-release")
			unit._process(4.0); unit._process(.1)
			check(calls.impact == 1 and calls.finish == 1 and unit.clip_name == prefix+"idle","Attack returns to correct idle without repeated damage")
		unit.play_reaction(false); unit._process(.9)
		check(unit.clip_name == prefix+"hit" and unit.reaction_remaining() > 0,"Uses existing hit animation")
		await shot(prefix+"hit")
		unit._process(4.0)
		unit.play_reaction(true); unit._process(5.0)
		check(unit.clip_name == prefix+"defeat" and unit.clip_hold and unit.sprite.frame == unit.clips[prefix+"defeat"].frames.size()-1,"Defeat holds final frame")
		await shot(prefix+"defeat")
		ui.roster.edit(unit,"health",3)
		var ghost := Ghost.create(unit,scene.view.get_child(0).world_objects)
		Ghost.place(ghost,unit,Vector2i(4,3))
		var before: int = ghost.sprite.frame
		ghost._process(1.0)
		check(ghost.sprite.frame == before and ghost.character_id == "eirvanna","Move ghost uses static white-robe appearance")
		ghost.queue_free()
	# 命中事件接入同一真实结算，不仅是单独播放动画。
	var enemy: Node2D = ui.roster.place("goblin_raider",Vector2i(5,3))
	ui.roster.edit(unit,"weapon","weapon_bow")
	check(ui.combat.start(unit,Vector2i(5,3)),"White robe starts real battle attack")
	unit._process(3.1)
	check(ui.roster.records[enemy].health == 3,"Actual damage waits for release")
	unit._process(.15)
	check(ui.roster.records[enemy].health == 2 and Board.from_world(enemy.position) == Vector2i(6,3),"White robe bow uses existing damage and push rules")
	unit._process(4.0)
	var deadline := Time.get_ticks_msec()+5000
	while ui.combat.busy and Time.get_ticks_msec() < deadline: await process_frame
	check(not ui.combat.busy,"White robe attack releases combat input lock")
	# 入水保留真实地面涉水，空中图集不再额外下沉。
	scene.view.get_child(0).state.set_cell(Vector2i(3,3),{"surface":"water"})
	ui.roster.edit(unit,"unit_type","陆地"); unit._process(1.0)
	check(unit.water_immersion > .9,"Ground white robe uses existing water contact")
	ui.roster.edit(unit,"unit_type","空中"); unit._process(1.0)
	check(unit.water_immersion == 0 and unit.flip_root.position.y == 0,"Hover remains above water")
	var snapshot: Resource = scene.capture_level()
	check(snapshot.validation_errors().is_empty() and snapshot.units[0].template == "eirvanna","New template serializes into valid levels")
	var path := "user://eirvanna-integration.tres"
	check(scene.save_level_file(path) and scene.load_level_file(path),"Save and reload preserve white robe")
	await settle(); ui = scene.interaction
	check(ui.actor.character_id == "eirvanna" and ui.actor.airborne,"Saved air variant restores")
	scene.playtest(); await settle()
	check(scene.playtest_scene.get_node("AttackInteraction").actor.character_id == "eirvanna","Same-window playtest includes white robe")
	scene.stop_playtest(); await settle()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Eirvanna integration failures=",failures)
	quit(1 if failures else 0)
