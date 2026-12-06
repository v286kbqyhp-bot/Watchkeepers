extends SceneTree
## Rehearsal-only director. Every scene, actor, UI transaction and animation is the current game.
const Battle = preload("res://battle/battle_scene.tscn")
const Board = preload("res://battle/board/board_state.gd")
const Rules = preload("res://battle/ai/goblin_rules.gd")
const FirstLevel = preload("res://levels/first_island/01.tres")
var scene
var ui
var scenario := "threat"
var marks: Array[Dictionary] = []
var failed := false
var out_dir: String
var camera_active := false
var camera_focus := Vector2.ZERO
var camera_zoom := 1.0
var camera_from := Vector2.ZERO
var camera_to := Vector2.ZERO
var camera_zoom_from := 1.0
var camera_zoom_to := 1.0
var camera_start := 0
var camera_duration := 1
var camera_impact_focus := Vector2.ZERO
var camera_impact_zoom := 1.0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	seed(20261206)
	if not OS.get_cmdline_user_args().is_empty(): scenario = OS.get_cmdline_user_args()[0]
	out_dir = ProjectSettings.globalize_path("res://../promo/raw/" + scenario)
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = Vector2i(1280,720)
	root.content_scale_size = Vector2i(1280,720)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), true)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	match scenario:
		"threat": await _threat()
		"defense": await _defense()
		"sword": await _sword()
		"elf_bow": await _archer("elf")
		"druid_bow": await _archer("druid")
		"druid_staff": await _druid_staff()
		"shop": await _shop()
		"forge": await _forge()
		"outro": await _outro()
		"outro_v04": await _outro(true)
		_: _check(false,"unknown scenario")
	_mark("end")
	var f = FileAccess.open(out_dir + "/events.json",FileAccess.WRITE)
	f.store_string(JSON.stringify({"scenario":scenario,"fps":60,"failed":failed,"events":marks},"\t"))
	print("PROMO_COMPLETE ",scenario," failed=",failed," frame=",Engine.get_process_frames())
	quit(1 if failed else 0)

func _mark(label: String) -> void:
	marks.append({"event":label,"frame":Engine.get_process_frames()})
	print("PROMO_EVENT ",scenario," ",label," ",Engine.get_process_frames())

func _check(ok: bool,label: String) -> void:
	print("PROMO_CHECK ",label," ",ok)
	if not ok: failed = true

func _wait(seconds: float) -> void:
	for i in range(roundi(seconds*60.0)): await process_frame

func _process(_delta: float) -> bool:
	if camera_active and is_instance_valid(scene):
		var t = clampf(float(Engine.get_process_frames()-camera_start)/float(camera_duration),0.0,1.0)
		t = t*t*(3.0-2.0*t)
		camera_focus = camera_from.lerp(camera_to,t)
		camera_zoom = lerpf(camera_zoom_from,camera_zoom_to,t)
		var z = scene._resting_view.x.length()*camera_zoom
		scene.view.canvas_transform = Transform2D(0.0,Vector2.ONE*z,0.0,(Vector2(scene.view.size)*0.5-camera_focus*z).round())
	return false

func _camera_move(focus: Vector2,zoom: float,seconds: float) -> void:
	camera_from = camera_focus
	camera_to = focus
	camera_zoom_from = camera_zoom
	camera_zoom_to = zoom
	camera_start = Engine.get_process_frames()
	camera_duration = maxi(1,roundi(seconds*60.0))
	camera_active = true

func _snap(label: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir + "/" + label + ".png")

func _motion(point: Vector2) -> void:
	root.warp_mouse(point)
	var e = InputEventMouseMotion.new()
	e.position = point
	e.global_position = point
	root.push_input(e)

func _click(point: Vector2) -> void:
	_motion(point)
	var e = InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = point
	e.global_position = point
	e.pressed = true
	root.push_input(e)
	for i in range(5): await process_frame
	e = e.duplicate()
	e.pressed = false
	root.push_input(e)
	await process_frame

func _cell_point(cell: Vector2i) -> Vector2:
	return ui._screen_point(Board.to_world(cell))

func _entry(template: String,cell: Vector2i,weapon: String = "",hp: int = -1) -> Dictionary:
	var e = {"template":template,"cell":cell}
	if weapon != "": e.weapon = "weapon_" + weapon
	if hp > 0:
		e.health = hp
		e.max_health = hp
	return e

