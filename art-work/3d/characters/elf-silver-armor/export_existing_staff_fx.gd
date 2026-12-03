extends SceneTree
## Offline export only: reuse the existing project effect script without redesigning it.
const FX = preload("res://weapons/staff_pixel_preview/staff_fx_overlay.gd")
const BASE = "res://../art-work/2d/characters/elf-silver-armor/hold-cast-v2/"
func _init() -> void:
	call_deferred("_run")
func _run() -> void:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(BASE + "timing.json"))
	var out_dir = ProjectSettings.globalize_path(BASE + "fx")
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = Vector2i(128,128)
	root.title = "Existing staff FX offline export"
	var vp = SubViewport.new()
	vp.size = Vector2i(512,512)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var back = FX.new()
	back.is_back_layer = true
	back.scale = Vector2(4,4)
	vp.add_child(back)
	var front = FX.new()
	front.is_back_layer = false
	front.scale = Vector2(4,4)
	vp.add_child(front)
	var no_trail: Array[Vector2] = []
	var failures = 0
	for f in parsed.frames:
		var phase = "cast" if f.phase == "release" else ("charge" if f.phase == "charge" else "idle")
		var pos = Vector2(f.gem_px[0], f.gem_px[1])
		back.update_state(pos,f.charge,f.flash,phase,f.frame/30.0,true,no_trail)
		front.update_state(pos,f.charge,f.flash,phase,f.frame/30.0,true,no_trail)
		await process_frame
		await RenderingServer.frame_post_draw
		var img = vp.get_texture().get_image()
		if img == null or img.is_empty():
			failures += 1
		else:
			var err = img.save_png(out_dir.path_join("%04d.png" % (int(f.frame)+1)))
			if err != OK: failures += 1
	print("EXISTING_STAFF_FX frames=",parsed.frames.size()," failures=",failures)
	quit(0 if failures == 0 else 1)
