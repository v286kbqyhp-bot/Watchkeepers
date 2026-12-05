extends SceneTree
const Level = preload("res://levels/level_data.gd")
const Board = preload("res://battle/board/board_state.gd")
const Directions = [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
var failures := 0
var scene
var ui
var folder := "res://../docs/art/battle/staff-effects-push-20261203"
func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
	if not ok: failures += 1; push_error(label)

func visible_contacts() -> Array[Vector2]:
	var points: Array[Vector2] = []
	for node in ui.push_overlay.get_children():
		if node is Label and node.is_visible_in_tree(): points.append(node.get_rect().get_center())
	return points
func setup(template: String, air: bool, direction: Vector2i) -> void:
	if is_instance_valid(scene): scene.queue_free(); await process_frame
	var level := Level.new()
	level.units.assign([{"template":template,"cell":Vector2i(3,3)-direction*3,"weapon":"weapon_staff","attack_power":1,"unit_type":"空中" if air else "陆地"}, {"template":"elf","cell":Vector2i(3,3),"health":5,"max_health":5}])
	for d in Directions: level.units.append({"template":"elf" if d == Vector2i.LEFT else "goblin_raider","cell":Vector2i(3,3)+d,"health":5,"max_health":5})
	scene = load("res://battle/battle_scene.tscn").instantiate(); scene.level = level
	root.add_child(scene)
	for i in range(3): await process_frame
	ui = scene.get_node("AttackInteraction"); ui.set_process(false)
	for unit in ui.roster.records: unit.set_process(false)
func shot(name: String) -> void:
	ui.update_status_icons()
	await process_frame
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png(folder.path_join(name+".png"))
func arrow_pixels() -> int:
	# 同一帧实际视口对照：隐藏黄色箭头绘制节点，人物和地面保持不变。
	await process_frame
	RenderingServer.force_draw(false)
	var shown: Image = scene.view.get_texture().get_image()
	ui.push_overlay.hide()
	RenderingServer.force_draw(false)
	var hidden: Image = scene.view.get_texture().get_image()
	ui.push_overlay.show()
	var changed := 0
	for y in range(shown.get_height()):
		for x in range(shown.get_width()):
			if not shown.get_pixel(x,y).is_equal_approx(hidden.get_pixel(x,y)): changed += 1
	return changed

func run() -> void:
	root.size = Vector2i(1280,720); Engine.time_scale = 10
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	for template in ["elf","druid","eirvanna"]:
		for air in [false,true]:
			for direction in Directions:
				await setup(template,air,direction)
				var caster: Node2D = ui.actor
				var centre: Node2D = ui.roster.unit_at(Vector2i(3,3))
				var tag: String = template+("-air" if air else "-ground")
				check(ui.push_overlay.entries.is_empty() and ui.push_overlay.markers.is_empty(),"No phantom collision at scene entry")
				var facing := {}
				for d in Directions:
					var u: Node2D = ui.roster.unit_at(Vector2i(3,3)+d)
					u.set_facing_dir(Vector2i.LEFT); facing[u] = u.facing_dir
				ui.selected = true
				ui.begin_attack()
				ui.update_push_preview(Vector2i(3,3),true)
				var prediction: Array = ui.push_overlay.entries.duplicate()
				check(ui.push_overlay.ghosts.size() == 4 and ui.push_overlay.ghosts.values().all(func(g): return g.visible),"Before confirm, both player and monster landing ghosts appear")
				if template == "elf" and not air and direction == Vector2i.UP:
					check(await arrow_pixels() > 20,"Selected tile renders yellow push arrows before confirm")
					await shot("ghosts-before-confirm")
				check(ui.combat.start(caster,Vector2i(3,3)),"Real staff cast starts: "+tag)
				check(ui.push_overlay.ghosts.values().all(func(g): return not g.visible),"Confirmation immediately hides every yellow unit ghost")
				ui.cancel_attack()
				check(ui.push_overlay.ghosts.values().all(func(g): return not g.visible),"Closing targeting cannot restore confirmed ghosts")
				if template == "elf" and not air and direction == Vector2i.UP:
					check(await arrow_pixels() == 0,"Confirmed attack renders no yellow arrow pixels")
					await shot("ghosts-after-confirm")
				check(prediction.size() == 4 and ui.push_overlay.entries.is_empty(),"Confirmation ends the four-way preview")
				var projectile_seen := false
				var charge_seen := false
				for step in range(320):
					caster._process(.025)
					ui.update_push_preview(Vector2i(-1,-1),false)
					check(ui.push_overlay.ghosts.values().all(func(g): return not g.visible),"Ghosts remain hidden through charge, projectile and impact refresh")
					check(not ui.push_overlay.arrows.visible,"Yellow arrows cannot reappear during attack or impact refresh")
					check(visible_contacts().is_empty(),"A free push or direct centre hit has no collision icon")
					charge_seen = charge_seen or (caster.back_fx.visible and caster.back_fx.charge > .3)
					if caster.spell_active and caster.spell_t < .52:
						check(ui.roster.records[centre].health == 5,"Projectile flight cannot deal early damage")
						if not projectile_seen and direction == Vector2i.UP:
							check(caster.spell_start_world.is_equal_approx(caster.flip_root.to_global(caster._gem_local_pos(caster.anim_frame))),"Projectile originates at actual gem including mirror and visual offset")
							await shot(tag+"-projectile")
						projectile_seen = true
					if ui.combat.pending.resolved: break
				check(projectile_seen and charge_seen,"Reused projectile and charging FX visible: "+tag)
				check(ui.combat.pending.resolved and caster.spell_t >= .52,"Impact waits for projectile arrival")
				check(ui.roster.records[centre].health == 4 and Board.from_world(centre.position) == Vector2i(3,3),"Centre takes damage and stays in place")
				check(ui.combat.last_result.moves.size() == 4 and ui.combat.last_result.collisions.is_empty(),"Four outward moves, no invented collision")
				for entry in prediction:
					check(Board.from_world(entry.unit.position) == entry.destination,"Actual landing equals selected-tile preview")
					check(entry.unit.facing_dir == facing[entry.unit],"Push preserves facing at impact")
					check(entry.unit.visual_root.global_position.is_equal_approx(Board.to_world(Vector2(entry.cell))),"Body starts at original tile")
					entry.unit._process(.12)
					check(entry.unit.visual_root.global_position.is_equal_approx(Board.to_world(Vector2(entry.cell)).lerp(Board.to_world(Vector2(entry.destination)),.5)),"Body actually moves through midpoint")
					entry.unit._process(.12)
					check(entry.unit.visual_root.global_position.is_equal_approx(entry.unit.position) and entry.unit.facing_dir == facing[entry.unit],"Body reaches tile without turning")
				if direction == Vector2i.UP: await shot(tag+"-impact")
				for step in range(160):
					for unit in ui.roster.records: unit._process(.1)
					await process_frame
					if not ui.combat.busy: break
				check(not ui.combat.busy and ui.push_overlay.entries.is_empty(),"Preview clears when attack completes")
	# Border push is blocked but is not a collision, never a blast icon or extra damage.
	await setup("eirvanna",false,Vector2i.UP)
	var enemy: Node2D = ui.enemy
	enemy.position = Board.to_world(Vector2(7,3)); enemy.snap_to_cell()
	var state = scene.view.get_child(0).state
	var edge: Array = ui.PushPrediction.predict_effects({Vector2i(7,3):Vector2i.RIGHT},state,ui.roster.occupied())
	ui.push_overlay.update_preview(edge)
	check(edge[0].blocked == "edge" and ui.push_overlay.markers.all(func(m): return not m.visible),"Boundary never displays collision icon")
	var facing_at_edge: Vector2i = enemy.facing_dir
	var reactions_at_edge: int = enemy.reaction_count
	var result: Dictionary = ui.combat.resolve("weapon_staff",Vector2i(3,3),Vector2i(6,3),1)
	check(result.collisions.is_empty() and Board.from_world(enemy.position) == Vector2i(7,3) and ui.roster.records[enemy].health == 5,"Boundary keeps position and causes no collision damage")
	check(enemy.reaction_remaining() >= 0.23,"An edge recoil also holds the action until the body returns")
	enemy._process(0.09)
	check(enemy.visual_root.global_position.is_equal_approx(edge[0].contact),"At the edge the body reaches the boundary")
	check(visible_contacts().is_empty(),"Reaching the board boundary never flashes a collision icon")
	enemy._process(0.15)
	check(enemy.visual_root.global_position.is_equal_approx(enemy.position) and enemy.facing_dir == facing_at_edge and enemy.reaction_count == reactions_at_edge,"Body returns from the boundary without turning or adding a hit")
	await check_changed_blocker()
	print("Staff effects push failures=",failures)
	quit(1 if failures else 0)

func check_changed_blocker() -> void:
	await setup("eirvanna", false, Vector2i.UP)
	var centre := Vector2i(3, 3)
	var state = scene.view.get_child(0).state
	var pushed: Node2D = ui.roster.unit_at(centre + Vector2i.RIGHT)
	ui.roster.records[pushed].forge_modifiers = {"collision_immune": true}
	state.set_cell(centre + 2 * Vector2i.UP, {"obstacle": "rock"})
	ui.selected = true
	ui.begin_attack()
	ui.update_push_preview(centre, true)
	check(visible_contacts() == [Board.to_world(Vector2(centre) + 1.5 * Vector2.UP)], "Aim marks the rock north of the spell")
	check(ui.combat.start(ui.actor, centre) and visible_contacts().is_empty(), "Commit clears the old rock marker")
	state.set_cell(centre + 2 * Vector2i.UP, {"surface": "plain"})
	state.set_cell(centre + 2 * Vector2i.RIGHT, {"collector": true})
	ui.combat._impact()
	var collisions: Array = ui.combat.last_result.collisions
	check(collisions.size() == 1 and collisions[0].unit == pushed and ui.combat.last_result.damage[pushed] == 0, "Resolution collides with the new collector despite immunity to damage")
	pushed._process(0.08)
	check(visible_contacts().is_empty(), "No icon while the immune unit is travelling towards contact")
	pushed._process(0.02)
	var contact := Board.to_world(Vector2(centre) + 1.5 * Vector2.RIGHT)
	check(pushed.visual_root.global_position.is_equal_approx(contact) and visible_contacts() == [contact], "Only the actual collector contact flashes, on the first rendered contact pose")