func _battle(entries: Array[Dictionary],extra_collector := false,cinematic := false) -> void:
	var level = FirstLevel.duplicate(true)
	level.format_version = 1
	level.player_party.clear()
	level.units = entries
	level.auto_fill_opening = false
	level.reinforcement_waves.clear()
	level.mission = null
	level.display_name = "第一关"
	if extra_collector:
		level.cells[Vector2i(3,2)] = {"surface":"plain","collector":true,"collector_state":"working","terrain_health":1}
	scene = Battle.instantiate()
	scene.level = level
	print("PROMO_LEVEL_ERRORS ",level.validation_errors())
	root.add_child(scene)
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _wait(0.6)
	ui = scene.get_node("AttackInteraction")
	if cinematic:
		ui.hide()
		camera_focus = Board.CENTER - Vector2(0,15)
	ui.goblin_phase.round_index = 1
	ui.goblin_phase.initial_collectors = scene.view.get_child(0).state.flag_cells("collector")
	ui.goblin_phase.changed.emit()
	_motion(Vector2(12,360))
	_mark("start")
	await _snap("00-start")

func _intent(unit, direction: Vector2i) -> void:
	ui.goblin_phase.intentions[unit] = {"direction":direction,"distance":1,"attack":Rules.profile(ui.roster.records[unit]),"cancelled":false}
	unit.set_facing_dir(direction)
	ui.goblin_phase.phase = "telegraph"
	ui.goblin_phase.refresh_intents()
	ui.goblin_phase.changed.emit()

func _combat_done() -> void:
	var count = 0
	var impact_marked = false
	while ui.combat.busy and count < 900:
		await process_frame
		count += 1
		if not impact_marked and ui.combat.pending.get("resolved",false):
			_mark("impact")
			impact_marked = true
			if camera_active: _camera_move(camera_impact_focus,camera_impact_zoom,0.65)
			await _snap("impact")
	_check(not ui.combat.busy,"combat completed")
	_mark("combat_finished")

func _threat() -> void:
	await _battle([_entry("eirvanna",Vector2i(1,4),"staff")],true)
	ui.goblin_phase.enable_reinforcements()
	var rf = ui.goblin_phase.reinforcements
	var cell = Vector2i(4,2)
	rf.pending[cell] = "goblin_raider"
	rf._show_warning(cell)
	_mark("crack")
	await _wait(0.8)
	_mark("emerge")
	await rf.emerge()
	var goblin = ui.roster.unit_at(cell)
	_check(goblin != null,"goblin emerged through existing reinforcement animation")
	_intent(goblin,Vector2i.LEFT)
	await _snap("01-emerged")
	await _wait(0.65)
	_mark("enemy_attack")
	_check(ui.combat.start_enemy(goblin,Vector2i.LEFT,1,Rules.profile(ui.roster.records[goblin])),"enemy attack starts")
	await _combat_done()
	_check(scene.view.get_child(0).state.terrain_health(Vector2i(3,2)) == 0,"collector destroyed by resolved attack")
	await _snap("02-destroyed")
	await _wait(0.75)

func _defense() -> void:
	await _battle([_entry("eirvanna",Vector2i(1,3),"staff"),_entry("goblin_raider",Vector2i(3,3),"",1),_entry("goblin_raider",Vector2i(4,3)),_entry("goblin_raider",Vector2i(3,2))])
	var center = ui.roster.unit_at(Vector2i(3,3))
	var side = ui.roster.unit_at(Vector2i(4,3))
	_intent(center,Vector2i.DOWN)
	await _wait(0.45)
	await _click(_cell_point(Vector2i(1,3)))
	_check(ui.selected,"white robed guardian selected")
	await _wait(0.35)
	ui.begin_attack()
	_motion(_cell_point(Vector2i(3,3)))
	await _wait(0.7)
	await _snap("01-aim")
	_mark("player_attack")
	await _click(_cell_point(Vector2i(3,3)))
	_check(ui.combat.busy,"staff attack started through board click")
	_motion(Vector2(12,360))
	await _combat_done()
	_check(scene.view.get_child(0).state.terrain_health(Vector2i(3,4)) == 1,"collector protected")
	_check(Board.from_world(side.position) == Vector2i(5,3),"existing staff pushes adjacent goblin")
	await _snap("02-protected")
	await _wait(0.85)

