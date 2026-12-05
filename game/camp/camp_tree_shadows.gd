extends Node2D
## 在草叶下方合成投影。树排共享原图与网格，队员使用正在显示的图集帧。
const SHADER := preload("res://camp/camp_tree_shadows.gdshader")
const ROOT_HEIGHTS := preload("res://camp/art/forest_layers/tree_root_heights.tres")
const STRIP_WIDTH := 12
const MAX_HEIGHT := 280

class CasterLink extends Node2D:
	var batch: MultiMeshInstance2D
	var slot: int

	func _ready() -> void:
		set_notify_transform(true)
		visibility_changed.connect(sync)
		var sprite := get_parent() as Sprite2D
		if sprite and batch.multimesh.use_custom_data:
			sprite.frame_changed.connect(sync_frame)
			sync_frame()
		sync()

	func sync_frame() -> void:
		var sprite := get_parent() as Sprite2D
		var uv := Vector2(sprite.frame_coords) / Vector2(sprite.hframes, sprite.vframes)
		batch.multimesh.set_instance_custom_data(slot, Color(uv.x, uv.y, 0.0, 0.0))

	func _notification(what: int) -> void:
		if what == NOTIFICATION_TRANSFORM_CHANGED:
			sync()

	func sync() -> void:
		if not is_inside_tree() or not is_instance_valid(batch):
			return
		var placement := batch.global_transform.affine_inverse() * global_transform
		if not is_visible_in_tree():
			placement = Transform2D(Vector2.ZERO, Vector2.ZERO, placement.origin)
		batch.multimesh.set_instance_transform_2d(slot, placement)

var shade := ShaderMaterial.new()
var links: Array[CasterLink] = []

func build(max_sun_cast_x: float, sun_texture: Texture2D) -> void:
	shade.shader = SHADER
	shade.set_shader_parameter("sun_mask", sun_texture)
	set_notify_transform(true)
	var world := get_parent().get_parent()
	var stage_shadows := Node2D.new()
	stage_shadows.name = "StageCasters"
	add_child(stage_shadows)
	for source in world.find_children("*", "Node2D", true, false):
		if source.has_meta("tree_shadow_base"):
			var tiles := [source] if source is Sprite2D or source is Polygon2D else source.get_children()
			# 接触影、日影、火影各一遍。地平线的三遍还需按色号分出树干。
			var passes := [3, 4, 5] if source.has_meta("painted_horizon") else [0, 1, 2]
			add_batch(self, source.name, tiles, source.get_meta("tree_shadow_base"), passes, max_sun_cast_x)
		elif source.has_meta("stage_shadow_base"):
			# 脚下原椭圆保留接触影。石圈只投日影，其余物体也可遮挡篝火。
			var passes := [1] if source.has_meta("sun_shadow_only") else [1, 2]
			add_batch(stage_shadows, source.name, [source], source.get_meta("stage_shadow_base"), passes, max_sun_cast_x)

func add_batch(layer: Node2D, batch_name: StringName, tiles: Array, baseline: int, passes: Array, max_sun_cast_x: float) -> void:
	var first: Node2D = tiles[0]
	var texture: Texture2D = first.get("texture")
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_2D
	instances.use_custom_data = first is Sprite2D and first.hframes * first.vframes > 1
	instances.mesh = make_shadow_mesh(first, texture, baseline, passes, max_sun_cast_x)
	instances.instance_count = tiles.size()
	var batch := MultiMeshInstance2D.new()
	batch.name = batch_name
	batch.multimesh = instances
	batch.texture = texture
	batch.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	batch.material = shade
	layer.add_child(batch)
	for i in tiles.size():
		var link := CasterLink.new()
		link.batch = batch
		link.slot = i
		tiles[i].add_child(link)
		links.append(link)

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		for link in links:
			if is_instance_valid(link):
				link.sync()

func sync_light_projection(world: Node2D, ground: Sprite2D, light: PointLight2D) -> void:
	var light_transform := light.global_transform
	var center := light_transform * light.offset
	var size := light_transform.get_scale().abs() * light.texture.get_size() * light.texture_scale
	shade.set_shader_parameter("hearth_field", Vector4(center.x, center.y, 1.0 / size.x, 1.0 / size.y))
	shade.set_shader_parameter("hearth_falloff", light.texture)
	var scale_xy := world.global_transform.get_scale()
	shade.set_shader_parameter("camp_frame", Vector4(world.global_position.x, world.global_position.y, 1.0 / scale_xy.x, 1.0 / scale_xy.y))
	var floor_rect := ground.global_transform * ground.get_rect()
	shade.set_shader_parameter("floor_rect", Vector4(floor_rect.position.x, floor_rect.position.y, 1.0 / floor_rect.size.x, 1.0 / floor_rect.size.y))
	shade.set_shader_parameter("floor_art", ground.texture)

