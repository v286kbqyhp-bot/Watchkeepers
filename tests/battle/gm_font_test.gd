extends SceneTree
var failures := 0
func _initialize(): run.call_deferred()
func verify(control: Control, text: String):
	var f := control.get_theme_font("font")
	for c in text:
		if not f.has_char(c.unicode_at(0)):
			failures += 1
			push_error("Missing: "+c)
func run():
	root.size=Vector2i(1280,900)
	var scene=load("res://level_editor/level_editor.tscn").instantiate()
	root.add_child(scene)
	for i in range(6): await process_frame
	scene.editor_panel.message.text="第 1 次试跑：敌方已移动并预告。可操作角色干预，再结算敌方攻击。"
	verify(scene.enemy_plan_button,scene.enemy_plan_button.text)
	verify(scene.enemy_resolve_button,scene.enemy_resolve_button.text)
	verify(scene.editor_panel.message,scene.editor_panel.message.text)
	for i in range(4): await process_frame
	RenderingServer.force_draw(false)
	var folder := ProjectSettings.globalize_path("res://../docs/art/battle/enemy-turn-font-20261203")
	DirAccess.make_dir_recursive_absolute(folder)
	root.get_texture().get_image().save_png(folder.path_join("gm-font-fixed.png"))
	print("GM font failures=",failures)
	quit(1 if failures else 0)