func _sword() -> void:
	await _battle([_entry("eirvanna",Vector2i(2,3),"sword"),_entry("goblin_raider",Vector2i(3,3),"",1),_entry("goblin_raider",Vector2i(5,3))])
	var enemy = ui.roster.unit_at(Vector2i(3,3))
	_intent(enemy,Vector2i.DOWN)
	await _click(_cell_point(Vector2i(2,3)))
	await _wait(0.3)
	ui.begin_attack()
	_motion(_cell_point(Vector2i(3,3)))
	await _wait(0.45)
	_mark("player_attack")
	await _click(_cell_point(Vector2i(3,3)))
	_check(ui.combat.busy,"sword attack starts")
	_motion(Vector2(12,360))
	await _combat_done()
	await _snap("01-after")
	await _wait(0.7)

func _shop() -> void:
	scene = preload("res://shop/shop_scene.tscn").instantiate()
	root.add_child(scene)
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _wait(0.6)
	_mark("start")
	await _wait(0.6)
	var button = scene.slot_price_btns[0]
	_motion(button.get_global_rect().get_center() - Vector2(0,90))
	scene._on_slot_hover(0,true)
	await _wait(1.1)
	await _snap("01-offer")
	var balance = scene.balance_g
	_mark("purchase")
	await _click(button.get_global_rect().get_center())
	_check(scene.sold_slots.has(0) and scene.balance_g < balance,"real shop purchase and payment")
	_motion(Vector2(12,360))
	await _wait(2.0)
	await _snap("02-purchased")
	await _wait(0.7)

func _archer(character: String) -> void:
	var origin = Vector2i(2,2) if character == "elf" else Vector2i(2,5)
	var target = Vector2i(6,2) if character == "elf" else Vector2i(2,1)
	var ally = "druid" if character == "elf" else "elf"
	await _battle([_entry(character,origin,"bow"),_entry("eirvanna",Vector2i(1,4),"staff"),_entry(ally,Vector2i(1,5),"staff"),_entry("goblin_raider",target,"",1)],false,true)
	var archer = ui.roster.unit_at(origin)
	var victim = ui.roster.unit_at(target)
	ui.roster.activate(archer)
	archer.set_facing_dir(target-origin)
	var middle = (Board.to_world(origin)+Board.to_world(target))*0.5 - Vector2(0,24)
	camera_zoom = 1.10
	camera_focus = middle - Vector2(24,0) if character == "elf" else middle + Vector2(28,15)
	camera_impact_focus = middle.lerp(Board.to_world(target)-Vector2(0,24),0.24)
	camera_impact_zoom = 2.05
	_camera_move(middle,1.88,2.5)
	_mark("camera_push")
	await _wait(0.6)
	_mark("player_attack")
	_check(ui.combat.start(archer,target),character+" bow attack starts through real combat")
	await _combat_done()
	_check(not is_instance_valid(victim) or not ui.roster.records.has(victim),character+" arrow defeats the original target")
	_check(ui.roster.records[archer].last_attack_round == 1,character+" bow consumes the actual turn action")
	await _snap("02-closeup")
	await _wait(0.6)

func _druid_staff() -> void:
	await _battle([_entry("druid",Vector2i(2,2),"staff"),_entry("elf",Vector2i(1,4),"bow"),_entry("eirvanna",Vector2i(1,5),"staff"),_entry("goblin_raider",Vector2i(4,2),"",1),_entry("goblin_raider",Vector2i(4,3)),_entry("goblin_raider",Vector2i(5,2))],false,true)
	var caster = ui.roster.unit_at(Vector2i(2,2))
	ui.roster.activate(caster)
	caster.set_facing_dir(Vector2i.RIGHT)
	camera_zoom = 1.35
	camera_focus = Board.to_world(Vector2(3.4,2.7))-Vector2(0,24)
	camera_impact_focus = Board.to_world(Vector2(4.0,3.0))-Vector2(0,22)
	camera_impact_zoom = 2.05
	_camera_move(Board.to_world(Vector2(3.5,2.7))-Vector2(0,26),1.85,3.0)
	_mark("camera_push")
	await _wait(0.5)
	_mark("player_attack")
	_check(ui.combat.start(caster,Vector2i(4,2)),"druid original staff cast starts")
	await _combat_done()
	_check(scene.view.get_child(0).state.terrain_health(Vector2i(4,4)) == 1,"druid pushes goblin into existing rock and cracks it")
	_check(scene.view.get_child(0).state.terrain_health(Vector2i(3,4)) == 1,"party collector remains intact")
	await _snap("02-rock-collision")
	await _wait(0.7)

