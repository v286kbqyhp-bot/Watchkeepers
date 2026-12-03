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
func setup(template: String, air: bool, direction: Vector2i) -> void:
	if is_instance_valid(scene): scene.queue_free(); await process_frame
	var level := Level.new()
	level.units.assign([{"template":template,"cell":Vector2i(3,3)-direction*3,"weapon":"weapon_staff","attack_power":1,"unit_type":"空中" if air else "陆地"}, {"template":"elf","cell":Vector2i(3,3),"health":5,"max_health":5}])
	for d in Directions: level.units.append({"template":"goblin_raider","cell":Vector2i(3,3)+d,"health":5,"max_health":5})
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
				check(ui.combat.start(caster,Vector2i(3,3)),"Real staff cast starts: "+tag)
				ui.cancel_attack()
				var prediction: Array = ui.combat.pending.prediction.duplicate()
				check(prediction.size() == 4 and ui.push_overlay.entries.size() == 4,"All four radial pushes remain after confirm")
				var projectile_seen := false
				var charge_seen := false
				for step in range(320):
					caster._process(.025)
					ui.update_push_preview(Vector2i(-1,-1),false)
					check(ui.push_overlay.entries.size() == 4,"Locked push arrows persist away from mouse and retain snapshot")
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
	var result: Dictionary = ui.combat.resolve("weapon_staff",Vector2i(3,3),Vector2i(6,3),1)
	check(result.collisions.is_empty() and Board.from_world(enemy.position) == Vector2i(7,3) and ui.roster.records[enemy].health == 5,"Boundary keeps position and causes no collision damage")
	print("Staff effects push failures=",failures)
	quit(1 if failures else 0)
