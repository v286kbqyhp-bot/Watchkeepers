extends SceneTree
const Board = preload("res://battle/board/board_state.gd")
const Targeting = preload("res://battle/targeting/weapon_targeting.gd")
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
func settle() -> void:
	await process_frame
	await process_frame
	RenderingServer.force_draw(false)

func check_glow(scene: Control, collector: Node2D, output: String) -> void:
	# Compare the actual scene render at a fixed frame: only visible crystals emit.
	collector.set_process(false)
	collector.sprite.frame = 0
	var material: ShaderMaterial = collector.glow_material
	material.set_shader_parameter("animation_time", 0.5)
	material.set_shader_parameter("glow_strength", 0.0)
	await settle()
	var unlit: Image = scene.view.get_texture().get_image()
	material.set_shader_parameter("glow_strength", 1.0)
	await settle()
	var bright: Image = scene.view.get_texture().get_image()
	root.get_texture().get_image().save_png(output+"/glow-bright.png")
	material.set_shader_parameter("animation_time", 1.5)
	await settle()
	var dim: Image = scene.view.get_texture().get_image()
	var source: Image = collector.ATLAS.get_image()
	var mask: Image = collector.CRYSTAL_MASK.get_image()
	var to_local: Transform2D = collector.sprite.get_global_transform_with_canvas().affine_inverse()
	var glowing_pixels := 0
	var breathing_pixels := 0
	var machine_pixels := 0
	var changed_machine_pixels := 0
	for y in range(bright.get_height()):
		for x in range(bright.get_width()):
			var sample: Vector2 = to_local * Vector2(x+0.5,y+0.5) - collector.sprite.offset
			if sample.x < 0 or sample.y < 0 or sample.x >= 80 or sample.y >= 96:
				continue
			var point := Vector2i(sample.floor())
			if source.get_pixelv(point).a < 0.995:
				continue
			var mask_pixel := mask.get_pixelv(point)
			var amount := mask_pixel.r * mask_pixel.a
			var before := unlit.get_pixel(x,y)
			var after := bright.get_pixel(x,y)
			if amount > 0.5:
				if after.get_luminance() > before.get_luminance()+0.015:
					glowing_pixels += 1
				if after.get_luminance() > dim.get_pixel(x,y).get_luminance()+0.01:
					breathing_pixels += 1
			elif amount < 0.001:
				machine_pixels += 1
				if absf(after.r-before.r)+absf(after.g-before.g)+absf(after.b-before.b) > 0.02:
					changed_machine_pixels += 1
	check(glowing_pixels > 5,"Crystal pixels visibly emit in the scene")
	check(breathing_pixels > 5,"Crystal glow breathes while facets remain visible")
	check(machine_pixels > 20 and changed_machine_pixels == 0,"Opaque wood and pipe do not glow")
	print("Crystal glow pixels=",glowing_pixels,", breathing=",breathing_pixels,", machine changed=",changed_machine_pixels,"/",machine_pixels)
	collector.set_process(true)

func press_key(key: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)
		await process_frame
	await settle()

func capture_state(scene: Control, collector: Node2D, folder: String, state_name: String) -> void:
	await settle()
	root.get_texture().get_image().save_png(folder+"/in-scene-"+state_name+".png")
	var center: Vector2 = scene.view.canvas_transform * collector.position
	var image: Image = scene.view.get_texture().get_image()
	var crop := image.get_region(Rect2i(Vector2i(center)-Vector2i(45,78),Vector2i(96,104)))
	crop.resize(384,416,Image.INTERPOLATE_NEAREST)
	crop.save_png(folder+"/"+state_name+"-closeup.png")

