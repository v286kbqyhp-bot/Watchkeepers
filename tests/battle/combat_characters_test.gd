extends SceneTree
const Level = preload("res://levels/level_data.gd")
const Board = preload("res://battle/board/board_state.gd")
var failures := 0
var ui
var folder := ""
func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)
func shot(name: String) -> void:
	await process_frame
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png(folder.path_join(name+".png"))
func run() -> void:
	root.size = Vector2i(1280,720)
	folder = ProjectSettings.globalize_path("res://../docs/art/battle/combat-integration")
	var level := Level.new()
	level.units.assign([{"template":"elf","cell":Vector2i(2,3)}, {"template":"druid","cell":Vector2i(3,2)}, {"template":"goblin_raider","cell":Vector2i(4,3)}])
	var scene = load("res://level_editor/level_editor.tscn").instantiate()
	scene.level = level
	root.add_child(scene)
	for i in range(4): await process_frame
	ui = scene.get_node("AttackInteraction")
	scene.editor_panel.hide()
	ui.set_process(false)
	var druid = ui.roster.unit_at(Vector2i(3,2))
	check(druid.character_id == "druid" and scene.editor_panel.UNIT_IDS.has("druid"),"Druid template wired to actual character")
	for unit in ui.roster.records: unit.set_process(false)
	for dir in [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]:
		for unit in ui.roster.records:
			unit.set_facing_dir(dir)
			unit.play_reaction(false)
			unit._process(0.2)
		ui.update_status_icons()
		await shot("all-hit-%d-%d" % [dir.x,dir.y])
		for unit in ui.roster.records:
			check(unit.clip_name.trim_prefix("ground_") in ["hit","hit_head"] and unit.sprite.texture != null,"Every character has real hit atlas")
			unit._process(2.0)
			check(not unit.clip_playing,"Every hit returns to stand/hover")
	ui.roster.activate(druid)
	for weapon in ["weapon_sword","weapon_bow","weapon_staff"]:
		var calls := [0,0]
		druid.set_weapon_visual(weapon)
		druid.play_attack(weapon,Vector2i(4,2),Vector2i(3,2),func(): calls[0]+=1,func(): calls[1]+=1)
		druid._process(2.8)
		check(calls[0] == 0 and druid.clip_name == "ground_"+weapon.trim_prefix("weapon_"),"Ground druid uses its approved weapon clip and waits for cue")
		await shot("druid-"+weapon)
		druid._process(0.5)
		if weapon == "weapon_staff": druid._process(.36)
		check(calls[0] == 1,"Druid release cue fires exactly once")
		druid._process(3.0); druid._process(.1)
		check(calls == [1,1],"Druid attack completes once")
	ui.roster.edit(druid,"weapon","weapon_bow")
	ui.Ghost.place(ui.move_ghost,druid,Vector2i(3,4))
	check(ui.move_ghost.character_id == "druid" and ui.move_ghost.equipped_weapon == "weapon_bow" and ui.move_ghost.sprite.frame == 0,"Druid ghost reuses current weapon and static stance")
	ui.move_ghost.hide()
	for unit in ui.roster.records:
		ui.roster.edit(unit,"health",0)
		unit.play_reaction(true)
		unit._process(1.3)
	ui.update_status_icons()
	await shot("all-defeat-falling")
	for unit in ui.roster.records:
		unit._process(4.0)
		check(unit.clip_hold and unit.sprite.frame == unit.clips[unit.clip_name].frames.size()-1,"Defeat holds last authored pose")
	await shot("all-defeat-down")
	ui.roster.edit(druid,"health",1)
	check(not druid.clip_hold,"GM restoring health clears down pose")
	print("Combat characters failures=%d" % failures)
	quit(1 if failures else 0)
