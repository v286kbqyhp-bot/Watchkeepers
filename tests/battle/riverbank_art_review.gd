extends SceneTree
## Open the real second mission with the review scenery. Add -- --review to play.
const Board = preload("res://battle/board/board_state.gd")
const Camp = preload("res://camp/camp_scene.tscn")
const MorningLens = preload("res://camp/camp_morning_lens.tres")
const SOURCE := "res://../art-work/3d/environments/riverbank-light-review/"
const OUTPUT := "res://../docs/art/battle/riverbank-light-review/"
const WATER_INCLUDE := "res://battle/terrain/water/water_surface.gdshaderinc"
const PITCH_SCALE := 0.94280904158 # sin(45 degrees) / sin(original pitch), with sin(original)=36/48.
const PLATE := Vector2(1024, 640)
const TRANSFORM_SHADOW := Transform2D(Vector2.RIGHT, Vector2(-0.83, -0.57), Vector2.ZERO)

var camp
var battle
var interaction
var world
var direct_sun: Image
var lens_rect: ColorRect
var failures := 0

class ReviewFloor extends Node:
	var original: ShaderMaterial
	var painted: ShaderMaterial

	func _process(_delta: float) -> void:
		painted.set_shader_parameter("clock", original.get_shader_parameter("clock"))
		var regions = original.get_shader_parameter("terrain_regions")
		if regions != painted.get_shader_parameter("terrain_regions"):
			painted.set_shader_parameter("terrain_regions", regions)

class GroundShadow extends Sprite2D:
	var source: Sprite2D
	var feet: Node2D
	var sun: Image

	func _process(_delta: float) -> void:
		if not is_instance_valid(source) or not is_instance_valid(feet):
			queue_free()
			return
		visible = source.is_visible_in_tree()
		if not visible or not source.texture: return
		texture = source.texture
		hframes = source.hframes
		vframes = source.vframes
		frame = source.frame
		region_enabled = source.region_enabled
		region_rect = source.region_rect
		centered = source.centered
		offset = source.offset
		flip_h = source.flip_h
		flip_v = source.flip_v
		var origin := feet.global_position
		var on_ground := Transform2D(0.0, origin) * TRANSFORM_SHADOW * Transform2D(0.0, -origin)
		global_transform = on_ground * source.global_transform
		var sample := Vector2i((origin - Board.CENTER) * Vector2(1, PITCH_SCALE) + PLATE / 2)
		sample = sample.clamp(Vector2i.ZERO, sun.get_size() - Vector2i.ONE)
		self_modulate = Color(.12, .16, .20, .12 + .38 * sun.get_pixelv(sample).r)

func _initialize() -> void:
	run.call_deferred()

func check(value: bool, label: String) -> void:
	if not value:
		failures += 1
		push_error(label)

func frames(count: int) -> void:
	for i in count: await process_frame

func capture(name: String) -> void:
	await frames(3)
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path(OUTPUT + name + ".png")
	check(root.get_texture().get_image().save_png(path) == OK, "截图 " + name)

func review_image(file: String) -> Image:
	return Image.load_from_file(ProjectSettings.globalize_path(SOURCE + file))

func add_shadow(item: Node2D) -> void:
	if not is_instance_valid(item) or not item.is_inside_tree(): return
	var sprite := item.get_node_or_null("RockSprite") as Sprite2D
	var foot := item
	if not sprite: sprite = item.get_node_or_null("CollectorSprite") as Sprite2D
	if not sprite and interaction.roster.records.has(item):
		sprite = item.get("sprite") as Sprite2D
		foot = item.get("visual_root") as Node2D
	if not sprite or not foot: return
	var cast := GroundShadow.new()
	cast.name = "Shadow_" + String(item.name)
	cast.source = sprite
	cast.feet = foot
	cast.sun = direct_sun
	cast.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cast.z_index = -3
	world.add_child(cast)
	cast._process(0)

