extends SceneTree
const Level = preload("res://levels/level_data.gd")
const Board = preload("res://battle/board/board_state.gd")
var failures := 0
var editor
var stage := SubViewport.new()
var folder := "res://../docs/art/battle/inline-playtest"
func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
	if not ok: failures += 1; push_error(label)
func settle() -> void:
	for i in range(5): await process_frame
	while stage.has_meta(&"screen_fade"): await process_frame
func click(button: Button) -> void:
	await click_at(button.get_global_rect().get_center())
func left_at(p: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = p
	event.global_position = p
	event.pressed = down
	stage.push_input(event, true)
func click_at(p: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = p
	motion.global_position = p
	stage.push_input(motion,true)
	for pressed in [true,false]:
		left_at(p, pressed)
		await settle()
func shot(name: String) -> void:
	await settle()
	RenderingServer.force_draw(false)
	stage.get_texture().get_image().save_png(folder.path_join(name+".png"))
func drain(ui: Control) -> void:
	# 多名地精依次出手、受击、钻出，再规划下一轮；实机一轮可超过十秒。
	var deadline := Time.get_ticks_msec() + 30000
	while editor._battle_is_animating(ui) and Time.get_ticks_msec() < deadline: await process_frame
	await settle()
	check(not editor._battle_is_animating(ui),"Combat transition completes")

func capture_commands(area: Rect2i, filename: String) -> void:
	RenderingServer.force_draw(false)
	var image := stage.get_texture().get_image()
	var crop := image.get_region(area.intersection(Rect2i(Vector2i.ZERO,image.get_size())))
	crop.resize(crop.get_width() * 2, crop.get_height() * 2, Image.INTERPOLATE_NEAREST)
	crop.save_png(folder.path_join(filename+".png"))

func check_crest_face(button: Button, gray: bool) -> void:
	RenderingServer.force_draw(false)
	var image := stage.get_texture().get_image()
	var rect := Rect2i(button.get_global_rect())
	var face: Rect2 = button.face_rect()
	var source: Image = button.ATLAS.get_image().get_region(button.atlas_region())
	var inverse := button.get_global_transform_with_canvas().affine_inverse()
	check(button.gray == gray, "Only the foreground uses the disabled palette")
	# Godot 绘制 Control 时将其原点取整，查询到的全局变换仍保留小数。
	var origin := button.get_global_rect().position
	var snap_delta := origin - origin.round() if stage.gui_snap_controls_to_pixels else Vector2.ZERO
	var compared := 0
	var matching := 0
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var local := inverse * (Vector2(x + 0.5, y + 0.5) + snap_delta)
			var texel := (local - face.position) / face.size * Vector2(source.get_size())
			# 最近邻在两源像素的交线上可任取一侧，只对照落在像素内部的采样。
			if absf(texel.x - roundf(texel.x)) < 0.001 or absf(texel.y - roundf(texel.y)) < 0.001: continue
			var uv := Vector2i(texel.floor())
			if not Rect2i(Vector2i.ZERO, source.get_size()).has_point(uv): continue
			if (Vector2(uv) + Vector2(0.5, 0.5)).distance_to(Vector2(source.get_size()) * 0.5) > 19.5: continue # 外圈沿正圆显示，中心图案保留原图集像素。
			var expected := source.get_pixelv(uv)
			if expected.a < 0.99: continue
			expected = expected.lightened(clampf(button._pose.z, 0.0, 1.0))
			var pixel := image.get_pixel(x, y)
			if maxf(absf(pixel.r - expected.r), maxf(absf(pixel.g - expected.g), absf(pixel.b - expected.b))) < 0.02:
				matching += 1
			compared += 1
	check(compared > 300 and matching > compared * 0.93, "GPU button reproduces the authored symbol in its active or grayscale state (%d/%d)" % [matching, compared])

func check_spent_notice(ui: Control, point: Vector2, unit: Node2D, area: Rect2i) -> void:
	var notice: Label = ui.action_notice
	left_at(point, true)
	check(notice.visible and notice.head_row == ui.roster.records[unit].row and notice.text == "本回合已行动", "A press displays the notice above the clicked player")
	check(ui.selected and ui.actor == unit and unit.selected and not ui.action_arc.visible and ui.action_balls.all(func(ball): return not ball.visible), "Clicking a spent player selects that unit with its commands closed")
	var dossier = ui.unit_tooltip
	check(dossier.acted_label.is_visible_in_tree() and dossier.heading.text == ui.roster.records[unit].name and dossier.health.text == "%d/%d" % [ui.roster.records[unit].health, ui.roster.records[unit].max_health], "Mouse-down immediately pins the spent player's portrait and live stats")
	var start_y := notice.position.y
	var first := notice.get_global_rect()
	check(absf(first.get_center().x - notice.head_row.position.x) < 2 and first.end.y < notice.head_row.position.y, "The caption is centered above this player's health")
	await process_frame
	capture_commands(area, "action-notice")
	var pixels := stage.get_texture().get_image().get_region(Rect2i(notice.get_global_rect()))
	var ink := 0
	for y in pixels.get_height():
		for x in pixels.get_width():
			var c := pixels.get_pixel(x, y)
			if c.is_equal_approx(Color("f6dea8")): ink += 1
	check(ink >= 15, "The pixel-font caption is actually rendered at the head anchor")
	await create_timer(0.64).timeout
	check(notice.visible and notice.modulate.a < 0.85 and notice.modulate.a > 0.10 and notice.position.y < start_y, "Holding the button lets the text rise and fade")
	var age_before_release: float = notice.age
	left_at(point, false)
	check(notice.age == age_before_release, "Mouse-up does not retrigger the notice")
	capture_commands(area, "action-notice-fading")
	left_at(point, true)
	check(notice.visible and notice.age == 0 and is_equal_approx(notice.modulate.a, 1.0), "A new press restarts feedback once")
	left_at(point, false)
	await create_timer(1.0).timeout
	check(not notice.visible and not notice.is_processing() and ui.selected and ui.selection_tile.visible and dossier.acted_label.is_visible_in_tree(), "After the caption fades, selection and the spent portrait remain")
	capture_commands(area, "action-notice-cleared")

func check_player_attack_turn() -> void:
	editor.free()
	Engine.time_scale = 1.0
	root.size = Vector2i(1280,720)
	var level := Level.new()
	var first := Vector2i(3,2)
	var ally := Vector2i(1,2)
	var target := Vector2i(5,2)
	level.units.assign([
		{"template":"eirvanna","cell":first,"weapon":"weapon_staff","attack_power":1},
		{"template":"druid","cell":ally,"weapon":"weapon_staff","attack_power":1},
		{"template":"goblin_raider","cell":target,"movement_power":0,"health":8,"max_health":8},
		{"template":"goblin_raider","cell":Vector2i(7,7),"movement_power":0}])
	editor = load("res://level_editor/level_editor.tscn").instantiate()
	editor.level = level
	stage.add_child(editor)
	await settle()
	await click(editor.playtest_button)
	if not is_instance_valid(editor.playtest_scene):
		check(false, "The two-player draft must enter the same-window playtest")
		return
	var ui: Control = editor.playtest_scene.get_node("AttackInteraction")
	ui.goblin_phase.rng.seed = 16
	for unit in ui.deployment.units:
		await click(ui.deployment.buttons[unit])
		await click_at(ui._screen_point(Board.to_world(first if unit.character_id == "eirvanna" else ally)))
	await click(ui.end_turn_button)
	await drain(ui)
	var caster: Node2D = ui.roster.unit_at(first)
	var partner: Node2D = ui.roster.unit_at(ally)
	var victim: Node2D = ui.roster.unit_at(target)
	if caster == null or partner == null or victim == null or ui.is_deploying():
		check(false,"Two deployed players and a stationary target are present")
		return
	var caster_point: Vector2 = ui._screen_point(caster.position + Vector2(0,-8))
	var partner_point: Vector2 = ui._screen_point(partner.position + Vector2(0,-8))
	var target_point: Vector2 = ui._screen_point(victim.position + Vector2(0,-8))
	# 同样拿法杖的两名队友，只有一个装备了主动符文。
	ui.roster.apply_party_loadout([
		{"weapon":"weapon_staff","forge_modifiers":{"weapon_id":"weapon_staff","safe_collector":true}},
		{"weapon":"weapon_staff","forge_modifiers":{"weapon_id":"weapon_staff","slime_pull_skill":true}}])
	await click_at(partner_point)
	await create_timer(0.24).timeout
	check(ui.actor == partner and ui.action_balls == [ui.attack_button, ui.heal_button, ui.skill_button, ui.cancel_button] and ui.skill_button.visible, "The ally with an active rune has four commands")
	check_crest_face(ui.skill_button, true)
	var skill_center: Vector2 = ui.skill_button.get_global_rect().get_center()
	left_at(skill_center, true)
	await settle()
	check(ui.skill_button.feedback == ui.skill_button.Feedback.HELD and not ui.action_notice.visible, "The equipped rune also waits while its gray plate is held")
	left_at(skill_center, false)
	check(ui.action_notice.text == ui.PULL_UNAVAILABLE and ui.combat.can_attack(partner), "Releasing the unavailable skill explains it and preserves the action")
	await click_at(caster_point)
	await create_timer(0.24).timeout
	check(ui.actor == caster and not ui.attack_button.disabled and ui.action_balls == [ui.attack_button, ui.heal_button, ui.cancel_button] and not ui.skill_button.visible, "A passive rune leaves attack, heal and cancel")
	check(ui.heal_button.disabled and ui.heal_button.gray, "A full-health player sees a disabled heal command")
	await click(ui.heal_button)
	check(ui.action_notice.text == "生命已满" and ui.combat.can_attack(caster), "At full HP the heal click explains why and preserves the attack")
	var area := Rect2i(caster_point, Vector2i.ONE)
	for weapon in ui.WeaponTargeting.IDS:
		ui.set_weapon(weapon)
		check(ui.roster.records[caster].weapon == weapon and caster.equipped_weapon == weapon and ui.weapon_id == weapon and ui.attack_button.symbol_id == "weapon_sword", "Changing equipment updates the actual weapon and keeps the common attack command")
		await process_frame
		check_crest_face(ui.attack_button, false)
	ui.set_weapon("weapon_staff")
	await process_frame
	for ball in ui.action_balls:
		check(ball.text.is_empty() and ball.find_children("*", "Label", true, false).is_empty(), "The command contains no text")
		area = area.merge(Rect2i(ball.get_global_rect()))
		check_crest_face(ball, ball == ui.heal_button)
	area = area.grow(26)
	capture_commands(area, "action-crest-ready")
	var button_point: Vector2 = ui.attack_button.get_global_rect().get_center()
	left_at(button_point, true)
	await settle()
	check(not ui.targeting and not ui.attack_button.gray and ui.attack_button.feedback == ui.attack_button.Feedback.HELD, "Holding Attack depresses its gray plate and keeps the equipped icon active")
	check_crest_face(ui.attack_button, false)
	capture_commands(area, "action-crest-pressed")
	left_at(button_point, false)
	check(ui.targeting, "Releasing Attack starts aiming before the closing animation finishes")
	await click_at(target_point)
	check(ui.attack_button.disabled and not ui.combat.can_attack(caster),"A confirmed cast immediately spends this player's attack")
	await drain(ui)
	check(ui.roster.records[victim].health == 7, "First cast hits once")
	check(not ui.action_notice.visible and ui.selected and ui.unit_tooltip.acted_label.is_visible_in_tree() and ui.action_balls.all(func(b): return not b.visible), "Finishing a cast keeps the spent dossier selected and closes commands")
	await click_at(partner_point)
	check(not ui.unit_tooltip.acted_label.visible and not ui.attack_button.disabled and ui.combat.can_attack(partner),"Switching to a ready teammate restores the color portrait and independent attack")
	await check_spent_notice(ui, caster_point, caster, area)
	await click_at(target_point)
	await drain(ui)
	check(ui.roster.records[victim].health == 7,"A second click on the same target deals no damage")
	check(not ui.combat.start(caster,target),"The combat entry also rejects a second cast")
	await drain(ui)
	await click_at(partner_point)
	await click(ui.attack_button)
	check(ui.targeting and first in ui.attack_cells, "A spent teammate remains a valid staff target for another player")
	await click_at(target_point)
	await drain(ui)
	check(ui.roster.records[victim].health == 6 and not ui.combat.can_attack(partner),"The second character gets exactly one attack of its own")
	await click(ui.end_turn_button)
	await drain(ui)
	await click_at(caster_point)
	check(ui.goblin_phase.round_index == 2 and not ui.unit_tooltip.acted_label.visible and ui.unit_tooltip.portrait.material == null and not ui.attack_button.disabled and not ui.attack_button.gray and ui.combat.can_attack(partner),"Next player turn restores portrait color and both characters' attacks")
	await click(ui.attack_button)
	await click_at(target_point)
	await drain(ui)
	check(ui.roster.records[victim].health == 5 and not ui.combat.can_attack(caster),"A fresh turn permits one more hit")
	var ally_hp: int = ui.roster.records[caster].health
	await click_at(partner_point)
	await click(ui.attack_button)
	await click_at(caster_point)
	check(ui.combat.busy and not ui.action_notice.visible, "A click on the spent teammate during aiming confirms the shot")
	await drain(ui)
	check(ui.roster.records[caster].health == ally_hp - 1, "The aiming click damaged the intended teammate")
	check(ui.combat.heal_self(caster) == 0, "Taking damage after attacking cannot reopen healing in the same round")
	print("Staff target HP after two player turns=", ui.roster.records[victim].health)
	await check_healing(ui, caster, partner)

func check_healing(ui: Control, caster: Node2D, partner: Node2D) -> void:
	await click(ui.end_turn_button)
	await drain(ui)
	ui.roster.edit(caster, "max_health", 5)
	ui.roster.edit(caster, "health", 1)
	var here: Vector2 = ui._screen_point(caster.position + Vector2(0, -8))
	await click_at(here)
	await create_timer(0.24).timeout
	var before: int = ui.roster.records[partner].health
	ui.roster.edit(caster, "statuses", ["dust"])
	await settle()
	await click(ui.heal_button)
	check(ui.combat.heal_block_reason(caster) == &"dust" and ui.actor_health == 1 and not ui.combat.has_acted_this_round(caster), "Dust prevents healing without spending the action")
	ui.roster.edit(caster, "statuses", [])
	await settle()
	# 当前资料默认收起，说明需从实际头像入口展开后才能查看。
	if not ui.unit_tooltip.expanded: await click(ui.unit_tooltip.portrait_button)
	ui.update_info_panel(ui.heal_button.get_global_rect().get_center())
	check(ui.info_panel.content_key == "heal" and ui.info_panel.description.text.contains("恢复 1 点"), "Heal advertises exactly one HP")
	check_crest_face(ui.heal_button, false)
	await click(ui.heal_button)
	check(ui.actor_health == 2 and ui.roster.records[partner].health == before and ui.action_notice.text == "生命 +1", "A five-HP player at one health heals exactly one, on self only")
	check(ui._ball_at(ui.heal_button.get_global_rect().get_center()) == -1, "Healing immediately retires the hit area as the face springs back")
	await create_timer(0.25).timeout
	check(ui.moves_left == 1 and not ui.action_arc.visible and not ui.attack_button.visible and not ui.heal_button.visible and not ui.combat.can_attack(caster), "Healing closes the arc and commands and keeps the independent move")
	check(ui.combat.heal_self(caster) == 0 and not ui.combat.start(caster, Board.from_world(caster.position) + Vector2i(2, 0)), "Repeat healing and attacking are both rejected")
	await click_at(ui._screen_point(partner.position + Vector2(0,-8)))
	await click_at(here)
	check(ui.actor == caster and ui.selected and not ui.reachable.is_empty() and not ui.heal_button.visible, "Reselecting a healed player offers only its remaining move")
	var next_cell: Vector2i = ui.reachable.keys()[0]
	await click_at(ui._screen_point(Board.to_world(next_cell)))
	await drain(ui)
	check(Board.from_world(caster.position) == next_cell and ui.moves_left == 0 and not ui.heal_button.visible, "The remaining move executes without reopening commands")
	ui.roster.edit(partner, "max_health", 5)
	ui.roster.edit(partner, "health", 4)
	await click_at(ui._screen_point(partner.position + Vector2(0,-8)))
	next_cell = ui.reachable.keys()[0]
	await click_at(ui._screen_point(Board.to_world(next_cell)))
	await drain(ui)
	await click(ui.heal_button)
	check(ui.roster.records[partner].health == 5 and ui.action_notice.text == "生命 +1" and ui.selected and ui.unit_tooltip.acted_label.is_visible_in_tree(), "Moving then healing keeps the spent dossier and caps health")
	ui.roster.edit(caster, "health", 0)
	check(ui.combat.heal_block_reason(caster) == &"dying" and ui.combat.heal_self(caster) == 0, "A dying character cannot self-heal")

func check_projection(ui: Control, label: String) -> void:
	var origin: Vector2 = ui._screen_point(Board.ORIGIN)
	var forward: Vector2 = ui._screen_point(Board.to_world(Vector2.RIGHT)) - origin
	var left: Vector2 = ui._screen_point(Board.to_world(Vector2.DOWN)) - origin
	check(is_equal_approx(forward.y / forward.x,0.75) and left.is_equal_approx(Vector2(-forward.x,forward.y)),label + " tile angle")
	for x in range(8):
		for y in range(8):
			var center := origin + forward * x + left * y
			for offset in [Vector2.ZERO,forward * 0.48,left * -0.48,(forward - left) * 0.48]:
				check(Board.from_world(ui._world_point(center + offset)) == Vector2i(x,y),label + " screen pick " + str(Vector2i(x,y)))

func check_emergence_pixels(ui: Control) -> void:
	var waves = ui.goblin_phase.reinforcements
	var view: SubViewport = ui.host.view
	await process_frame
	await RenderingServer.frame_post_draw
	var shown := view.get_texture().get_image()
	waves.hide()
	await process_frame
	await RenderingServer.frame_post_draw
	var hidden := view.get_texture().get_image()
	for cell: Vector2i in waves.pending:
		var center := Vector2i(view.canvas_transform * Board.to_world(Vector2(cell)))
		var changed := 0
		for x in range(-9,10):
			for y in range(-6,7):
				var p := center + Vector2i(x,y)
				var color := shown.get_pixelv(p)
				var ground := hidden.get_pixelv(p)
				# 边缘格会叠加紫色上射激光，最终色不一定仍是棕色；
				# 检查相同背景上的三通道变暗，验证裂纹实际可见。
				if ground.r - color.r > .10 and ground.g - color.g > .08 and ground.b - color.b > .05:
					changed += 1
		check(changed >= 3, "The animated fissure remains visible through boundary tint at " + str(cell))
	waves.show()

func check_archer_opening() -> void:
	editor.queue_free()
	await settle()
	root.size = Vector2i(1280,720)
	var objective := Vector2i(4,4)
	var level := Level.new()
	level.units.assign([{"template":"elf","cell":Vector2i(1,1)},
		{"template":"goblin_archer","cell":Vector2i(7,4)}, {"template":"goblin_archer","cell":Vector2i(6,5)}])
	level.cells = {objective: {"collector":true}, Vector2i(0,7): {"collector":true}}
	editor = load("res://level_editor/level_editor.tscn").instantiate()
	editor.level = level
	stage.add_child(editor)
	await settle()
	await click(editor.playtest_button)
	var battle: Control = editor.playtest_scene
	if not is_instance_valid(battle):
		check(false, "The archer draft must enter the same-window playtest")
		return
	var ui: Control = battle.get_node("AttackInteraction")
	check_projection(ui,"Inline battle")
	var ai = ui.goblin_phase
	ai.rng.seed = 24
	check(ui.deployment.place(Vector2i(1,1)), "Deploy the player in the two-archer reproduction")
	await settle()
	await click(ui.end_turn_button)
	await drain(ui)
	var arrows: Array[Dictionary] = ui.enemy_attack_previews()
	var positions := []
	check(arrows.size() == 2 and ai.phase == "telegraph", "Both archers telegraph in the editor")
	for arrow in arrows:
		check(arrow.aim == objective, "Both visible arrowheads land on the collector")
		positions.append([arrow.origin, arrow.aim])
	var original_archers: Array = ai._goblins()
	var hp: Array = []
	for unit in original_archers:
		hp.append(ui.roster.records[unit].health)
	var state = battle.view.get_child(0).state
	check(hp == [3,3] and state.terrain_health(objective) == 1, "Planning leaves all health intact")
	await check_emergence_pixels(ui)
	await shot("two-archer-intents")
	await click(ui.end_turn_button)
	await drain(ui)
	hp.clear()
	for unit in original_archers:
		hp.append(ui.roster.records[unit].health)
	check(hp == [3,3] and state.terrain_health(objective) == 0, "Ending turn destroys collector without injuring either archer")
	check(ai.round_index == 2 and ai.phase == "telegraph", "Next round begins through normal editor controls")
	print("Two archers: arrows=", positions, " hp=", hp, " collector=", state.terrain_health(objective), " round=", ai.round_index)

func run() -> void:
	Engine.time_scale = 8
	root.size = Vector2i(1280,720)
	# 在同一真实窗口显示试玩，向其渲染视口直接送入 GUI 事件，系统鼠标不打断跨帧按压。
	stage.size = root.size
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	stage.notify_mouse_entered()
	root.size_changed.connect(func(): stage.size = root.size)
	var display := TextureRect.new()
	display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	display.texture = stage.get_texture()
	root.add_child(display)
	display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if OS.has_environment("INLINE_PLAYTEST_CAPTURE_DIR"): folder = OS.get_environment("INLINE_PLAYTEST_CAPTURE_DIR")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var level := Level.new()
	level.units.assign([{"template":"elf","cell":Vector2i(2,3)}, {"template":"goblin_raider","cell":Vector2i(4,3)}])
	level.cells = {Vector2i(5,5):{"surface":"sand"}}
	editor = load("res://level_editor/level_editor.tscn").instantiate()
	editor.level = level
	stage.add_child(editor)
	await settle()
	check_projection(editor.interaction,"Level Editor")
	var draft_music: AudioStreamPlayer = editor.get_node("BattleMusic")
	check(not draft_music.playing,"Draft editor does not start battle music")
	editor.editor_panel.set_editing(true)
	editor.interaction.roster.paint(Vector2i(5,4),"water")
	var draft: Resource = editor.capture_level()
	var original_actor: Node2D = editor.interaction.actor
	var original_panel: Control = editor.editor_panel
	await shot("editing")
	await click(editor.playtest_button)
	await settle()
	check(is_instance_valid(editor.playtest_scene),"Actual play button starts same-window battle from edit mode")
	var battle: Control = editor.playtest_scene
	if not is_instance_valid(battle):
		quit(1)
		return
	var ui: Control = battle.get_node("AttackInteraction")
	check_projection(ui,"Inline battle")
	var playtest_music: AudioStreamPlayer = battle.get_node("BattleMusic")
	check(playtest_music.playing and not draft_music.playing,"Only the playable battle starts its music")
	var world = battle.view.get_child(0)
	check(world.state.deploying and ui.is_deploying(),"Playtest starts with deployment")
	check(world.ground.get_node("LaserBoundaryFront").is_visible_in_tree() and world.ground.get_node("LaserBoundaryRear").is_visible_in_tree(),"Both boundary curtains rise in playtest")
	check(editor.view.get_child(0).state.deploying,"Playtest does not change draft deployment phase")
	check(battle.get_window() == editor.get_window(),"No separate window")
	check(battle.size == editor.size and battle.position == Vector2.ZERO,"Battle fills current editor viewport")
	check(not editor.interaction.is_visible_in_tree() and not editor.interaction.can_process(),"Draft UI and input are paused")
	check(editor.view.render_target_update_mode == SubViewport.UPDATE_DISABLED,"Hidden editor viewport stops rendering")
	check(not ui.has_node("LevelEditorPanel") and ui.input_filter.is_null(),"Playtest has no GM shortcuts or placement tool")
	check(battle.view.get_child(0).state.get_cell(Vector2i(5,4)).surface == "water","Unsaved terrain edit is immediately playable")
	editor.playtest()
	check(editor.playtest_scene == battle,"Cannot launch a second active playtest")
	var key := InputEventKey.new(); key.keycode = KEY_F1; key.pressed = true
	stage.push_input(key,true)
	check(not original_panel.is_visible_in_tree(),"Editor shortcut cannot reopen paused GM")
	check(ui.deployment.place(Vector2i(2,3)),"Place draft hero before first enemy phase")
	await click(ui.end_turn_button)
	await settle()
	if editor._battle_is_animating(ui): check(editor.return_to_editor_button.disabled,"Return waits for active animation")
	await drain(ui)
	check(ui.goblin_phase.phase == "telegraph","Enemy actions work in current-window playtest")
	await click(ui.end_turn_button)
	await drain(ui)
	check(ui.actor_health == 2,"Real enemy attack affects playable copy")
	battle.view.get_child(0).state.set_cell(Vector2i(5,4),{"surface":"sand"})
	check(editor.capture_level().units == draft.units and editor.capture_level().cells == draft.cells,"Combat and terrain edits never alter frozen draft")
	await shot("playing")
	root.size = Vector2i(1600,900)
	await settle()
	check(battle.size == Vector2(1600,900),"Playtest follows host resize")
	check(Rect2(Vector2.ZERO,battle.size).encloses(editor.return_to_editor_button.get_global_rect()),"Return control remains in viewport")
	await click(editor.return_to_editor_button)
	await settle()
	check(not is_instance_valid(editor.playtest_scene),"Actual return button exits playtest")
	check(not is_instance_valid(playtest_music) and not draft_music.playing,"Returning to the draft removes the playtest music")
	check(editor.interaction.actor == original_actor and editor.editor_panel == original_panel,"Original draft nodes restored without recreation")
	check(editor.interaction.is_visible_in_tree() and editor.interaction.can_process() and editor.editor_panel.editing,"Original editing mode and input restored")
	check(editor.capture_level().units == draft.units and editor.capture_level().cells == draft.cells,"Returning preserves complete unsaved snapshot")
	await shot("returned")
	root.size = Vector2i(800,600)
	await settle()
	await click(editor.playtest_button)
	await settle()
	ui = editor.playtest_scene.get_node("AttackInteraction")
	check(ui.actor_health == 3 and ui.goblin_phase.phase == "deployment","Next play starts fresh deployment from draft")
	check(Rect2(Vector2.ZERO,Vector2(root.size)).encloses(editor.return_to_editor_button.get_global_rect()),"Return button fits small viewport")
	check(not editor.return_to_editor_button.get_global_rect().intersects(ui.end_turn_button.get_global_rect()),"Return and end-turn buttons do not overlap")
	await shot("playing-800")
	await click(editor.return_to_editor_button)
	await settle()
	check(editor.capture_level().units == draft.units,"Repeated play/return has no accumulated mutations")
	await check_archer_opening()
	await check_player_attack_turn()
	editor.free()
	# Give the audio thread a mix cycle to release the stopped playtest music before quitting.
	var audio_cleanup_deadline := Time.get_ticks_msec() + 100
	while Time.get_ticks_msec() < audio_cleanup_deadline:
		await process_frame
	print("Inline playtest failures=",failures)
	quit(1 if failures else 0)
