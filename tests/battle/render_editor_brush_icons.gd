extends SceneTree
## 复用唯一 BattleWorld 的实际地形渲染生成编辑按钮缩略图，不绘制替代素材。
const Board = preload("res://battle/board/board_state.gd")
const World = preload("res://battle/battle_world.gd")
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(64,56)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var cell := Vector2i(3,3)
	root.add_child(view)
	view.canvas_transform.origin = Vector2(32,36)-Board.to_world(Vector2(cell))
	var world := World.new()
	world.state = Board.new()
	world.state.deploying = false
	view.add_child(world)
	var folder := ProjectSettings.globalize_path("res://level_editor/art/brushes")
	DirAccess.make_dir_recursive_absolute(folder)
	for surface in Board.SURFACES:
		world.state.set_cell(cell,{"surface":surface})
		for i in range(8): await process_frame
		RenderingServer.force_draw(false)
		view.get_texture().get_image().save_png(folder.path_join(surface+".png"))
	print("Editor terrain thumbnails rendered from BattleWorld")
	quit()
