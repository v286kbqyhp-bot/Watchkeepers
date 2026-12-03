extends SceneTree
## 从实际鼠标命中、德鲁伊释放到队友／敌人位置；不绕过攻击入口。
const Level = preload("res://levels/level_data.gd")
const Board = preload("res://battle/board/board_state.gd")
var failures := 0
var scene
var ui
var folder := "res://../docs/art/battle/staff-push-fix"
func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)
func setup(entries: Array[Dictionary]) -> void:
	if is_instance_valid(scene):
		scene.queue_free()
		await process_frame
	var level := Level.new()
	level.units.assign(entries)
	scene = load("res://battle/battle_scene.tscn").instantiate()
	scene.level = level
	root.add_child(scene)
	for i in range(3): await process_frame
	ui = scene.get_node("AttackInteraction")
	ui.set_process(false)
	for unit in ui.roster.records: unit.set_process(false)
func click(point: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = point
	ui._input(event)
func body_point(unit: Node2D) -> Vector2:
	for y in range(-32,-10):
		for x in range(-8,9):
			var world_point: Vector2 = unit.position+Vector2(x,y)
			if ui.roster.pick(world_point) == unit: return ui._screen_point(world_point)
	check(false,"No visible body pixel for target")
	return ui._screen_point(unit.position)
func shot(name: String) -> void:
	if DisplayServer.get_name() == "headless": return
	ui.update_status_icons()
	await process_frame
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png(folder.path_join(name+".png"))
func run() -> void:
	root.size = Vector2i(1280,720)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	for direction in [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]:
		var aim := Vector2i(3,3)
		var origin: Vector2i = aim-direction*2
		var side := Vector2i(-direction.y,direction.x)
		await setup([
			{"template":"druid","cell":origin,"weapon":"weapon_staff"},
			{"template":"elf","cell":aim,"health":5,"max_health":5},
			{"template":"goblin_raider","cell":aim+side,"health":5,"max_health":5},
			{"template":"goblin_raider","cell":aim+direction,"health":5,"max_health":5}])
		var caster: Node2D = ui.actor
		var ally: Node2D = ui.roster.unit_at(aim)
		var side_enemy: Node2D = ui.roster.unit_at(aim+side)
		var forward_enemy: Node2D = ui.roster.unit_at(aim+direction)
		ui.selected = true
		ui.begin_attack()
		var point := body_point(ally)
		check(ui._attack_cell_at(point) == aim,"Visible friendly target is actual blast centre %s" % direction)
		ui.update_push_preview(aim,true)
		var predictions: Array = ui.push_overlay.entries.duplicate(true)
		check(predictions.size() == 2,"Only adjacent units get push previews")
		click(point)
		check(ui.combat.pending.get("aim") == aim,"Click locks intended blast centre")
		caster._process(3.19)
		check(ui.roster.records[ally].health == 5,"No damage before release")
		caster._process(0.02)
		check(caster.spell_active and ui.roster.records[ally].health == 5,"Release starts visible projectile, not early damage")
		caster._process(0.36)
		check(ui.roster.records[ally].health == 4 and Board.from_world(ally.position) == aim,"Centre ally loses one HP and stays on tile")
		check(ally.visual_root.global_position == Board.to_world(Vector2(aim)),"Centre ally visual anchor does not move")
		for entry in predictions:
			check(Board.from_world(entry.unit.position) == entry.destination,"Committed tile matches preview")
			check(entry.unit.visual_root.global_position.is_equal_approx(Board.to_world(Vector2(entry.cell))),"Impact frame starts at old tile, without destination flash")
		if direction == Vector2i.UP: await shot("impact")
		for step in range(1,7):
			for unit in [ally,side_enemy,forward_enemy]: unit._process(0.04)
			for entry in predictions:
				var expected := Board.to_world(Vector2(entry.cell)).lerp(Board.to_world(Vector2(entry.destination)),smoothstep(0.0,1.0,float(step)/6.0))
				check(entry.unit.visual_root.global_position.is_equal_approx(expected),"Continuous displacement follows only predicted direction")
			if direction == Vector2i.UP: await shot("push-%02d" % step)
		check(ui.combat.last_result.collisions.is_empty(),"Radial push does not invent a chain collision")
		for unit in ui.roster.records: unit._process(7.0)
		ui.combat._complete()
		check(not ui.combat.busy,"Druid cast finishes")
	# A visible invalid (one-tile-away) target must not redirect the spell to a valid ground tile behind its body.
	await setup([{"template":"druid","cell":Vector2i(3,3),"weapon":"weapon_staff"},{"template":"elf","cell":Vector2i(3,2)}])
	ui.selected = true
	ui.begin_attack()
	var near_ally: Node2D = ui.roster.unit_at(Vector2i(3,2))
	var bad_point := Vector2.INF
	for y in range(-60,0):
		for x in range(-25,26):
			var wp: Vector2 = near_ally.position+Vector2(x,y)
			if ui.roster.pick(wp) != near_ally: continue
			if Board.from_world(wp) in ui.attack_cells:
				bad_point = ui._screen_point(wp)
				break
		if bad_point != Vector2.INF: break
	check(bad_point != Vector2.INF,"Fixture covers visible body above an otherwise valid tile")
	if bad_point != Vector2.INF:
		check(ui._attack_cell_at(bad_point) == Vector2i(3,2),"Visible invalid unit does not fall through to ground target")
		click(bad_point)
		check(not ui.combat.busy,"Invalid friendly target cannot start attack behind its body")
	print("Staff push regression failures=%d" % failures)
	quit(1 if failures else 0)
