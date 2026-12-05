@tool
extends EditorPlugin

const EDITOR_SCENE := "res://level_editor/level_editor.tscn"

func _run_scene(scene: String, args: PackedStringArray) -> PackedStringArray:
	var edited := EditorInterface.get_edited_scene_root()
	if edited == null or edited.scene_file_path != EDITOR_SCENE:
		return args
	if ResourceUID.ensure_path(scene) != ResourceUID.ensure_path(ProjectSettings.get_setting("application/run/main_scene")):
		return args
	# Godot 先传原启动场景，再传插件参数。用户自定义的 -- 参数仍放在末尾。
	var at := args.find("--")
	if at < 0: at = args.size()
	args.insert(at, "--scene")
	args.insert(at + 1, EDITOR_SCENE)
	return args
