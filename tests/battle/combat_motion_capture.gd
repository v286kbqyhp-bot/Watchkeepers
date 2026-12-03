extends SceneTree
const Level = preload("res://levels/level_data.gd")
func _initialize() -> void: run.call_deferred()
func run() -> void:
	root.size = Vector2i(1280,720)
	var level := Level.new()
	level.units.assign([{"template":"elf","cell":Vector2i(3,3)}, {"template":"goblin_raider","cell":Vector2i(4,3),"health":5,"max_health":5}])
	var scene = load("res://battle/battle_scene.tscn").instantiate()
	scene.level = level
	root.add_child(scene)
	for i in range(4): await process_frame
	var ui = scene.get_node("AttackInteraction")
	ui.set_process(false)
	for unit in ui.roster.records: unit.set_process(false)
	ui.selected = true
	ui.actor.selected = true
	ui.begin_attack()
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = ui._screen_point(ui.enemy.position)
	ui._input(event)
	var folder := ProjectSettings.globalize_path("res://../docs/art/battle/combat-integration/motion")
	DirAccess.make_dir_recursive_absolute(folder)
	for frame in range(37):
		ui.update_status_icons()
		await process_frame
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_png(folder.path_join("sword-%03d.png" % frame))
		for substep in range(5):
			for unit in ui.roster.records: unit._process(0.02)
	print("Combat motion capture frames=37")
	quit()
