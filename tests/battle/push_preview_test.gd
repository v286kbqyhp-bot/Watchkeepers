extends SceneTree
const Board = preload("res://battle/board/board_state.gd")
const Prediction = preload("res://battle/targeting/push_prediction.gd")
const Overlay = preload("res://battle/presentation/push_preview_overlay.gd")
const Ghost = preload("res://battle/presentation/unit_preview_ghost.gd")
var failures := 0
var ui
var scene
var folder := ""

func _initialize() -> void: run.call_deferred()
func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)
func shot(name: String) -> void:
	await process_frame
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png(folder.path_join(name + ".png"))
func aim(cell: Vector2i) -> void:
	ui.aimed_cell = cell
	ui.attack_overlay.hovered = cell
	ui.attack_overlay.show_corners = cell in ui.attack_cells
	ui.attack_overlay.queue_redraw()
	ui.update_push_preview(cell, cell in ui.attack_cells)
	ui.update_status_icons()

func run() -> void:
	folder = ProjectSettings.globalize_path("res://../docs/art/battle/push-preview")
	DirAccess.make_dir_recursive_absolute(folder)
	# 纯规则：四方向、全部阻挡来源、空格、法杖友军及目标中心不推。
	var state := Board.new()
	var center := Vector2i(3,3)
	for direction in Prediction.Weapons.DIRECTIONS:
		var units := {center:1}
		var result := Prediction.predict("weapon_sword",center-direction,center,state,units)
		check(result.size() == 1 and result[0].destination == center+direction and result[0].blocked == "", "Four directions move one cell")
		check(Overlay.project_arrow(center,direction,0,0) == Board.to_world(Vector2(center)), "Arrow tail in current unit cell")
		check(Overlay.project_arrow(center,direction,1,0) == Board.to_world(Vector2(center+direction)), "Arrow tip in future cell")
		units[center+direction] = 2
		result = Prediction.predict("weapon_sword",center-direction,center,state,units)
		check(result[0].blocked == "unit", "Occupied destination collides")
	check(Prediction.predict("weapon_sword",Vector2i(0,0),Vector2i(1,0),state,{}).is_empty(), "Empty hit cell has no phantom push")
	check(Prediction.predict("weapon_sword",Vector2i.ZERO,center,state,{center:1}).is_empty(), "Invalid aim has no preview")
	for obstacle in [{"obstacle":"rock"},{"obstacle":"","surface":"stone"}]:
		state.set_cell(center+Vector2i.RIGHT,obstacle)
		var result := Prediction.predict("weapon_bow",center-Vector2i.RIGHT*2,center,state,{center:1})
		check(result[0].blocked == "stone", "Rock and stone block displacement")
	state.set_cell(center+Vector2i.RIGHT,{"surface":"plain","obstacle":""})
	var edge := Prediction.predict("weapon_sword",Vector2i(6,3),Vector2i(7,3),state,{Vector2i(7,3):1})
	check(edge[0].blocked == "edge", "Edge does not create off-board ghost")
	var staff_units := {center:0}
	for direction in Prediction.Weapons.DIRECTIONS: staff_units[center+direction] = direction
	var staff := Prediction.predict("weapon_staff",Vector2i(3,0),center,state,staff_units)
	check(staff.size() == 4, "Staff pushes four adjacent units but not its centre")
	for entry in staff: check(entry.direction == entry.cell-center, "Staff pushes outward")
	# 实际场景集成；注入指针坐标，不移动作者的系统鼠标。
	root.size = Vector2i(1280,720)
	scene = load("res://battle/battle_scene.tscn").instantiate()
	root.add_child(scene)
	await create_timer(.35).timeout
	ui = scene.get_node("AttackInteraction")
	ui.set_process(false)
	ui.set_process_input(false)
	ui.panel.hide()
	ui.selected = true
	ui.refresh_moves()
	var move_cell := Vector2i(2,4)
	ui.update_move_preview(ui._screen_point(Board.to_world(Vector2(move_cell))))
	check(ui.move_ghost.get_script() == ui.actor.get_script(), "Movement ghost uses actual character renderer")
	check(ui.move_ghost.visible and ui.move_ghost.position == Board.to_world(Vector2(move_cell)), "Movement ghost at reachable destination")
	check(is_equal_approx(ui.move_ghost.modulate.a, .35) and ui.move_ghost.ghost_mode, "Movement ghost transparent and without secondary FX")
	await shot("movement-real-character")
	ui.update_move_preview(ui._screen_point(Board.to_world(Vector2(7,7))))
	check(not ui.move_ghost.visible, "Unreachable movement clears ghost")
	# 地图只在测试实例上换成空地，四方向均复用正式战场和真实角色。
	var world = scene.view.get_child(0)
	for x in range(8):
		for y in range(8): world.state.set_cell(Vector2i(x,y),{"surface":"plain","obstacle":"","burning":false,"sand_dust":false})
	var target := Vector2i(4,3)
	ui.enemy.position = Board.to_world(Vector2(target))
	ui.target_cell = target
	for direction in Prediction.Weapons.DIRECTIONS:
		ui.move_actor_to_cell(target-direction)
		ui.begin_attack()
		aim(target)
		check(ui.push_overlay.entries.size() == 1, "Aim populates actual overlay")
		var ghost = ui.push_overlay.ghosts[ui.enemy]
		check(ghost.visible and ghost.position == Board.to_world(Vector2(target+direction)), "Push ghost at future cell")
		check(ghost.clip_material.get_shader_parameter("preview_tint") == Color(Ghost.YELLOW,0.85) and is_equal_approx(ghost.modulate.a, .40), "Real goblin appearance gets yellow transparent tint")
		await shot("direction-%d-%d" % [direction.x,direction.y])
		world.state.set_cell(target+direction,{"obstacle":"rock"})
		aim(target)
		var contact: Vector2 = Board.to_world(Vector2(target) + Vector2(direction) * 0.5)
		check(ghost.visible and ghost.visual_root.global_position.is_equal_approx(contact), "Blocked ghost stops at the shared edge")
		check(ui.push_overlay.markers[0].visible and ui.push_overlay.markers[0].get_rect().get_center().is_equal_approx(contact), "Collision icon marks that same edge")
		check(ui.push_overlay.markers[0].text == "💥", "User requested collision glyph")
		await shot("collision-%d-%d" % [direction.x,direction.y])
		world.state.set_cell(target+direction,{"obstacle":""})
		aim(target)
		check(ghost.visible and not ui.push_overlay.markers[0].visible, "Removing obstruction restores prediction")
		ui.cancel_attack()
		check(ui.push_overlay.entries.is_empty() and not ghost.visible, "Cancel clears all previews synchronously")
	# 法杖可推友军：用真实精灵检验黄色透明图集与 4 朝向。
	ui.set_weapon("weapon_staff")
	ui.move_actor_to_cell(Vector2i(3,1))
	ui.enemy.position = Board.to_world(Vector2(3,2))
	ui.begin_attack()
	aim(center)
	check(ui.push_overlay.entries.size() == 1 and ui.push_overlay.entries[0].blocked == "unit", "Staff push into caster predicts unit collision")
	await shot("collision-unit")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = ui._screen_point(Board.to_world(Vector2(center)))
	ui._input(click)
	check(not ui.targeting and ui.push_overlay.entries.is_empty() and not ui.push_overlay.markers[0].visible, "Pressing confirm clears the predicted collision synchronously")
	check(ui.enemy.position == Board.to_world(Vector2(3,2)) and ui.enemy_health == 3, "Preview does not execute movement or damage")
	var extras: Array[Node2D] = []
	var actual_units := {}
	for direction in Prediction.Weapons.DIRECTIONS:
		var unit = ui.ElfStaffUnit.new()
		unit.position = Board.to_world(Vector2(center+direction))
		world.world_objects.add_child(unit)
		unit.set_facing_dir(direction)
		extras.append(unit)
		actual_units[center+direction] = unit
	ui.begin_attack()
	ui.push_overlay.update_preview(Prediction.predict("weapon_staff",Vector2i(3,0),center,world.state,actual_units))
	ui.attack_overlay.hide()
	ui.hide() # 单独审阅地面箭头与虚影，排除跟随真实鼠标的屏幕攻击弧线。
	ui.actor.hide()
	ui.enemy.hide()
	ui.actor_status_row.hide()
	ui.enemy_status_row.hide()
	await shot("staff-four-directions")
	for unit in extras: unit.hide()
	ui.push_overlay.clear()
	var arrow_cells := [Vector2i(2,2),Vector2i(5,2),Vector2i(2,5),Vector2i(5,5)]
	var directions := {}
	for i in range(4):
		directions[arrow_cells[i]] = Prediction.Weapons.DIRECTIONS[i]
	var no_units: Array[Dictionary] = []
	ui.push_overlay.update_preview(no_units, directions)
	await shot("four-arrows-ground")
	# 真实 GPU 像素 alpha 检查，避免 shader 吞掉 CanvasItem.modulate。
	var viewport := SubViewport.new()
	viewport.size = Vector2i(128,128)
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var container := Node2D.new()
	viewport.add_child(container)
	var test_ghost := Ghost.create(ui.actor,container,true)
	test_ghost.position = Vector2(64,90)
	test_ghost.set_process(false)
	test_ghost.show()
	await process_frame
	RenderingServer.force_draw(false)
	var image := viewport.get_texture().get_image()
	var maximum_alpha := 0.0
	var yellow_pixels := 0
	for x in range(image.get_width()):
		for y in range(image.get_height()):
			var color := image.get_pixel(x,y)
			maximum_alpha = maxf(maximum_alpha,color.a)
			if color.a > .2 and color.r > color.b*1.5 and color.g > color.b*1.5: yellow_pixels += 1
	check(maximum_alpha > .35 and maximum_alpha < .42, "Rendered character alpha is 40%, not opaque")
	check(yellow_pixels > 100, "Rendered character retains texture under yellow tint")
	image.save_png(folder.path_join("yellow-ghost-alpha.png"))
	viewport.queue_free()
	for unit in extras: unit.queue_free()
	ui.cancel_attack()
	await process_frame
	print("Push preview failures=",failures)
	quit(1 if failures else 0)
