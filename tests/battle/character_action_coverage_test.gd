extends SceneTree
const Level = preload("res://levels/level_data.gd")
const Board = preload("res://battle/board/board_state.gd")
const Rules = preload("res://battle/ai/goblin_rules.gd")
const Ghost = preload("res://battle/presentation/unit_preview_ghost.gd")
var failures := 0
var scene
var ui
var folder := "res://../docs/art/battle/action-coverage-20261203"
func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)
func settle() -> void:
	for i in range(4): await process_frame
func shot(name: String) -> void:
	ui.update_status_icons(); ui.queue_redraw()
	await settle(); RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png(folder.path_join(name+".png"))
func run() -> void:
	Engine.time_scale = 12
	root.size = Vector2i(1440,900)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var level := Level.new()
	level.units.assign([
		{"template":"elf","cell":Vector2i(1,2)},
		{"template":"druid","cell":Vector2i(3,2)},
		{"template":"eirvanna","cell":Vector2i(5,2)},
		{"template":"goblin_raider","cell":Vector2i(2,5)},
		{"template":"dragon","cell":Vector2i(5,5)}])
	scene = load("res://battle/battle_scene.tscn").instantiate(); scene.level = level
	root.add_child(scene); await settle()
	check(scene.load_errors.is_empty(),"Character test level loads: "+str(scene.load_errors))
	if scene.get_node_or_null("AttackInteraction") == null:
		quit(1)
		return
	ui = scene.get_node_or_null("AttackInteraction"); ui.set_process(false)
	var world = scene.view.get_child(0)
	check(not ui.has_node("LevelEditorPanel"),"Character actions run in formal battle")
	for unit in ui.roster.records: unit.set_process(false)
	for air in [false,true]:
		for unit in ui.roster.records:
			if unit.character_id in ["elf","druid","eirvanna"]:
				ui.roster.edit(unit,"unit_type","空中" if air else "陆地")
			unit.elapsed = 0; unit._process(.41)
			check(unit.sprite.frame > 0,"Existing idle really animates: "+unit.character_id)
		for direction in [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]:
			for unit in ui.roster.records: unit.set_facing_dir(direction)
			await shot(("air" if air else "ground")+"-idle-%d-%d" % [direction.x,direction.y])
		for unit in ui.roster.records:
			var at := Board.from_world(unit.position)
			var path: Array[Vector2i] = [at+Vector2i.LEFT,at]
			unit.walk_along_cells(path); unit._process(.12)
			if unit.character_id == "elf" and air: check(unit._active_clip_name() == "air_walk","Elf uses approved leaning flight")
			if unit.character_id in ["druid","eirvanna"] and air: check(unit._active_clip_name() == "air_idle","Hover movement never falls back to ground walk")
			if unit.character_id == "druid" and not air: check(unit._active_clip_name() == "ground_walk","Ground druid walks instead of sliding")
		await shot(("air" if air else "ground")+"-moving")
		for unit in ui.roster.records:
			unit._process(2.0)
			var ghost = Ghost.create(unit,world.world_objects)
			Ghost.place(ghost,unit,Vector2i(4,4))
			var texture: Texture2D = ghost.sprite.texture
			ghost._process(1.0)
			check(ghost.sprite.frame == 0 and ghost.sprite.texture == texture and ghost.water_immersion == 0,"Preview stays static: "+unit.character_id)
			ghost.queue_free()
			var weapons: Array = ["sword","bow","staff"] if unit.character_id in ["elf","druid","eirvanna"] else (["roar"] if unit.character_id == "dragon" else ["sword"])
			for weapon in weapons:
				if unit.character_id == "elf" and not air and weapon == "staff": continue # Existing spell/projectile controller has its own regression.
				var calls := {"impact":0,"finish":0}
				var origin := Board.from_world(unit.position)
				unit.play_attack("weapon_"+weapon,origin+Vector2i.RIGHT,origin,func(): calls.impact+=1,func(): calls.finish+=1)
				var key: String = unit.clip_name
				var clip: Dictionary = unit.clips[key]
				var cue: float = clip.impact/float(clip.fps)
				unit._process(cue-.01)
				check(calls.impact == 0,"No early hit: "+unit.character_id+"/"+key)
				unit._process(.02)
				if weapon == "staff":
					check(calls.impact == 0 and unit.spell_active,"Staff release starts projectile")
					unit._process(.36)
				check(calls.impact == 1,"One release event: "+unit.character_id+"/"+key)
				await shot(unit.character_id+"-"+key+"-release")
				unit._process(10.0); unit._process(.1)
				check(calls.impact == 1 and calls.finish == 1 and unit.anim_state == "idle","Attack completes and restores idle once")
			var reactions: Array[String] = []
			for i in range(2):
				unit.play_reaction(false); reactions.append(unit.clip_name); unit._process(.22)
				check(unit.reaction_remaining() > 0,"Reaction participates in battle lock")
				await shot(unit.character_id+"-"+unit.clip_name)
				unit._process(10.0)
			if unit.clips.has(unit._variant_clip("hit_head")): check(reactions[0] != reactions[1],"Both supplied reactions are reachable without changing damage")
			unit.play_reaction(true); unit._process(10.0)
			check(unit.clip_hold and unit.sprite.frame == unit.clips[unit.clip_name].frames.size()-1,"Holds authored defeat ending")
			await shot(unit.character_id+"-"+unit.clip_name)
			ui.roster.edit(unit,"health",3)
	# Airborne rendering must not execute water sinking; ground druid still does.
	var druid = ui.roster.unit_at(Vector2i(3,2))
	world.state.set_cell(Vector2i(3,2),{"surface":"water"})
	ui.roster.edit(druid,"unit_type","陆地"); druid._process(1.0)
	check(druid.water_immersion > .9,"Ground druid still wades")
	for unit in ui.roster.records:
		if unit.character_id == "goblin": continue
		ui.roster.edit(unit,"unit_type","空中")
		world.state.set_cell(Board.from_world(unit.position),{"surface":"water"}); unit._process(1.0)
		check(unit.water_immersion == 0 and unit.flip_root.position.y == 0,"Air character never sinks: "+unit.character_id)
	# Actual dragon damage waits for frame 29 at 24fps; no pushing or second cell.
	var dragon = ui.roster.unit_at(Vector2i(5,5))
	var victim = ui.roster.unit_at(Vector2i(5,2))
	victim.position = Board.to_world(Vector2(5,4)); victim.snap_to_cell()
	var hp: int = ui.roster.records[victim].health
	var attack := Rules.profile(ui.roster.records[dragon])
	check(attack.min == 1 and attack.max == 1 and not attack.push,"Dragon is adjacent melee with no push")
	check(ui.combat.start_enemy(dragon,Vector2i.UP,1,attack),"Dragon enters real combat controller")
	dragon._process(1.15)
	check(ui.roster.records[victim].health == hp,"Roar windup deals no early damage")
	dragon._process(.03)
	check(ui.roster.records[victim].health == hp-1 and Board.from_world(victim.position) == Vector2i(5,4),"Roar release damages target once without displacement")
	victim._process(10.0); dragon._process(10.0)
	check(not ui.combat.busy,"Roar completion unlocks input")
	check(Rules.passable(Vector2i(4,4),world.state,{},true),"Flying path remains available")
	world.state.set_cell(Vector2i(4,4),{"surface":"pit"})
	check(Rules.passable(Vector2i(4,4),world.state,{},true) and not Rules.passable(Vector2i(4,4),world.state,{},false),"Flight crosses pit without changing ground passability")
	for unit in ui.roster.records: unit.set_process(true)
	await ui.goblin_phase.plan()
	check(ui.goblin_phase.intentions.has(dragon),"Enemy planner generates dragon's visible attack intent")
	await shot("dragon-intent")
	await ui.goblin_phase.resolve_attacks()
	check(not ui.combat.busy and ui.goblin_phase.phase == "round_complete","Enemy phase completes dragon attack")
	var snapshot := Level.new()
	snapshot.units = ui.roster.serialize_entries()
	snapshot.cells = world.state.cells.duplicate(true)
	check(snapshot.validation_errors().is_empty(),"All characters serialize with valid templates")
	var replay = load("res://battle/battle_scene.tscn").instantiate()
	replay.level = snapshot
	scene.free()
	root.add_child(replay); await settle()
	var runtime = replay.get_node("AttackInteraction")
	var found := false
	for unit in runtime.roster.records:
		if unit.character_id == "dragon": found = unit.airborne
	check(found,"Independent battle restores airborne enemy")
	print("Character action coverage failures=",failures)
	quit(1 if failures else 0)
