extends SceneTree
const Level = preload("res://levels/level_data.gd")
const Board = preload("res://battle/board/board_state.gd")
var failures := 0
var scene
var ui
var gm
var folder := "res://../docs/art/battle/unit-palette"
func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)
func settle() -> void:
	for i in range(3): await process_frame
func click(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	root.push_input(motion,true)
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.global_position = point
		event.pressed = pressed
		root.push_input(event,true)
	await process_frame
func cell_click(cell: Vector2i) -> void:
	await click(ui._screen_point(Board.to_world(Vector2(cell))))
func unit_click(unit: Node2D) -> void:
	for y in range(-55,-10):
		for x in range(-10,11):
			var point: Vector2 = unit.position+Vector2(x,y)
			if ui.roster.pick(point) == unit:
				await click(ui._screen_point(point))
				return
	check(false,"No visible character pixel available for selection")
func palette_click(template: String) -> void:
	gm.scrolls[0].scroll_vertical = 0
	await settle()
	await click(gm.unit_buttons[template].get_global_rect().get_center())
func shot(name: String) -> void:
	await settle()
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png(folder.path_join(name+".png"))
func run() -> void:
	root.size = Vector2i(1280,720)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var level := Level.new()
	level.cells = {Vector2i(4,1):{"obstacle":"rock"},Vector2i(4,2):{"surface":"pit"},Vector2i(4,3):{"collector":true}}
	scene = load("res://level_editor/level_editor.tscn").instantiate()
	scene.level = level
	root.add_child(scene)
	await create_timer(0.3).timeout
	await settle()
	ui = scene.get_node("AttackInteraction")
	ui.set_process(false)
	gm = scene.editor_panel
	gm.brush_preview.set_process(false)
	gm.brush_preview.pointer_inside = true
	check(gm.unit_buttons.size() == 3 and gm.party_buttons.size() == 3 and not gm.unit_form.visible and gm.inspected == null,"Icons available without preselecting any unit")
	for button in gm.unit_buttons.values():
		check(button.icon is AtlasTexture and button.icon.region.size.x > 0,"Icon reuses cropped existing character atlas")
	await palette_click("goblin_raider")
	check(gm.editing and gm.tool == "place" and gm.brush_unit == "goblin_raider","One icon click enters placement without mode toggle")
	var first_cell := Vector2i(1,4)
	gm.brush_preview.update_pointer(ui._screen_point(Board.to_world(Vector2(first_cell))))
	check(gm.brush_preview.cursor.visible and gm.brush_preview.valid_target and gm.brush_preview.icon.texture == gm.unit_icons.goblin_raider,"Unit brush shows cursor icon and valid tile")
	await shot("01-place")
	await cell_click(first_cell)
	var first: Node2D = ui.roster.unit_at(first_cell)
	check(first != null and gm.inspected == null and not gm.unit_form.visible,"Placement creates unit without selecting it or opening attributes")
	if first == null:
		quit(1)
		return
	await cell_click(Vector2i(2,5))
	check(ui.roster.records.size() == 2 and gm.tool == "place" and gm.unit_buttons.goblin_raider.button_pressed,"Continuous placement keeps icon active")
	gm._edit("health",1)
	gm.spin_hp.value = 1
	check(ui.roster.records[first].health == 3,"Hidden stale fields cannot edit while placing")
	gm.brush_preview.update_pointer(ui._screen_point(Board.to_world(Vector2(first_cell))))
	check(not gm.brush_preview.valid_target,"Occupied tile is shown invalid")
	await cell_click(first_cell)
	check(ui.roster.records.size() == 2 and gm.message.text.contains("已有单位"),"Occupied click rejected visibly")
	for blocked in [Vector2i(4,1),Vector2i(4,2),Vector2i(4,3)]:
		check(not gm.can_apply_brush(blocked),"Preview rejects blocking terrain")
		check(ui.roster.place("goblin_raider",blocked) == null,"Commit uses same placement validation")
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.pressed = true
	event.position = ui._screen_point(Board.to_world(Vector2(first_cell)))
	root.push_input(event,true)
	await settle()
	check(gm.editing and gm.tool == "select","Right click ends brush into unit selection")
	await unit_click(first)
	check(gm.inspected == first and gm.unit_form.visible,"Click existing unit opens only that instance's properties")
	gm.spin_max_hp.value = 8
	gm.spin_hp.value = 6
	gm.spin_attack.value = 4
	check(ui.roster.records[first].health == 6 and ui.roster.records[first].attack_power == 4,"Selected instance remains editable")
	await shot("02-selected")
	await palette_click("goblin_raider")
	check(gm.inspected == null and not gm.unit_form.visible,"Choosing a new placement icon clears inspector")
	await cell_click(Vector2i(0,3))
	var third: Node2D = ui.roster.unit_at(Vector2i(0,3))
	check(ui.roster.records[third].health == 3 and ui.roster.records[third].weapon == "weapon_sword" and ui.roster.records[first].health == 6,"New unit keeps defaults, separate from edited instance")
	var cells := [Vector2i(0,4),Vector2i(0,5),Vector2i(0,6),Vector2i(1,6),Vector2i(2,6)]
	for i in range(1,gm.UNIT_IDS.size()):
		var template: String = gm.UNIT_IDS[i]
		await palette_click(template)
		await cell_click(cells[i-1])
		var unit: Node2D = ui.roster.unit_at(cells[i-1])
		check(unit != null and ui.roster.records[unit].template == template,"Each icon places its corresponding template")
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_ESCAPE
	root.push_input(key,true)
	await settle()
	check(gm.tool == "select" and gm.editing,"Esc stops placing, ready to select")
	await cell_click(Vector2i(6,6))
	check(gm.inspected == null and not gm.unit_form.visible,"Empty selection hides properties")
	var captured = scene.capture_level()
	check(captured.units.size() == 5 and level.units.is_empty(),"Instances serialize but authored level is untouched")
	root.size = Vector2i(800,600)
	await settle()
	await palette_click("goblin_archer")
	check(gm.get_global_rect().position.x >= 0 and gm.get_global_rect().end.y <= 600,"Panel fits small viewport")
	for button in gm.unit_buttons.values(): check(gm.get_global_rect().encloses(button.get_global_rect()),"All unit icons stay visible in small viewport")
	await shot("03-place-800")
	gm.inspect(first)
	await shot("04-selected-800")
	gm.tabs.current_tab = 1
	await settle()
	gm.select_terrain_brush("sand")
	check(gm.editing and gm.tool == "paint" and gm.brush_texture() == gm.brush_icons.sand,"Terrain brush remains independent")
	gm.tabs.current_tab = 0
	await settle()
	check(gm.editing and gm.tool == "select","Tab switch stops brush while staying in editor")
	await palette_click("goblin_raider")
	key.keycode = KEY_F1
	root.push_input(key,true)
	await settle()
	check(not gm.visible and gm.editing and ui.input_suspended and not gm.brush_preview.cursor.visible,"Hiding editor stops brush but never enables battle")
	print("Unit palette editor failures=%d" % failures)
	quit(1 if failures else 0)
