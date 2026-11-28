extends Control

const BOARD_CENTER := Vector2(320, 164)
## 原生像素，给光晕边缘保留两像素，不改变地景内部比例。
const EDGE_PADDING := 2.0
var view: SubViewport
var display: TextureRect
var frame_size: Vector2

func _ready() -> void:
	clip_contents = true
	view = SubViewport.new()
	view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	view.add_child(load("res://battle/boundary_cc0_trial/landscape.tscn").instantiate())
	frame_size = _measure_frame()
	display = TextureRect.new()
	display.texture = view.get_texture()
	display.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(display)
	# 只约束独立预览窗口；嵌入其他 SubViewport 时不改宿主窗口。
	if get_viewport() is Window:
		get_window().min_size = Vector2i(frame_size)
	resized.connect(_fit)
	_fit()

func _measure_frame() -> Vector2:
	var world := view.get_child(0)
	var extent := Vector2.ZERO
	for layer_name in ["LaserBoundaryRear", "LaserBoundaryFront"]:
		for polygon in world.get_node(layer_name).get_children():
			for point in polygon.polygon:
				extent = extent.max((polygon.transform * point - BOARD_CENTER).abs())
	for flower in world.get_node("ExteriorFlowers").get_children():
		var rect: Rect2 = flower.get_rect()
		for point in [rect.position, rect.end, Vector2(rect.end.x, rect.position.y), Vector2(rect.position.x, rect.end.y)]:
			extent = extent.max((flower.transform * point - BOARD_CENTER).abs())
	return (extent + Vector2.ONE * EDGE_PADDING).ceil() * 2.0

func _fit() -> void:
	if not is_instance_valid(display) or size.x <= 0 or size.y <= 0:
		return
	var factor := maxf(1.0,floorf(minf(size.x/frame_size.x,size.y/frame_size.y)))
	view.size = Vector2i(ceil(size/factor))
	view.canvas_transform = Transform2D(0.0,(Vector2(view.size)*0.5-BOARD_CENTER).floor())
	display.size = Vector2(view.size)*factor
	# 奇数窗口尺寸无法整除倍率时，居中裁掉至多 factor-1 个边缘像素。
	display.position = ((size-display.size)*0.5).floor()