func frame_camera() -> void:
	if not is_instance_valid(battle) or not is_instance_valid(lens_rect): return
	battle._fit()
	var view: SubViewport = battle.view
	var zoom := minf(view.canvas_transform.x.x, 0.89)
	var scale := Vector2(zoom, zoom * PITCH_SCALE)
	# Aim a few native pixels below the board centre to leave room for the near bank.
	var aim := Board.CENTER + Vector2(0, 4)
	var transform := Transform2D(0, scale, 0, (Vector2(view.size) * .5 - aim * scale).round())
	view.canvas_transform = transform
	lens_rect.position = transform.affine_inverse() * Vector2.ZERO
	lens_rect.size = Vector2(view.size) / scale

func stage_scenery() -> void:
	var river := ImageTexture.create_from_image(review_image("river-field.png"))
	direct_sun = review_image("sun.png")
	var previous: ShaderMaterial = world.ground_material
	# Reuse the actual floor, wet shore, flow and tile marks. Only the review
	# texture covers a wider rectangle. Gameplay and water contacts keep their board data.
	var water := FileAccess.get_file_as_string(WATER_INCLUDE)
	var banks := FileAccess.get_file_as_string(SOURCE + "river_light.gdshaderinc")
	var original := String(previous.shader.code)
	var include_key := '#include "' + WATER_INCLUDE + '"'
	var terrain_line := "vec3 land=mix(terrain,stone,stone_weight);"
	var result_line := "COLOR=vec4(result *"
	check(original.contains(include_key) and original.contains(terrain_line) and original.contains(result_line),
		"当前地面着色器的水、岸、直接光接点完整")
	var water_slot := "uniform sampler2D water_field : filter_nearest, repeat_disable;"
	check(water.contains(water_slot), "复用原水面纹理槽")
	water = water.replace(water_slot, water_slot + "\n" + banks)
	var source := original.replace(include_key, water)
	source = source.replace("board_field_uv(pixel)", "review_river_uv(pixel)")
	source = source.replace("board_field_uv(board_world(c))", "review_river_uv(board_world(c))")
	source = source.replace("field.b*8.", "field.b*42.")
	source = source.replace(terrain_line, terrain_line + "\n land=review_bank(land,dirt,grass,cell,world_pos,breakup,fine);")
	source = source.replace(result_line, "result=review_ground_light(result,world_pos);\n " + result_line)
	var shader := Shader.new()
	shader.code = source
	var material := previous.duplicate() as ShaderMaterial
	material.shader = shader
	for uniform_name in ["dirt_tex","grass_tex","stone_tex","sand_color","sand_details","terrain_regions","water_enabled","clock"]:
		var value = previous.get_shader_parameter(uniform_name)
		if value != null: material.set_shader_parameter(uniform_name, value)
	material.set_shader_parameter("water_field", river)
	world.ground.get_node("ContinuousGround").material = material
	var sync := ReviewFloor.new()
	sync.original = previous
	sync.painted = material
	world.add_child(sync)
	sync._process(0)

	var scenery := Sprite2D.new()
	scenery.name = "QuaterniusRiverBanks"
	scenery.texture = ImageTexture.create_from_image(review_image("border.png"))
	scenery.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	scenery.z_index = -2
	scenery.position = Board.CENTER
	scenery.scale.y = 1.0 / PITCH_SCALE
	world.add_child(scenery)
	for item: Node2D in world.world_objects.get_children(): add_shadow(item)
	world.world_objects.child_entered_tree.connect(func(item): add_shadow.call_deferred(item))

	# Capture the environment after the trees and before tactical overlays and pieces.
	var copy := BackBufferCopy.new()
	copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	copy.z_index = -2
	world.add_child(copy)
	lens_rect = ColorRect.new()
	lens_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lens_rect.z_index = -2
	var lens := MorningLens.duplicate() as ShaderMaterial
	lens.set_shader_parameter("world_pixel_scale", 1.0)
	lens.set_shader_parameter("dof_Focus_y", .52)
	lens.set_shader_parameter("dof_clear_band", .38)
	lens.set_shader_parameter("dof_max_blur_px", 2.5)
	lens.set_shader_parameter("sun_strength", .22)
	lens.set_shader_parameter("ambient_color", Color(.96, .96, .94))
	lens.set_shader_parameter("saturation", .97)
	lens.set_shader_parameter("contrast", 1.10)
	lens.set_shader_parameter("vignette_strength", .29)
	lens.set_shader_parameter("bloom_intensity", .12)
	lens.set_shader_parameter("godray_strength", .046)
	lens_rect.material = lens
	world.add_child(lens_rect)
	battle.resized.connect(frame_camera)
	frame_camera()

