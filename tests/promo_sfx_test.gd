extends SceneTree
## Real action callbacks, one-shot effects, three anvil contacts, SFX mute and decoded PCM.
const Sfx = preload("res://art/audio/game_sfx.gd")
const Battle = preload("res://battle/battle_scene.tscn")
const Level = preload("res://levels/level_data.gd")
const Shop = preload("res://shop/shop_scene.tscn")
const Forge = preload("res://forge/forge_scene.tscn")
const Settlement = preload("res://battle/presentation/battle_settlement.tscn")
var failures := 0
var events: Array[Dictionary] = []
var scene
var folder := OS.get_environment("SFX_CAPTURE_DIR")

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	print("SFX_CHECK ", message, " ", ok)
	if not ok:
		failures += 1
		push_error(message)

func _frames(count: int) -> void:
	for i in count: await process_frame

func _observe(node: Node) -> void:
	if node is AudioStreamPlayer and node.has_meta(&"cue"):
		events.append({"cue":String(node.get_meta(&"cue")),"frame":Engine.get_process_frames(),"bus":String(node.bus)})

func _count(cue: String, since: int) -> int:
	return events.slice(since).filter(func(e): return e.cue == cue).size()

func _clear_scene() -> void:
	if is_instance_valid(scene): scene.free()
	scene = null
	await _frames(2)

func _battle_attack(character: String, weapon: String) -> void:
	await _clear_scene()
	var level := Level.new()
	var target := Vector2i(4,3) if weapon == "staff" else Vector2i(3,3)
	level.units = [{"template":character,"cell":Vector2i(2,3),"weapon":"weapon_"+weapon},
		{"template":"goblin_raider","cell":target,"health":8,"max_health":8}]
	level.auto_fill_opening = false
	scene = Battle.instantiate()
	scene.level = level
	root.add_child(scene)
	await _frames(4)
	var ui = scene.get_node("AttackInteraction")
	scene.view.get_child(0).state.deploying = false
	var since := events.size()
	_check(ui.combat.start(ui.actor,target), character+" "+weapon+" real attack starts")
	var impact_frame := -1
	for i in 480:
		await process_frame
		if ui.combat.pending.get("resolved",false) and impact_frame < 0:
			impact_frame = Engine.get_process_frames()
		if not ui.combat.busy: break
	_check(not ui.combat.busy, "attack completes without changing gameplay timing")
	var cue := "staff_impact" if weapon == "staff" else ("arrow" if weapon == "bow" else "weapon_hit")
	_check(_count(cue,since) == 1, character+" "+weapon+" plays one impact")
	var hits := events.slice(since).filter(func(e): return e.cue == cue)
	if not hits.is_empty(): _check(absi(hits[0].frame-impact_frame) <= 1,"audio follows actual damage frame")
	if weapon == "staff":
		_check(_count("staff_release",since) == 1 and _count("spell_contact",since) == 1,"staff release and contact each occur once")
	_check(ui.roster.records[ui.enemy].health < 8,"real target receives damage")
	if not folder.is_empty():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(folder.path_join(character+"-"+weapon+".png"))
	if weapon == "bow":
		since = events.size()
		ui.enemy.begin_emergence()
		await _frames(2)
		_check(_count("emergence",since) == 1,"real emergence starts one sound")
		ui.actor.ghost_mode = true
		since = events.size()
		ui.actor.play_attack("weapon_bow",Vector2i(3,3),Vector2i(2,3),func(): pass,func(): pass)
		await _frames(260)
		_check(events.size() == since,"ghost preview remains silent")

func _peak(capture: AudioEffectCapture) -> float:
	var data := capture.get_buffer(capture.get_frames_available())
	var peak := 0.0
	for sample in data: peak = maxf(peak,maxf(absf(sample.x),absf(sample.y)))
	return peak

func _run() -> void:
	root.size = Vector2i(1280,720)
	if not folder.is_empty(): DirAccess.make_dir_recursive_absolute(folder)
	node_added.connect(_observe)
	Sfx._ensure_bus()
	var music_bus := AudioServer.get_bus_index(&"Music")
	if music_bus >= 0: AudioServer.set_bus_mute(music_bus,true)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"SFX"),false)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(&"SFX"),0.0)
	for entry in [["elf","bow"],["eirvanna","staff"],["druid","staff"],["elf","staff"],["eirvanna","sword"]]:
		await _battle_attack(entry[0],entry[1])
	await _clear_scene()
	scene = Forge.instantiate()
	root.add_child(scene)
	await _frames(4)
	var since := events.size()
	scene.forge_bg.play_forge_strike()
	await _frames(72)
	_check(scene.forge_bg.strikes_landed == 3 and _count("forge",since) == 3,"all three real hammer contacts ring once")
	await _clear_scene()
	scene = Shop.instantiate()
	root.add_child(scene)
	await _frames(4)
	since = events.size()
	_check(scene.buy_slot(0),"real purchase succeeds")
	_check(not scene.buy_slot(0),"duplicate purchase is refused")
	scene.set_balance_g(0)
	_check(not scene.buy_slot(2),"unaffordable purchase is refused")
	_check(_count("purchase",since) == 1,"only successful purchase makes a sound")
	await _clear_scene()
	scene = Settlement.instantiate()
	root.add_child(scene)
	await _frames(4)
	since = events.size()
	scene._set_fall(0.99)
	scene._set_fall(1.0)
	scene._set_fall(1.0)
	_check(_count("heavy_land",since) == 1,"settlement landing produces one heavy impact")
	await _clear_scene()
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 3.0
	AudioServer.add_bus_effect(0,capture)
	await _frames(6)
	capture.clear_buffer()
	Sfx.play(root,&"forge")
	await _frames(72)
	var audible_peak := _peak(capture)
	_check(audible_peak > 0.01 and audible_peak <= 1.0,"SFX produces real unclipped PCM")
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"SFX"),true)
	await _frames(6)
	capture.clear_buffer()
	Sfx.play(root,&"forge")
	await _frames(72)
	var muted_peak := _peak(capture)
	_check(muted_peak < 0.00001,"SFX mute silences the actual output")
	await _frames(60)
	_check(get_nodes_in_group(Sfx.GROUP).is_empty(),"completed sound players clean themselves up")
	_check(events.all(func(e): return e.bus == "SFX"),"all effects use the existing SFX bus")
	if not folder.is_empty():
		var file := FileAccess.open(folder.path_join("validation.json"),FileAccess.WRITE)
		file.store_string(JSON.stringify({"failures":failures,"audible_peak":audible_peak,"muted_peak":muted_peak,"events":events},"\t"))
	print("Promo SFX failures=",failures)
	quit(1 if failures else 0)
