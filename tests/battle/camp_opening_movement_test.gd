extends SceneTree
const Board = preload("res://battle/board/board_state.gd")
var failures := 0
var stage: SubViewport
func _initialize() -> void: run.call_deferred()
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
func settle() -> void:
	for i in range(5): await process_frame
func click(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	stage.push_input(motion,true)
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		stage.push_input(event,true)
		await settle()
func run() -> void:
	root.size = Vector2i(1280,720)
	stage = SubViewport.new()
	stage.size = root.size
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	stage.notify_mouse_entered()
	var display := TextureRect.new()
	display.texture = stage.get_texture()
	display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(display)
	var camp = load("res://camp/camp_scene.tscn").instantiate()
	stage.add_child(camp)
	await settle()
	for attempt in range(2):
		await click(camp.deploy_btn.get_global_rect().get_center())
		await settle()
		var battle = camp.active_subscene
		check(is_instance_valid(battle),"Real camp departure button opens battle")
		if not is_instance_valid(battle): quit(1); return
		var ui = battle.get_node("AttackInteraction")
		# 固定远处敌人，隔离“行动误锁”与随机敌人占住左下目标格两种情况。
		ui.roster.edit(ui.enemy,"movement_power",0)
		check(ui.is_deploying() and ui.actor.character_id == "eirvanna","Camp opens real deployment with the white-robed heroine")
		check(not battle.has_node("AttackInteraction/LevelEditorPanel"),"Camp departure does not open level editor")
		var origin := Vector2i(2,4)
		var destination := Vector2i(2,5)
		await click(ui.get_global_transform()*ui._screen_point(Board.to_world(Vector2(origin))))
		check(ui.deployment.ready_to_finish(),"Real click deploys character")
		await click(ui.end_turn_button.get_global_rect().get_center())
		var deadline := Time.get_ticks_msec()+12000
		while ui.goblin_phase.busy and Time.get_ticks_msec()<deadline: await process_frame
		await settle()
		check(not ui.is_deploying() and ui.goblin_phase.phase == "telegraph","Opening enemy movement finishes")
		check(ui.moves_left == 1 and not ui._movement_locked_after_attack(),"Newly deployed hero has movement and no attack lock")
		await click(ui.get_global_transform()*ui._screen_point(Board.to_world(Vector2(origin))))
		check(ui.selected and ui.reachable.has(destination),"Lower-left sand cell is reachable after deployment")
		await click(ui.get_global_transform()*ui._screen_point(Board.to_world(Vector2(destination))))
		check(ui.source_cell == destination and ui.moves_left == 0 and not ui._movement_locked_after_attack(),"First lower-left click moves without counting as attack")
		while ui.actor.anim_state == "walk": await process_frame
		var dir := "res://../docs/art/battle/camp-opening-movement-20261204"
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
		RenderingServer.force_draw(false)
		stage.get_texture().get_image().save_png(dir+"/lower-left-%d.png" % attempt)
		camp.close_subscene()
		await settle()
	print("Camp opening movement failures=",failures)
	quit(1 if failures else 0)
