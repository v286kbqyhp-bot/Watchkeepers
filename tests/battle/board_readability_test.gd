extends SceneTree
const Board = preload("res://battle/board/board_state.gd")
const World = preload("res://battle/battle_world.gd")
const CENTER := Vector2i(3,3)
var view: SubViewport
var world
var failures := 0
var reference_marks := {}

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func capture() -> Image:
	RenderingServer.force_draw(false)
	return view.get_texture().get_image()

func check_grid(zoom: float) -> void:
	view.canvas_transform = Transform2D(0, Vector2.ONE * zoom, 0,
		(Vector2(view.size) * 0.5 - Board.to_world(Vector2(3.5,3.5)) * zoom).floor())
	world.ground_material.set_shader_parameter("grid_highlight", 0.0)
	var plain := capture()
	world.ground_material.set_shader_parameter("grid_highlight", null)
	var lined := capture()
	var inverse := view.canvas_transform.affine_inverse()
	var stray := 0
	var changed_count := 0
	var by_edge := {}
	var max_span := 0.0
	for y in range(view.size.y):
		for x in range(view.size.x):
			var pixel := Vector2i(x,y)
			if lined.get_pixelv(pixel).get_luminance() - plain.get_pixelv(pixel).get_luminance() < 0.006: continue
			changed_count += 1
			var pos := inverse * (Vector2(pixel) + Vector2(0.5,0.5))
			var local := Board.cell_coordinates(pos) + Vector2(0.5,0.5)
			var axis := 0 if absf(local.x - roundf(local.x)) < absf(local.y - roundf(local.y)) else 1
			var across := roundi(local[axis])
			var along := local[1-axis]
			var distance_px := absf(local[axis] - across) * Board.HALF_TILE.y * 2.0 * zoom
			if distance_px > 0.51 or across < 1 or across >= Board.SIDE or along < 0 or along >= Board.SIDE:
				stray += 1
				continue
			var key := Vector3i(axis,across,floori(along))
			var fraction := fposmod(along,1.0)
			var span: Vector2 = by_edge.get(key,Vector2(1,0))
			span = Vector2(minf(span.x,fraction),maxf(span.y,fraction))
			by_edge[key] = span
			max_span = maxf(max_span,span.y-span.x)
			if fraction < 0.10 or fraction > 0.92: stray += 1
	check(stray == 0 and by_edge.size() >= 16 and by_edge.size() <= 59 and max_span < 0.35,
		"Broken grid at zoom %.2f edges=%d pixels=%d longest fraction=%.2f stray=%d" % [zoom,by_edge.size(),changed_count,max_span,stray])
	if reference_marks.is_empty():
		reference_marks = by_edge
	else:
		check(by_edge.size() == reference_marks.size(),"Zoom retains the number of marks")
		for key in reference_marks:
			check(by_edge.has(key),"Zoom retains the marked edge "+str(key))
			if by_edge.has(key):
				var old_span: Vector2 = reference_marks[key]
				var new_span: Vector2 = by_edge[key]
				check(minf(old_span.y,new_span.y) >= maxf(old_span.x,new_span.x),"Zoom retains the position on the edge "+str(key))
	print("Grid zoom %.2f edges %d/112, longest mark %.2f of a side, stray pixels %d" % [zoom,by_edge.size(),max_span,stray])

func check_outline(sprite: Sprite2D, label: String) -> void:
	var material := sprite.material as ShaderMaterial
	material.set_shader_parameter("outline_ink",Color.TRANSPARENT)
	var plain := capture()
	material.set_shader_parameter("outline_ink",null)
	var inked := capture()
	var new_edge := 0
	var changed_body := 0
	var stray := 0
	var visible_rect := sprite.get_global_transform_with_canvas() * sprite.get_rect()
	var area := Rect2i(visible_rect.grow(2)).intersection(Rect2i(Vector2i.ONE,view.size-Vector2i(2,2)))
	for y in range(area.position.y,area.end.y):
		for x in range(area.position.x,area.end.x):
			var base := plain.get_pixel(x,y)
			var pixel := inked.get_pixel(x,y)
			if base.a == 1.0 and base != pixel: changed_body += 1
			if pixel.a <= base.a + 0.08: continue
			new_edge += 1
			var near_alpha := maxf(maxf(plain.get_pixel(x-1,y).a,plain.get_pixel(x+1,y).a),
				maxf(plain.get_pixel(x,y-1).a,plain.get_pixel(x,y+1).a))
			if near_alpha <= base.a: stray += 1
	check(new_edge > 24 and stray == 0 and changed_body == 0,
		"%s: %d outline pixels, %d beyond the silhouette, %d changed body pixels" % [label,new_edge,stray,changed_body])