func check_states(scene: Control, world: Node2D, collector: Node2D, cell: Vector2i) -> void:
	var folder := ProjectSettings.globalize_path("res://../docs/art/battle/crystal-collector/states")
	DirAccess.make_dir_recursive_absolute(folder)
	var terrain_before: String = world.state.get_cell(cell).get("surface","plain")
	var original_id: int = collector.get_instance_id()
	collector.set_process(true)
	await capture_state(scene,collector,folder,"working")
	world.state.set_cell(cell,{"collector_state":"damaged"})
	await create_timer(.6).timeout
	check(collector.visual_state == "damaged","Roster switches the existing collector to damaged")
	check(collector.get_instance_id() == original_id,"Changing state preserves unit identity and anchor")
	check(collector.steam.emitting and collector.steam.opacity > .9,"Gas comes from the two damaged leaks")
	check(collector.sprite.texture == collector.STATE_TEXTURES["damaged"][0],"Damaged state has distinct cracked geometry")
	var first_frame: int = collector.sprite.frame
	await create_timer(.3).timeout
	check(collector.sprite.frame != first_frame,"Damaged mechanism keeps its hesitant animation")
	var before_refresh: float = collector.elapsed
	world.refresh()
	check(collector.elapsed == before_refresh,"Terrain refresh does not restart collector animation")
	await capture_state(scene,collector,folder,"damaged")
	collector.set_process(false)
	collector.steam.set_process(false)
	# Verify rendered gas, not merely an emitting flag.
	world.set_process(false)
	collector.steam.set_time(.5)
	collector.steam.hide()
	await settle()
	var no_gas: Image = scene.view.get_texture().get_image()
	collector.steam.show()
	await settle()
	var with_gas: Image = scene.view.get_texture().get_image()
	var origin: Vector2 = scene.view.canvas_transform * collector.position
	var visible_gas_pixels := 0
	for y in range(int(origin.y)-48,int(origin.y)-4):
		for x in range(int(origin.x)-24,int(origin.x)+24):
			if with_gas.get_pixel(x,y).get_luminance()-no_gas.get_pixel(x,y).get_luminance() > .035:
				visible_gas_pixels += 1
	check(visible_gas_pixels > 12,"Gas visibly escapes into the space outside the cracks")
	print("Visible escaping gas pixels=",visible_gas_pixels)
	world.set_process(true)
	for i in range(24):
		collector.sprite.frame = i
		collector.glow_material.set_shader_parameter("animation_time",float(i)/12.0)
		collector.steam.set_time(float(i)/12.0)
		await settle()
		var center: Vector2 = scene.view.canvas_transform * collector.position
		var image: Image = scene.view.get_texture().get_image()
		var crop := image.get_region(Rect2i(Vector2i(center)-Vector2i(45,78),Vector2i(96,104)))
		crop.resize(384,416,Image.INTERPOLATE_NEAREST)
		crop.save_png(folder+"/damaged-frame-%02d.png" % i)
	collector.set_process(true)
	collector.steam.set_process(true)
	world.state.set_cell(cell,{"collector_state":"destroyed"})
	await create_timer(.6).timeout
	check(collector.visual_state == "destroyed","Roster switches to a collapsed wreck")
	check(collector.sprite.hframes == 1 and collector.sprite.vframes == 1,"Wreck uses a static frame")
	check(not collector.steam.emitting and not collector.steam.visible,"Gas dissipates after destruction")
	check(is_zero_approx(collector.glow_material.get_shader_parameter("glow_strength")),"Destroyed crystals stop emitting")
	var wreck_clock: float = collector.elapsed
	await create_timer(.3).timeout
	check(collector.sprite.frame == 0 and collector.elapsed == wreck_clock,"Wreck does not collect or animate")
	await capture_state(scene,collector,folder,"destroyed")
	check(not world.state.set_cell(cell,{"collector_state":"unknown"}),"Unknown collector state is rejected")
	check(collector.visual_state == "destroyed","Rejected state preserves current visual")
	world.state.set_cell(cell,{"collector_state":"working"})
	await create_timer(.5).timeout
	check(collector.visual_state == "working","Roster restores working appearance for review")
	check(not collector.steam.visible,"Returning to working leaves no stale gas")
	check(collector.sprite.hframes == 6 and collector.sprite.vframes == 4,"Working atlas and animation are restored")
	check(world.state.get_cell(cell).get("surface","plain") == terrain_before,"All three states preserve ground data")
	check(world.collectors.get(cell) == collector,"Switching states never duplicates the unit")

