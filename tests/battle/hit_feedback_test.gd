extends SceneTree
## 用正式战场和实际渲染的身体像素验证打击感，保留场景树原本的单位处理顺序。
const Battle = preload("res://battle/battle_scene.tscn")
const Level = preload("res://levels/level_data.gd")
const Board = preload("res://battle/board/board_state.gd")
const Unit = preload("res://battle/presentation/animated_battle_unit.gd")
const ORIGIN := Vector2i(2, 3)
const TARGET := Vector2i(3, 3)
const OBSERVER := Vector2i(1, 6)
var scene
var ui
var failures := 0
var folder := OS.get_environment("HIT_FEEDBACK_CAPTURE_DIR")

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func setup(entries: Array[Dictionary]) -> void:
	if is_instance_valid(scene): scene.free()
	var level := Level.new()
	level.units = entries
	scene = Battle.instantiate()
	scene.level = level
	root.add_child(scene)
	for frame in range(4): await process_frame
	ui = scene.get_node("AttackInteraction")
	scene.view.get_child(0).state.deploying = false

func flashing(unit: Node2D) -> bool:
	return unit.sprite.material.get_shader_parameter("hit_flash") == true

func image_at(unit: Node2D) -> Image:
	RenderingServer.force_draw(false)
	var foot: Vector2 = scene.view.canvas_transform * unit.visual_root.global_position
	return scene.view.get_texture().get_image().get_region(Rect2i(Vector2i(foot) - Vector2i(52, 62), Vector2i(104, 78)))

func check_body_pixels(unit: Node2D) -> void:
	var bright := image_at(unit)
	var material: ShaderMaterial = unit.sprite.material
	material.set_shader_parameter("hit_flash", false)
	var normal := image_at(unit)
	# 同姿势的黑色身体可区分完整可见的像素，以及被弹体爆发覆盖的像素。
	var tint: Color = unit.sprite.self_modulate
	unit.sprite.self_modulate = Color(0, 0, 0, tint.a)
	var black := image_at(unit)
	unit.sprite.self_modulate = tint
	# 法术爆发和龙身体偶尔恰好同色，用第二种独立染色确认该像素是否仍属于身体。
	var previous_preview = material.get_shader_parameter("preview_tint")
	material.set_shader_parameter("preview_tint", Color(1, 0, 1, 1))
	var marked := image_at(unit)
	material.set_shader_parameter("preview_tint", previous_preview)
	unit.sprite.hide()
	var background := image_at(unit)
	unit.sprite.show()
	material.set_shader_parameter("hit_flash", true)
	var changed := 0
	var white := 0
	var unobscured := 0
	var outside := 0
	for y in range(bright.get_height()):
		for x in range(bright.get_width()):
			var color := bright.get_pixel(x, y)
			var original := normal.get_pixel(x, y)
			if color == original: continue
			changed += 1
			if black.get_pixel(x, y) == Color.BLACK:
				unobscured += 1
				if minf(color.r, minf(color.g, color.b)) > 0.98: white += 1
			if original == background.get_pixel(x, y) and marked.get_pixel(x, y) == black.get_pixel(x, y): outside += 1
	check(unobscured > 80 and white == unobscured, "Every fully visible changed body pixel turns white")
	check(outside == 0, "Flash stays inside the visible sprite silhouette")
	print("Hit pixels ", unit.character_id, " white=", white, "/", unobscured, " changed=", changed, " outside=", outside)

func body_mask(unit: Node2D) -> PackedByteArray:
	var visible_body := image_at(unit)
	unit.sprite.hide()
	var background := image_at(unit)
	unit.sprite.show()
	var mask := PackedByteArray()
	for y in range(visible_body.get_height()):
		for x in range(visible_body.get_width()):
			mask.append(int(visible_body.get_pixel(x, y) != background.get_pixel(x, y)))
	return mask

func capture_frame(label: String, frame: int, area: Rect2i) -> void:
	RenderingServer.force_draw(false)
	var image: Image = scene.view.get_texture().get_image()
	image.get_region(area).save_png(folder.path_join("%s-%03d.png" % [label, frame]))

