extends SceneTree
const Level = preload("res://levels/level_data.gd")
const Board = preload("res://battle/board/board_state.gd")
var failures := 0
var stage: SubViewport
var battle
var ui
func _initialize() -> void: run.call_deferred()
func check(ok: bool, message: String) -> void:
	if not ok: failures += 1; push_error(message)
func settle() -> void:
	for i in range(5): await process_frame
func click(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	stage.push_input(motion, true)
	for down in [true,false]:
		var e := InputEventMouseButton.new()
		e.position = point
		e.global_position = point
		e.button_index = MOUSE_BUTTON_LEFT
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		e.pressed = down
		stage.push_input(e,true)
		await settle()
func wait_enemy() -> void:
	var deadline := Time.get_ticks_msec()+8000
	while (ui.goblin_phase.busy or ui.goblin_phase.advancing) and Time.get_ticks_msec() < deadline: await process_frame
	await settle()
	check(not ui.goblin_phase.busy,"Enemy phase completes")

func check_zone_and_fallback() -> void:
	var level := Level.new()
	level.units.assign([{"template":"elf","cell":Vector2i(2,2),"unit_type":"空中"}])
	battle = load("res://battle/battle_scene.tscn").instantiate()
	battle.level = level
	stage.add_child(battle)
	await settle()
	battle.start_deployment()
	ui = battle.get_node("AttackInteraction")
	var deployment = ui.deployment
	var world = battle.view.get_child(0)
	for x in range(8):
		for y in range(8):
			var cell := Vector2i(x, y)
			var expected := x >= 1 and x <= 3 and y >= 1 and y <= 6
			check(deployment.legal(cell, ui.actor) == expected and (cell in world.deployment.valid_cells) == expected, "Default deployment and highlight at " + str(cell))
	check(world.deployment.valid_cells.size() == 18, "18 ordinary deployment cells on an empty board")
	await click(ui._screen_point(Board.to_world(Vector2(0,3))))
	check(not ui.actor.visible and ui.end_turn_button.disabled, "Real click on the outer left row cannot deploy")
	var dir := "res://../docs/art/battle/deployment-sand-20261203"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	world.deployment.set_process(false)
	world.deployment.pulse_time = world.deployment.pulse_seconds * 0.5
	world.deployment.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	stage.get_texture().get_image().save_png(dir + "/default-18.png")
	var marked: Image = battle.view.get_texture().get_image()
	world.deployment.hide()
	await process_frame
	await RenderingServer.frame_post_draw
	var unmarked: Image = battle.view.get_texture().get_image()
	for x in range(8):
		for y in range(8):
			var sample := Vector2i(battle.view.canvas_transform * Board.to_world(Vector2(x,y)))
			var green_added := marked.get_pixelv(sample).g - unmarked.get_pixelv(sample).g > 0.025
			check(green_added == deployment.legal(Vector2i(x,y), ui.actor), "Rendered green pixels match deployment at " + str(Vector2i(x,y)))
	world.deployment.show()
	world.deployment.set_process(true)
	await click(ui._screen_point(Board.to_world(Vector2(1,3))))
	check(ui.roster.unit_at(Vector2i(1,3)) == ui.actor, "Real click one row inward deploys the same actor")
	deployment.reset_placements()
	for pair in [[{"surface":"water"},true], [{"surface":"grass"},true], [{"surface":"grass","burning":true},false],
			[{"surface":"sand","sand_dust":true},true], [{"surface":"pit"},false]]:
		world.state.set_cell(Vector2i(1,3), pair[0])
		check(deployment.legal(Vector2i(1,3), ui.actor) == pair[1], "Deployment terrain for an airborne unit " + str(pair[0]))
	for x in range(1, 4):
		for y in range(1, 7):
			if x != 3 or y > 3:
				world.state.set_cell(Vector2i(x,y), {"surface":"stone"})
	check(world.deployment.valid_cells.size() == 3 and not deployment.legal(Vector2i(1,0), ui.actor), "Exactly three valid interior cells keep the ordinary zone")
	world.state.set_cell(Vector2i(3,3), {"surface":"stone"})
	check(world.deployment.valid_cells.size() == 4 and deployment.legal(Vector2i(1,0),ui.actor) and deployment.legal(Vector2i(1,7),ui.actor) and not deployment.legal(Vector2i(2,0),ui.actor), "Two remaining cells expand through the first complete fallback column")
	battle.queue_free()
	await settle()

func run() -> void:
	Engine.time_scale = 8
	root.size = Vector2i(1280,720)
	# 独立输入视口走完整 GUI 分发，桌面窗口的真实光标不会在跨帧按下和松开间抢走悬停。
	stage = SubViewport.new()
	stage.size = root.size
	stage.disable_3d = true
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	stage.notify_mouse_entered()
	var display := TextureRect.new()
	display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	display.texture = stage.get_texture()
	root.add_child(display)
	display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await check_zone_and_fallback()
	var level := Level.new()
	level.units.assign([{"template":"eirvanna","cell":Vector2i(1,2)}, {"template":"elf","cell":Vector2i(1,3)}, {"template":"goblin_raider","cell":Vector2i(6,3)}])
	level.cells = {Vector2i(1,1):{"obstacle":"rock"},Vector2i(1,2):{"collector":true},Vector2i(2,1):{"surface":"pit"},Vector2i(2,2):{"surface":"sand"}}
	# 初始角色位置是待部署数据，不与地形占位冲突。
	level.units[0].cell = Vector2i(0,2)
	battle = load("res://battle/battle_scene.tscn").instantiate(); battle.level = level
	stage.add_child(battle); await settle()
	ui = battle.get_node("AttackInteraction")
	battle.start_deployment(); await settle()
	var deploy = ui.deployment
	var world = battle.view.get_child(0)
	check(ui.roster.occupied().size() == 1 and ui.enemy.visible,"Only existing enemy occupies board before deployment")
	check(not ui.actor.visible and ui.end_turn_button.disabled,"Unplaced heroes hidden; completion disabled")
	check(world.ground.get_node("LaserBoundaryFront").is_visible_in_tree(),"Boundary visible during deployment")
	check(not deploy.place(Vector2i(4,2)) and not deploy.place(Vector2i(1,1)) and not deploy.place(Vector2i(1,2)) and not deploy.place(Vector2i(2,1)),"Reject lower-right, rock, collector and ground pit")
	check(not ui.combat.start(ui.actor,Vector2i(2,2)),"Cannot attack during deployment")
	check(not ui.goblin_phase.can_end_turn(),"Cannot skip deployment via end turn API")
	ui.goblin_phase.plan(); check(ui.goblin_phase.phase == "deployment","AI cannot plan before placement complete")
	await click(ui._screen_point(Board.to_world(Vector2(2,2)))); await settle()
	check(deploy.units[0].visible and ui.roster.unit_at(Vector2i(2,2)) == deploy.units[0],"Real click places first selected hero")
	check(not world.state.get_cell(Vector2i(2,2)).get("sand_dust",false),"Sand deployment creates no dust")
	check(deploy.place(Vector2i(2,2)) and deploy.selected_unit == deploy.units[0],"Occupied teammate is picked up when another hero takes the tile")
	check(deploy.place(Vector2i(2,2)) and deploy.selected_unit == deploy.units[1],"Replacing again returns the previous teammate to hand")
	await click(ui._screen_point(Board.to_world(Vector2(2,3)))); await settle()
	check(deploy.ready_to_finish() and not ui.end_turn_button.disabled,"All heroes placed enables completion")
	check(not deploy.palette.get_global_rect().intersects(ui.panel.get_global_rect()),"Deployment icons do not overlap footer")
	await click(deploy.buttons[deploy.units[0]].get_global_rect().get_center()); await settle()
	await click(ui._screen_point(Board.to_world(Vector2(3,2)))); await settle()
	check(ui.roster.unit_at(Vector2i(3,2)) == deploy.units[0] and ui.roster.unit_at(Vector2i(2,2)) == null,"Icon permits free reposition before confirmation")
	await click(deploy.buttons[deploy.units[1]].get_global_rect().get_center())
	await click(ui._screen_point(Board.to_world(Vector2(3,2))))
	check(deploy.selected_unit == deploy.units[0] and not deploy.units[0].visible,"Replacing a deployed teammate picks that teammate up")
	check(ui.roster.unit_at(Vector2i(3,2)) == deploy.units[1] and ui.roster.unit_at(Vector2i(2,3)) == null,"Replacement takes destination and vacates previous cell, without an automatic swap")
	check(not deploy.ready_to_finish() and ui.end_turn_button.disabled,"Held displaced teammate must be placed before completing")
	await click(ui._screen_point(Board.to_world(Vector2(2,3))))
	check(deploy.ready_to_finish(),"Placing displaced teammate completes roster again")
	var enemy_before: Vector2 = ui.enemy.position
	await click(ui.redeploy_button.get_global_rect().get_center())
	check(deploy.selected_unit == deploy.units[0] and ui.roster.occupied().size() == 1,"Redeploy collects all heroes and selects first")
	check(not deploy.units[0].visible and not deploy.units[1].visible and ui.end_turn_button.disabled,"Redeploy hides heroes and disables completion until all placed")
	check(ui.enemy.position == enemy_before and world.state.terrain_health(Vector2i(1,2)) == 1,"Redeploy preserves enemy and terrain")
	await click(ui._screen_point(Board.to_world(Vector2(3,2))))
	await click(ui._screen_point(Board.to_world(Vector2(2,3))))
	check(deploy.ready_to_finish(),"Redeployment can be completed normally")
	var dir := "res://../docs/art/battle/deployment-sand-20261203"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	world.deployment.pulse_time = world.deployment.pulse_seconds*.5
	world.deployment.queue_redraw()
	RenderingServer.force_draw(false); stage.get_texture().get_image().save_png(dir+"/deployment.png")
	await click(ui.end_turn_button.get_global_rect().get_center()); await settle(); await wait_enemy()
	check(not deploy.active and not world.state.deploying and ui.goblin_phase.phase == "telegraph","Confirm runs enemy movement and then telegraph")
	check(ui.goblin_phase.round_index == 1 and ui.actor_health == 3,"Opening does not execute enemy attack or consume player health")
	check(not ui.goblin_phase.intentions.is_empty(),"First player turn already has enemy intentions")
	check(not ui.enemy_attack_previews().is_empty(),"Opening intention has a visible source-to-target arrow")
	check(ui.end_turn_button.text == "结束回合" and not ui.end_turn_button.disabled,"Opening returns footer to player control")
	check(ui.moves_left == 1 and not ui.roster.records[ui.actor].movement_locked_after_attack,"Player begins with fresh actions")
	check(not ui.redeploy_button.is_visible_in_tree(),"Redeploy only available during deployment")
	deploy.reset_placements()
	check(ui.roster.occupied().size() == 3,"Redeploy API does not remove heroes after battle starts")
	deploy.finish(); check(ui.goblin_phase.round_index == 1,"Repeated confirmation cannot reroll opening")
	RenderingServer.force_draw(false); stage.get_texture().get_image().save_png(dir+"/first-player-turn.png")
	battle.queue_free(); await settle()
	# 正式出征快照替换关卡的测试角色，且保留既有敌人。
	battle = load("res://battle/battle_scene.tscn").instantiate(); stage.add_child(battle); await settle()
	battle.apply_party_loadout([{"id":"ranger_1","template":"eirvanna","name":"艾琳","weapon":"weapon_staff","attack_power":4}]); await settle()
	ui = battle.get_node("AttackInteraction")
	check(ui.is_deploying() and ui.deployment.units.size() == 1 and ui.deployment.units[0].character_id == "eirvanna","First expedition contains white robe only")
	check(not ui.deployment.legal(Vector2i(0,3), ui.actor) and ui.deployment.legal(Vector2i(1,4), ui.actor), "Camp expedition also uses the inset zone")
	check(ui.roster.records[ui.actor].attack_power == 4 and ui.roster.occupied().size() == 1,"Equipment snapshot preserved without phantom player occupancy")
	root.size = Vector2i(800,600); stage.size = root.size; await settle()
	check(not ui.deployment.palette.get_global_rect().intersects(ui.panel.get_global_rect()),"Deployment icons stay above footer in small viewport")
	check(Rect2(Vector2.ZERO,Vector2(root.size)).encloses(ui.redeploy_button.get_global_rect()),"Redeploy button stays on screen at 800x600")
	battle.queue_free(); await settle()
	level.units.assign([{"template":"eirvanna","cell":Vector2i(0,0)},{"template":"elf","cell":Vector2i(0,1)},{"template":"druid","cell":Vector2i(0,2)},{"template":"goblin_raider","cell":Vector2i(3,1)}])
	battle = load("res://level_editor/level_editor.tscn").instantiate(); battle.level = level
	stage.add_child(battle); await settle()
	battle.playtest(); await settle()
	ui = battle.playtest_scene.get_node("AttackInteraction")
	check(not ui.deployment.place(Vector2i(3,1)),"Replacement never picks up an enemy inside the deployment zone")
	check(Rect2(Vector2.ZERO,Vector2(root.size)).encloses(ui.deployment.palette.get_global_rect()),"Three heroes plus redeploy fit 800x600")
	check(not ui.deployment.palette.get_global_rect().intersects(ui.panel.get_global_rect()),"Three-hero palette does not cover playtest footer")
	await click(ui._screen_point(Board.to_world(Vector2(0,3))))
	check(not ui.actor.visible,"Editor preview also rejects the outermost row")
	await click(ui._screen_point(Board.to_world(Vector2(1,3))))
	check(ui.roster.unit_at(Vector2i(1,3)) == ui.actor,"Editor preview allows the available inner row")
	await click(ui.redeploy_button.get_global_rect().get_center())
	check(ui.roster.occupied().size() == 1,"Small-window playtest redeploy button handles held click")
	RenderingServer.force_draw(false); stage.get_texture().get_image().save_png(dir+"/redeploy-800.png")
	print("Deployment opening failures=",failures)
	quit(1 if failures else 0)