func check_rock_crack(rock: Node2D) -> void:
	var cell := Board.from_world(rock.position)
	var intact := capture()
	world.state.set_cell(cell, {"terrain_health":1})
	await process_frame
	await RenderingServer.frame_post_draw
	var cracked := capture()
	var dark_pixels := 0
	var outside := 0
	var rows := {}
	var sprite: Sprite2D = rock.get_node("RockSprite")
	var area := Rect2i(sprite.get_global_transform_with_canvas() * sprite.get_rect()).intersection(Rect2i(Vector2i.ZERO, view.size))
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var before := intact.get_pixel(x, y)
			var after := cracked.get_pixel(x, y)
			if before == after: continue
			if before.a != after.a or before.a < 0.5: outside += 1
			if before.get_luminance() - after.get_luminance() > 0.08:
				dark_pixels += 1
				rows[y] = true
	check(dark_pixels >= 24 and rows.size() >= 12 and outside == 0,
		"Rock %d has a visible fissure across the face at one HP, with its silhouette intact (%d pixels on %d rows, %d outside)" % [rock.variant, dark_pixels, rows.size(), outside])
	world.state.set_cell(cell, {"terrain_health":2})
	await process_frame
	await RenderingServer.frame_post_draw
	check(capture().get_region(area).get_data() == intact.get_region(area).get_data(), "Restoring two HP restores the exact intact pixels")

func check_grass_depth(label: String) -> void:
	world.world_objects.hide()
	world.grass.show()
	var blades := capture()
	world.world_objects.show()
	world.grass.hide()
	var collector := capture()
	world.grass.show()
	var together := capture()
	var overlap := 0
	var covered := 0
	for y in range(view.size.y):
		for x in range(view.size.x):
			var body := collector.get_pixel(x,y)
			if body.a < 1.0 or blades.get_pixel(x,y).a < 0.5: continue
			overlap += 1
			if body != together.get_pixel(x,y): covered += 1
	check(overlap > 10 and covered == 0, "%s: grass covers %d of %d overlapping machine pixels" % [label,covered,overlap])
	print(label, " grass covered ",covered," / ",overlap," opaque machine pixels")

func run() -> void:
	check(Board.to_world(Vector2.RIGHT)-Board.to_world(Vector2.ZERO) == Vector2(24,18), "48 by 36 projected tile")
	view = SubViewport.new()
	view.size = Vector2i(416,320)
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	world = World.new()
	world.state = Board.new()
	world.state.set_cell(CENTER,{"collector":true})
	for x in range(2,5):
		for y in range(2,5):
			if Vector2i(x,y) != CENTER: world.state.set_cell(Vector2i(x,y),{"surface":"grass"})
	for x in range(4):
		world.state.set_cell(Vector2i(x,0),{"obstacle":"rock"})
		world.state.set_cell(Vector2i(x,6),{"surface":"water"})
		world.state.set_cell(Vector2i(x,7),{"surface":"sand"})
	view.add_child(world)
	for i in range(6): await process_frame
	world.process_mode = Node.PROCESS_MODE_DISABLED
	for overlay in [world.pits,world.deployment,world.attack_intent,world.ground_crack,world.sandstorm]: overlay.hide()
	world.ground.get_node("ExteriorFlowers").hide()
	world.world_objects.hide()
	world.grass.hide()
	for zoom in [0.5,0.9,1.0]: check_grid(zoom)
	world.ground.hide()
	world.world_objects.show()
	var collector = world.collectors[CENTER]
	for rock in world.rocks.values(): rock.hide()
	for rock in world.rocks.values():
		rock.show()
		await process_frame
		await RenderingServer.frame_post_draw
		check_outline(rock.get_node("RockSprite"),"Rock %d" % rock.variant)
		await check_rock_crack(rock)
		rock.hide()
	for visual_state in collector.STATES:
		collector.set_visual_state(visual_state)
		for frame in [0,5,6,23] if visual_state != "destroyed" else [0]:
			collector.sprite.frame = frame
			await process_frame
			check_outline(collector.sprite,"%s frame %d" % [visual_state,frame])
	collector.set_visual_state("working")
	await process_frame
	check_grass_depth("Green")
	world.grass.set_burning_cells(world.state.surface_cells("grass"))
	world.grass.sync_burn_visuals()
	check_grass_depth("Burning")
	print("Board readability failures=",failures)
	quit(1 if failures else 0)
