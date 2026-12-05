extends SceneTree
const Sequence := preload("res://title/comic_sequence.gd")
var failures := 0
var checked := {}
var out := "res://../docs/reviews/comic-sequence"
func _initialize() -> void: run.call_deferred()
func check(ok: bool, message: String) -> void:
	if not ok: failures += 1;push_error(message)
func frame() -> void:
	await process_frame
	RenderingServer.force_draw(false)
func run() -> void:
	var seq := Sequence.new();root.add_child(seq)
	var captions := "公元1778年王都男爵府希尔哈克南良男爵的手下出发"
	for page in seq.pages:
		for panel in page.panels:
			for line in panel.lines: captions += line.text
	for c in captions:
		if not c.strip_edges().is_empty():
			checked[c]=seq._font.has_char(c.unicode_at(0))
			check(checked[c], "Comic font missing character: " + c)
	check(not Sequence.FONT.has_char("陛".unicode_at(0)), "Regression covers the actual Ark font gap")
	var records = JSON.parse_string(FileAccess.get_file_as_string("res://../art-work/2d/comics/imperial-council-v2/dialogue.json"))
	var components = JSON.parse_string(FileAccess.get_file_as_string("res://../art-work/2d/comics/imperial-council-v2/components.json"))
	var comparisons := []
	for record in records:
		if not record.layer.begins_with("台词"): continue
		var viewport := SubViewport.new();viewport.size=Vector2i(683,512);viewport.transparent_bg=true;viewport.disable_3d=true
		viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(viewport)
		var label := Label.new();label.text=record.text;label.position=Vector2(record.position[0],record.position[1])
		label.add_theme_font_override("font",seq._font);label.add_theme_font_size_override("font_size",12)
		label.add_theme_color_override("font_color",Color("252420"));label.add_theme_constant_override("line_spacing",-1)
		label.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST;viewport.add_child(label)
		await frame();await frame()
		var actual := viewport.get_texture().get_image()
		var path := ""
		for component in components:
			if component.name==record.layer:path=component.png
		var original := Image.load_from_file(path)
		var different := 0
		for y in 512:
			for x in 683:
				if absf(actual.get_pixel(x,y).a-original.get_pixel(x,y).a)>0.02:different+=1
		check(different==0,"Native glyph pixels must match the approved original: "+record.layer+" differences="+str(different))
		comparisons.append({"layer":record.layer,"different_alpha_pixels":different})
		viewport.queue_free()
	var proof := SubViewport.new();proof.size=Vector2i(680,110);proof.transparent_bg=false
	proof.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(proof)
	var background:=ColorRect.new();background.size=Vector2(680,110);background.color=Color("f4ecd9");proof.add_child(background)
	var proof_label:=Label.new();proof_label.text="陛下，既然是男爵的安排。";proof_label.position=Vector2(10,18);proof_label.scale=Vector2(4,4)
	proof_label.add_theme_font_override("font",seq._font);proof_label.add_theme_font_size_override("font_size",12)
	proof_label.add_theme_color_override("font_color",Color("252420"));proof_label.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST;proof.add_child(proof_label)
	await frame();await frame()
	proof.get_texture().get_image().save_png(ProjectSettings.globalize_path(out.path_join("font-proof.png")))
	FileAccess.open(out.path_join("font-results.json"),FileAccess.WRITE).store_string(JSON.stringify({"unique_characters":checked.size(),"coverage":checked,"original_comparisons":comparisons,"failures":failures},"  "))
	print("Comic font unique characters=",checked.size()," original layers=",comparisons.size()," failures=",failures)
	quit(1 if failures else 0)
