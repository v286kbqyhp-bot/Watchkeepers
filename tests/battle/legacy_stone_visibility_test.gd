extends SceneTree
const Board = preload("res://battle/board/board_state.gd")
var failures := 0
var stage: SubViewport
var ui
var folder := "res://../docs/art/battle/legacy-stone-20261204"
func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)
func settle() -> void:
	for i in range(5): await process_frame
func click(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	stage.push_input(motion,true)
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		stage.push_input(event,true)
		await settle()
func shot(name: String) -> void:
	RenderingServer.force_draw(false)
	stage.get_texture().get_image().save_png(folder.path_join(name+".png"))
func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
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
	# 复现旧地图 B3 的隐形石地。营地默认出征现已使用五关首岛地图。
	camp.expedition_level = preload("res://levels/default_level.tres")
	stage.add_child(camp)
	await settle()
	await click(camp.deploy_btn.get_global_rect().get_center())
	var battle = camp.active_subscene
	check(is_instance_valid(battle),"Real camp departure opens battle")
	if not is_instance_valid(battle): quit(1); return
	ui = battle.get_node("AttackInteraction")
	var world = battle.view.get_child(0)
	var state = world.state
	var legacy: Array[Vector2i] = state.surface_cells("stone")
	check(legacy.has(Vector2i(1,2)),"Screenshot lower-left cell is legacy stone")
	for cell in legacy:
		check(state.terrain_kind(cell) == "rock" and state.terrain_health(cell) == 2,"Every old stone has rock durability")
		check(world.rocks.has(cell) and world.rocks[cell].is_visible_in_tree(),"Every blocking old stone renders an actual rock")
	await click(ui.get_global_transform()*ui._screen_point(Board.to_world(Vector2(1,1))))
	await click(ui.end_turn_button.get_global_rect().get_center())
	var deadline := Time.get_ticks_msec()+10000
	while ui.goblin_phase.busy and Time.get_ticks_msec()<deadline: await process_frame
	await settle()
	await click(ui.get_global_transform()*ui._screen_point(Board.to_world(Vector2(1,1))))
	check(ui.selected and ui.moves_left == 1 and not ui._movement_locked_after_attack(),"At screenshot position hero is fresh and not attack-locked")
	check(not ui.reachable.has(Vector2i(1,2)),"Visible lower-left rock explains blocked movement")
	shot("visible-blocker")
	# 正式伤害入口：第一下留下1血，第二下碎掉；石头不添加血条。
	ui.combat._hurt_terrain(Vector2i(1,2),1,state)
	await settle()
	check(state.terrain_health(Vector2i(1,2)) == 1 and world.rocks.has(Vector2i(1,2)),"First hit keeps old rock visible with one durability")
	ui.combat._hurt_terrain(Vector2i(1,2),1,state)
	await settle()
	check(state.terrain_kind(Vector2i(1,2)).is_empty() and not world.rocks.has(Vector2i(1,2)),"Second hit removes the old rock")
	check(ui.reachable.has(Vector2i(1,2)),"Destroyed lower-left rock opens movement immediately")
	await click(ui.get_global_transform()*ui._screen_point(Board.to_world(Vector2(1,2))))
	check(ui.source_cell == Vector2i(1,2) and ui.moves_left == 0 and not ui._movement_locked_after_attack(),"Actual lower-left click moves into cleared terrain")
	while ui.actor.anim_state == "walk": await process_frame
	shot("after-break-move")
	for patch in [{"surface":"water"},{"collector":true},{"obstacle":"rock"},{"surface":"plain"}]:
		state.set_cell(Vector2i(1,3),{"surface":"stone"})
		state.set_cell(Vector2i(1,3),patch)
		check(state.get_cell(Vector2i(1,3)).get("surface") != "stone","Replacing legacy stone clears old terrain type")
	print("Legacy stone visibility failures=",failures)
	quit(1 if failures else 0)
