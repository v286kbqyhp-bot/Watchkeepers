extends SceneTree
const Level = preload("res://levels/level_data.gd")
const Board = preload("res://battle/board/board_state.gd")
var failures := 0
var ui
var scene
var world
var cell := Vector2i(3,3)
var away := Vector2(12,12)
var folder := ""
func _initialize() -> void: run.call_deferred()
func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)
func refresh(point: Vector2, available := true) -> void:
	ui._refresh_collector_health_rows(point,available)
func opaque_point(collector: Node2D) -> Vector2:
	var sprite: Sprite2D = collector.sprite
	var rect := sprite.get_rect()
	for y in range(int(rect.position.y),int(rect.end.y)):
		for x in range(int(rect.position.x),int(rect.end.x)):
			var p := Vector2(x+.5,y+.5)
			if sprite.is_pixel_opaque(p): return ui._screen_point(sprite.to_global(p))
	return away
func shot(name: String) -> int:
	await process_frame
	RenderingServer.force_draw(false)
	var image: Image = root.get_texture().get_image()
	image.save_png(folder.path_join(name+".png"))
	var row: Node2D = ui.collector_health_rows[cell]
	var rect := Rect2i(row.position+row.health_rect().position*row.scale,row.health_rect().size*row.scale)
	var red := 0
	for y in range(rect.position.y,rect.end.y):
		for x in range(rect.position.x,rect.end.x):
			var pixel := image.get_pixel(x,y)
			if pixel.r > .7 and pixel.g < .3 and pixel.b < .3: red += 1
	return red
func run() -> void:
	root.size = Vector2i(1280,720)
	folder = ProjectSettings.globalize_path("res://../docs/art/battle/collector-health-visibility")
	DirAccess.make_dir_recursive_absolute(folder)
	var level := Level.new()
	level.cells = {cell:{"collector":true},Vector2i(5,5):{"collector":true},Vector2i(6,2):{"obstacle":"rock"}}
	level.units.assign([{"template":"elf","cell":Vector2i(2,3)}])
	scene = load("res://battle/battle_scene.tscn").instantiate()
	scene.level = level
	root.add_child(scene)
	for i in range(4): await process_frame
	ui = scene.get_node("AttackInteraction")
	ui.set_process(false)
	world = scene.view.get_child(0)
	var collector: Node2D = world.collectors[cell]
	collector.set_process(false)
	collector.sprite.frame = 0
	refresh(away)
	check(not ui.collector_health_rows[cell].visible,"Collector health hidden by default")
	check(not ui.collector_health_rows.has(Vector2i(6,2)),"Rock still has no health bar")
	var hidden_red := await shot("idle-hidden")
	var hover := opaque_point(collector)
	check(Board.from_world(ui._world_point(hover)) != cell,"Hover sample is model above its ground cell")
	refresh(hover)
	check(ui.collector_health_rows[cell].visible,"Hovering model upper part shows health")
	check(not ui.collector_health_rows[Vector2i(5,5)].visible,"Hover only reveals the chosen collector")
	check(await shot("hover-visible") > hidden_red,"GPU actually renders the newly visible red bar")
	refresh(away)
	check(not ui.collector_health_rows[cell].visible,"Mouse leaves: health immediately hidden")
	refresh(hover,false)
	check(not ui.collector_health_rows[cell].visible,"Window exit/focus loss hides hover health")
	# 图集透明角不算悬停；使用当前帧真实不透明像素。
	var transparent: Vector2 = ui._screen_point(collector.sprite.to_global(collector.sprite.get_rect().position))
	refresh(transparent)
	check(not ui.collector_health_rows[cell].visible,"Transparent atlas corner is not a model hit")
	ui.selected = true
	ui.set_weapon("weapon_sword")
	ui.begin_attack()
	refresh(away)
	check(cell in ui.attack_cells and not ui.collector_health_rows[cell].visible,"Being in attack range alone does not show health")
	var aim := Vector2.ZERO
	for x in range(-22,23):
		var wp := Board.to_world(Vector2(cell))+Vector2(x,0)
		if Board.from_world(wp) == cell and not collector.sprite.is_pixel_opaque(collector.sprite.to_local(wp)):
			aim = ui._screen_point(wp)
			break
	check(aim != Vector2.ZERO,"Aim sample is ground outside model silhouette")
	refresh(aim)
	check(ui.collector_health_rows[cell].visible,"Actual valid attack preview shows target health without model hover")
	await shot("attack-preview-visible")
	ui.cancel_attack()
	refresh(aim)
	check(not ui.collector_health_rows[cell].visible,"Cancel preview clears bar when pointer is off model")
	ui.begin_attack()
	ui.input_suspended = true
	refresh(aim)
	check(not ui.collector_health_rows[cell].visible,"Paused editor does not retain attack preview health")
	ui.input_suspended = false
	ui.cancel_attack()
	world.state.set_cell(cell,{"threatened":true})
	world.attack_intent.show()
	refresh(away,false)
	check(ui.collector_health_rows[cell].visible,"Active enemy threat preview shows health independently of hover")
	world.attack_intent.hide()
	refresh(away)
	check(not ui.collector_health_rows[cell].visible,"Hidden historical intent flags do not expose health")
	world.state.set_cell(cell,{"threatened":false})
	for state in ["working","damaged","destroyed"]:
		collector.set_visual_state(state)
		refresh(opaque_point(collector))
		check(ui.collector_health_rows[cell].visible,"All collector states use their own model silhouette")
	world.state.set_cell(cell,{"terrain_health":0})
	refresh(opaque_point(collector))
	check(ui.collector_health_rows[cell].current_health == 0,"Visible health reflects live value")
	world.state.set_cell(cell,{"collector":false})
	refresh(away)
	check(not ui.collector_health_rows.has(cell),"Removing collector clears cached health row")
	print("Collector health visibility failures=",failures)
	quit(1 if failures else 0)
