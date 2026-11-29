extends Control
## 像素世界显示容器：只负责实例化、整数缩放和输入转交，不决定地形内容。
const BOARD_CENTER := Vector2(320, 164)
const EDGE_PADDING := 2.0
const BattleWorld = preload("res://battle/battle_world.gd")
const AttackInteraction = preload("res://battle/presentation/attack_interaction.gd")
@export var show_attack_interaction := true
@export var board: Resource = preload("res://battle/board/default_board.tres")
var view: SubViewport
var display: TextureRect
var frame_size := Vector2(384, 216)

func _ready() -> void:
	clip_contents = true
	view = SubViewport.new()
	view.name = "PixelWorld"
	view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var world := BattleWorld.new()
	world.name = "BattleWorld"
	world.state = board.duplicate(true)
	view.add_child(world)
	display = TextureRect.new()
	display.name = "PixelDisplay"
	display.texture = view.get_texture()
	display.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(display)
	frame_size = _measure_frame()
	# 只约束独立预览窗口，不改变嵌入式视口的宿主。
	if get_viewport() is Window:
		get_window().min_size = Vector2i(frame_size)
	resized.connect(_fit)
	_fit()
	if show_attack_interaction:
		var interaction := AttackInteraction.new()
		interaction.name = "AttackInteraction"
		interaction.host = self
		add_child(interaction)

func _measure_frame() -> Vector2:
	if view.get_child_count() == 0:
		return Vector2(384, 216)
	var world := view.get_child(0).get_node("Ground")
	for layer_name in ["LaserBoundaryRear", "LaserBoundaryFront", "ExteriorFlowers"]:
		if not world.has_node(layer_name):
			return Vector2(384, 216)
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
	if not is_instance_valid(view) or not is_instance_valid(display):
		return
	var available := size.max(Vector2.ONE)
	var factor := maxf(1.0,floorf(minf(available.x/frame_size.x,available.y/frame_size.y)))
	view.size = Vector2i(ceil(available/factor)).max(Vector2i(2,2))
	view.canvas_transform = Transform2D(0.0,(Vector2(view.size)*0.5-BOARD_CENTER).floor())
	display.size = Vector2(view.size)*factor
	display.position = ((size-display.size)*0.5).floor()

func _process(_delta: float) -> void:
	if not is_instance_valid(display) or view.get_child_count() == 0:
		return
	var factor := display.size.x / float(view.size.x)
	var point := view.canvas_transform.affine_inverse() * ((get_local_mouse_position()-display.position)/factor)
	view.get_child(0).hover_at(point)

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_C:
		var world := view.get_child(0)
		world.play_ground_crack(world.deployment.hovered)
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_S:
		var world := view.get_child(0)
		world.trigger_sand_dust(world.deployment.hovered)
