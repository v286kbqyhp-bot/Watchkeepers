extends SceneTree
## 真实试玩和 GPU 同帧读回。传 -- --capture-dir=/absolute/path 可额外保存连续出土画面。
const EditorScene = preload("res://level_editor/level_editor.tscn")
const Level = preload("res://levels/level_data.gd")
const Board = preload("res://battle/board/board_state.gd")
const Crack = preload("res://battle/terrain/cracks/ground_crack_effect.gd")
const Phase = preload("res://battle/ai/goblin_phase.gd")

var editor
var ui
var world
var stage := SubViewport.new()
var view: SubViewport
var phase
var waves
var failures := 0
var capture_dir := ""
var sequence: FileAccess
var sequence_cell := Vector2i(-1,-1)
var sequence_time := 0.0
var sequence_frame := 0

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-dir="):
			capture_dir = arg.trim_prefix("--capture-dir=")
			DirAccess.make_dir_recursive_absolute(capture_dir)
	run.call_deferred()

func check(value: bool, label: String) -> void:
	if not value:
		failures += 1
		push_error(label)

func next_frame() -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	if sequence != null:
		sequence_time += stage.get_process_delta_time()
		capture_sequence_frame()

func record(img: Image, name: String) -> void:
	if not capture_dir.is_empty():
		check(img.save_png(capture_dir.path_join(name + ".png")) == OK, "Save capture " + name)

func start_sequence(cell: Vector2i) -> void:
	if capture_dir.is_empty():
		return
	sequence_cell = cell
	DirAccess.make_dir_recursive_absolute(capture_dir.path_join("sequence"))
	sequence = FileAccess.open(capture_dir.path_join("sequence/timing.csv"), FileAccess.WRITE)
	sequence.store_line("frame,game_seconds,stage")
	capture_sequence_frame()

func capture_sequence_frame() -> void:
	var point := Vector2i(ui._screen_point(Board.to_world(Vector2(sequence_cell))))
	var image: Image = stage.get_texture().get_image()
	var area := Rect2i(point - Vector2i(82,108), Vector2i(164,144)).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	record(image.get_region(area), "sequence/frame_%04d" % sequence_frame)
	if sequence_time < 1.91:
		var native_area := cell_region(sequence_cell, Vector2i(-45,-76), Vector2i(90,90))
		record(view.get_texture().get_image().get_region(native_area), "sequence/warning_%04d" % sequence_frame)
	sequence.store_line("%d,%.5f,%s" % [sequence_frame, sequence_time, phase.phase])
	sequence_frame += 1

func stop_sequence() -> void:
	if sequence != null:
		sequence.close()
		sequence = null

func make_preview(hand_placed: bool) -> void:
	if is_instance_valid(editor):
		editor.queue_free()
		await next_frame()
	var level := Level.new()
	level.cells = {Vector2i(4, 3): {"collector": true}, Vector2i(5, 1): {"collector": true},
		Vector2i(0,0): {"collector": true}, Vector2i(1,0): {"obstacle":"rock"}, Vector2i(0,1): {"obstacle":"rock"}}
	level.units.assign([{"template":"elf", "cell":Vector2i(2,3), "movement_power":14, "max_health":12, "health":12}])
	if hand_placed:
		level.units.append({"template":"goblin_raider", "cell":Vector2i(7,4), "movement_power":3})
	editor = EditorScene.instantiate()
	editor.level = level
	stage.add_child(editor)
	for i in 5:
		await next_frame()
	# 自动开局在 playtest() 内直接抽取，在正式 phase 进树时固定这次抽取。
	var seed_opening := func(node: Node):
		if node.get_script() == Phase:
			node.rng.seed = 421
	node_added.connect(seed_opening)
	editor.playtest()
	node_added.disconnect(seed_opening)
	var battle = editor.playtest_scene
	ui = battle.get_node("AttackInteraction")
	view = battle.view
	world = view.get_child(0)
	phase = ui.goblin_phase
	waves = phase.reinforcements
	phase.rng.seed = 421
	for i in 5:
		await next_frame()
	var visible_enemies := 0
	for unit in ui.roster.records:
		if ui.roster.records[unit].kind == "goblin" and unit.sprite.is_visible_in_tree() and unit.anim_state != "emerging":
			visible_enemies += 1
	check(ui.is_deploying() and visible_enemies == (1 if hand_placed else 3), "Opening lineup is already visible during deployment")
	check(waves.pending.is_empty() and not world.ground_crack.playing, "Deployment begins before the first reinforcement warning")
	record(view.get_texture().get_image(), "hand_placed" if hand_placed else "automatic")

