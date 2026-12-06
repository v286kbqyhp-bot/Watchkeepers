extends SceneTree
## 正式悬停命中与资料数据，不使用系统光标；原生输入覆盖见 unit_hover_tooltip_test。
const Battle = preload("res://battle/battle_scene.tscn")
const Board = preload("res://battle/board/board_state.gd")
var stage := SubViewport.new()
var ui
var failures := 0

func _initialize() -> void: run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func settle() -> void:
	for i in 4: await process_frame

func inspect(point: Vector2, delta := .8) -> Dictionary:
	var target: Dictionary = ui._hover_target_at(point)
	ui._advance_hover(delta, target)
	return target

func icon_point(row: Node2D, index: int) -> Vector2:
	return ui.get_global_transform().affine_inverse() * row.to_global(row.icon_center(index))

func cell_point(cell: Vector2i) -> Vector2:
	return ui._screen_point(Board.to_world(cell))

func run() -> void:
	stage.size = Vector2i(1280,720)
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	var battle = Battle.instantiate()
	stage.add_child(battle)
	await settle()
	ui = battle.get_node("AttackInteraction")
	ui.set_process(false)
	ui.set_process_input(false)
	var left = ui.unit_tooltip
	var right = ui.terrain_panel
	var board = battle.view.get_child(0).state
	var rule = ui.HoverDescriptions
	ui.actor_statuses.assign(["wet", "dust", "burning", "dying"])
	ui.enemy_statuses.assign(["wet"])
	ui.update_status_icons()
	ui.selected = true
	left.set_expanded(true)
	for i in ui.StatusRow.ORDER.size():
		var key: String = ui.StatusRow.ORDER[i]
		var target := inspect(icon_point(ui.actor_status_row,i))
		check(target.get("kind") == "status" and target.unit == ui.actor and target.status == key, "Status hit retains its owner")
		check(left.visible and left.heading.text == ui.roster.records[ui.actor].name and left.description.text.contains(rule.STATUSES[key].body), "The character dossier explains " + key)
	check(left._status_icons.get_child_count() == 4 and left._status_icons.get_child(0).accessibility_name == "潮湿", "The profile lists all live visible statuses")
	check(ui.actor_status_row.status_at(ui.actor_status_row.icon_center(0)+Vector2(4.5,0)) == "wet", "Nearest icon keeps its hit priority")
	ui.selected = true
	inspect(icon_point(ui.enemy_status_row,0))
	check(ui.selected and left.heading.text == ui.roster.records[ui.actor].name and not left.description.visible and not right.visible, "Hovering a different unit's status keeps the selected member")
	ui.selected = false
	ui._close_unit_dossier()
	inspect(icon_point(ui.enemy_status_row,0))
	check(left.portrait.is_visible_in_tree() and not left.identity.is_visible_in_tree(), "Hovering another unit's status keeps the compact portrait")
	ui.observed_enemy = ui.enemy
	left.set_expanded(true)
	inspect(icon_point(ui.enemy_status_row,0))
	check(left.column.visible and left.heading.text == ui.roster.records[ui.enemy].name and left.description.text.contains(rule.STATUSES.wet.body), "The selected enemy's own status can be inspected")
	ui.observed_enemy = null
	ui._close_unit_dossier()
	var old := icon_point(ui.actor_status_row,3)
	ui.actor_statuses.clear()
	ui.update_status_icons()
	inspect(old)
	check(not left.visible or not left.description.text.contains(rule.STATUSES.dying.body), "Removed statuses disappear immediately")
	var cell := Vector2i(5,1)
	var point := cell_point(cell)
	for surface in ["plain","grass","water","sand","pit","stone","chasm"]:
		board.set_cell(cell, {"surface":surface})
		var target := inspect(point)
		check(target.get("cell") == cell, "Tests sample the real pointed cell")
		var expected: Dictionary = rule.terrain(board.get_cell(cell))
		check(right.visible and right.heading.text == expected.title and right.description.text == expected.body and not right.description.text.is_empty(), "Every real ground surface can be inspected: " + surface)
	board.set_cell(cell, {"surface":"grass", "burning":true})
	inspect(point,0)
	check(right.heading.text == "草地" and right.description.text.contains("燃烧"), "Changing the inspected ground refreshes its effect without mouse movement")
	board.set_cell(cell, {"surface":"sand", "burning":false, "sand_dust":true})
	inspect(point,0)
	check(right.heading.text == "沙地" and right.description.text.contains("本场战斗持续"), "Dust status is live")
	board.set_cell(cell, {"obstacle":"rock", "terrain_health":1})
	inspect(point,0)
	check(right.heading.text == "岩石" and right.description.text.contains("1/2"), "Damaged rocks show actual remaining durability")
	board.set_cell(cell, {"collector":true})
	await settle()
	inspect(point,0)
	check(right.heading.text == "水晶采集器" and right.description.text.contains("1/1"), "Collector state uses the terrain record")
	board.set_cell(cell, {"surface":"plain"})
	ui.goblin_phase.quake_warning.assign([cell])
	inspect(point,0)
	check(right.heading.text == "地震预警", "A scheduled quake is readable in the fixed tile dossier")
	ui.goblin_phase.quake_warning.clear()
	inspect(point,0)
	check(right.heading.text == "普通地面", "Warning removal restores the real underlying ground")
	var before: Dictionary = board.cells.duplicate(true)
	var moves: int = ui.moves_left
	for dimensions in [Vector2i(640,360),Vector2i(800,600),Vector2i(1280,720)]:
		stage.size = dimensions
		await settle()
		ui._update_end_turn_button()
		ui.update_status_icons()
		inspect(cell_point(cell))
		await settle()
		inspect(cell_point(cell))
		if right.visible:
			var bounds: Rect2 = right.get_global_rect()
			check(Rect2(Vector2.ZERO, Vector2(dimensions)).encloses(bounds) and not bounds.intersects(ui.panel.get_global_rect()), "Terrain in the left information dock at %s" % dimensions)
	check(board.cells == before and ui.moves_left == moves, "Reading both fixed panels has no gameplay effect")
	print("Hover context failures=", failures)
	quit(failures)