func capture_area(attacker: Node2D, target: Node2D) -> Rect2i:
	var middle := attacker.global_position.lerp(target.global_position, 0.5)
	return Rect2i(Vector2i(scene.view.canvas_transform * middle) - Vector2i(96, 86), Vector2i(192, 144))

func check_contact_clip(weapon: String, player: String, airborne: bool, enemy_attacks := false) -> void:
	var enemy_type: String = {"bow":"goblin_archer", "roar":"dragon"}.get(weapon, "goblin_raider") if enemy_attacks else "goblin_raider"
	var target := ORIGIN + Vector2i.RIGHT * 3 if weapon == "bow" else TARGET
	await setup([
		{"template":player, "weapon":"weapon_sword" if enemy_attacks else "weapon_"+weapon, "unit_type":"空中" if airborne else "陆地", "cell":ORIGIN},
		{"template":enemy_type, "cell":target, "health":5, "max_health":5},
		{"template":"elf" if player == "eirvanna" else "eirvanna", "cell":OBSERVER}])
	var attacker: Node2D = ui.enemy if enemy_attacks else ui.actor
	var victim: Node2D = ui.actor if enemy_attacks else ui.enemy
	var observer: Node2D = ui.roster.unit_at(OBSERVER)
	var hp: int = ui.roster.records[victim].health
	ui.enemy.set_facing_dir(Vector2i.LEFT)
	var facing: Vector2i = victim.facing_dir
	if enemy_attacks:
		var attack: Dictionary = ui.goblin_phase.Rules.profile(ui.roster.records[attacker])
		check(ui.combat.start_enemy(attacker, Vector2i.LEFT, target.x - ORIGIN.x, attack), "Enemy starts a scheduled attack")
	else:
		ui.selected = true
		ui.begin_attack()
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = true
		event.position = ui._screen_point(victim.position + Vector2(0,-8))
		root.push_input(event, true)
		event.pressed = false
		root.push_input(event, true)
	check(ui.combat.busy and not flashing(victim), "Committing an attack starts its windup")
	var initial_position: Vector2 = victim.visual_root.global_position
	var capture_rect := Rect2i(Vector2i(scene.view.canvas_transform * initial_position) - Vector2i(72, 68), Vector2i(144, 106))
	var capture_name := ""
	if weapon == "sword" and not enemy_attacks and not airborne and player in ["elf", "eirvanna"]:
		capture_name = "sword" if player == "elf" else "white-sword"
	elif weapon != "sword" and not airborne and (player == "elf" or enemy_attacks):
		capture_name = attacker.character_id + "-" + weapon
		capture_rect = capture_area(attacker, victim)
	# 各图集里实际的挥出、离弦或咆哮源帧，独立于运行时的 impact 字段。
	var swing_source := 33 if attacker.character_id in ["elf", "goblin"] else 84
	if weapon == "bow": swing_source = 108 if attacker.character_id in ["elf", "goblin_archer"] else 96
	if weapon == "roar": swing_source = 29
	var attack_clip: Dictionary = attacker.clips[attacker.clip_name]
	var contact_index: int = attack_clip.frames.find(float(swing_source))
	check(contact_index > 0, "The source marker is present in the current atlas")
	if contact_index <= 0: return
	var cue := 36 if enemy_attacks else 30
	var impact_frame := -1
	var first_white := -1
	var white_frames := 0
	var contact_pose := 0.0
	var observer_at_contact := 0.0
	var before_swing := PackedByteArray()
	var resumed := false
	for frame in range(1200):
		await process_frame
		if not folder.is_empty() and not capture_name.is_empty() and attacker.clip_time >= contact_index / float(attack_clip.fps) - 0.55 and (impact_frame < 0 or frame <= impact_frame + 40):
			capture_frame(capture_name, frame, capture_rect)
		if not enemy_attacks:
			check(ui.end_turn_button.disabled == (attacker.anim_state != "idle"), "Sword and bow can end the turn on the frame the attack returns to idle")
		if not ui.combat.busy: break
		if impact_frame < 0:
			var drawn_source := int(attack_clip.frames[attacker.sprite.frame])
			if drawn_source < swing_source:
				check(not ui.combat.pending.resolved and victim.anim_state == "idle" and not flashing(victim) and ui.roster.records[victim].health == hp, "The target stays idle during windup")
				if attacker.sprite.frame == contact_index - 1: before_swing = body_mask(victim)
				continue
			impact_frame = frame
			contact_pose = attacker.clip_time
			observer_at_contact = observer.elapsed
			check(drawn_source == swing_source and ui.combat.pending.resolved and ui.roster.records[victim].health < hp, "Damage and the first attack contact share a frame")
			check(victim.clip_name == "hit" and not flashing(victim), "The victim takes its colored hit pose on the first stroke")
			var struck := body_mask(victim)
			var changed := 0
			for pixel in range(before_swing.size()):
				if before_swing[pixel] != struck[pixel]: changed += 1
			check(changed > 30, "The drawn contact changes the victim's visible silhouette at its original footprint")
			print("Contact pixels ", victim.character_id, " silhouette_changed=", changed)
		var since_contact: float = observer.elapsed - observer_at_contact
		var held := since_contact < Unit.FEEDBACK_END - 0.00001
		var white := held and since_contact >= Unit.POSE_HOLD_SECONDS - 0.00001
		check(flashing(victim) == white, "The white interval follows the colored recoil and pose hold")
		check(not flashing(attacker) and not flashing(observer), "Attacker and bystander keep their palette")
		if held:
			var clip: Dictionary = victim.clips[victim.clip_name]
			check(int(clip.frames[victim.sprite.frame]) == cue, "The frozen body is the authored backward pose")
			check(is_equal_approx(attacker.clip_time, contact_pose), "Attacker holds the contact pose through the flash")
			if not enemy_attacks:
				var travel := minf(1.0, since_contact / Unit.PUSH_TO_CONTACT_SECONDS) * Unit.REBOUND_CONTACT
				var footprint := initial_position.lerp(victim.position, smoothstep(0.0, 1.0, travel))
				check(victim.visual_root.global_position.is_equal_approx(footprint), "Knockback travels on the first beat and holds through the flash")
			if white:
				if first_white < 0:
					first_white = frame
					if flashing(victim): check_body_pixels(victim)
				white_frames += 1
		elif since_contact > Unit.FEEDBACK_END + 0.00001 and not resumed:
			resumed = true
			var recovery := since_contact - Unit.FEEDBACK_END
			var clip: Dictionary = victim.clips[victim.clip_name]
			check(is_equal_approx(victim.clip_time, clip.frames.find(float(cue)) / float(clip.fps) + recovery), "Recovery continues from the recoil pose")
			check(is_equal_approx(attacker.clip_time - contact_pose, recovery), "Attacker resumes with the rest of the frame")
			if not enemy_attacks:
				check(victim.displacement_time > Unit.REBOUND_CONTACT, "Knockback resumes from the held position")
	check(impact_frame >= 0 and first_white > impact_frame and white_frames > 0, "The first swing and colored recoil precede the white flash")
	check(resumed and not ui.combat.busy, "Recovery releases the combat lock")
	check(victim.facing_dir == facing and not flashing(victim), "The target recovers its normal color in the same facing")
	print("Impact ", attacker.character_id, "/", weapon, " air=", airborne, " contact=", impact_frame, " source=", swing_source, " first_white=", first_white, " white_frames=", white_frames)

