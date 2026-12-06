extends SceneTree
const Board = preload("res://battle/board/board_state.gd")
const Collector = preload("res://battle/units/crystal_collector.gd")
var failures := 0
var scene
var ui
var gm
var board
var folder := ""
var frame := 0
func _initialize() -> void: run.call_deferred()
func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)
func settle() -> void:
	for i in range(4): await process_frame
func pointer(point: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	event.global_position = point
	root.push_input(event,true)
	gm.brush_preview.update_pointer(point)
func click(point: Vector2) -> void:
	pointer(point)
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = point
		event.global_position = point
		root.push_input(event,true)
		await process_frame
	await settle()
	gm.brush_preview.update_pointer(point)
func point(cell: Vector2i) -> Vector2:
	return ui._screen_point(Board.to_world(Vector2(cell)))
func shot() -> Image:
	await settle()
	RenderingServer.force_draw(false)
	var image := root.get_texture().get_image()
	image.save_png(folder.path_join("step-%02d.png" % frame))
	frame += 1
	return image
func run() -> void:
	root.size = Vector2i(1280,720)
	folder = OS.get_environment("TERRAIN_BRUSH_CAPTURE_DIR")
	if folder.is_empty(): folder = ProjectSettings.globalize_path("res://../docs/art/battle/terrain-brush")
	DirAccess.make_dir_recursive_absolute(folder)
	scene = load("res://level_editor/level_editor.tscn").instantiate()
	scene.level = preload("res://levels/default_level.tres")
	root.add_child(scene)
	await settle()
	ui = scene.interaction
	gm = scene.editor_panel
	board = scene.view.get_child(0).state
	var original: Dictionary = scene.level.cells.duplicate(true)
	ui.set_process(false)
	gm.brush_preview.set_process(false)
	gm.brush_preview.pointer_inside = true
	gm.tabs.current_tab = 1
	await settle()
	var sidebar: Rect2 = gm.get_global_rect()
	check(sidebar.size.x <= 224 and sidebar.size.y <= 568 and is_equal_approx(sidebar.end.x, 1272), "The compact editor keeps its right margin")
	for corner: Vector2 in Board.diamond(Board.CENTER, Board.SIDE):
		var screen: Vector2 = ui._screen_point(corner)
		check(ui.get_rect().has_point(screen) and screen.x < sidebar.position.x, "All four board tips remain visible beside the open tools")
	await click(gm.terrain_buttons.water.get_global_rect().get_center())
	check(gm.editing and gm.tool == "paint" and gm.brush_surface == "water","One palette click arms water brush")
	check(gm.terrain_buttons.water.button_pressed,"Active brush visibly selected")
	var first := Vector2i(2,4)
	pointer(point(first))
	check(gm.brush_preview.hovered == first and gm.brush_preview.cursor.visible,"Hover highlights exact cell and shows icon")
	var before: Image = await shot()
	await click(point(first))
	check(board.get_cell(first).surface == "water","One board click replaces sand with water")
	check(gm.message.text.contains("2, 4") and gm.message.text.contains("水地"),"Success identifies cell and applied surface")
	var after: Image = await shot()
	var crop := Rect2i(Vector2i(point(first))-Vector2i(30,15),Vector2i(60,30))
	check(before.get_region(crop).get_data() != after.get_region(crop).get_data(),"GPU terrain visibly changes after click")
	var second := Vector2i(3,5)
	pointer(point(second))
	await shot()
	await click(point(second))
	check(board.get_cell(second).surface == "water" and gm.brush_surface == "water","Brush persists across consecutive cells")
	await shot()
	await click(gm.terrain_buttons.grass.get_global_rect().get_center())
	pointer(point(first))
	await shot()
	await click(point(first))
	check(board.get_cell(first).surface == "grass" and gm.terrain_buttons.grass.button_pressed,"Choose grass once and replace immediately")
	await shot()
	# UI／棋盘外不写入；结束、切页、隐藏不留游标。
	var cells_before := str(board.cells)
	await click(gm.terrain_cell_label.get_global_rect().get_center())
	check(str(board.cells) == cells_before and not gm.brush_preview.cursor.visible,"Panel input does not paint or leave ghost cursor")
	await click(Vector2(8,8))
	check(str(board.cells) == cells_before,"Outside board does not paint")
	gm.tabs.current_tab = 1
	await settle()
	gm.set_editing(false)
	check(gm.editing and gm.tool == "select" and not gm.brush_preview.cursor.visible,"Stopping tool clears preview")
	await click(gm.object_buttons.rock.get_global_rect().get_center())
	pointer(point(first))
	await shot()
	await click(point(first))
	check(board.get_cell(first).obstacle == "rock" and board.get_cell(first).surface == "plain","Rock replaces underlying grass")
	check(first not in scene.view.get_child(0).grass_cells,"Replacing grass removes rendered grass")
	check(scene.view.get_child(0).rocks.has(first),"Rock actually instantiated")
	check(board.terrain_health(first) == 2,"Rock defaults to confirmed 2 HP")
	check(not ui.collector_health_rows.has(first),"Rock has no overhead health bar")
	gm.terrain_health_spin.value = 1
	check(board.terrain_health(first) == 1,"Terrain inspector immediately edits rock HP")
	await shot()
	await click(gm.tool_buttons.erase_rock.get_global_rect().get_center())
	await click(point(first))
	check(board.get_cell(first).obstacle == "" and board.get_cell(first).surface == "plain","Removing rock leaves plain terrain")
	await click(gm.terrain_buttons.water.get_global_rect().get_center())
	await click(point(first))
	check(first in scene.view.get_child(0).water_cells,"Water exists before collector replacement")
	await click(gm.object_buttons.collector.get_global_rect().get_center())
	pointer(point(first))
	await shot()
	await click(point(first))
	var collector: Node2D = scene.view.get_child(0).collectors[first]
	check(first not in scene.view.get_child(0).water_cells and board.get_cell(first).surface == "plain","Collector replaces water data and actual water layer")
	check(collector is Collector and collector.sprite.texture == Collector.ATLAS,"Windows collector renders as terrain")
	check(collector.get_parent() == scene.view.get_child(0).world_objects,"Collector shares sorted world object parent")
	check(not ui.roster.records.has(collector) and board.terrain_health(first) == 1,"Collector is 1 HP terrain, not a character")
	check(gm.brush_preview.valid_target,"Same terrain can be repainted without duplication")
	await shot()
	var count: int = ui.roster.records.size()
	await click(point(first))
	check(ui.roster.records.size() == count and scene.view.get_child(0).collectors[first] == collector,"Repeated terrain placement keeps same instance")
	gm.set_tool("select_terrain")
	await click(point(first))
	gm.scrolls[1].ensure_control_visible(gm.terrain_property_form)
	await settle()
	gm.collector_state_picker.item_selected.emit(1)
	await settle()
	check(collector.visual_state == "damaged" and collector.steam.emitting,"Collector damaged state available in editor")
	var path := "user://terrain-brush-roundtrip.tres"
	check(scene.save_level_file(path),"Save painted board and collector")
	var result = scene.Files.read(path)
	check(result.errors.is_empty() and result.level.cells[first].collector_state == "damaged","Collector state survives serialization")
	check(result.level.cells[first].surface == "plain","Exclusive collector terrain survives serialization")
	await shot()
	gm.scrolls[1].scroll_vertical = 0
	await settle()
	await click(gm.terrain_buttons.water.get_global_rect().get_center())
	await click(point(first))
	check(first in scene.view.get_child(0).water_cells and not scene.view.get_child(0).collectors.has(first),"Water brush removes collector model and restores water")
	check(not ui.collector_health_rows.has(first),"Replacing collector removes its health UI")
	await click(gm.clear_button.get_global_rect().get_center())
	check(ui.roster.records.is_empty() and board.cells.is_empty(),"One click clears all units, objects, surfaces and flags")
	check(scene.view.get_child(0).rocks.is_empty() and scene.view.get_child(0).water_cells.is_empty() and scene.view.get_child(0).grass_cells.is_empty(),"Clear updates actual terrain layers")
	check(scene.level.cells == original,"Editing and clearing never mutate source level")
	check(scene.Files.read(path).level.units.size() == count,"Clear does not overwrite saved level")
	check(not gm.brush_preview.cursor.visible,"Clear hides brush")
	await shot()
	gm.tabs.current_tab = 1
	gm.scrolls[1].scroll_vertical = 0
	await settle()
	await click(gm.object_buttons.collector.get_global_rect().get_center())
	await click(point(Vector2i(3,3)))
	check(scene.view.get_child(0).collectors.has(Vector2i(3,3)),"Empty scene can be edited again")
	for corner in [Vector2i(0,0),Vector2i(7,0),Vector2i(7,7),Vector2i(0,7)]:
		await click(point(corner))
		check(scene.view.get_child(0).collectors.has(corner),"A click places the collector on the outer cell " + str(corner))
	# 清空草稿的序列化和正式试运行使用同一管线。
	gm.clear_scene()
	check(scene.save_level_file(path),"Save empty scene")
	var play = scene.create_playtest()
	root.add_child(play)
	await settle()
	check(play.get_node("AttackInteraction").roster.records.values().all(func(data): return data.kind == "player" and not data.get("deployed",true)),"Empty map keeps selected party in deployment without map respawn")
	play.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Terrain brush failures=",failures)
	quit(1 if failures else 0)
