extends SceneTree
const Level = preload("res://levels/level_data.gd")
const Board = preload("res://battle/board/board_state.gd")
const Weapons = preload("res://battle/targeting/weapon_targeting.gd")
var failures := 0
var scene
var ui
var state
func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)
func setup(extra: Array[Dictionary] = [], cells: Dictionary = {}) -> void:
	if is_instance_valid(scene):
		scene.queue_free()
		await process_frame
	var level := Level.new()
	level.cells = cells
	level.units.assign([{"template":"elf","cell":Vector2i(2,2)}, {"template":"goblin_raider","cell":Vector2i(3,2),"health":5,"max_health":5}])
	level.units.append_array(extra)
	scene = load("res://battle/battle_scene.tscn").instantiate()
	scene.level = level
	root.add_child(scene)
	for i in range(3): await process_frame
	ui = scene.get_node("AttackInteraction")
	state = scene.view.get_child(0).state
	ui.set_process(false)
	for unit in ui.roster.records: unit.set_process(false)

func check_enemy_strike_facing() -> void:
	for facing in [Vector2i.LEFT, Vector2i.DOWN]:
		await setup()
		var victim: Node2D = ui.actor
		var attacker: Node2D = ui.enemy
		victim.set_facing_dir(facing)
		attacker.set_facing_dir(Vector2i.UP)
		var hp: int = ui.roster.records[victim].health
		var attack: Dictionary = ui.goblin_phase.Rules.profile(ui.roster.records[attacker])
		check(ui.combat.start_enemy(attacker, Vector2i.LEFT, 1, attack), "Enemy commits a real non-pushing strike")
		var clip: Dictionary = attacker.clips[attacker.clip_name]
		var contact := float(clip.impact) / float(clip.fps)
		attacker._process(contact - .02)
		check(attacker.facing_dir == Vector2i.LEFT and attacker.sprite.frame > 0 and ui.roster.records[victim].health == hp, "Attacker turns and winds up before contact")
		attacker._process(.03)
		check(ui.roster.records[victim].health == hp - 1 and victim.clip_name == "hit", "Impact starts the victim's hit animation")
		check(victim.facing_dir == facing, "Back and side hits preserve victim facing at contact: %s" % facing)
		victim._process(.15)
		check(victim.sprite.frame > 0 and victim.facing_dir == facing, "Hit clip advances in the same facing")
		victim._process(4.0)
		attacker._process(4.0)
		check(victim.anim_state == "idle" and victim.facing_dir == facing, "Recovery preserves the pre-hit facing")

func check_rebound(unit: Node2D, direction: Vector2i) -> void:
	var start := unit.position
	var facing: Vector2i = unit.facing_dir
	var contact := start + Board.project_offset(Vector2(direction)) * 0.5
	check(unit.visual_root.global_position.is_equal_approx(start), "Contact animation begins on the occupied tile")
	var shown := func(node): return node is Label and node.is_visible_in_tree()
	check(not ui.push_overlay.get_children().any(shown), "Damage alone does not flash the collision icon")
	unit._process(unit.PUSH_TO_CONTACT_SECONDS)
	check(unit.visual_root.global_position.is_equal_approx(contact), "Body reaches the contact edge along the push")
	var labels: Array = ui.push_overlay.get_children().filter(shown)
	check(labels.size() == 1 and labels[0].get_rect().get_center().is_equal_approx(contact), "Only the edge of the first obstacle flashes, including on lethal hits")
	unit._process(unit.FEEDBACK_END - unit.PUSH_TO_CONTACT_SECONDS)
	check(unit.visual_root.global_position.is_equal_approx(contact), "The pose and flash hold at the contact edge")
	unit._process(0.075)
	var returning: Vector2 = unit.visual_root.global_position
	check(returning.distance_to(start) > 0.0 and returning.distance_to(start) < contact.distance_to(start), "Body is travelling back")
	unit._process(0.075)
	check(unit.position == start and unit.visual_root.global_position.is_equal_approx(start) and unit.facing_dir == facing, "Body returns to the occupied tile with the original facing")