func check_staff(player: String, airborne: bool) -> void:
	await setup([
		{"template":player, "weapon":"weapon_staff", "unit_type":"空中" if airborne else "陆地", "cell":Vector2i(1,3)},
		{"template":"dragon", "cell":TARGET, "health":1},
		{"template":"goblin_archer", "cell":Vector2i(4,3)},
		{"template":"druid", "cell":Vector2i(5,3)},
		{"template":"elf", "cell":Vector2i(3,4)}])
	var dragon: Node2D = ui.enemy
	var pushed: Node2D = ui.roster.unit_at(Vector2i(3,4))
	var first: Node2D = ui.roster.unit_at(Vector2i(4,3))
	var second: Node2D = ui.roster.unit_at(Vector2i(5,3))
	check(ui.combat.start(ui.actor, TARGET), "Caster starts a real staff shot")
	var observed_flight := false
	var capture := not folder.is_empty() and player == "eirvanna" and not airborne
	var area := capture_area(ui.actor, dragon)
	var contact_frame := -1
	for frame in range(1200):
		await process_frame
		if capture and ui.actor.spell_active: capture_frame("staff", frame, area)
		if not ui.combat.busy or ui.combat.pending.resolved:
			contact_frame = frame
			break
		if ui.actor.spell_active: observed_flight = true
		check(not flashing(dragon) and not flashing(first) and ui.roster.records[dragon].health == 1, "Charge and projectile flight cannot flash a target early")
	check(observed_flight and ui.combat.pending.get("resolved", false), "Projectile arrives before damage")
	check(ui.actor.spell_active and is_equal_approx(ui.actor.spell_t, Unit.SPELL_IMPACT_PHASE), "The first rendered burst coincides with damage exactly")
	check(not flashing(dragon) and ui.roster.records[dragon].health == 0, "Lethal spell starts the colored reaction when it lands")
	var death_clip: Dictionary = dragon.clips.defeat
	var falling_frame: int = dragon.sprite.frame
	check(dragon.clip_name == "defeat" and death_clip.frames[falling_frame] == 25, "The dragon loses flight on the projectile contact frame")
	check(is_equal_approx(dragon.reaction_remaining(), Unit.FEEDBACK_END + (death_clip.frames.size() - falling_frame) / float(death_clip.fps)), "Cleanup includes the remaining authored fall")
	var flash_frame := -1
	for frame in range(1, 61):
		await process_frame
		if capture: capture_frame("staff", contact_frame + frame, area)
		check(ui.actor.spell_t == Unit.SPELL_IMPACT_PHASE, "The projectile holds at the start of the impact burst")
		if flashing(dragon):
			flash_frame = contact_frame + frame
			break
	check(dragon.sprite.frame == falling_frame and flashing(dragon), "The dragon flashes on that same falling pose")
	if flashing(dragon): check_body_pixels(dragon)
	check(flashing(first) and flashing(second) and not flashing(pushed), "Both damaged collision partners flash and the free push keeps its palette")
	check(first.clips[first.clip_name].frames[first.sprite.frame] == 30 and second.clips[second.clip_name].frames[second.sprite.frame] == 40, "Different atlas sampling rates reach their own authored recoil poses")
	var settled := false
	var last_frame := flash_frame
	for frame in range(1, 1201):
		await process_frame
		last_frame = flash_frame + frame
		if capture: capture_frame("staff", last_frame, area)
		if ui.actor.anim_state == "idle":
			check(not ui.end_turn_button.disabled, "A completed staff cast accepts end turn during the target's fall")
		if not ui.combat.busy: break
		if is_instance_valid(dragon) and ui.roster.records.has(dragon):
			settled = settled or death_clip.frames[dragon.sprite.frame] >= 61
	check(settled and not ui.combat.busy and not ui.roster.records.has(dragon), "The dragon lands and settles before lethal spell cleanup")
	if capture:
		for frame in range(1, 9):
			await process_frame
			capture_frame("staff", last_frame + frame, area)
	print("Impact ", player, "/staff air=", airborne, " contact=", contact_frame, " first_white=", flash_frame)

