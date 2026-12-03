extends SceneTree
## 检查近景构图、圆顶帽兜、步态衔接、向镜头右下离场和缺席时间。
const OUTPUT := "res://../docs/art/camp/foreground-perspective/"
var camp: Control
var failures := 0
var output := ProjectSettings.globalize_path(OUTPUT)
var exit_dir := ProjectSettings.globalize_path("res://../docs/art/camp/right-turn-exit/")
func _init() -> void: run.call_deferred()
func frames(count:=5) -> void:
	for i in count: await process_frame
func check(ok:bool,label:String)->void:
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
func shot(name:String)->void:
	await frames()
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png(output.path_join(name+".png"))
func run()->void:
	root.size=Vector2i(1280,720)
	root.title="营地 · 圆顶兜帽 · D 重播离场 / R 重播入场"
	camp=load("res://camp/camp_scene.tscn").instantiate()
	root.add_child(camp)
	await frames()
	var actor:Sprite2D=camp.get_node("CampWorld/04_ForegroundCliffBlur/MysteryShadowSlot")
	if "--review" in OS.get_cmdline_user_args():
		actor.apply_time(142 if "--exit-review" in OS.get_cmdline_user_args() else 20)
		root.window_input.connect(func(event:InputEvent):
			if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_R:
				actor.apply_time(20)
			if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_D:
				actor.apply_time(143)
		)
		return
	var capture_dir := OS.get_environment("CAMP_FOREGROUND_CAPTURE_DIR")
	if not capture_dir.is_empty():
		output = capture_dir
		exit_dir = capture_dir.path_join("departure")
	DirAccess.make_dir_recursive_absolute(output)
	DirAccess.make_dir_recursive_absolute(exit_dir)
	Engine.time_scale = 0.0
	camp.set_process(false)
	actor.animation_paused=true
	check_hood_animation(actor)
	var prev:=Vector2(INF,INF)
	for i in 9:
		actor.apply_time(20+i*0.5)
		check(actor.position.x<=prev.x and actor.position.y<=prev.y,"walk travels from lower right upward")
		check(is_equal_approx(actor.modulate.a,1),"walking remains opaque, not fading in")
		prev=actor.position
		await shot("arrival-%02d"%i)
	actor.apply_time(24)
	check(actor.phase=="staying","stay begins after walk")
	check(actor.position==actor.home_position,"walk joins idle without position snap")
	var still:Texture2D=actor.texture
	actor.apply_time(21)
	check(actor.texture!=still,"walking uses separate authored frames")
	actor.apply_time(24)
	for dims in [Vector2i(1280,720),Vector2i(800,600),Vector2i(1150,647),Vector2i(1600,1000)]:
		root.size=dims
		await frames()
		var head:Vector2=actor.to_global(Vector2(73,5))
		var bottom:Vector2=actor.to_global(Vector2(75,399))
		check(head.y>0 and head.y<dims.y*0.35,"head visible in upper-right foreground")
		check(bottom.y>dims.y,"lower body continues outside frame")
		check(head.x>dims.x*0.65,"figure remains on right")
		await shot("perspective-%dx%d"%[dims.x,dims.y])
	root.size=Vector2i(1280,720)
	actor.apply_time(0)
	await shot("slope-without-person")
	actor.apply_time(24)
	await shot("rest")
	for i in 12:
		actor.apply_time(24+i/3.0)
		await shot("breathing-%02d"%i)
	actor.apply_time(143.99)
	check(actor.phase=="staying","remains until the full 120-second stay ends")
	var p:Vector2=actor.home_position
	for t in [144.0,144.7,145.49]:
		actor.apply_time(t)
		check(actor.phase=="turning" and actor.position==p,"turns in place before moving")
		check(actor.texture==actor.turn_texture,"right turn uses authored turn clip")
	for t in [145.5,148.0,151.49]:
		actor.apply_time(t)
		check(actor.phase=="leaving","leaving uses forward walk phase")
		check(actor.texture==actor.exit_walk_texture and actor.texture!=actor.walk_texture,"departure faces right, never reuses back-facing arrival")
		check(actor.position.x>=p.x and actor.position.y>=p.y,"exit travels toward lower right")
		p=actor.position
	check(actor.scale.x > actor.home_scale.x * 1.1, "走近镜头时人物投影随步程增大")
	await frames(2)
	RenderingServer.force_draw(false)
	var at_edge := root.get_texture().get_image()
	actor.apply_time(151.5)
	check(not actor.visible,"hidden after exiting frame")
	await frames(2)
	RenderingServer.force_draw(false)
	var empty := root.get_texture().get_image()
	var right_edge := Rect2i(1050,90,230,530)
	check(at_edge.get_region(right_edge).get_data() == empty.get_region(right_edge).get_data(),"最后的帽兜和肩先走出画面才隐藏")
	actor.apply_time(171.49)
	check(actor.phase=="absent","remains absent for 20 seconds after leaving")
	actor.apply_time(171.5)
	check(actor.phase=="arriving","returns exactly 20 seconds after leaving")
	check(actor.scale.is_equal_approx(actor.home_scale),"下次入场恢复远处尺度")
	var contact:=Image.create(1152,768,false,Image.FORMAT_RGB8)
	var selected:=[0,9,18,30,48,72]
	for i in 96:
		actor.apply_time(143.75+float(i)/12.0)
		await frames(2)
		RenderingServer.force_draw(false)
		var im:=root.get_texture().get_image()
		im.save_png(exit_dir.path_join("frame-%03d.png"%i))
		if i in selected:
			var index:=selected.find(i)
			var crop:=im.get_region(Rect2i(820,82,460,460))
			crop.resize(384,384,Image.INTERPOLATE_NEAREST)
			crop.convert(Image.FORMAT_RGB8)
			contact.blit_rect(crop,Rect2i(0,0,384,384),Vector2i((index%3)*384,(index/3)*384))
	contact.save_png(exit_dir.path_join("departure-contact.png"))
	print("Camp foreground perspective failures=",failures)
	quit(failures)