func verify_board() -> void:
	var terrain: Resource = world.state
	var saved: Resource = battle.level.create_board()
	for y in Board.SIDE:
		for x in Board.SIDE:
			var cell := Vector2i(x, y)
			var centre := Board.to_world(Vector2(cell))
			var point: Vector2 = interaction._screen_point(centre)
			check(Rect2(Vector2.ZERO,battle.size).has_point(point), "格心在窗口内 " + str(cell))
			check(Board.from_world(interaction._world_point(point)) == cell, "点选映射 " + str(cell))
			check(terrain.terrain_kind(cell) == saved.terrain_kind(cell), "地形与第二关一致 " + str(cell))
	check(terrain.surface_cells("water").size() == 11, "第二关实际水格数量")

func verify_river_visible() -> void:
	await RenderingServer.frame_post_draw
	var shot := root.get_texture().get_image()
	var blue := 0
	var count := 0
	for cell in world.state.surface_cells("water"):
		for along in [-.23, .0, .23]:
			var native := Board.to_world(Vector2(cell) + Vector2(along, .2))
			var point := Vector2i(interaction.get_global_transform() * interaction._screen_point(native))
			var color := shot.get_pixelv(point)
			blue += int(color.b > color.r + .06 and color.g > color.r + .04)
			count += 1
	check(blue > count / 2, "实际截图能辨认河水 %d/%d" % [blue, count])

func click_at(point: Vector2, button: MouseButton) -> void:
	var move := InputEventMouseMotion.new()
	move.position = point
	move.global_position = point
	root.push_input(move, true)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.global_position = point
		event.button_index = button
		event.pressed = down
		root.push_input(event, true)
		await frames(5)

func verify_mouse() -> void:
	var cell := Vector2i(3, 2)
	var who: Node2D = interaction.roster.unit_at(cell)
	var point: Vector2 = interaction.get_global_transform() * interaction._screen_point(Board.to_world(Vector2(cell)) + Vector2.DOWN)
	await click_at(point, MOUSE_BUTTON_LEFT)
	check(interaction.selected and interaction.actor == who, "点击场上角色 " + str(root.size))
	await frames(22)
	await click_at(interaction.attack_button.get_global_rect().get_center(), MOUSE_BUTTON_LEFT)
	check(interaction.targeting, "点击圆钮进入瞄准 " + str(root.size))
	await click_at(point, MOUSE_BUTTON_RIGHT)
	check(not interaction.targeting, "右键取消瞄准 " + str(root.size))
	interaction.deselect_actor()

func run() -> void:
	root.size = Vector2i(1280, 720)
	camp = Camp.instantiate()
	root.add_child(camp)
	await frames(5)
	camp.campaign.index = 1
	camp._meet_companions()
	check(camp.attempt_depart() == OK, "营地载入第二关")
	battle = camp.active_subscene
	interaction = battle.get_node("AttackInteraction")
	world = battle.view.get_child(0)
	await frames(8)
	interaction.goblin_phase.rng.seed = 5032
	for cell in [Vector2i(3,2),Vector2i(2,3),Vector2i(3,5)]:
		check(interaction.deployment.place(cell), "合法部署 " + str(cell))
	await interaction.deployment.finish()
	await frames(28)
	check(interaction.goblin_phase.round_index == 1, "进入第一轮预告")
	var interactive := "--review" in OS.get_cmdline_user_args()
	if not interactive:
		Engine.time_scale = 0.000001 # Keep UI layout responsive in the frozen game frame.
		await capture("current")
	stage_scenery()
	if interactive: return
	verify_board()
	await capture("riverbank")
	await verify_river_visible()
	Engine.time_scale = 1.0
	await verify_mouse()
	root.size = Vector2i(800, 500)
	await frames(22)
	verify_board()
	await capture("riverbank-800")
	await verify_river_visible()
	await verify_mouse()
	print("Riverbank review failures=", failures)
	quit(1 if failures else 0)