func check_hammer(player: String, airborne: bool) -> void:
	var sides := [TARGET + Vector2i.UP, TARGET, TARGET + Vector2i.DOWN]
	var friendly: String = {"elf":"eirvanna", "eirvanna":"druid", "druid":"elf"}[player]
	await setup([
		{"template":player, "weapon":"weapon_hammer", "unit_type":"空中" if airborne else "陆地", "cell":ORIGIN},
		{"template":"goblin_raider", "cell":sides[0], "health":5, "max_health":5},
		{"template":"goblin_archer", "cell":sides[1], "health":5, "max_health":5},
		{"template":friendly, "unit_type":"空中" if airborne else "陆地", "cell":sides[2], "health":5, "max_health":5},
		{"template":"elf", "cell":OBSERVER}])
	var victims: Array[Node2D] = []
	for cell in sides: victims.append(ui.roster.unit_at(cell))
	var observer: Node2D = ui.roster.unit_at(OBSERVER)
	var area := capture_area(ui.actor, victims[1])
	var capture := not folder.is_empty() and player == "druid" and not airborne
	if capture:
		for i in range(16):
			await process_frame
			capture_frame("hammer", i, area)
	check(ui.combat.start(ui.actor, TARGET), "Hammer starts against a row of three units")
	var source_frames := [30, 30, {"elf":36, "druid":40, "eirvanna":21}[friendly]]
	var contact := -1
	var first_white := -1
	var observed_white := 0
	var landed_at := 0.0
	for frame in range(1200):
		await process_frame
		if capture and (contact < 0 or frame < contact + 39): capture_frame("hammer", frame + 16, area)
		if not ui.combat.busy: break
		if not ui.combat.pending.resolved: continue
		if contact < 0:
			contact = frame
			landed_at = observer.elapsed
			for unit in victims:
				check(ui.roster.records[unit].health == 5 - ui.roster.records[ui.actor].attack_power and unit.clip_name.ends_with("hit"), "All three hammer victims react to exactly one damage event")
		var age: float = observer.elapsed - landed_at
		if age < Unit.FEEDBACK_END - .00001:
			var white := age >= Unit.POSE_HOLD_SECONDS - .00001
			for i in range(victims.size()):
				var unit := victims[i]
				check(flashing(unit) == white and unit.clips[unit.clip_name].frames[unit.sprite.frame] == source_frames[i], "Hammer victims share the same colored and white intervals on their own poses")
			check(not flashing(ui.actor) and not flashing(observer), "The hammer caster and observer keep their palette")
			if white:
				if first_white < 0: first_white = frame
				observed_white += 1
	for unit in victims: check(not flashing(unit), "Hammer hit releases every victim")
	check(contact >= 0 and first_white > contact and observed_white > 0 and not ui.combat.busy, "Hammer feedback finishes once for the whole row")
	print("Impact ", player, "/hammer air=", airborne, " contact=", contact, " first_white=", first_white, " white_frames=", observed_white)

