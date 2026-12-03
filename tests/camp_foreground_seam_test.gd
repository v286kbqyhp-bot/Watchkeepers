extends SceneTree
## 检查全部帧的袍子实体内部，不允许动画位移产生透明横缝；GPU检查模糊后的实际alpha。
const OUT := "res://../docs/art/camp/animation-seam/"
var failures:=0
func _init()->void: run.call_deferred()
func frames(count:=3)->void:
	for i in count: await process_frame
func run()->void:
	var output := OS.get_environment("CAMP_SEAM_CAPTURE_DIR")
	if output.is_empty(): output = ProjectSettings.globalize_path(OUT)
	DirAccess.make_dir_recursive_absolute(output)
	var report:=[]
	var view:=SubViewport.new()
	view.size=Vector2i(320,800)
	view.transparent_bg=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var sprite:=Sprite2D.new()
	sprite.centered=false
	sprite.scale=Vector2(2,2)
	sprite.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	var mat:=ShaderMaterial.new()
	mat.shader=load("res://camp/camp_gaussian_blur.gdshader")
	mat.set_shader_parameter("blur_radius_px",2.4)
	var cell := Vector2i(160,400)
	mat.set_shader_parameter("frame_size_px",Vector2(cell))
	sprite.material=mat
	view.add_child(sprite)
	for animation in ["breathing","walking","walking-right","turn-right"]:
		var path:String="res://camp/art/foreground/observer-"+animation+".png"
		var source:=Image.load_from_file(ProjectSettings.globalize_path(path))
		var interior:Array[Vector2i]=[]
		for y in range(8,396):
			for x in range(4,156):
				var solid:=true
				for dy in range(-4,5):
					for dx in range(-4,5):
						if source.get_pixel(x+dx,y+dy).a<0.99: solid=false
				if solid and (animation!="turn-right" or (x>=65 and x<=98 and y>=100)): interior.append(Vector2i(x,y))
		sprite.frame=0
		sprite.texture=load(path)
		var grid:=source.get_size()/cell
		sprite.hframes=grid.x
		sprite.vframes=grid.y
		for frame in grid.x*grid.y:
			var holes:=0
			var rows:=[]
			var origin:=Vector2i(frame%grid.x,frame/grid.x)*cell
			# 基准轮廓向内缩4像素：覆盖头、肩、衣身，排除正常位移的轮廓边。
			for point in interior:
				if source.get_pixelv(origin+point).a<0.99:
					holes+=1
					if not rows.has(point.y): rows.append(point.y)
			sprite.frame=frame
			await frames()
			RenderingServer.force_draw(false)
			var rendered:=view.get_texture().get_image()
			var min_alpha:=1.0
			for y in range(200,780):
				for x in range(116,202):
					min_alpha=minf(min_alpha,rendered.get_pixel(x,y).a)
			var top_clear:=not rendered.get_region(Rect2i(0,0,320,3)).get_used_rect().has_area()
			if holes>0 or min_alpha<0.99 or not top_clear:
				failures+=1
				printerr("FAIL ",animation," frame=",frame," holes=",holes," rows=",rows," rendered alpha=",min_alpha," top clear=",top_clear)
			if frame in [0,3,6,9]: rendered.save_png(output.path_join(animation+"-%02d.png"%frame))
			report.append({"animation":animation,"frame":frame,"interior_transparent_pixels":holes,"affected_rows":rows,"gpu_min_interior_alpha":min_alpha,"clear_above_hood":top_clear})
	FileAccess.open(output.path_join("validation.json"),FileAccess.WRITE).store_string(JSON.stringify({"frames":report,"failures":failures},"  "))
	print("Camp foreground seam failures=",failures)
	quit(failures)