func set_light(cast: Vector2, direct: float, fire_energy: float) -> void:
	shade.set_shader_parameter("lighting", Vector4(cast.x, cast.y, direct, fire_energy))

func sync_sun_mask(sun: PointLight2D) -> void:
	# 世界画布到真实点灯纹理的 UV。点灯随光束错切，纹理中心包含 offset。
	var local := sun.global_transform.affine_inverse()
	var size := sun.texture.get_size() * sun.texture_scale
	var center := (local.origin - sun.offset) / size + Vector2(0.5, 0.5)
	shade.set_shader_parameter("sun_u", Vector3(local.x.x / size.x, local.y.x / size.x, center.x))
	shade.set_shader_parameter("sun_v", Vector3(local.x.y / size.y, local.y.y / size.y, center.y))

func make_shadow_mesh(source: Node2D, texture: Texture2D, baseline: int, passes: Array, max_sun_cast_x: float) -> ArrayMesh:
	var bounds: Rect2
	var origin: Vector2
	var outline := PackedVector2Array()
	if source is Polygon2D:
		# 复用树本身的裁形，德鲁伊旁从树图中拆出的灌木不会再次投影。
		outline = source.uv
		bounds = Rect2(outline[0], Vector2.ZERO)
		for point in outline:
			bounds = bounds.expand(point)
		origin = source.polygon[0] - outline[0]
	else:
		var sprite := source as Sprite2D
		bounds = sprite.region_rect if sprite.region_enabled else Rect2(Vector2.ZERO, sprite.get_rect().size)
		origin = sprite.get_rect().position - bounds.position

	var verts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	# 每组三个数表示源图的起始列、结束列和实际根线。一次展开，播放时沿用网格。
	var texture_size := texture.get_size()
	var roots := PackedInt32Array()
	roots.resize(texture.get_width())
	roots.fill(baseline)
	var spans := PackedInt32Array()
	if not source.has_meta("stage_shadow_base"):
		spans = ROOT_HEIGHTS.get_meta(texture.resource_path.get_file().get_basename(), spans)
	for i in range(0, spans.size(), 3):
		for column in range(spans[i], spans[i + 1]):
			roots[column] = mini(baseline, spans[i + 2])
	var top := maxf(bounds.position.y, baseline - MAX_HEIGHT)
	var x := int(bounds.position.x)
	while x < int(bounds.end.x):
		var root := roots[x]
		var end := x + 1
		# 篝火是近处点光，窄条让左右不同位置的树根各自背向火盆投影。
		while end < mini(int(bounds.end.x), x + STRIP_WIDTH) and roots[end] == root:
			end += 1
		var bottom := minf(root, bounds.end.y)
		var strip := PackedVector2Array([Vector2(x, top), Vector2(end, top), Vector2(end, bottom), Vector2(x, bottom)])
		var pieces: Array[PackedVector2Array] = [strip]
		if not outline.is_empty():
			pieces = Geometry2D.intersect_polygons(strip, outline)
		for piece in pieces:
			var triangles := Geometry2D.triangulate_polygon(piece)
			# 同一网格合批，顶点颜色保存影子类型和以纹素计的离地高度。
			for pass_id: int in passes:
				var offset := verts.size()
				for point in piece:
					var height := roundi(root - point.y)
					verts.append(origin + point)
					uvs.append(point / texture_size)
					colors.append(Color.from_rgba8(pass_id, height & 255, height >> 8, 255))
				for index in triangles:
					indices.append(offset + index)
		x = end
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	# 着色器将树压在地上。裁剪边界覆盖最斜的日光和火光，并包含八像素的根高差。
	var scale_xy := source.global_scale.abs()
	var reach_x := ceilf((baseline - top) * max_sun_cast_x * scale_xy.y / scale_xy.x)
	var reach_y := baseline - top + 8.0
	mesh.custom_aabb = AABB(
		Vector3(origin.x + bounds.position.x - reach_x, origin.y + baseline - reach_y, -1.0),
		Vector3(bounds.size.x + reach_x * 2.0, reach_y * 2.0, 2.0))
	return mesh