func check_staff_push_recovery() -> void:
	await setup([
		{"template":"eirvanna", "weapon":"weapon_staff", "cell":Vector2i(1,3)},
		{"template":"goblin_raider", "cell":Vector2i(4,3), "health":3},
		{"template":"elf", "cell":OBSERVER}])
	var goblin: Node2D = ui.enemy
	var observer: Node2D = ui.roster.unit_at(OBSERVER)
	var cast_at: float = observer.elapsed
	check(ui.combat.start(ui.actor, TARGET), "The opening staff can push a healthy goblin")
	for frame in 900:
		await process_frame
		if ui.combat.pending.get("resolved", false): break
	check(ui.actor.spell_active and ui.combat.pending.get("resolved", false) and ui.roster.records[goblin].health == 3, "The projectile pushes the goblin without damaging it")
	while ui.actor.anim_state != "idle" and observer.elapsed - cast_at < 7.0:
		check(ui.end_turn_button.disabled, "The button waits for the visible staff return")
		await process_frame
	check(absf(observer.elapsed - cast_at - 4.30) <= .035, "White's staff returns at source frame 129 at the original rate")
	check(not ui.end_turn_button.disabled, "The actual end-turn button is enabled on the recovered frame")
	check(not ui.actor.spell_active and goblin.displacement_time == 1.0 and ui.actor.anim_state == "idle" and goblin.anim_state == "idle", "The burst, slide and both bodies are settled at unlock")