func check_sharp_damage() -> void:
	var forge := preload("res://forge/forge_state.gd").create_default()
	forge.weapon_upgrades["weapon_sword"] = {"sword_damage": true}
	for upgraded in [false, true]:
		forge.get_slots("weapon_sword")[0].upgraded = upgraded
		var stats := forge.compute_weapon_combat_profile("weapon_sword")
		check(ForgeCatalog.attack_text(stats.attack_power, stats) == "3（+1）", "Equipment separates sword power and either sharp rune")
		for full in [true, false]:
			await setup()
			var target: Node2D = ui.enemy
			var before := 5 if full else 4
			ui.roster.edit(target, "health", before)
			var label := ForgeCatalog.attack_text(stats.attack_power, stats, ForgeCatalog.full_health_unit(ui.roster.records[target]))
			var bonus_applies: bool = full or upgraded
			var result: Dictionary = ui.combat.resolve("weapon_sword", Vector2i(2,2), Vector2i(3,2), stats.attack_power, {}, stats)
			check(label == ("3（+1）" if bonus_applies else "3") and result.damage[target] == (4 if bonus_applies else 3),
				"The inspected target and actual direct hit agree for full=%s and upgraded=%s" % [full, upgraded])
	forge.get_slots("weapon_sword")[1] = {"rune_id":"rune_sharp", "upgraded":false}
	var stacked := forge.compute_weapon_combat_profile("weapon_sword")
	check(ForgeCatalog.attack_text(stacked.attack_power, stacked) == "3（+2）" and ForgeCatalog.attack_text(stacked.attack_power, stacked, false) == "3（+1）", "Normal and upgraded sharp only count once each")

