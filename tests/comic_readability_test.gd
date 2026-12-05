extends SceneTree
const Sequence := preload("res://title/comic_sequence.gd")
var failures := 0
var sizes := []
const OUT := "res://../docs/reviews/comic-sequence"
func _initialize() -> void: run.call_deferred()
func check(ok: bool, message: String) -> void:
	if not ok:failures+=1;push_error(message)
func run() -> void:
	for extent in [Vector2i(1280,720), Vector2i(1920,1080)]:
		var viewport:=SubViewport.new();viewport.size=extent;viewport.disable_3d=true;viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(viewport)
		var paper:=ColorRect.new();paper.size=extent;paper.color=Color("f4ecd9");viewport.add_child(paper)
		var board:=Node2D.new();board.scale=Vector2.ONE*extent.y/540.0;viewport.add_child(board)
		var seq:=Sequence.new();board.add_child(seq);seq.start()
		for page in 2:
			for panel in seq.pages[page].panels.size():
				if seq._entry:seq._entry.kill()
				seq.actors.position=Vector2.ZERO;seq.actors.modulate.a=1.0
				seq.state=Sequence.State.TYPING if not seq.lines.is_empty() else Sequence.State.READY
				if not seq.lines.is_empty():seq.advance()
				await process_frame
				for child in seq.panel_root.get_children():
					if not child is Label or not child.has_meta("reading_bounds"):continue
					var bounds:Rect2=child.get_meta("screen_bounds")
					var physical:Vector2=child.get_global_transform_with_canvas().get_scale()*viewport.get_stretch_transform().get_scale()
					check(physical.is_equal_approx(Vector2.ONE),"Glyphs are drawn at final screen pixels")
					check(child.get_minimum_size().y<=bounds.size.y,"Every line fits its speech bubble")
					for c in child.text:
						if not c.strip_edges().is_empty():check(seq._font.has_char(c.unicode_at(0)),"Glyph exists: "+c)
					sizes.append({"viewport":str(extent),"page":page,"panel":panel,"font_pixels":child.get_theme_font_size("font_size")})
				check(seq.page_root.get_child_count()==panel+1,"Earlier panels remain in the original layout")
				if panel+1<seq.pages[page].panels.size():seq.advance()
			await process_frame;RenderingServer.force_draw(false)
			viewport.get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT.path_join("readable-%d-page-%d.png"%[extent.x,page+1])))
			if page==0:seq.advance()
		viewport.queue_free();await process_frame
	FileAccess.open(OUT.path_join("readability-results.json"),FileAccess.WRITE).store_string(JSON.stringify({"failures":failures,"sizes":sizes},"  "))
	print("Comic readability layouts=4 failures=",failures)
	quit(1 if failures else 0)