func check_miss_and_environment() -> void:
	await setup([{"template":"elf", "cell":ORIGIN}, {"template":"goblin_raider", "cell":TARGET}])
	var attacker: Node2D = ui.enemy
	var profile: Dictionary = ui.goblin_phase.Rules.profile(ui.roster.records[attacker])
	check(ui.combat.start_enemy(attacker, Vector2i.RIGHT, 1, profile), "Enemy swings into an empty tile")
	for frame in range(360):
		await process_frame
		if not ui.combat.busy or ui.combat.pending.resolved: break
	var at_contact: float = attacker.clip_time
	var missed_at: float = attacker.elapsed
	await process_frame
	check(ui.combat.last_result.damage.is_empty() and attacker.clip_time > at_contact and not flashing(ui.actor), "A whiff has no contact hold")
	var clip: Dictionary = attacker.clips.sword
	var remaining: float = clip.frames.size() / float(clip.fps) - at_contact
	while ui.combat.busy and attacker.elapsed - missed_at <= remaining + .2:
		check(absf(attacker.clip_time - at_contact - (attacker.elapsed - missed_at)) < .001, "Every visible goblin recovery frame advances at 1×")
		await process_frame
	check(not ui.combat.busy and absf(attacker.elapsed - missed_at - remaining) <= .035, "The goblin finishes its full authored swing")
	ui.combat.damage_spawn_blocker(ui.actor)
	check(not flashing(ui.actor) and ui.actor_health == 2, "Blocker damage starts with a colored reaction")
	for frame in range(60):
		await process_frame
		if flashing(ui.actor): break
	check(flashing(ui.actor), "The emergence blocker flashes after recoiling")
	await setup([{"template":"elf", "cell":ORIGIN, "attack_power":0}, {"template":"dragon", "cell":TARGET, "health":1}])
	var dragon: Node2D = ui.enemy
	check(ui.combat.start(ui.actor, TARGET), "Zero-power sword starts a free push")
	for frame in range(360):
		await process_frame
		if not ui.combat.busy or ui.combat.pending.resolved: break
	check(ui.combat.last_result.damage.get(dragon) == 0 and not flashing(dragon), "A push with zero HP loss keeps its normal palette")
	at_contact = ui.actor.clip_time
	await process_frame
	check(ui.actor.clip_time > at_contact and dragon.displacement_time > 0.0, "A free zero-damage push keeps moving through contact")
	for frame in range(1200):
		if not ui.combat.busy: break
		await process_frame
	ui.combat.damage_spawn_blocker(dragon)
	var fall_duration: float = dragon.reaction_remaining()
	var contact_time := -1.0
	var first_draw := -1.0
	var last_draw := -1.0
	for frame in range(1200):
		await process_frame
		if contact_time < 0.0: contact_time = ui.actor.elapsed
		var since_contact: float = ui.actor.elapsed - contact_time
		if not is_instance_valid(dragon) or not ui.roster.records.has(dragon):
			check(since_contact >= fall_duration - 0.00001, "The dying dragon stays through the entire defeat animation")
			break
		var should_flash := since_contact >= Unit.POSE_HOLD_SECONDS - .00001 and since_contact < Unit.FEEDBACK_END - .00001
		check(flashing(dragon) == should_flash, "Lethal environment damage has the same colored lead, hold and white interval")
		if flashing(dragon):
			if first_draw < 0.0: first_draw = ui.actor.elapsed
			last_draw = ui.actor.elapsed
	check(first_draw >= 0.0 and last_draw >= first_draw and not ui.roster.records.has(dragon), "Lethal blocker cleanup follows the fall")
	check(last_draw - first_draw < Unit.HIT_FLASH_SECONDS, "Environment flash has the normal duration")

func check_collision_with_attacker(staff: bool) -> void:
	var weapon := "weapon_staff" if staff else "weapon_sword"
	var origin := TARGET - Vector2i.RIGHT * 2 if staff else ORIGIN
	await setup([
		{"template":"elf", "cell":origin, "weapon":weapon, "unit_type":"空中", "health":1},
		{"template":"goblin_raider", "cell":ORIGIN if staff else TARGET, "health":6, "max_health":6}])
	var attacker: Node2D = ui.actor
	if not staff: ui.roster.records[attacker].forge_modifiers = {"pull_instead_of_push":true}
	check(ui.combat.start(attacker, TARGET), "Attack starts into a possible collision with its source")
	var white_frames := 0
	for frame in range(1200):
		await process_frame
		if not ui.combat.busy: break
		if flashing(attacker):
			white_frames += 1
			var clip: Dictionary = attacker.clips[attacker.clip_name]
			check(attacker.clip_name == "air_defeat" and clip.frames[attacker.sprite.frame] == 24, "The damaged attacker holds its own falling pose only once")
			check(is_equal_approx(attacker.clip_time, clip.frames.find(24.0) / float(clip.fps)), "The attacker's incoming frame is not counted twice")
	check(white_frames > 0 and not ui.combat.busy and ui.roster.records[attacker].health == 0 and attacker.clip_hold, "A lethal self-collision finishes its flash and attack: " + weapon)

