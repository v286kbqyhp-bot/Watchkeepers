extends SceneTree
## 从编辑器启动正式战场，检查光束像素、矿晶收回与试玩隔离。
const Editor := preload("res://level_editor/level_editor.tscn")
const Level := preload("res://levels/first_island/02.tres")
const Board := preload("res://battle/board/board_state.gd")
const Transfer := preload("res://battle/presentation/battle_transfer.gd")
const PLACEMENTS := [Vector2i(2, 4), Vector2i(3, 2), Vector2i(3, 4)]
const WRECK_SITE := Vector2i(6, 4)

var stage := SubViewport.new()
var capture_dir := OS.get_environment("TRANSFER_CAPTURE_DIR")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func frames(count: int) -> void:
	for i in count: await process_frame

func click(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	stage.push_input(motion, true)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		stage.push_input(event, true)
		if down: await frames(4)

func capture(name: String) -> void:
	if capture_dir.is_empty(): return
	RenderingServer.force_draw(false)
	check(stage.get_texture().get_image().save_png(capture_dir.path_join(name + ".png")) == OK, "保存帧 " + name)

func beam_span(battle: Control, foot: Vector2) -> int:
	RenderingServer.force_draw(false)
	var pixels: Image = battle.view.get_texture().get_image()
	var row := Vector2i(battle.view.canvas_transform * (foot + Vector2.UP * 68.0))
	var count := 0
	for x in range(maxi(0, row.x - 18), mini(pixels.get_width(), row.x + 19)):
		var color := pixels.get_pixel(x, row.y)
		if color.g > 0.72 and color.b > 0.76 and color.b > color.r + 0.035: count += 1
	return count

func visible_crystal_pixels(battle: Control, deposit: Sprite2D) -> int:
	var was_visible := deposit.visible
	RenderingServer.force_draw(false)
	var with_deposit: Image = battle.view.get_texture().get_image()
	deposit.hide()
	RenderingServer.force_draw(false)
	var without_deposit: Image = battle.view.get_texture().get_image()
	deposit.visible = was_visible
	var area := Rect2i(deposit.get_global_transform_with_canvas() * deposit.get_rect())
	area = area.intersection(Rect2i(Vector2i.ZERO, with_deposit.get_size()))
	var count := 0
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var color := with_deposit.get_pixel(x, y)
			if color.g > color.r + 0.14 and color.b > color.r + 0.14 and color != without_deposit.get_pixel(x, y):
				count += 1
	return count

func observe_arrival(battle: Control, ui: Control, collector: Node2D, deposit: Sprite2D, enemy: Node2D) -> void:
	var fx: Transfer = battle.transfer_fx
	var normal_scale := collector.scale.x
	var start_enemy := enemy.position
	var deposit_transform := deposit.global_transform
	check(ui.end_turn_button.text == "传送" and ui.end_turn_button.accessibility_name == "传送" and not ui.end_turn_button.disabled, "全员就位后可以点击传送")
	await click(ui.end_turn_button.get_global_rect().get_center())
	check(not ui.deployment.active and ui.end_turn_button.disabled and fx.running, "松开传送按钮后启动光束")
	var early_span := -1
	var middle_span := -1
	var silhouette_visible := false
	var waited_for_beams := true
	var crystal_stays_put := true
	for frame in 120:
		if frame % 2 == 0: capture("arrival-%03d" % (frame / 2))
		if not fx.running: break
		waited_for_beams = waited_for_beams and ui.goblin_phase.round_index == 0 and enemy.position == start_enemy
		crystal_stays_put = crystal_stays_put and deposit.visible and deposit.global_transform == deposit_transform
		if fx.is_playing(collector):
			var clip := fx._passages[collector.get_instance_id()]
			var progress := clip.elapsed / Transfer.SECONDS
			if progress >= 0.19 and early_span < 0:
				early_span = beam_span(battle, collector.global_position)
				check(is_zero_approx(collector.modulate.a), "细光落下时实体还未出现")
			if progress >= 0.55 and middle_span < 0:
				middle_span = beam_span(battle, collector.global_position)
				var light: Color = collector.glow_material.get_shader_parameter("transfer_light")
				silhouette_visible = collector.modulate.a > 0.95 and collector.scale.x > 0.25 * normal_scale \
					and collector.scale.x < 0.9 * normal_scale and light.a > 0.95
		await process_frame
	check(early_span > 0 and middle_span > early_span + 2, "落地后变宽的光束实机像素 %d → %d" % [early_span, middle_span])
	check(fx.z_index > collector.z_index and silhouette_visible, "前层光束下方是正在长大的亮色剪影")
	check(waited_for_beams and not fx.running and ui.goblin_phase.round_index == 1, "登场期间锁住操作与首轮走位，播完开启首轮")
	check(crystal_stays_put, "矿晶在采集器落下期间留在同一格，保持原尺寸")
	check(collector.visible and is_equal_approx(collector.scale.x, normal_scale) and is_equal_approx(collector.modulate.a, 1.0), "采集器恢复足尺原色")
	for unit: Node2D in ui.deployment.units:
		var light: Color = unit.sprite.material.get_shader_parameter("transfer_light")
		check(unit.visible and unit.visual_root.scale.is_equal_approx(Vector2.ONE) and light.a == 0.0, "每位出战成员恢复原图与脚底比例")
	await frames(2)
	capture("arrival-clear")

func observe_evacuation(battle: Control, ui: Control, collector: Node2D, enemy: Node2D) -> void:
	var world = battle.view.get_child(0)
	var fx: Transfer = battle.transfer_fx
	var sheet: Control = ui.turn_hud.result_panel
	var party: Array[Node2D] = ui.deployment.units
	var downed: Node2D = party.back()
	ui.combat.resolve("weapon_bow", WRECK_SITE + Vector2i.UP, WRECK_SITE, 1)
	var cell := Board.from_world(downed.position)
	ui.combat.resolve("weapon_bow", cell + Vector2i.UP, cell, 12)
	await frames(2)
	var wreck: Node2D = world.collectors[WRECK_SITE]
	var wreck_deposit: Sprite2D = world.collector_deposits[WRECK_SITE]
	var recovered_deposits: Array[Sprite2D] = []
	for site in world.collector_deposits:
		if site != WRECK_SITE: recovered_deposits.append(world.collector_deposits[site])
	check(wreck.visual_state == "destroyed" and ui.roster.records[downed].health == 0, "本局已有残骸和仍在场的濒死友方")
	for frame in 300:
		if downed.reaction_remaining() <= 0.0: break
		await process_frame
	var state_before: Dictionary = world.state.cells.duplicate(true)
	var size_before := collector.scale.x
	var watched := false
	var stayed_hidden := true
	var departed_in_reverse := false
	var ore_recovered := true
	var settled_frames := 0
	var shot := 0
	await click(ui.end_turn_button.get_global_rect().get_center())
	for frame in 350:
		if fx.running:
			if not watched:
				check(party.all(func(unit): return fx.is_playing(unit)), "包括濒死者的全部在场友方参加撤离")
				check(fx.is_playing(collector) and not fx.is_playing(wreck) and not fx.is_playing(enemy), "只撤走未毁采集器和友方")
				watched = true
			stayed_hidden = stayed_hidden and not sheet.visible
			ore_recovered = ore_recovered and recovered_deposits.all(func(deposit): return not deposit.visible)
			if fx.is_playing(collector):
				var kind := fx._passages[collector.get_instance_id()]
				departed_in_reverse = departed_in_reverse or (kind.departing and collector.scale.x < 0.7 * size_before and collector.modulate.a > 0.8)
		if watched and frame % 2 == 0:
			capture("evacuation-%03d" % shot)
			shot += 1
		if sheet.visible and not sheet.running:
			settled_frames += 1
			if settled_frames >= 16: break
		await process_frame
	check(watched and departed_in_reverse and stayed_hidden and sheet.visible and not sheet.running and ui.goblin_phase.outcome == &"victory",
		"倒放撤离结束后才播胜利结算")
	check(party.all(func(unit): return not unit.visible) and not collector.visible and wreck.visible and enemy.visible,
		"友方和完好的采集器消失，残骸和敌人留在棋盘")
	check(ore_recovered and recovered_deposits.all(func(deposit): return not deposit.visible) and wreck_deposit.visible,
		"回收过程中及结算后，撤离格不露出矿晶，毁坏格保留矿晶")
	var forecast: Dictionary = ui.harvest_projection()
	check(world.state.cells == state_before and forecast.surviving == 2 and sheet._rows.front().target == forecast.harvest,
		"撤离只影响画面，结算仍按实际存活台数")
	capture("settlement-after-evacuation")

func run() -> void:
	root.size = Vector2i(1280, 720)
	stage.size = root.size
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	stage.notify_mouse_entered()
	var display := TextureRect.new()
	display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	display.texture = stage.get_texture()
	root.add_child(display)
	display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if not capture_dir.is_empty(): DirAccess.make_dir_recursive_absolute(capture_dir)
	var editor := Editor.instantiate()
	var level: Resource = Level.duplicate(true)
	level.turn_limit = 1
	level.reinforcement_waves.clear()
	for entry: Dictionary in level.units:
		entry.movement_power = 0
		entry.attack_power = 0
	editor.level = level
	stage.add_child(editor)
	await frames(6)
	var draft = editor.view.get_child(0)
	var original_cells: Dictionary = draft.state.cells.duplicate(true)
	await click(editor.playtest_button.get_global_rect().get_center())
	await frames(6)
	var battle: Control = editor.playtest_scene
	if battle == null:
		push_error("试运行按钮没有启动战场")
		quit(1)
		return
	var ui: Control = battle.get_node("AttackInteraction")
	check(ui.end_turn_button.text == "传送" and ui.end_turn_button.disabled, "尚未就位时显示禁用的传送按钮")
	for cell in PLACEMENTS:
		await click(ui._screen_point(Board.to_world(Vector2(cell))))
		await frames(3)
	check(ui.deployment.ready_to_finish() and not battle.transfer_fx.running, "排位置时只有落位预览")
	var world = battle.view.get_child(0)
	for cell in world.collectors:
		var machine: Node2D = world.collectors[cell]
		var ground_crystal: Sprite2D = world.collector_deposits[cell]
		check(ground_crystal.is_visible_in_tree() and not machine.visible and ground_crystal.position == machine.position,
			"部署中采集格只露出同一格心的矿晶 %s" % cell)
	capture("deployment")
	var collector: Node2D = world.collectors[Vector2i(2, 2)]
	var deposit: Sprite2D = world.collector_deposits[Vector2i(2, 2)]
	var open_pixels := visible_crystal_pixels(battle, deposit)
	check(open_pixels > 80, "采集器到来前的青蓝矿晶已实际渲染 %d 像素" % open_pixels)
	var enemy: Node2D = ui.enemy
	if not DisplayServer.accessibility_should_reduce_animation():
		await observe_arrival(battle, ui, collector, deposit, enemy)
		var covered_pixels := visible_crystal_pixels(battle, deposit)
		check(covered_pixels * 4 < open_pixels, "采集器落位后盖住下方的晶体 %d → %d 像素" % [open_pixels, covered_pixels])
		await observe_evacuation(battle, ui, collector, enemy)
		check(visible_crystal_pixels(battle, deposit) == 0, "结算时已撤离采集格的青蓝矿晶归零")
	else:
		await ui.deployment.finish()
		check(collector.visible and not battle.transfer_fx.running, "启用减少动态效果时立即完成登场")
		await ui.goblin_phase.end_turn()
		check(ui.turn_hud.result_panel.visible and not collector.visible and not deposit.visible,
			"启用减少动态效果时，采集器和矿晶一起撤离后结算")
	var music: AudioStreamPlayer = battle.get_node("BattleMusic")
	var deadline := Time.get_ticks_msec() + ceili(music.stream.get_length() * 1000.0) + 1000
	while music.playing and Time.get_ticks_msec() < deadline:
		await process_frame
	check(not music.playing, "胜利短曲自然播完，只播放一次")
	await click(editor.return_to_editor_button.get_global_rect().get_center())
	await frames(5)
	check(not is_instance_valid(editor.playtest_scene) and draft.state.cells == original_cells
		and draft.collector_deposits.values().all(func(crystal): return crystal.is_visible_in_tree()),
		"返回编辑恢复草稿里的原始矿晶和采集器配置")
	editor.free()
	await frames(2)
	print("Battle transfer failures=", failures)
	quit(0 if failures == 0 else 1)
