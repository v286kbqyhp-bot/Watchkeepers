extends SceneTree
## 打开真实关卡编辑入口供作者继续操作；只切到地形页，不改关卡。
func _initialize() -> void: run.call_deferred()
func run() -> void:
	root.size = Vector2i(1280,720)
	root.title = "关卡编辑 · 地形笔刷"
	var scene = load("res://level_editor/level_editor.tscn").instantiate()
	root.add_child(scene)
	for i in range(4): await process_frame
	scene.editor_panel.tabs.current_tab = 1
