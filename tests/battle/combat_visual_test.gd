extends SceneTree
const Level = preload("res://levels/level_data.gd")
const Board = preload("res://battle/board/board_state.gd")
var scene
var ui
var failures := 0
var folder := ""
func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)
func advance(seconds: float) -> void:
	for i in range(ceili(seconds/0.02)):
		for unit in ui.roster.records: unit._process(0.02)
		ui.update_status_icons()
func shot(name: String) -> void:
	await process_frame
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png(folder.path_join(name+".png"))
func select_actor() -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = ui._screen_point(ui.actor.position + Vector2(0, -8))
	ui._input(press)
	check(ui.selected and ui.actor.selected, "Actor is selected for the next weapon")
func run() -> void:
	root.size = Vector2i(1280,720)
	folder = ProjectSettings.globalize_path("res://../docs/art/battle/combat-integration")
	DirAccess.make_dir_recursive_absolute(folder)
	var level := Level.new()
	level.units.assign([{"template":"elf","cell":Vector2i(3,3)}, {"template":"goblin_raider","cell":Vector2i(4,3),"health":5,"max_health":5}])
	scene = load("res://battle/battle_scene.tscn").instantiate()
	scene.level = level
	root.add_child(scene)
	for i in range(4): await process_frame
	ui = scene.get_node("AttackInteraction")
	ui.set_process(false)
	for unit in ui.roster.records: unit.set_process(false)
	check(ui.enemy.character_id == "goblin","Runtime uses real goblin sprite")
	select_actor()
	ui.begin_attack()
	var model_hit := false
	for y in range(-42,-12):
		var wp: Vector2 = ui.enemy.position+Vector2(0,y)
		if ui.enemy.contains(wp):
			check(ui._attack_cell_at(ui._screen_point(wp)) == Vector2i(4,3),"Hover on goblin body resolves its actual tile")
			model_hit = true
			break
	check(model_hit,"Real goblin body has opaque hit pixels")
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = ui._screen_point(Board.to_world(Vector2(4,3)))
	ui._input(event)
	await shot("sword-00-ready")
	advance(0.9)
	await shot("sword-01-windup")
	check(ui.enemy_health == 5,"Health waits for visible sword contact")
	advance(0.4)
	await shot("sword-02-hit-push")
	check(ui.enemy_health == 3 and Board.from_world(ui.enemy.position) == Vector2i(5,3),"Actual click damages and pushes real goblin")
	check(ui.enemy.visual_root.global_position != ui.enemy.position,"Hit screenshot captures moving body")
	advance(2.3)
	ui.combat._complete()
	await shot("sword-03-settled")
	for dir in [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]:
		ui.actor.set_facing_dir(dir)
		ui.enemy.set_facing_dir(dir)
		ui.enemy.play_reaction(false)
		advance(0.2)
		await shot("hit-direction-%d-%d" % [dir.x,dir.y])
		advance(1.0)
	ui.reset_actions() # 同一目标上分别检查三把武器完整的攻击动作。
	ui.set_weapon("weapon_bow")
	check(ui.actor.clip_name == "idle" and ui.actor.equipped_weapon == "weapon_bow","Equipped bow preserves authored breathing idle")
	ui.actor.set_facing_dir(Vector2i.RIGHT)
	select_actor()
	ui.begin_attack()
	event.position = ui._screen_point(Board.to_world(Vector2(5,3)))
	ui._input(event)
	advance(2.8)
	await shot("bow-aim")
	check(ui.enemy_health == 3 and ui.actor.clip_name == "bow" and not ui.actor.spell_active,"Bow uses its authored draw, not staff cast")
	advance(0.9)
	await shot("bow-release-hit")
	check(ui.enemy_health == 2 and Board.from_world(ui.enemy.position) == Vector2i(6,3),"Bow release damages and pushes")
	advance(1.6)
	ui.combat._complete()
	ui.reset_actions()
	ui.set_weapon("weapon_staff")
	select_actor()
	ui.begin_attack()
	event.position = ui._screen_point(Board.to_world(Vector2(6,3)))
	ui._input(event)
	advance(1.7)
	check(ui.enemy_health == 2,"Staff damage waits for projectile arrival")
	await shot("staff-projectile")
	advance(0.35)
	check(ui.enemy_health == 1,"Staff impact applies centre damage once")
	await shot("staff-impact")
	advance(1.0)
	ui.combat._complete()
	print("Combat visual failures=%d" % failures)
	quit(1 if failures else 0)