func run() -> void:
	root.size = Vector2i(1280,720)
	await check_sharp_damage()
	await check_enemy_strike_facing()
	# 一次直接命中只消耗一层岩石耐久，武器强化或敌方攻击力不会跨过裂纹态。
	var rock_cell := Vector2i(2,3)
	for encoding in [{"obstacle":"rock"}, {"surface":"stone","stone_coverage":0.6}]:
		await setup([], {rock_cell:encoding})
		ui.combat.resolve("weapon_sword", Vector2i(2,2), rock_cell, 0)
		check(state.terrain_health(rock_cell) == 2, "Zero damage leaves a full rock intact")
		check(ui.combat.start(ui.actor, rock_cell), "Commit a two-damage sword attack on a full rock")
		ui.actor._process(1.42)
		check(state.terrain_health(rock_cell) == 1 and not state.terrain_allows_entry(rock_cell), "Heavy sword leaves a cracked blocking rock")
		ui.combat._impact()
		check(state.terrain_health(rock_cell) == 1, "Repeating the same impact callback does not consume the second layer")
		ui.combat.resolve("weapon_bow", Vector2i(2,2), rock_cell, 3)
		check(state.terrain_kind(rock_cell).is_empty() and state.terrain_allows_entry(rock_cell), "Second distinct hit clears both modern and old rock terrain")
	await setup()
	var enemy: Node2D = ui.enemy
	var original_facing: Vector2i = enemy.facing_dir
	var prediction = ui.PushPrediction.predict("weapon_sword",Vector2i(2,2),Vector2i(3,2),state,ui.roster.occupied())
	ui.combat.resolve("weapon_sword",Vector2i(2,2),Vector2i(3,2),2)
	check(ui.roster.records[enemy].health == 3,"Sword commits 2 HP damage")
	check(Board.from_world(enemy.position) == prediction[0].destination,"Sword executes the previewed one-cell push")
	check(enemy.facing_dir == original_facing,"Pushed target retains its original facing")
	check(enemy.clip_name == "hit" and enemy.displacement_time == 0.0,"Pushed target uses hit animation, not walking")
	enemy._process(0.12)
	check(enemy.visual_root.global_position != enemy.global_position,"Push interpolates actual visual position")
	enemy._process(1.0)
	check(enemy.visual_root.global_position == enemy.global_position and not enemy.clip_playing,"Push and reaction settle")
	await setup()
	ui.enemy.set_facing_dir(Vector2i.DOWN)
	var direct: Dictionary = ui.combat.resolve("weapon_staff",Vector2i(2,2),Vector2i(3,2),5)
	check(direct.defeated.has(ui.enemy) and ui.enemy.clip_name == "defeat" and ui.enemy.facing_dir == Vector2i.DOWN, "A lethal direct spell preserves the enemy's facing in its defeat clip")
	await setup([{"template":"elf","cell":Vector2i(4,2),"health":5,"max_health":5},
		{"template":"goblin_raider","cell":Vector2i(5,2),"health":5,"max_health":5}])
	var blocker: Node2D = ui.roster.unit_at(Vector2i(4,2))
	var third: Node2D = ui.roster.unit_at(Vector2i(5,2))
	check(ui.combat.start(ui.actor,Vector2i(3,2)), "Commit a sword attack into three units in a line")
	ui.actor._process(1.21)
	var collision: Dictionary = ui.combat.last_result
	check(ui.roster.records[ui.enemy].health == 2 and ui.roster.records[blocker].health == 4,"Collision damages both units by 1 after direct damage")
	check(ui.roster.records[third].health == 5 and not collision.damage.has(third) and third.reaction_remaining() == 0, "Third unit takes no damage or hit reaction")
	check(collision.collisions.size() == 1 and collision.moves.is_empty() and ui.roster.unit_at(Vector2i(5,2)) == third,"The middle unit stops the push and does not knock into the third")
	check(Board.from_world(ui.enemy.position) == Vector2i(3,2),"Collision does not overlap units")
	check_rebound(ui.enemy, Vector2i.RIGHT)
	check(blocker.visual_root.global_position.is_equal_approx(blocker.position), "Stationary blocker stays on its tile")
	# 致死的直接命中仍须兑现本次推动；以命中前占位计算，不吞碰撞。
	for weapon in ["weapon_sword","weapon_bow","weapon_hammer"]:
		for direction in Weapons.DIRECTIONS:
			await setup()
			var origin := Vector2i(3,3)
			var target: Vector2i = origin+direction
			var behind: Vector2i = target+direction
			var back: Vector2i = behind+direction
			ui.actor.position = Board.to_world(Vector2(origin))
			ui.enemy.position = Board.to_world(Vector2(target))
			var victim: Node2D = ui.roster.place("elf",behind)
			var last: Node2D = ui.roster.place("goblin_raider",back)
			ui.enemy.set_facing_dir(direction)
			victim.set_facing_dir(direction)
			var outcome: Dictionary = ui.combat.resolve(weapon,origin,target,5)
			check(ui.roster.records[ui.enemy].health == 0,"Lethal direct damage stops at zero")
			check(ui.roster.records[victim].health == 2,"Lethal %s still damages blocker toward %s" % [weapon,direction])
			check(ui.roster.records[last].health == 3 and not outcome.damage.has(last) and ui.roster.unit_at(back) == last, "Collision ends at first blocker even on a lethal %s hit toward %s" % [weapon,direction])
			check(outcome.collisions.size() == 1 and outcome.defeated.has(ui.enemy),"Collision and death belong to same impact")
			check(ui.enemy.facing_dir == direction and victim.facing_dir == direction, "Defeated and secondary collision victims retain facing: %s, %s" % [weapon, direction])
			check(Board.from_world(ui.enemy.position) == target,"Lethal collision does not overlap blocker")
			check_rebound(ui.enemy, direction)
			ui.combat._complete()
			check(ui.roster.unit_at(target) == null and ui.roster.unit_at(behind) == victim,"Death cleanup removes only killed unit")
	await setup([],{Vector2i(4,2):{"obstacle":"rock"}})
	ui.combat.resolve("weapon_sword",Vector2i(2,2),Vector2i(3,2),5)
	check(state.terrain_health(Vector2i(4,2)) == 1,"Lethal hit still collides with rock")
	await setup([],{Vector2i(4,2):{"collector":true}})
	ui.combat.resolve("weapon_sword",Vector2i(2,2),Vector2i(3,2),5)
	check(state.terrain_health(Vector2i(4,2)) == 0,"Lethal hit still destroys blocking collector")
	check_rebound(ui.enemy, Vector2i.RIGHT)
	await setup()
	ui.combat.resolve("weapon_sword",Vector2i(2,2),Vector2i(3,2),5)
	check(Board.from_world(ui.enemy.position) == Vector2i(4,2) and ui.enemy.clip_name == "defeat","Unblocked lethal push plays death at destination")
	await setup([],{Vector2i(4,2):{"obstacle":"rock"}})
	ui.combat.resolve("weapon_sword",Vector2i(2,2),Vector2i(3,2),0)
	check(state.terrain_health(Vector2i(4,2)) == 1 and ui.enemy_health == 4,"First rock collision consumes 1 rock and unit HP")
	ui.combat.resolve("weapon_sword",Vector2i(2,2),Vector2i(3,2),0)
	check(state.terrain_kind(Vector2i(4,2)).is_empty() and Board.from_world(ui.enemy.position) == Vector2i(3,2),"Second collision breaks rock without tunnelling on same impact")
	check_rebound(ui.enemy, Vector2i.RIGHT)
	await setup([], {Vector2i(4,2):{"surface":"stone"}})
	ui.combat.resolve("weapon_staff",Vector2i(6,2),Vector2i(4,2),0,{},{"pull_instead_of_push":true})
	check_rebound(ui.enemy, Vector2i.RIGHT)
	await setup([],{Vector2i(4,2):{"collector":true}})
	ui.combat.resolve("weapon_sword",Vector2i(2,2),Vector2i(3,2),0)
	check(state.terrain_health(Vector2i(4,2)) == 0 and state.get_cell(Vector2i(4,2)).collector_state == "destroyed","Collector collision updates HP and existing destroyed visual state")
	await setup([],{Vector2i(4,2):{"surface":"pit"}})
	ui.combat.resolve("weapon_sword",Vector2i(2,2),Vector2i(3,2),0)
	check(ui.enemy_health == 0 and ui.enemy.clip_name == "defeat","Pushed land unit falls into pit and dies")
	ui.combat._complete()
	check(ui.roster.unit_at(Vector2i(4,2)) == null,"Dead goblin frees occupancy after reaction")
	await setup([],{Vector2i(4,2):{"surface":"pit"}})
	ui.roster.edit(ui.enemy,"unit_type","空中")
	ui.combat.resolve("weapon_bow",Vector2i(2,2),Vector2i(3,2),1)
	check(ui.enemy_health == 4 and Board.from_world(ui.enemy.position) == Vector2i(4,2),"Air unit survives pit; bow pushes once")
	await setup([{"template":"druid","cell":Vector2i(4,3)}], {Vector2i(4,4):{"surface":"pit"}})
	var pushed_player: Node2D = ui.roster.unit_at(Vector2i(4,3))
	var before_push: int = ui.roster.records[pushed_player].health
	var pushed: Dictionary = ui.combat.resolve("weapon_staff", Vector2i(2,2),Vector2i(4,2),1)
	check(ui.roster.unit_at(Vector2i(4,4)) == pushed_player and ui.roster.records[pushed_player].health == before_push and pushed_player not in pushed.defeated, "A pushed player survives a pit at the original HP")
	check(not ui.combat.can_attack(pushed_player) and "dying" not in ui.roster.records[pushed_player].statuses, "Forced pit entry uses the same restriction as walking")
	await setup([], {Vector2i(4,2):{"surface":"pit"}})
	ui.combat.resolve("weapon_staff", Vector2i(2,2), Vector2i(4,2), 0, {}, {"pull_instead_of_push":true})
	check(ui.enemy_health == 0 and not ui.combat.can_attack(ui.enemy), "Pulling a ground enemy into a pit is immediately lethal")
	await setup([], {Vector2i(3,2):{"surface":"pit"}})
	check(ui.enemy_health == 0, "An authored ground monster already on a pit cannot escape on the first turn")
	await setup()
	var raider: Node2D = ui.enemy
	var player_hp: int = ui.actor_health
	var strike: Dictionary = ui.goblin_phase.Rules.profile(ui.roster.records[raider])
	check(ui.combat.start_enemy(raider, Vector2i.LEFT, 1, strike), "Raider starts its normal attack")
	state.set_cell(Vector2i(3,2), {"surface":"pit"})
	check(ui.enemy_health == 0 and raider.clip_name == "defeat", "A pit opening underneath a grounded attacker interrupts its attack")
	raider.set_process(true)
	await create_timer(raider.reaction_remaining() + .2).timeout
	check(not ui.combat.busy and ui.roster.unit_at(Vector2i(3,2)) == null and ui.actor_health == player_hp, "The fallen attacker is removed without striking or blocking later actions")
	await setup([{"template":"goblin_raider","cell":Vector2i(4,1)},{"template":"elf","cell":Vector2i(4,3)}],{Vector2i(4,2):{"surface":"grass"}})
	var friend: Node2D = ui.roster.unit_at(Vector2i(4,3))
	ui.combat.resolve("weapon_staff",Vector2i(2,2),Vector2i(4,2),1)
	check(state.get_cell(Vector2i(4,2)).burning,"Staff ignites centre grass")
	check(Board.from_world(friend.position) == Vector2i(4,4) and ui.roster.records[friend].health == 3,"Staff pushes adjacent friendly unit without centre damage")
	check(ui.actor_health == 2 and ui.enemy_health == 4,"Staff adjacent push collides with caster and hurts both")
	for direction in Weapons.DIRECTIONS:
		var origin := Vector2i(3,3)
		var aim: Vector2i = origin+direction
		var side := Vector2i(-direction.y,direction.x)
		var hits := Weapons.damage_cells("weapon_hammer",origin,aim)
		check(hits.size() == 3 and aim+side in hits and aim-side in hits,"Hammer perpendicular three-cell row for %s" % direction)
	await setup([{"template":"goblin_raider","cell":Vector2i(3,1)},{"template":"elf","cell":Vector2i(3,3)}])
	ui.combat.resolve("weapon_hammer",Vector2i(2,2),Vector2i(3,2),1)
	for y in [1,2,3]: check(ui.roster.unit_at(Vector2i(4,y)) != null,"Hammer pushes each of three targets")
	await setup()
	ui.selected = true
	ui.begin_attack()
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = ui._screen_point(Board.to_world(Vector2(3,2)))
	ui._input(event)
	check(ui.combat.busy and ui.actor.clip_name == "sword" and ui.enemy_health == 5,"Actual click starts sword and delays damage until contact")
	check(ui.moves_left == 0,"Confirmed attack still locks movement")
	ui.actor._process(1.09)
	check(ui.enemy_health == 5,"No early damage")
	ui.actor._process(0.24) # 模拟一次掉帧，跨过挥出帧和下一图集采样。
	check(ui.enemy_health == 3,"Sword contact frame commits damage")
	check(ui.actor.clips.sword.frames[ui.actor.sprite.frame] == 33 and ui.enemy.clips.hit.frames[ui.enemy.sprite.frame] == 30, "A long draw still presents the first sword stroke and the target's recoil together")
	ui.actor._process(0.1)
	check(ui.enemy_health == 3,"Contact cannot apply damage twice")
	ui._input(event)
	check(ui.enemy_health == 3,"Busy input cannot queue duplicate attacks")
	ui.actor._process(3.0)
	ui.enemy._process(3.0)
	ui.combat._complete()
	check(not ui.combat.busy,"Attack finishes and input unlocks")
	await setup()
	ui.roster.edit(ui.actor,"health",1)
	ui.set_weapon("weapon_staff")
	ui.combat.start(ui.actor,Vector2i(4,2))
	ui.actor._process(2.1)
	check(ui.actor_health == 0 and ui.actor.clip_name == "defeat","Staff collision may down its own caster")
	ui.actor._process(4.0)
	ui.enemy._process(4.0)
	await create_timer(3.5).timeout
	check(not ui.combat.busy and ui.actor.clip_hold,"Downed caster finishes transaction without cancelling death pose")
	print("Combat resolution failures=%d" % failures)
	quit(1 if failures else 0)