func mouse(point: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = point
	event.global_position = point
	event.pressed = down
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	stage.push_input(event, true)

func hover(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	stage.push_input(motion, true)

func click(point: Vector2) -> void:
	hover(point)
	await next_frame()
	mouse(point, true)
	for i in 5:
		await next_frame()
	mouse(point, false)
	for i in 5:
		await next_frame()

func advance() -> void:
	var button: Button = ui.end_turn_button
	for i in 30:
		if not button.disabled:
			break
		await next_frame()
	if button.disabled:
		check(false, "End-turn button remains disabled in round %d (%s)" % [phase.round_index, phase.phase])
		quit(1)
		return
	var previous_phase: String = phase.phase
	var previous_round: int = phase.round_index
	var was_deploying: bool = ui.is_deploying()
	var rect := button.get_global_rect()
	await click(rect.get_center())
	if ui.is_deploying() == was_deploying and phase.phase == previous_phase and phase.round_index == previous_round:
		check(false, "Button press missed in %s: original=%s current=%s hovered=%s" % [previous_phase, rect, button.get_global_rect(), stage.gui_get_hovered_control()])
		quit(1)

func cell_region(cell: Vector2i, offset: Vector2i, size: Vector2i) -> Rect2i:
	var center := Vector2i(view.canvas_transform * Board.to_world(Vector2(cell)))
	return Rect2i(center + offset, size).intersection(Rect2i(Vector2i.ZERO, view.size))

func differs(a: Color, b: Color) -> bool:
	return maxf(absf(a.r-b.r), maxf(absf(a.g-b.g), absf(a.b-b.b))) > 0.04

## 只切换该渲染节点，同一逻辑帧强制绘制并恢复。地面动态、粒子和相邻单位均不推进。
func measure_pixels(node: CanvasItem, area: Rect2i, dark_brown := false) -> Dictionary:
	var originally_visible := node.visible
	RenderingServer.force_draw(false, 0.0)
	var shown: Image = view.get_texture().get_image().get_region(area)
	node.hide()
	RenderingServer.force_draw(false, 0.0)
	var hidden: Image = view.get_texture().get_image().get_region(area)
	node.visible = originally_visible
	RenderingServer.force_draw(false, 0.0)
	var changed := 0
	var top := shown.get_height()
	for y in shown.get_height():
		for x in shown.get_width():
			var p := shown.get_pixel(x,y)
			# 边界光幕给最外格叠粉色，原纹的棕色在该处会变成暗红褐。
			if dark_brown and not (p.r < .36 and p.g < .24 and p.b < .24 and p.r > p.g and p.r > p.b + .03):
				continue
			if differs(p, hidden.get_pixel(x,y)):
				changed += 1
				top = mini(top, y)
	return {"count":changed, "top":top}

func crack_pixels(cell: Vector2i) -> int:
	return measure_pixels(waves.effects[cell].get_node("CrackOverlay"), cell_region(cell, Vector2i(-24,-14), Vector2i(48,28)), true).count

func dust_pixels(cell: Vector2i) -> int:
	return measure_pixels(waves.effects[cell].dust, cell_region(cell, Vector2i(-25,-25), Vector2i(50,39))).count

func has_yellow_mark(cell: Vector2i) -> bool:
	var pixels := view.get_texture().get_image()
	var samples: Array[bool] = []
	# 按实际镜头投影分别读取竖笔、中间留白和下方的点。
	for y in [-24.5, -20.0, -17.5]:
		var point := Board.to_world(cell) + Vector2(0, y)
		var p := pixels.get_pixelv(Vector2i(view.canvas_transform * point))
		samples.append(p.r > .96 and p.g > .80 and p.g < .88 and p.b < .38)
	return samples == [true, false, true]

func mark_centered_on_crack(cell: Vector2i) -> bool:
	var pixels := view.get_texture().get_image()
	var center: Vector2 = view.canvas_transform * waves.effects[cell].position
	var stem: Vector2 = view.canvas_transform * (waves.effects[cell].position + Vector2(0, -24))
	var row := floori(stem.y)
	var region := cell_region(cell, Vector2i(-16,-28), Vector2i(32,12))
	var yellow_x: Array[int] = []
	for x in range(region.position.x, region.end.x):
		var p := pixels.get_pixel(x, row)
		if p.r > .96 and p.g > .80 and p.g < .88 and p.b < .38:
			yellow_x.append(x)
	return not yellow_x.is_empty() and absf((yellow_x.front() + yellow_x.back() + 1.0) * 0.5 - center.x) <= 0.75

func inspect_warning(cell: Vector2i, blocked: bool) -> void:
	var name_by_type := {"goblin_raider":"地精", "goblin_archer":"射箭地精", "dragon":"飞行龙"}
	var enemy_name: String = name_by_type[waves.pending[cell]]
	var expected := "洞口已被堵住，%s暂时无法钻出。" if blocked else "这里下一回合会钻出%s。"
	var mark := Board.to_world(cell) + Vector2(0,-24)
	var point: Vector2 = ui._screen_point(mark)
	check(Board.from_world(mark) != cell and waves.marker_cell_at(mark) == cell, "The raised icon identifies its own crack above the tile boundary")
	hover(point)
	await create_timer(ui.terrain_hover_delay + .12).timeout
	await next_frame()
	check(ui.terrain_panel.is_visible_in_tree() and ui.terrain_panel.heading.text == "出怪点" and ui.terrain_panel.description.text == expected % enemy_name,
		"Hovering the yellow mark opens its current enemy description at %s (blocked=%s)" % [cell, blocked])

func arrow_pixels() -> int:
	var screen: Image = stage.get_texture().get_image()
	ui.hide()
	RenderingServer.force_draw(false, 0.0)
	var without_ui: Image = stage.get_texture().get_image()
	ui.show()
	RenderingServer.force_draw(false, 0.0)
	var previews: Array = ui.enemy_attack_previews()
	if previews.is_empty(): return 0
	var least_pixels := 13 * 13
	for preview in previews:
		var count := 0
		var curve: PackedVector2Array = preview.curve
		var point := Vector2i(ui._curve(curve[0], curve[1], curve[2], 0.5))
		var area := Rect2i(point - Vector2i(6,6), Vector2i(13,13)).intersection(Rect2i(Vector2i.ZERO, screen.get_size()))
		for y in range(area.position.y, area.end.y):
			for x in range(area.position.x, area.end.x):
				var p := screen.get_pixel(x,y)
				var base := without_ui.get_pixel(x,y)
				# 首帧中段显示淡红色全长指向，以同帧底图测量叠加后的红色变化。
				if (p.r - p.g) - (base.r - base.g) > 0.045 and base.g - p.g > 0.008:
					count += 1
		least_pixels = mini(least_pixels, count)
	return least_pixels

func check_first_handoff(expected_holes: int) -> void:
	check(ui.deployment.place(Vector2i(2,3)), "Deploy a player on a normal interior tile")
	await advance()
	var walks := 0
	var early_warning := false
	var early_arrow := false
	while phase.phase != "telegraph":
		for unit in ui.roster.records:
			if ui.roster.records[unit].kind == "goblin" and unit.anim_state == "walk":
				walks += 1
				early_warning = early_warning or not waves.effects.is_empty() or not waves.pending.is_empty()
				early_arrow = early_arrow or not ui.enemy_attack_previews().is_empty()
		await next_frame()
	check(walks > 0 and not early_warning and not early_arrow, "Opening enemies walk before any new cracks or attack previews are shown")
	check(waves.effects.size() == expected_holes and waves.pending.size() == expected_holes, "The first player phase opens its announced holes together")
	check(not ui.enemy_attack_previews().is_empty() and arrow_pixels() > 6, "Attack arrow is rendered in the first player frame")
	record(stage.get_texture().get_image(), "first_player_frame" if expected_holes == 3 else "automatic_first_player_frame")

func watch_opening(cells: Array) -> void:
	var initial := {}
	var distinct := {}
	for cell: Vector2i in cells:
		var effect = waves.effects[cell]
		check(effect.get_script() == Crack and effect.last_cell == cell and effect.held_open, "Each warning uses the original crack at its own cell")
		distinct[effect.get_instance_id()] = true
		initial[cell] = crack_pixels(cell)
		check(initial[cell] > 0, "The crack at %s has visible brown pixels on the same frame as the arrow" % cell)
		check(has_yellow_mark(cell), "Each warning immediately draws a legible yellow mark at %s" % cell)
		check(mark_centered_on_crack(cell), "The yellow stem is directly above the crack intersection at %s" % cell)
	check(distinct.size() == cells.size(), "Simultaneous holes use independent crack effects")
	var first = waves.effects[cells[0]]
	while first.clock < 1.2:
		await next_frame()
	var grown := {}
	var dust := {}
	for cell: Vector2i in cells:
		grown[cell] = crack_pixels(cell)
		dust[cell] = dust_pixels(cell)
		check(grown[cell] > int(initial[cell]) + 2 and dust[cell] > 2, "Hole %s grows a dark fissure and emits visible dust pixels" % cell)
	print("Crack pixels at handoff=", initial, " open=", grown, " dust=", dust)
	record(view.get_texture().get_image(), "growing_and_dust")
	while first.clock < 4.15:
		await next_frame()
	for cell: Vector2i in cells:
		check(waves.effects[cell].held_open and waves.effects[cell].is_visible_in_tree() and crack_pixels(cell) > 3,
			"An unanswered warning stays visibly open beyond the original 3.8-second clip")
	record(view.get_texture().get_image(), "held_after_four_seconds")

func cancel_hole(cell: Vector2i, surface: String) -> void:
	var effect = waves.effects[cell]
	check(world.state.set_cell(cell, {"surface":surface}), "Change the warned tile into " + surface)
	await next_frame()
	check(not waves.pending.has(cell) and not waves.effects.has(cell) and (not is_instance_valid(effect) or not effect.is_visible_in_tree()),
		"Changing a hole to " + surface + " removes its pending enemy and visual")
	check(not has_yellow_mark(cell) and ui._terrain_explanation(cell).title != "出怪点", "Cancelling a site removes its mark and dossier")

func born_at(cell: Vector2i, initial_id: int) -> Node2D:
	for unit in ui.roster.records:
		var data: Dictionary = ui.roster.records[unit]
		if data.kind == "goblin" and data.id >= initial_id and data.spawn_cell == cell:
			return unit
	return null

## 相同姿势／朝向取未裁切参照，只在强制绘制过程中临时关闭遮罩与下移。
func body_sample(unit: Node2D, cell: Vector2i) -> Dictionary:
	var region := cell_region(cell, Vector2i(-45,-76), Vector2i(90,90))
	var surface: ShaderMaterial = unit.sprite.material
	var depth: float = surface.get_shader_parameter("emerge_depth")
	var offset: Vector2 = unit.sprite.offset
	var shown: bool = unit.sprite.visible
	var cut := measure_pixels(unit.sprite, region)
	unit.sprite.offset = Vector2(offset.x, 0)
	surface.set_shader_parameter("emerge_depth", 0.0)
	unit.sprite.show()
	var complete := measure_pixels(unit.sprite, region)
	unit.sprite.visible = shown
	unit.sprite.offset = offset
	surface.set_shader_parameter("emerge_depth", depth)
	RenderingServer.force_draw(false, 0.0)
	return {"ratio":float(cut.count)/maxi(complete.count,1), "offset":offset.y, "depth":depth, "pixels":cut.count, "top":cut.top}

func watch_attempt(success: Vector2i, blocked: Vector2i) -> void:
	var actor: Node2D = ui.actor
	await click(ui._screen_point(actor.position))
	check(ui.selected and ui.reachable.has(blocked), "A warned hole is reachable by the player")
	await click(ui._screen_point(Board.to_world(Vector2(blocked)) + Vector2(0,-10)))
	while actor.anim_state == "walk":
		await next_frame()
	check(ui.roster.unit_at(blocked) == actor, "Player walks onto the blocking hole")
	await inspect_warning(blocked, true)
	check(has_yellow_mark(blocked), "The player can cover a crack without covering its yellow mark")
	var initial_id: int = ui.roster.next_id
	var hp: int = ui.roster.records[actor].health
	var warned: String = waves.pending[blocked]
	var held = waves.effects[blocked]
	var disturb_seen := false
	var impact_seen := false
	var blocked_birth := false
	var blocked_dust := 0
	var previous_clock: float = held.clock
	var mid: Array[Dictionary] = []
	var hidden_start := false
	var signalled: Array = []
	var watching := false
	var picture := 0
	await advance()
	while phase.round_index < 2 or phase.busy or phase.advancing:
		var birth := born_at(success, initial_id)
		blocked_birth = blocked_birth or born_at(blocked, initial_id) != null
		if held.clock < previous_clock - 0.12:
			disturb_seen = true
		previous_clock = held.clock
		if disturb_seen and blocked_dust < 3 and held.dust_clock > 0.7 and held.dust_clock < 2.1:
			blocked_dust = maxi(blocked_dust, dust_pixels(blocked))
		impact_seen = impact_seen or (actor.anim_state == "combat" and "hit" in actor.clip_name)
		if is_instance_valid(birth) and birth.anim_state == "emerging":
			if not watching:
				watching = true
				check(not has_yellow_mark(success) and ui._terrain_explanation(success).title != "出怪点", "The mark and description clear at birth while the crack is still open")
				birth.emergence_finished.connect(func(): signalled.append(true), CONNECT_ONE_SHOT)
			var sample := body_sample(birth, success)
			if sample.pixels == 0 and sample.offset > 0:
				hidden_start = true
			if sample.ratio > .06 and sample.ratio < .94 and sample.offset > 0 and sample.depth > 0:
				mid.append(sample)
			if not capture_dir.is_empty():
				var roi := cell_region(success, Vector2i(-45,-76), Vector2i(90,90))
				record(view.get_texture().get_image().get_region(roi), "emerging_%03d" % picture)
				picture += 1
		elif watching:
			stop_sequence()
		await next_frame()
	stop_sequence()
	var full := born_at(success, initial_id)
	check(watching and signalled.size() == 1 and is_instance_valid(full) and full.anim_state != "emerging",
		"An open hole animates a live enemy to completion before the next player phase")
	var rising := false
	if mid.size() > 1:
		rising = mid[0].offset > mid.back().offset + 1 and mid.back().ratio > mid[0].ratio + .10 and mid[0].top > mid.back().top + 2
		print("First and last partial body samples=", mid[0], " / ", mid.back())
	check(hidden_start and rising, "The body starts underground, then more pixels clear the ground as the sprite rises")
	if is_instance_valid(full):
		check(is_zero_approx(full.sprite.offset.y) and is_zero_approx(full.sprite.material.get_shader_parameter("emerge_depth")),
			"The ordinary sprite is restored after emergence")
	check(not blocked_birth and born_at(blocked, initial_id) == null and waves.pending.get(blocked) == warned and waves.effects.get(blocked) == held,
		"A blocked hole retains its original crack and underground template and never renders a newborn")
	check(has_yellow_mark(blocked), "A blocked enemy keeps its mark into the next player turn")
	check(disturb_seen and blocked_dust > 2 and impact_seen and ui.roster.records[actor].health == hp-1,
		"Blocked emergence replays actual dust and a real hit reaction, and costs one HP")
	print("Emergence GPU samples=", mid.size(), " rising=", rising, " block_dust_pixels=", blocked_dust)

func last_round(blocked: Vector2i) -> void:
	var other: Array = waves.pending.keys()
	other.erase(blocked)
	if other.is_empty():
		check(false, "Need a new independent hole to test pit cancellation")
		return
	await cancel_hole(other[0], "pit")
	var old_effect = waves.effects[blocked]
	for target in [3,4]:
		await advance()
		while phase.round_index < target or phase.busy or phase.advancing:
			await next_frame()
		if target == 3:
			check(waves.effects.get(blocked) == old_effect and waves.pending.has(blocked), "The same occupied warning survives through the third player phase")
	check(waves.pending.is_empty() and waves.effects.is_empty() and (not is_instance_valid(old_effect) or not old_effect.is_visible_in_tree()),
		"The final player phase clears the surviving blocked warning")
	check(not has_yellow_mark(blocked) and ui._terrain_explanation(blocked).title != "出怪点", "Final-round cancellation clears the retry mark and description")
	record(view.get_texture().get_image(), "final_player_frame")

func three_enemy_types() -> void:
	await make_preview(true)
	phase.rng.seed = 1 # 在这张棋盘上，首次三孔自然抽出三个已有兵种。
	check(ui.deployment.place(Vector2i(2,3)), "Deploy for the mixed wave")
	await advance()
	while phase.phase != "telegraph":
		await next_frame()
	var holes: Dictionary = waves.pending.duplicate()
	var seen := {}
	var expected := {"goblin_raider":0.30, "goblin_archer":0.30, "dragon":0.60}
	for kind in expected:
		seen[kind] = {"hidden":false, "first":-1.0, "last_depth":-1.0, "partial":[], "step":0}
	var types: Array = holes.values()
	check(holes.size() == 3 and expected.keys().all(func(kind): return kind in types), "The wave actually contains all three enemy templates")
	for cell: Vector2i in holes:
		await inspect_warning(cell, false)
	var initial_id: int = ui.roster.next_id
	await advance()
	while phase.round_index < 2 or phase.busy or phase.advancing:
		for cell: Vector2i in holes:
			var unit := born_at(cell, initial_id)
			if unit == null or unit.anim_state != "emerging":
				continue
			var kind: String = holes[cell]
			var entry: Dictionary = seen[kind]
			var depth: float = unit.sprite.material.get_shader_parameter("emerge_depth")
			if is_equal_approx(depth, entry.last_depth):
				continue
			entry.last_depth = depth
			var sample := body_sample(unit, cell)
			if not unit.sprite.visible and sample.pixels == 0:
				entry.hidden = true
			if unit.sprite.visible and entry.first < 0:
				entry.first = unit.emergence_time
			if sample.ratio > .06 and sample.ratio < .94:
				entry.partial.append(sample.ratio)
			if not capture_dir.is_empty():
				var roi := cell_region(cell, Vector2i(-45,-76), Vector2i(90,90))
				record(view.get_texture().get_image().get_region(roi), "%s_%02d" % [kind, entry.step])
			entry.step += 1
		await next_frame()
	for kind in expected:
		var entry: Dictionary = seen[kind]
		check(entry.hidden and entry.first >= expected[kind] - .002 and entry.first < expected[kind] + .15,
			"%s first reveals its body on the original source frame" % kind)
		check(entry.partial.size() >= 2 and entry.partial.back() > entry.partial.front() + .1,
			"%s has multiple GPU frames of progressively exposed sprite pixels" % kind)
		print(kind, " first_visible_s=", entry.first, " partial_ratios=", entry.partial)

func run() -> void:
	root.size = Vector2i(960,540)
	# 在独立可渲染的输入视口内走 GUI 分发，操作系统切换窗口不能抢走跨帧按压。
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
	create_timer(120.0, true, false, true).timeout.connect(func():
		push_error("Timed out during GPU emergence test in round %d (%s)" % [phase.round_index, phase.phase])
		quit(1)
	)
	await make_preview(false)
	if not (waves.get("effects") is Dictionary):
		check(false, "The running battle exposes per-cell ground-crack effects")
	else:
		await check_first_handoff(2)
		await make_preview(true)
		await check_first_handoff(3)
		var cells: Array = waves.pending.keys()
		cells.sort()
		if cells.size() == 3:
			start_sequence(cells[0])
			await watch_opening(cells)
			await inspect_warning(cells[2], false)
			hover(ui._screen_point(Board.to_world(cells[2])))
			await next_frame()
			check(ui.terrain_panel.heading.text == "出怪点", "Hovering the crack itself has the same description as its raised mark")
			await cancel_hole(cells[2], "water")
			check(ui.terrain_panel.is_visible_in_tree() and ui.terrain_panel.heading.text == "水地", "A stationary pointer reads the new terrain when its warning is cancelled")
			check(waves.marker_cell_at(Board.to_world(cells[2]) + Vector2(0,-24)) == waves.NO_CELL, "A cancelled marker releases its raised hover target")
			await watch_attempt(cells[0], cells[1])
			await last_round(cells[1])
		await three_enemy_types()
	print("Goblin emergence visual failures=", failures)
	quit(1 if failures else 0)
