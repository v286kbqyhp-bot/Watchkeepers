extends SceneTree
## 宝石法杖像素风预览真实图形窗口验收与多阶段截图脚本。
## 运行方式（需可见图形窗口，不可加 --headless）：
##   godot --path game --script ../tests/capture_staff_preview.gd

const SCENE_PATH := "res://weapons/staff_pixel_preview/staff_preview.tscn"
const OUT_DIR := "res://../docs/art/weapons/pixel-preview"


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var out_abs := ProjectSettings.globalize_path(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(out_abs)

	var win := get_root()
	win.size = Vector2i(1240, 680)
	win.title = "Staff Pixel Preview Capture"

	var packed: PackedScene = load(SCENE_PATH)
	if packed == null:
		push_error("Failed to load scene: " + SCENE_PATH)
		quit(1)
		return

	var preview := packed.instantiate()
	win.add_child(preview)

	# 等待初始帧完成渲染
	await process_frame
	await process_frame

	var shots := [
		{"file": "01_idle.png", "frame": 0, "fx": true, "bg": 0},
		{"file": "02_raise.png", "frame": 6, "fx": true, "bg": 0},
		{"file": "03_charge_peak.png", "frame": 12, "fx": true, "bg": 0},
		{"file": "04_cast_flash.png", "frame": 15, "fx": true, "bg": 0},
		{"file": "05_recover.png", "frame": 19, "fx": true, "bg": 0},
		{"file": "06_light_bg_charge.png", "frame": 12, "fx": true, "bg": 2},
		{"file": "07_fx_off_cast.png", "frame": 15, "fx": false, "bg": 0},
	]

	var failures := 0
	for shot in shots:
		preview.call("set_preview_state", shot["frame"], shot["fx"], shot["bg"])
		await process_frame
		await process_frame
		var img := win.get_texture().get_image()
		if img == null or img.is_empty():
			push_error("Empty viewport image for " + str(shot["file"]))
			failures += 1
			continue
		var path := out_abs.path_join(str(shot["file"]))
		var err := img.save_png(path)
		if err != OK:
			push_error("Failed to save " + path + " err=" + str(err))
			failures += 1
		else:
			print("CAPTURED: ", path, " (", img.get_width(), "x", img.get_height(), ")")

	print("STAFF_PREVIEW_CAPTURE failures=", failures)
	quit(0 if failures == 0 else 1)
