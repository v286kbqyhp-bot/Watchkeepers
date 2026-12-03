extends SceneTree
## 可交互审阅：只给正式编辑器注入独立草稿，不保存、不另造 world。
const Level = preload("res://levels/level_data.gd")
func _initialize() -> void: run.call_deferred()
func run() -> void:
	root.size = Vector2i(1280,720)
	var level := Level.new()
	level.display_name = "攻击与受击审阅"
	level.cells = {Vector2i(5,2):{"obstacle":"rock"},Vector2i(5,4):{"surface":"water"},Vector2i(5,5):{"surface":"pit"}}
	level.units.assign([
		{"template":"elf","cell":Vector2i(2,3),"weapon":"weapon_sword"},
		{"template":"goblin_raider","cell":Vector2i(3,3),"health":5,"max_health":5},
		{"template":"druid","cell":Vector2i(2,5),"weapon":"weapon_staff"},
		{"template":"goblin_raider","cell":Vector2i(4,5)}])
	var scene = load("res://level_editor/level_editor.tscn").instantiate()
	scene.level = level
	root.add_child(scene)
	await process_frame
	scene.editor_panel.hide()
	await process_frame
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png("res://../docs/art/battle/combat-integration/live-review.png")