func _forge() -> void:
	scene = preload("res://forge/forge_scene.tscn").instantiate()
	root.add_child(scene)
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _wait(0.6)
	_mark("start")
	await _wait(0.8)
	var button = scene.find_child("UpgradeAction_weapon_sword_damage",true,false)
	_check(button != null,"current direct coin upgrade UI")
	_motion(button.get_global_rect().get_center())
	await _wait(0.6)
	await _snap("01-before")
	var coins = scene.state.coins
	_mark("upgrade")
	await _click(button.get_global_rect().get_center())
	_check(scene.state.coins == coins - 1,"real forge pays one coin")
	_motion(Vector2(12,360))
	var contacts = 0
	for i in range(138):
		await process_frame
		if scene.forge_bg.strikes_landed > contacts:
			contacts = scene.forge_bg.strikes_landed
			_mark("hammer_" + str(contacts))
	await _snap("02-upgraded")
	_check(scene.forge_bg.strikes_landed == 3,"three forge hammer contacts completed")
	await _wait(1.85)

func _drop(node: Node2D, from: Vector2, target: Vector2, duration := 0.24) -> void:
	node.position = from
	node.show()
	var tween = node.create_tween()
	tween.tween_property(node,"position",target,duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tween.finished

func _until(frame: int) -> void:
	while Engine.get_process_frames() < frame: await process_frame

func _land_on_frame(node: Node2D, from: Vector2, target: Vector2, frame: int, travel: int, label: String) -> void:
	await _until(frame-travel)
	node.position = from
	node.show()
	while Engine.get_process_frames() < frame:
		var t = float(Engine.get_process_frames()-(frame-travel))/float(travel)
		node.position = from.lerp(target,t*t).round()
		await process_frame
	node.position = target
	_mark(label)

func _outro(actual_cadence := false) -> void:
	scene = preload("res://title/opening_poster.tscn").instantiate()
	root.add_child(scene)
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _wait(0.2)
	scene.show_cover()
	scene.menu_ink.hide()
	scene.gold.hide()
	scene.elf.hide()
	scene.druid.hide()
	scene.wordmark.hide()
	await _wait(0.4)
	_mark("start")
	var opening = Engine.get_process_frames()
	var timings = {"center_impact":15,"left_impact":48,"right_impact":80,"title_rise":98,"title_impact":113}
	var final_frame := 243
	if actual_cadence:
		var plan = JSON.parse_string(FileAccess.get_file_as_string("res://../promo/music-plan-v04.json"))
		for event in plan.events:
			timings[event.event] = int(event.relative_frame)
		final_frame = int(plan.outro_last_relative_frame)
	# v04 uses measured attacks and the original musical rest / two final hits.
	await _land_on_frame(scene.gold,Vector2(0,-540),Vector2.ZERO,opening+timings.center_impact,15,"center_impact")
	await _land_on_frame(scene.elf,Vector2(-960,0),Vector2.ZERO,opening+timings.left_impact,12,"left_impact")
	await _land_on_frame(scene.druid,Vector2(960,0),Vector2.ZERO,opening+timings.right_impact,12,"right_impact")
	await _snap("01-three-characters")
	await _until(opening+timings.title_rise)
	_mark("title_rise")
	await _land_on_frame(scene.wordmark,Vector2(249,590),Vector2(249,453),opening+timings.title_impact,timings.title_impact-timings.title_rise,"title_impact")
	var base = scene.board.position
	for i in range(24):
		var t = float(i)/24.0
		scene.board.position = base + Vector2(roundf(sin(t*TAU*4.0)*5.0*(1.0-t)),roundf(cos(t*TAU*3.0)*3.0*(1.0-t)))
		await process_frame
	scene.board.position = base
	await _snap("02-final-cover")
	await _until(opening+final_frame)
