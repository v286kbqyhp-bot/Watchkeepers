extends Node2D
## 在草叶下方合成树影。每排的三个平铺实例共用原贴图和一份网格。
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
		sync()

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

func _ready() -> void:
	shade.shader = SHADER
	set_notify_transform(true)
	var world := get_parent().get_parent()
	for source in world.find_children("*", "Node2D", true, false):
		if not source.has_meta("tree_shadow_base"):
			continue
		var tiles := [source] if source is Sprite2D or source is Polygon2D else source.get_children()
		var first: Node2D = tiles[0]
		var texture: Texture2D = first.get("texture")
		var instances := MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_2D
		instances.mesh = make_shadow_mesh(first, texture, source.get_meta("tree_shadow_base"), source.has_meta("painted_horizon"))
		instances.instance_count = tiles.size()
		var batch := MultiMeshInstance2D.new()
		batch.name = source.name
		batch.multimesh = instances
		batch.texture = texture
		batch.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		batch.material = shade
		add_child(batch)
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

func sync_light_projection(world: Node2D, light: PointLight2D) -> void:
	var light_transform := light.global_transform
	var center := light_transform * light.offset
	var size := light_transform.get_scale().abs() * light.texture.get_size() * light.texture_scale
	shade.set_shader_parameter("hearth_field", Vector4(center.x, center.y, 1.0 / size.x, 1.0 / size.y))
	shade.set_shader_parameter("hearth_falloff", light.texture)
	var scale_xy := world.global_transform.get_scale()
	shade.set_shader_parameter("camp_frame", Vector4(world.global_position.x, world.global_position.y, 1.0 / scale_xy.x, 1.0 / scale_xy.y))

func set_light(east: float, altitude: float, direct: float, fire_energy: float) -> void:
	var high_sun := maxf(0.0, altitude)
	var cast := Vector2(-0.47 * east / (0.65 + high_sun), lerpf(0.54, 0.33, high_sun))
	shade.set_shader_parameter("lighting", Vector4(cast.x, cast.y, direct, fire_energy))

func make_shadow_mesh(source: Node2D, texture: Texture2D, baseline: int, horizon: bool) -> ArrayMesh:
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
		bounds = sprite.region_rect if sprite.region_enabled else Rect2(Vector2.ZERO, texture.get_size())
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
	var spans: PackedInt32Array = ROOT_HEIGHTS.get_meta(texture.resource_path.get_file().get_basename(), PackedInt32Array())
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
		var strip := PackedVector2Array([Vector2(x, top), Vector2(end, top), Vector2(end, root), Vector2(x, root)])
		var pieces: Array[PackedVector2Array] = [strip]
		if not outline.is_empty():
			pieces = Geometry2D.intersect_polygons(strip, outline)
		for piece in pieces:
			var triangles := Geometry2D.triangulate_polygon(piece)
			# 三次投影共一次网格绘制。顶点颜色保存影子类型和以纹素计的离地高度。
			for pass_id in 3:
				var offset := verts.size()
				for point in piece:
					var height := roundi(root - point.y)
					verts.append(origin + point)
					uvs.append(point / texture_size)
					colors.append(Color.from_rgba8(pass_id + (3 if horizon else 0), height & 255, height >> 8, 255))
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
	var reach_x := ceilf(MAX_HEIGHT * 1.21)
	var reach_y := ceilf(MAX_HEIGHT * 0.54) + 8.0
	mesh.custom_aabb = AABB(
		Vector3(origin.x + bounds.position.x - reach_x, origin.y + baseline - reach_y, -1.0),
		Vector3(bounds.size.x + reach_x * 2.0, reach_y * 2.0, 2.0))
	return mesh
