extends SceneTree
const Rules = preload("res://battle/targeting/weapon_targeting.gd")
const Board = preload("res://battle/board/board_state.gd")
var failures := 0
func _initialize() -> void: run.call_deferred()
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
func settle() -> void:
	for i in range(4): await process_frame
func click_at(point: Vector2) -> void:
	Input.warp_mouse(point)
	await settle()
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.global_position = point
		event.pressed = pressed
		Input.parse_input_event(event)
		await process_frame
func verify_weapon_ranges() -> void:
	var state = Board.new()
	var origin := Vector2i(3,3)
	var occupied: Array[Vector2i] = [Vector2i(5,3)]
	for weapon in ["weapon_sword","weapon_hammer"]:
		var cells = Rules.selection_cells(weapon,origin,state,occupied)
		check(cells.size()==4,"Melee has four adjacent cells")
		check(Vector2i(4,3) in cells and Vector2i(4,4) not in cells,"Melee excludes diagonal")
	state.set_cell(Vector2i(4,3),{"surface":"stone"})
	var bow = Rules.selection_cells("weapon_bow",origin,state,occupied)
	check(Vector2i(4,3) in bow and Vector2i(5,3) not in bow,"Bow stops at first stone")
	state.set_cell(Vector2i(4,3),{"surface":"plain"})
	bow = Rules.selection_cells("weapon_bow",origin,state,occupied)
	check(Vector2i(5,3) in bow and Vector2i(6,3) not in bow and Vector2i(4,3) in bow,"Bow includes path up to first unit")
	state.set_cell(Vector2i(4,3),{"obstacle":"rock"})
	bow = Rules.selection_cells("weapon_bow",origin,state,occupied)
	check(Vector2i(4,3) in bow and Vector2i(5,3) not in bow,"Bow rock blocks shot")
	var staff = Rules.selection_cells("weapon_staff",origin,state,occupied)
	check(Vector2i(4,3) not in staff and Vector2i(5,3) in staff and Vector2i(7,3) in staff,"Staff skips adjacent tile and crosses blockers")
	for caster: Vector2i in [Vector2i(0,0), Vector2i(2,5), Vector2i(7,7)]:
		var targets := Rules.selection_cells("weapon_staff", caster, state, occupied)
		for y in Board.SIDE:
			for x in Board.SIDE:
				var cell := Vector2i(x,y)
				var gap := (cell - caster).abs()
				var in_line := (gap.x == 0 or gap.y == 0) and gap.x + gap.y >= 2
				check(targets.has(cell) == in_line, "Staff reach from %s to %s" % [caster, cell])
		check(targets.all(Board.inside), "Staff range ends at the board edge")

func run() -> void:
	verify_weapon_ranges()
	root.size = Vector2i(1280,720)
	var scene = load("res://battle/battle_scene.tscn").instantiate()
	root.add_child(scene)
	await settle()
	var ui = scene.get_node("AttackInteraction")
	await click_at(ui._screen_point(ui.actor.position+Vector2(0,-9)))
	await create_timer(.3).timeout
	await click_at(ui.attack_button.get_global_rect().get_center())
	check(ui.targeting and not ui.move_overlay.visible and ui.attack_overlay.visible,"Attack replaces movement overlay")
	var cell := Vector2i(2,4)
	Input.warp_mouse(ui._screen_point(Board.to_world(Vector2(cell))))
	await settle()
	check(ui.attack_overlay.show_corners and ui.attack_overlay.hovered == cell,"Legal empty cell gets corner frame")
	var folder := OS.get_environment("WEAPON_RANGE_CAPTURE_DIR")
	if folder.is_empty(): folder = ProjectSettings.globalize_path("res://../docs/art/battle/weapon-ranges")
	DirAccess.make_dir_recursive_absolute(folder)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder+"/sword-corners.png")
	await click_at(ui._screen_point(ui.enemy.position+Vector2(0,-9)))
	check(not ui.selected and not ui.targeting,"Invalid attack cancels selection")
	await click_at(ui._screen_point(ui.actor.position+Vector2(0,-9)))
	await create_timer(.3).timeout
	ui.begin_attack()
	for index in range(4):
		ui.set_weapon(Rules.IDS[index])
		await settle()
		check(ui.weapon_id == Rules.IDS[index],"Weapon picker updates rules")
		Input.warp_mouse(ui._screen_point(ui.enemy.position+Vector2(0,-9)))
		await settle()
		if index in [1,2]: check(ui.over_enemy and ui.attack_overlay.show_corners,"In range enemy uses same corner frame")
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(folder+"/"+Rules.IDS[index]+".png")
	ui.set_weapon("weapon_bow")
	for offset in [Vector2(18,0),Vector2(-18,0),Vector2(0,9),Vector2(0,-9)]:
		Input.warp_mouse(ui._screen_point(ui.enemy.position+offset))
		await settle()
		check(ui.over_enemy and ui.attack_overlay.show_corners and ui.aimed_cell == Board.from_world(ui.enemy.position),"Whole enemy cell highlights")
	check(ui.attack_overlay.z_index < ui.enemy.z_index,"Frame renders beneath units")
	check(not ui.enemy.has_node("GroundLockRing"),"Circular reticle removed")
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder+"/enemy-cell-corners.png")
	await click_at(ui._screen_point(ui.enemy.position+Vector2(18,0)))
	check(not ui.targeting and ui.last_attack_cell == Board.from_world(ui.enemy.position),"Enemy cell edge click confirms target")
	while ui.combat.busy: await process_frame
	ui.reset_actions() # 独立试验下一把武器选取空格。
	await click_at(ui._screen_point(ui.actor.position + Vector2(0,-9)))
	ui.begin_attack()
	ui.set_weapon("weapon_sword")
	await click_at(ui._screen_point(Board.to_world(Vector2(cell))))
	check(not ui.targeting and ui.last_attack_cell == cell and ui.source_cell == Vector2i(1,4),"Selecting empty attack cell never moves player")
	while ui.combat.busy: await process_frame
	ui.reset_actions()
	await click_at(ui._screen_point(ui.actor.position + Vector2(0,-9)))
	ui.set_weapon("weapon_staff")
	ui.begin_attack()
	Input.warp_mouse(ui._screen_point(Board.to_world(Vector2(1,1))))
	await settle()
	print("Weapon targeting failures=",failures)
	if "--review" in OS.get_cmdline_user_args() and failures == 0: return
	quit(failures)
