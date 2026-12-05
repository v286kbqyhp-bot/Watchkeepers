extends SceneTree
const Board = preload("res://battle/board/board_state.gd")
const Level = preload("res://levels/level_data.gd")
const Catalog = preload("res://battle/units/unit_catalog.gd")
const Rules = preload("res://battle/ai/goblin_rules.gd")
const Planner = preload("res://battle/ai/goblin_planner.gd")
var failures := 0
var scene
var ui
var folder := "res://../docs/art/battle/goblin-archer-20261203"
func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
	if not ok: failures += 1; push_error(label)
func shot(name: String) -> void:
	for i in range(3): await process_frame
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png(folder.path_join(name+".png"))
func check_arrow_to(cell: Vector2i, label: String) -> void:
	var previews: Array = ui.enemy_attack_previews()
	check(previews.size() == 1 and previews[0].aim == cell, label)
	if previews.size() != 1: return
	var path: PackedVector2Array = previews[0].curve
	var origin: Vector2i = previews[0].origin
	var lane: Vector2 = ui._screen_point(Board.to_world(Vector2(cell))) - ui._screen_point(Board.to_world(Vector2(origin)))
	check(path[1].is_equal_approx(path[0].lerp(path[2], .5)), "Archer ribbon is straight")
	check((path[2] - path[0]).is_equal_approx(lane), "Archer ribbon follows the projected firing lane to %s" % cell)
	check(Board.from_world(ui._world_point(path[2])) == cell, "Archer arrowhead lies inside its current impact tile")
