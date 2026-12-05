extends SceneTree
const Board = preload("res://battle/board/board_state.gd")
func _initialize() -> void:
	call_deferred("render")
func render() -> void:
	var doc := GLTFDocument.new()
	var data := GLTFState.new()
	var err := doc.append_from_file(ProjectSettings.globalize_path("res://../art-library/sources/3d/terrain/stylized-station-rock/rock.glb"),data)
	if err != OK:
		push_error("GLB import failed")
		quit(1)
		return
	var model := doc.generate_scene(data)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(64,64)
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var stage := Node3D.new()
	viewport.add_child(stage)
	stage.add_child(model)
	var bounds := AABB()
	var first := true
	for node in model.find_children("*","MeshInstance3D",true,false):
		var box: AABB = node.global_transform * node.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	model.position -= bounds.get_center()
	var span := maxf(bounds.size.x,maxf(bounds.size.y,bounds.size.z))
	print("Model bounds: ",bounds," mesh count: ",model.find_children("*","MeshInstance3D",true,false).size())
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0,0,0,0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.82,0.88,1.0)
	env.ambient_light_energy = 0.55
	environment.environment = env
	stage.add_child(environment)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-50,-35,0)
	light.light_energy = 1.1
	stage.add_child(light)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = span*1.6
	stage.add_child(camera)
	var output := ProjectSettings.globalize_path("res://../docs/art/battle/stylized-station-rock")
	DirAccess.make_dir_recursive_absolute(output)
	for i in range(4):
		var angle := deg_to_rad(45.0+float(i)*90.0)
		camera.position = Vector3(cos(angle)*span*3,span*1.732,sin(angle)*span*3)
		camera.look_at(Vector3.ZERO)
		# Track the authored moss contact on the original floor when changing the view.
		var old_anchor := Vector2(32,51)
		var floor_plane := Plane(Vector3.UP,-bounds.size.y / 2.0)
		var contact: Vector3 = floor_plane.intersects_ray(camera.project_ray_origin(old_anchor),camera.project_ray_normal(old_anchor))
		camera.position.y = span * 3.0 * tan(asin(Board.SLOPE))
		camera.look_at(Vector3.ZERO)
		print("Rock ",i," foot=",camera.unproject_position(contact).round())
		await process_frame
		await RenderingServer.frame_post_draw
		viewport.get_texture().get_image().save_png(output+"/rock-%d.png" % i)
	quit()