func run() -> void:
	root.size = Vector2i(1280,720)
	var scene = load("res://battle/battle_scene.tscn").instantiate()
	root.add_child(scene)
	await create_timer(.4).timeout
	var world = scene.view.get_child(0)
	var cell := Vector2i(5,6)
	var roster = scene.get_node("AttackInteraction").roster
	roster.paint(cell,"plain")
	roster.set_terrain_object(cell,"collector")
	await settle()
	var collector = world.collectors[cell]
	check(collector != null,"Collector placed through unit roster")
	if "--review" in OS.get_cmdline_user_args():
		world.state.set_cell(cell,{"collector_state":"damaged"})
		print("Crystal collector review: damaged state; normal editing uses level_editor")
		return
	check(collector.get_parent()==world.world_objects and world.world_objects.y_sort_enabled,"Shared unit Y sorting")
	check(collector.position==Board.to_world(Vector2(cell)),"Collector foot anchor follows board")
	check(collector.sprite.texture.get_size()==Vector2(480,384),"24-frame atlas loaded")
	var first_frame: int = collector.sprite.frame
	await create_timer(.5).timeout
	check(collector.sprite.frame!=first_frame,"Working animation advances while idle")
	collector.working=false
	first_frame=collector.sprite.frame
	await create_timer(.2).timeout
	check(collector.sprite.frame==first_frame,"Stopping collection stops animation")
	collector.working=true
	var interaction=scene.get_node("AttackInteraction")
	interaction.source_cell=Vector2i(4,6)
	interaction.actor.position=Board.to_world(Vector2(4,6))
	interaction.refresh_moves()
	check(cell not in interaction.reachable,"Cannot move onto collector")
	var occupied: Array[Vector2i] = []
	occupied.assign(roster.occupied().keys())
	var bow=Targeting.selection_cells("weapon_bow",Vector2i(4,6),world.state,occupied)
	check(cell in bow and Vector2i(6,6) not in bow,"Collector blocks the bow ray as an occupied unit")
	interaction.reset_actions()
	var output:=ProjectSettings.globalize_path("res://../docs/art/battle/crystal-collector/working")
	DirAccess.make_dir_recursive_absolute(output)
	await check_glow(scene, collector, output)
	await settle()
	root.get_texture().get_image().save_png(output+"/in-scene.png")
	# Real game frames, nearest-neighbour enlargement for motion review.
	var center: Vector2=scene.view.canvas_transform*collector.position
	for i in range(24):
		collector.set_process(false)
		collector.sprite.frame=i
		collector.glow_material.set_shader_parameter("animation_time", float(i)/12.0)
		await settle()
		var image: Image=scene.view.get_texture().get_image()
		var crop:=image.get_region(Rect2i(Vector2i(center)-Vector2i(45,78),Vector2i(96,104)))
		crop.resize(384,416,Image.INTERPOLATE_NEAREST)
		crop.save_png(output+"/game-frame-%02d.png"%i)
	await check_states(scene,world,collector,cell)
	var old_surface: String=world.state.get_cell(cell).get("surface","plain")
	var old_deposit: Sprite2D = world.collector_deposits[cell]
	roster.set_terrain_object(cell,"")
	await settle()
	check(not world.collectors.has(cell),"Removing collector removes occupied unit")
	check(not world.collector_deposits.has(cell) and not is_instance_valid(old_deposit),"Removing collector terrain also removes its crystal deposit")
	check(world.state.get_cell(cell).get("surface","plain")==old_surface,"Removal preserves terrain")
	roster.set_terrain_object(cell,"collector")
	await settle()
	collector = world.collectors[cell]
	await settle()
	check(collector != null and world.collectors.get(cell) == collector,"Collector can be re-created without duplication")
	check(world.collector_deposits[cell].position == collector.position,"Recreated terrain has one deposit at the collector foot")
	print("Crystal collector failures=",failures)
	quit(failures)
