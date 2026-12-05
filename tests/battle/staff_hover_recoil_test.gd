extends SceneTree
## 从关卡编辑器的试玩按钮、部署和攻击操作球走到命中，逐帧检查实际棋盘。
const Level = preload("res://levels/level_data.gd")
const Board = preload("res://battle/board/board_state.gd")
const DIRECTIONS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const CASTER := Vector2i(2, 2)
const EMPTY_AIM := Vector2i(5, 2)
const TARGET := Vector2i(2, 5)
const BLOCKED := TARGET + Vector2i.DOWN
const FREE := TARGET + Vector2i.RIGHT
const INTO_UNIT := TARGET + Vector2i.UP
const STOPPER := INTO_UNIT + Vector2i.UP
var failures := 0
var screen := SubViewport.new()
var battle: Control
var ui: Control
var capture_dir := OS.get_environment("STAFF_PUSH_CAPTURE_DIR")

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func settle() -> void:
	for frame in range(4): await process_frame

func point(cell: Vector2i) -> Vector2:
	return ui._screen_point(Board.to_world(Vector2(cell)))

func hover(at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	screen.push_input(motion, true)
	await settle()

func button(at: Vector2, pressed: bool, index := MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = index
	event.position = at
	event.global_position = at
	event.pressed = pressed
	screen.push_input(event, true)

func click(at: Vector2) -> void:
	await hover(at)
	button(at, true)
	await settle()
	button(at, false)
	await settle()

func board_image() -> Image:
	RenderingServer.force_draw(false)
	return battle.view.get_texture().get_image()

func capture(name_: String, image: Image) -> void:
	if not capture_dir.is_empty():
		image.save_png(capture_dir.path_join(name_ + ".png"))

# 取箭杆的实际金黄色像素，避免把法术、角色虚影、红色意图或碰撞图标计作方向。
func arrow_pixels(image: Image, cell: Vector2i, direction: Vector2i) -> int:
	var start: Vector2 = battle.view.canvas_transform * Board.to_world(Vector2(cell))
	var step: Vector2 = battle.view.canvas_transform.basis_xform(Board.project_offset(Vector2(direction)))
	var count := 0
	for along in range(3, 15):
		var pixel := Vector2i((start + step * (along / 20.0)).round())
		var color := image.get_pixelv(pixel)
		if color.r8 >= 253 and absi(color.g8 - 199) <= 2 and absi(color.b8 - 31) <= 2:
			count += 1
	return count

func footprint_pixels(image: Image, centre: Vector2i, pull := false) -> int:
	var count := 0
	for dir: Vector2i in DIRECTIONS:
		count += arrow_pixels(image,centre+dir,-dir if pull else dir)
	return count

func visible_markers() -> Array[Label]:
	var labels: Array[Label] = []
	for child in ui.push_overlay.get_children():
		if child is Label and child.is_visible_in_tree(): labels.append(child)
	return labels

# 同一帧只关掉图标，比对各个接触处的实际像素，排除法术爆发、闪白和箭杆。
func check_marker_pixels(contacts: Array[Vector2]) -> void:
	var labels := visible_markers()
	check(labels.size() == contacts.size(), "Exactly one glyph per contact")
	var visible := board_image()
	for label in labels: label.hide()
	var hidden := board_image()
	for label in labels: label.show()
	for contact in contacts:
		check(labels.any(func(label): return label.get_rect().get_center().is_equal_approx(contact)), "Glyph is centered on the collision")
		var centre := Vector2i(battle.view.canvas_transform * contact)
		var changed := 0
		for y in range(centre.y - 9, centre.y + 10):
			for x in range(centre.x - 9, centre.x + 10):
				if visible.get_pixel(x, y) != hidden.get_pixel(x, y): changed += 1
		check(changed > 30, "The actual contact glyph renders at the tile edge")

func run() -> void:
	if not capture_dir.is_empty(): DirAccess.make_dir_recursive_absolute(capture_dir)
	screen.size = Vector2i(1280,720)
	screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(screen)
	var level := Level.new()
	level.units.assign([
		{"template":"elf","cell":CASTER,"weapon":"weapon_staff"},
		{"template":"druid","cell":BLOCKED},
		{"template":"eirvanna","cell":FREE},
		{"template":"goblin_raider","cell":TARGET,"movement_power":0,"health":5,"max_health":5},
		{"template":"goblin_raider","cell":INTO_UNIT,"movement_power":0},
		{"template":"goblin_archer","cell":STOPPER,"movement_power":0}])
	level.cells = {BLOCKED + Vector2i.DOWN: {"obstacle":"rock"}}
	var editor: Control = load("res://level_editor/level_editor.tscn").instantiate()
	editor.level = level
	screen.add_child(editor)
	await settle()
	await click(editor.playtest_button.get_global_rect().get_center())
	battle = editor.playtest_scene
	if not is_instance_valid(battle):
		check(false,"Playtest button opens the battle")
		quit(1)
		return
	ui = battle.get_node("AttackInteraction")
	ui.goblin_phase.rng.seed = 16
	var positions := {"elf":CASTER, "druid":BLOCKED, "eirvanna":FREE}
	for unit in ui.deployment.units:
		await click(ui.deployment.buttons[unit].get_global_rect().get_center())
		await click(point(positions[unit.character_id]))
	await click(ui.end_turn_button.get_global_rect().get_center())
	for frame in range(240):
		if ui.goblin_phase.phase == "telegraph": break
		await process_frame
	var caster: Node2D = ui.roster.unit_at(CASTER)
	var centre: Node2D = ui.roster.unit_at(TARGET)
	var blocked: Node2D = ui.roster.unit_at(BLOCKED)
	var free: Node2D = ui.roster.unit_at(FREE)
	var into_unit: Node2D = ui.roster.unit_at(INTO_UNIT)
	var stopper: Node2D = ui.roster.unit_at(STOPPER)
	if caster == null or centre == null or blocked == null or free == null or into_unit == null or stopper == null or ui.is_deploying():
		check(false,"Deployed test formation reaches the first player turn")
		quit(1)
		return
	await click(ui._screen_point(caster.position + Vector2(0,-8)))
	for frame in range(25): await process_frame
	await click(ui.attack_button.get_global_rect().get_center())
	await hover(point(EMPTY_AIM))
	check(ui.targeting and ui.aimed_cell == EMPTY_AIM,"Mouse hover selects the empty staff target")
	var image := board_image()
	capture("01-empty-hover",image)
	for dir: Vector2i in DIRECTIONS:
		check(arrow_pixels(image,EMPTY_AIM+dir,dir) >= 5,"An empty target shows the direction on side " + str(dir))
	var modifiers: Dictionary = ui.roster.records[caster].get("forge_modifiers", {})
	ui.roster.records[caster].forge_modifiers = {"pull_instead_of_push":true}
	await settle()
	image = board_image()
	for dir: Vector2i in DIRECTIONS:
		check(arrow_pixels(image,EMPTY_AIM+dir,-dir) >= 5 and arrow_pixels(image,EMPTY_AIM+dir,dir) == 0,"Pull arrows point back towards the target")
	ui.roster.records[caster].forge_modifiers = modifiers
	button(point(EMPTY_AIM),true,MOUSE_BUTTON_RIGHT)
	button(point(EMPTY_AIM),false,MOUSE_BUTTON_RIGHT)
	check(not ui.targeting and footprint_pixels(board_image(),EMPTY_AIM,true) == 0,"Right-click cancels the preview immediately")
	for frame in range(25): await process_frame
	await click(ui.attack_button.get_global_rect().get_center())
	await hover(point(EMPTY_AIM))
	await hover(point(CASTER))
	check(ui.push_overlay.entries.is_empty(),"Leaving the legal range clears unit predictions")
	image = board_image()
	for dir: Vector2i in DIRECTIONS:
		check(arrow_pixels(image,EMPTY_AIM+dir,dir) == 0,"Old arrow disappears on invalid hover")
	var target_point: Vector2 = ui._screen_point(centre.position + Vector2(0,-8))
	await hover(target_point)
	check(ui.aimed_cell == TARGET and ui.push_overlay.entries.size() == 3,"Hover predicts the two blocked neighbours and the free one")
	var rock_contact := Board.to_world(Vector2(BLOCKED) + 0.5 * Vector2.DOWN)
	var unit_contact := Board.to_world(Vector2(INTO_UNIT) + 0.5 * Vector2.UP)
	check_marker_pixels([unit_contact, rock_contact])
	check(ui.push_overlay.ghosts[into_unit].visual_root.global_position.is_equal_approx(unit_contact), "The moving ghost reaches the blocker without covering its tile")
	await hover(point(EMPTY_AIM))
	check(visible_markers().is_empty(), "Leaving a predicted collision clears its glyph")
	await hover(target_point)
	button(target_point, true, MOUSE_BUTTON_RIGHT)
	button(target_point, false, MOUSE_BUTTON_RIGHT)
	check(not ui.targeting and visible_markers().is_empty(), "Right-click clears both contacts")
	for frame in range(25): await process_frame
	await click(ui.attack_button.get_global_rect().get_center())
	await hover(target_point)
	check_marker_pixels([unit_contact, rock_contact])
	image = board_image()
	capture("02-target-hover",image)
	var ghost = ui.push_overlay.ghosts.get(free)
	check(is_instance_valid(ghost) and ghost.visible,"The free unit has a landing ghost")
	for dir: Vector2i in DIRECTIONS:
		check(arrow_pixels(image,TARGET+dir,dir) >= 2,"Direction visible before the press, including occupied and obstructed sides")
	var facing: Vector2i = blocked.facing_dir
	var start: Vector2 = blocked.position
	var forward := Board.project_offset(Vector2.DOWN)
	if not capture_dir.is_empty():
		for frame in range(30):
			await process_frame
			capture("play-%04d" % frame, board_image())
	button(target_point,true)
	check(ui.combat.busy and not ui.targeting,"Mouse-down confirms the attack")
	image = board_image()
	capture("03-confirm",image)
	check(footprint_pixels(image,TARGET) == 0,"The first render after mouse-down already has no yellow arrow")
	check(is_instance_valid(ghost) and not ghost.visible,"Mouse-down hides the landing ghost")
	check(visible_markers().is_empty(), "Mouse-down clears all collision icons in the same draw")
	capture("play-0030", image)
	button(target_point,false)
	var peak := 0.0
	var returned := false
	var slid := false
	var projectile := false
	var sampled_impact := false
	var recoil_frames := 0
	var leaked_arrow := false
	var contact_time := -1.0
	var impact_frames := 0
	var pulse_ended := false
	for frame in range(1000):
		await process_frame
		if not ui.combat.busy: break
		var in_flight: bool = caster.spell_active and not ui.combat.pending.resolved
		if not capture_dir.is_empty() and recoil_frames < 35:
			capture("play-%04d" % (31 + frame), board_image())
		if frame == 8 or (in_flight and not projectile) or (ui.combat.pending.resolved and not sampled_impact):
			image = board_image()
			leaked_arrow = leaked_arrow or footprint_pixels(image,TARGET) > 0
			if in_flight: capture("04-projectile",image)
			sampled_impact = ui.combat.pending.resolved
		projectile = projectile or in_flight
		if not ui.combat.pending.resolved:
			check(visible_markers().is_empty(), "Windup and projectile flight have no collision glyph")
			continue
		var offset: Vector2 = blocked.visual_root.global_position - start
		var progress := offset.dot(forward) / forward.length_squared()
		if contact_time < 0.0 and blocked.visual_root.global_position.is_equal_approx(rock_contact):
			contact_time = free.elapsed
			check(into_unit.visual_root.global_position.is_equal_approx(unit_contact), "The two bodies reach their contact edges together")
			check_marker_pixels([unit_contact, rock_contact])
		var pulse: bool = contact_time >= 0.0 and free.elapsed - contact_time < 0.05 - 0.000001
		check(visible_markers().size() == (2 if pulse else 0), "Icons are visible only for 50 ms starting at physical contact")
		if pulse:
			impact_frames += 1
		elif contact_time >= 0.0:
			pulse_ended = true
		check(offset.distance_to(offset.project(forward)) < 0.005 and progress >= -0.001 and progress <= 0.501,"Recoil stays between the original tile and the contact")
		check(blocked.position == start and blocked.facing_dir == facing,"Blocked unit keeps logical tile and facing")
		peak = maxf(peak,progress)
		returned = returned or (peak > 0.3 and offset.is_zero_approx())
		var free_distance := Board.to_world(Vector2(FREE)).distance_to(free.visual_root.global_position)
		slid = slid or (free_distance > 1.0 and free_distance < forward.length()-1.0)
		if recoil_frames < 24 and not capture_dir.is_empty():
			capture("motion-%02d" % recoil_frames, board_image())
		recoil_frames += 1
	check(not ui.combat.busy and projectile and sampled_impact and not leaked_arrow,"Charge, projectile and impact keep the pointer's arrows hidden")
	check(peak > 0.3 and returned,"Blocked unit advances to contact and visibly returns")
	check(impact_frames > 0 and pulse_ended and visible_markers().is_empty(), "Impact expires before the recovery finishes")
	check(slid and free.visual_root.global_position.is_equal_approx(Board.to_world(Vector2(FREE+Vector2i.RIGHT))),"Free unit visibly slides one full tile")
	check(ui.roster.unit_at(BLOCKED) == blocked and ui.roster.unit_at(TARGET) == centre,"Final occupancy preserves blocked and centre units")
	capture("05-recovered",board_image())
	print("Staff hover and recoil failures=",failures," recoil_peak=",peak," impact_frames=",impact_frames)
	quit(1 if failures else 0)