func run() -> void:
	root.size = Vector2i(1280,720)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var board := Board.new()
	var data := Catalog.defaults("goblin_archer")
	var profile := Rules.profile(data)
	var origin := Vector2i(3,3)
	for direction in Planner.DIRECTIONS:
		var near: Vector2i = origin+direction
		var far: Vector2i = origin+direction*3
		check(Rules.attack_aim(origin,direction,1,profile,board,{far:1}) == far,"Ray reaches distant unit in every direction")
		check(Rules.attack_aim(origin,direction,1,profile,board,{near:1,far:1}) == near,"Adjacent unit intercepts without minimum-range gap")
		for patch in [{"obstacle":"rock"},{"surface":"stone"},{"collector":true}]:
			board.cells.clear(); board.set_cell(near,patch)
			check(Rules.attack_aim(origin,direction,1,profile,board,{far:1}) == near,"Terrain intercepts arrow")
		board.cells.clear(); board.set_cell(near,{"surface":"water"})
		check(Rules.attack_aim(origin,direction,1,profile,board,{far:1}) == far,"Water does not block shot")
		board.cells.clear()
	data.movement_power = 0
	var player := Catalog.defaults("elf")
	var choice := Planner.choose(origin,data,board,{origin:data,Vector2i(7,3):player})
	check(choice.aim == Vector2i(7,3) and choice.p2 == Vector2i(4,3) and choice.distance == 4 and choice.score == 5,"Direction parameter and scored projectile impact use their separate cells")
	board.set_cell(Vector2i(4,3),{"obstacle":"rock"})
	choice = Planner.choose(origin,data,board,{origin:data,Vector2i(7,3):player})
	check(choice.attack.is_empty(),"AI cannot score player behind rock")
	board.cells.clear()
	var west := Vector2i(0,3)
	var shot := {"origin":west, "direction":Vector2i.RIGHT, "attack":profile, "distance":1}
	check(Rules.is_targeted(origin,[shot],board,{origin:player}),"A queued arrow threatens its first actual impact")
	check(not Rules.is_targeted(origin,[shot],board,{Vector2i(1,3):data,origin:player}),"Another archer intercepts a same-side arrow")
	board.set_cell(Vector2i(1,3),{"obstacle":"rock"})
	check(not Rules.is_targeted(origin,[shot],board,{origin:player}),"A rock prevents a queued arrow from threatening cells beyond it")
	var level := Level.new()
	level.units.assign([{"template":"elf","cell":Vector2i(5,3)},{"template":"goblin_archer","cell":Vector2i(1,3),"movement_power":0}])
	level.cells = {Vector2i(7,3):{"collector":true}}
	check(level.validation_errors().is_empty(),"New archer is a valid serializable level template")
	scene = load("res://level_editor/level_editor.tscn").instantiate(); scene.level = level; root.add_child(scene)
	for i in range(4): await process_frame
	ui = scene.get_node("AttackInteraction")
	var gm = scene.editor_panel
	check(gm.unit_buttons.has("goblin_archer") and gm.unit_icons.goblin_archer is AtlasTexture,"Editor has real archer atlas icon")
	gm.select_unit_brush("goblin_archer")
	check(gm.editing and gm.tool == "place" and gm.brush_unit == "goblin_archer","Archer icon uses same continuous placement flow")
	var placed: Node2D = ui.roster.place("goblin_archer",Vector2i(0,6))
	check(placed != null and placed.character_id == "goblin_archer" and placed.clips.has("bow"),"Placement instantiates actual archer controller and attack clip")
	var saved = scene.capture_level()
	check(saved.validation_errors().is_empty() and saved.units.any(func(e): return e.template == "goblin_archer" and e.cell == Vector2i(0,6)),"Editor save snapshot preserves archer")
	await shot("editor-palette")
	# 编辑器只编辑；射线与攻击专项在独立正式战斗夹具上验证。
	scene.free()
	scene = load("res://battle/battle_scene.tscn").instantiate()
	scene.level = level
	root.add_child(scene)
	for i in range(4): await process_frame
	ui = scene.get_node("AttackInteraction")
	var archer: Node2D = ui.roster.unit_at(Vector2i(1,3))
	await ui.goblin_phase.plan()
	check_arrow_to(Vector2i(5,3), "Initial preview reaches first player")
	ui.actor.position = Board.to_world(Vector2(5,4)); ui.actor.snap_to_cell()
	ui.goblin_phase.refresh_intents()
	check_arrow_to(Vector2i(7,3), "Vacated target exposes collector farther along locked ray")
	var intercept: Node2D = ui.roster.place("eirvanna",Vector2i(3,3))
	archer.set_facing_dir(Vector2i.UP)
	ui.goblin_phase.refresh_intents()
	check_arrow_to(Vector2i(3,3), "New blocker intercepts preview without following changed facing")
	await shot("intercept-preview")
	ui.goblin_phase.resolve_attacks()
	check(archer.clip_name == "bow" and archer.clip_playing and ui.combat.busy,"Enemy phase plays authored bow animation")
	check(ui.roster.records[intercept].health == 3,"Draw phase does not damage early")
	archer.set_process(false)
	var clip: Dictionary = archer.clips.bow
	archer._process((clip.impact-.5)/float(clip.fps))
	check(ui.roster.records[intercept].health == 3,"Damage still pending immediately before release")
	await shot("archer-draw")
	archer._process(1.0/float(clip.fps))
	check(ui.roster.records[intercept].health == 2 and ui.actor_health == 3,"Release damages only intercepted unit")
	check(scene.view.get_child(0).state.terrain_health(Vector2i(7,3)) == 1 and ui.combat.last_result.moves.is_empty(),"Arrow never pierces or pushes")
	await shot("archer-release")
	archer._process(10.0)
	while ui.combat.busy or ui.goblin_phase.busy: await process_frame
	check(ui.roster.records[archer].movement_locked_after_attack,"Archer cannot move again in attack round")
	check(archer.clip_name == "idle","Bow attack returns to bow idle")
	# 已锁方向的目标离开后，没有任何阻挡则射向边缘，空射不伤自己。
	ui.roster.remove(intercept,false)
	scene.view.get_child(0).state.set_cell(Vector2i(7,3),{"surface":"plain"})
	var edge := Rules.attack_aim(Vector2i(1,3),Vector2i.RIGHT,4,profile,scene.view.get_child(0).state,ui.roster.occupied())
	check(edge == Vector2i(7,3),"Empty ray ends at board edge")
	# 直接使用正式命中回调，检查岩石和采集器拦截及开弓后重新查阻挡。
	var state = scene.view.get_child(0).state
	for terrain in ["rock","collector"]:
		state.set_cell(Vector2i(3,3),{"obstacle":"rock"} if terrain == "rock" else {"collector":true})
		var health: int = state.terrain_health(Vector2i(3,3))
		check(ui.combat.start_enemy(archer,Vector2i.RIGHT,4,profile),"Archer can resolve locked direction against terrain")
		ui.combat._impact()
		check(state.terrain_health(Vector2i(3,3)) == health-1 and ui.actor_health == 3,"Only first terrain takes arrow damage")
		archer._process(10.0)
		while ui.combat.busy: await process_frame
		state.set_cell(Vector2i(3,3),{"surface":"plain"})
	var ally: Node2D = ui.roster.place("goblin_raider",Vector2i(2,3))
	check(ui.combat.start_enemy(archer,Vector2i.RIGHT,4,profile),"Locked arrow can be intercepted by enemy teammate")
	ally.position = Board.to_world(Vector2(2,4)); ally.snap_to_cell()
	state.set_cell(Vector2i(6,3),{"collector":true})
	ui.combat._impact()
	check(ui.roster.records[ally].health == 3 and state.terrain_health(Vector2i(6,3)) == 0,"Release recomputes blocker instead of damaging departed target")
	archer._process(10.0)
	while ui.combat.busy: await process_frame
	print("Goblin archer failures=",failures)
	quit(1 if failures else 0)