func check_skipped_contact_frames() -> void:
	for kind in ["elf", "goblin_archer", "dragon", "eirvanna"]:
		var enemy_attacks: bool = kind in ["goblin_archer", "dragon"]
		var spell: bool = kind == "eirvanna"
		var target := Vector2i(4, 3) if spell else TARGET
		await setup([
			{"template":"eirvanna" if spell else "elf", "weapon":"weapon_staff" if spell else "weapon_bow", "cell":ORIGIN},
			{"template":kind if enemy_attacks else "goblin_raider", "cell":target, "health":5, "max_health":5}])
		var attacker: Node2D = ui.enemy if enemy_attacks else ui.actor
		var victim: Node2D = ui.actor if enemy_attacks else ui.enemy
		var hp: int = ui.roster.records[victim].health
		attacker.set_process(false)
		victim.set_process(false)
		if enemy_attacks:
			var profile: Dictionary = ui.goblin_phase.Rules.profile(ui.roster.records[attacker])
			check(ui.combat.start_enemy(attacker, Vector2i.LEFT, 1, profile), "Enemy starts before the simulated long frame")
		else:
			check(ui.combat.start(attacker, target), "Player starts before the simulated long frame")
		var clip: Dictionary = attacker.clips[attacker.clip_name]
		var cue := float(clip.impact) / float(clip.fps)
		if spell:
			attacker._process(cue + .01)
			check(attacker.spell_active, "Staff has released the projectile")
		else:
			attacker._process(cue - .01)
		check(ui.roster.records[victim].health == hp, "No damage before the skipped contact frame")
		attacker._process(1.0)
		check(ui.combat.pending.resolved and ui.roster.records[victim].health < hp and victim.clip_name == "hit" and not flashing(victim), "The long frame presents one colored recoil")
		if spell:
			check(attacker.spell_active and attacker.spell_t == Unit.SPELL_IMPACT_PHASE, "A skipped landing still draws the opening burst")
		else:
			var source_frame := 29 if kind == "dragon" else 108
			check(clip.frames[attacker.sprite.frame] == source_frame, "Bow and roar hold their authored contact even when a frame skips past it")

func check_dragon_intercepts_arrow() -> void:
	await setup([
		{"template":"elf", "cell":ORIGIN},
		{"template":"goblin_archer", "cell":Vector2i(5,3)},
		{"template":"dragon", "cell":TARGET}])
	var archer: Node2D = ui.enemy
	var dragon: Node2D = ui.roster.unit_at(TARGET)
	var player_hp: int = ui.roster.records[ui.actor].health
	var hp: int = ui.roster.records[dragon].health
	var facing: Vector2i = dragon.facing_dir
	var profile: Dictionary = ui.goblin_phase.Rules.profile(ui.roster.records[archer])
	check(ui.combat.start_enemy(archer, Vector2i.LEFT, 3, profile), "Archer aims down a line blocked by its own dragon")
	var incoming := -1
	var first_white := -1
	var recovered := false
	var capture := not folder.is_empty()
	var area := capture_area(archer, dragon)
	var before := PackedByteArray()
	for frame in range(1200):
		await process_frame
		if capture and archer.clip_time >= 3.2 and (incoming < 0 or frame <= incoming + 76):
			capture_frame("dragon-hit", frame, area)
		if not ui.combat.busy: break
		if not ui.combat.pending.resolved:
			check(ui.roster.records[dragon].health == hp and not flashing(dragon), "The dragon keeps flying while the bow is drawn")
			if archer.sprite.frame == 35: before = body_mask(dragon)
			continue
		if incoming < 0:
			incoming = frame
			check(ui.roster.records[dragon].health == hp - 1 and ui.roster.records[ui.actor].health == player_hp, "Only the dragon that intercepted the arrow takes damage")
			check(dragon.clip_name == "hit" and dragon.clips.hit.frames[dragon.sprite.frame] == 11 and not flashing(dragon), "Dragon shows its authored recoil when the arrow is released")
			check(not before.is_empty() and body_mask(dragon) != before, "Dragon changes silhouette in that same rendered frame")
		check(dragon.facing_dir == facing and Board.from_world(dragon.position) == TARGET, "Interception preserves the dragon's tile and facing")
		if flashing(dragon) and first_white < 0:
			first_white = frame
			check(dragon.clips.hit.frames[dragon.sprite.frame] == 11, "White flash holds the authored dragon recoil")
			check_body_pixels(dragon)
		if dragon.clip_name == "hit" and dragon.clips.hit.frames[dragon.sprite.frame] >= 41:
			recovered = true
	check(incoming >= 0 and first_white > incoming and recovered and dragon.anim_state == "idle" and not flashing(dragon) and not ui.combat.busy, "Dragon follows its recovery back into flight and unlocks combat")
	print("Dragon intercept contact=", incoming, " first_white=", first_white)

