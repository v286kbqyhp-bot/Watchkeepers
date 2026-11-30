extends SceneTree
## Offline authoring step; runtime never reads art-work or docs.
func _initialize() -> void:
	var source := ProjectSettings.globalize_path("res://../art-work/3d/buildings/crystal-collector/frames")
	var target := ProjectSettings.globalize_path("res://battle/art/units/crystal_collector")
	DirAccess.make_dir_recursive_absolute(target)
	for layer in ["working", "crystal-mask", "damaged", "damaged-mask", "destroyed", "destroyed-mask"]:
		var count := 1 if layer.begins_with("destroyed") else 24
		var columns := 1 if count == 1 else 6
		var rows := 1 if count == 1 else 4
		var sheet := Image.create(80*columns,96*rows,false,Image.FORMAT_RGBA8)
		sheet.fill(Color.TRANSPARENT)
		for i in range(count):
			var frame := Image.load_from_file(source+"/%s-%02d.png" % [layer,i])
			if frame == null or frame.get_size() != Vector2i(80,96):
				push_error("Missing collector %s frame %d" % [layer,i])
				quit(1)
				return
			sheet.blit_rect(frame,Rect2i(0,0,80,96),Vector2i((i%columns)*80,(i/columns)*96))
		var result := sheet.save_png(target+"/%s.png" % layer)
		print("Collector ",layer," atlas result=",result,"; ",count," frames, 80x96")
		if result != OK:
			quit(result)
			return
	quit(0)
