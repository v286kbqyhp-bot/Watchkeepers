extends SceneTree
const WORK := "/Users/a488/Documents/ChatGPT/16days/art-work/2d/comics/imperial-council-v2"
const OUT := "/Users/a488/Documents/ChatGPT/16days/docs/art/comic/imperial-council-v2"
var failures: Array[String] = []
func _initialize() -> void:
	run.call_deferred()
func run() -> void:
	var scene: Node2D = load("res://page.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	var groups := []
	for i in range(1,5): groups.append(scene.get_node("Panel%02d" % i))
	for i in groups.size():
		var panel: Node2D = groups[i]
		var original := panel.position
		var positions := {}
		for group in groups:
			for child in group.get_children(): positions[child] = child.global_position
		panel.position.y -= 48
		for group in groups:
			for child in group.get_children():
				var expected: Vector2 = positions[child] + (Vector2(0,-48) if group == panel else Vector2.ZERO)
				if child.global_position != expected: failures.append("Movement isolation " + child.name)
		panel.hide()
		for child in panel.get_children():
			if child.is_visible_in_tree(): failures.append("Visibility isolation " + child.name)
		for group in groups:
			if group != panel and not group.is_visible_in_tree(): failures.append("Other panel hidden")
		panel.show(); panel.position = original
	var comps: Array = JSON.parse_string(FileAccess.get_file_as_string("res://components.json"))
	for p in range(1,5):
		var border_z := -1; var background_z := -1; var character_z := -1; var dialogue_z := 10000
		for c in comps:
			if c.panel != p: continue
			if c.name.contains("独立方正边框"): border_z = c.index
			elif c.name.contains("背景") or c.name.contains("会议全景"): background_z = c.index
			elif c.name.begins_with("king") or c.name.begins_with("baron"): character_z = maxi(character_z,c.index)
			else: dialogue_z = mini(dialogue_z,c.index)
		if not (border_z < background_z and background_z < dialogue_z): failures.append("Border/background/dialogue order " + str(p))
		if character_z > -1 and not (background_z < character_z and character_z < dialogue_z): failures.append("Character order " + str(p))
	if DisplayServer.get_name() != "headless":
		root.size = Vector2i(1366,1024)
		root.content_scale_size = Vector2i(683,512)
		await process_frame
		RenderingServer.force_draw()
		var shot := root.get_texture().get_image()
		shot.resize(683,512,Image.INTERPOLATE_NEAREST)
		shot.save_png(OUT + "/godot-node-render.png")
	var result := {"panels":4,"component_count":comps.size(),"independent_move_up_pixels":48,"independent_visibility":true,"hierarchy":"border < background < character < dialogue < pixel text","failures":failures}
	FileAccess.open(WORK + "/node-validation.json",FileAccess.WRITE).store_string(JSON.stringify(result,"  "))
	print("COMIC_NODE_CHECK failures=",failures.size())
	quit(0 if failures.is_empty() else 1)