func check_reaction_variants() -> void:
	await setup([
		{"template":"goblin_raider", "cell":TARGET},
		{"template":"goblin_archer", "cell":Vector2i(5,4)},
		{"template":"druid", "cell":ORIGIN},
		{"template":"eirvanna", "cell":OBSERVER},
		{"template":"dragon", "cell":Vector2i(6,5)},
		{"template":"elf", "cell":Vector2i(4,1)}])
	for unit in ui.roster.records:
		unit.set_process(false)
		for airborne in ([false, true] if ui.roster.records[unit].kind == "player" else [unit.airborne]):
			unit.set_unit_type_visual("空中" if airborne else "陆地")
			var directions := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP] if unit.character_id == "dragon" else [unit.facing_dir]
			for direction in directions:
				unit.set_facing_dir(direction)
				await check_reaction_poses(unit, direction)

func check_reaction_poses(unit: Node2D, facing: Vector2i) -> void:
	for reaction in ["chest", "head", "defeat"]:
		unit.play_reaction(reaction == "defeat", reaction)
		unit.start_hit_feedback(true)
		var clip: Dictionary = unit.clips[unit.clip_name]
		var pose: int = unit.sprite.frame
		check(pose > 0 and pose == clip.get("recoil_frame", -1) and not flashing(unit), "The authored recoil appears at contact: %s/%s" % [unit.character_id, unit.clip_name])
		if unit.character_id == "dragon":
			var expected_source := 25 if reaction == "defeat" else 11
			check(clip.frames[pose] == expected_source and unit.facing_dir == facing and unit.sprite.texture == clip.views[unit.view_mode].resource, "Dragon uses its own source pose in the original facing")
			if not folder.is_empty() and reaction != "head":
				await process_frame
				image_at(unit).save_png(folder.path_join("view-%s-%d-%d.png" % [reaction, facing.x, facing.y]))
		unit._process(Unit.POSE_HOLD_SECONDS + .001)
		check(flashing(unit) and unit.sprite.frame == pose, "The same bent or falling pose turns white")
		unit._process(8.0)
		check(not flashing(unit) and (unit.clip_hold if reaction == "defeat" else unit.anim_state == "idle"), "Servicing a long frame completes the authored reaction")

func run() -> void:
	root.size = Vector2i(1280,720)
	if not folder.is_empty(): DirAccess.make_dir_recursive_absolute(folder)
	for player in ["elf", "eirvanna", "druid"]:
		for airborne in [false, true]:
			for weapon in ["sword", "bow"]: await check_contact_clip(weapon, player, airborne)
			await check_staff(player, airborne)
			await check_hammer(player, airborne)
	for weapon in ["sword", "bow", "roar"]: await check_contact_clip(weapon, "elf", false, true)
	await check_skipped_contact_frames()
	await check_dragon_intercepts_arrow()
	await check_staff_push_recovery()
	await check_miss_and_environment()
	await check_collision_with_attacker(false)
	await check_collision_with_attacker(true)
	await check_reaction_variants()
	print("Hit feedback failures=%d" % failures)
	quit(1 if failures else 0)