func scan_hood(image: Image, y: int) -> Rect2i:
	return image.get_region(Rect2i(0, y, image.get_width(), 1)).get_used_rect()

func check_hood_animation(actor: Sprite2D) -> void:
	var clips := {}
	for sheet: Texture2D in [actor.rest_texture, actor.walk_texture, actor.turn_texture, actor.exit_walk_texture]:
		var poses: Array[Image] = []
		var atlas := sheet.get_image()
		atlas.convert(Image.FORMAT_RGBA8)
		var pixels := atlas.get_data()
		var black := true
		for i in range(0,pixels.size(),4):
			if pixels[i+3] > 0 and (pixels[i] != 0 or pixels[i+1] != 0 or pixels[i+2] != 0 or pixels[i+3] != 255):
				black = false
				break
		check(black,"像素原稿中的人物为纯黑不透明剪影 "+sheet.resource_path)
		var cell: Vector2i = actor.frame_pixels
		var grid := atlas.get_size()/cell
		for f in grid.x*grid.y:
			var pose := atlas.get_region(Rect2i(Vector2i(f%grid.x,f/grid.x)*cell,cell))
			poses.append(pose)
			var top := pose.get_used_rect().position.y
			var crown := scan_hood(pose,top+3)
			var temple := scan_hood(pose,top+25)
			var label := "%s 帧%d" % [sheet.resource_path.get_file(),f]
			check(crown.size.x > temple.size.x*0.40 and absf(crown.get_center().x-temple.get_center().x) < 8.0, "帽顶宽圆平顺 "+label)
			var last_edge := -1
			var smallest := 1000
			var closed := true
			for y in range(28,69):
				var row := scan_hood(pose,y)
				var edge := row.end.x
				if edge < last_edge: smallest = mini(smallest,edge)
				if edge > smallest+2: closed = false
				for x in range(row.position.x,edge):
					if pose.get_pixel(x,y).a < 1.0: closed = false
				last_edge=edge
			check(closed,"帽布完整，前缘连续 "+label)
		clips[sheet] = poses
	var resting: Image = clips[actor.rest_texture][0]
	var turning: Array[Image] = clips[actor.turn_texture]
	var walking: Array[Image] = clips[actor.exit_walk_texture]
	var ready := walking[0]
	check(resting.get_data()==turning[0].get_data(),"转身首帧衔接停留")
	check(turning.back().get_data()==ready.get_data(),"转身末帧衔接离场起步的同一支撑相")
	check(scan_hood(ready,46).get_center().x > scan_hood(resting,46).get_center().x+6 and ready.get_used_rect().position.y > resting.get_used_rect().position.y+4,"帽顶从背向营火转向右下坡面")
	var cross_width := scan_hood(turning[turning.size()/2],108).size.x
	var stance_width := mini(scan_hood(resting,108).size.x, scan_hood(ready,108).size.x)
	check(cross_width < stance_width*0.82,"转肩时前后肩交叠，转完展开")
	check(turning.size()==45 and walking.size()==60,"转身 1.5 秒和两秒步态周期按 30 fps 导出")
	for sequence: Array in [turning,walking]:
		for i in range(1,sequence.size()):
			check(sequence[i].get_data()!=sequence[i-1].get_data(),"连续姿势切实变化 %d/%d" % [i,sequence.size()])
	var visited := {}
	for i in 91:
		actor.apply_time(144.0+i/60.0)
		if i < 90: visited[actor.frame]=true
	check(visited.size()==turning.size(),"正常播放路径走完图集各行与各帧")
	visited.clear()
	var subpixel := false
	for i in 180:
		actor.apply_time(145.5+i/60.0)
		visited[actor.frame]=true
		if not actor.position.is_equal_approx(actor.position.round()): subpixel=true
	check(visited.size()==walking.size() and subpixel,"下坡步态完整播放，重心可以在原画像素之间移动")
