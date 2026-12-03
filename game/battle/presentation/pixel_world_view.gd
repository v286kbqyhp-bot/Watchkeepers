extends Control
## 像素世界显示容器：只负责实例化、整数缩放和输入转交，不决定地形内容。
const BOARD_CENTER := Vector2(320, 164)
const EDGE_PADDING := 2.0
const BattleWorld = preload("res://battle/battle_world.gd")
const AttackInteraction = preload("res://battle/presentation/attack_interaction.gd")
@export var show_attack_interaction := true
## 战场镜头缩放；0.9 表示比原视野缩小 10%，显示层仍保持整数像素倍率。
@export_range(0.5,1.0,0.01) var battle_zoom := 0.9
@export var level: Resource = preload("res://levels/default_level.tres")
var board: Resource
var load_errors := PackedStringArray()
var view: SubViewport
var display: TextureRect
var frame_size := Vector2(384, 216)

func _ready() -> void:
	load_errors = level.validation_errors() if level != null and level.get_script() == preload("res://levels/level_data.gd") else PackedStringArray(["未指定有效的关卡资源。"])
	if not load_errors.is_empty():
		var label := Label.new()
		label.name = "LevelLoadError"
		label.text = "关卡加载失败：\n" + "\n".join(load_errors)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(label)
		set_process(false)
		return
	board = level.create_board()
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
	if not resized.is_connected(_fit): resized.connect(_fit)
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
	view.canvas_transform = Transform2D(0.0,Vector2.ONE*battle_zoom,0.0,(Vector2(view.size)*0.5-BOARD_CENTER*battle_zoom).floor())
	display.size = Vector2(view.size)*factor
	display.position = ((size-display.size)*0.5).floor()

func _process(_delta: float) -> void:
	if not is_instance_valid(display) or view.get_child_count() == 0:
		return
	var factor := display.size.x / float(view.size.x)
	var point := view.canvas_transform.affine_inverse() * ((get_local_mouse_position()-display.position)/factor)
	view.get_child(0).hover_at(point)

func apply_party_loadout(party_profiles: Array) -> void:
	var ui := get_node_or_null("AttackInteraction")
	if ui != null and ui.roster != null and ui.roster.has_method("apply_party_loadout"):
		ui.roster.apply_party_loadout(party_profiles)
		start_deployment()

func start_deployment() -> void:
	var ui := get_node_or_null("AttackInteraction")
	if ui == null or is_instance_valid(ui.deployment): return
	ui.deployment = preload("res://battle/units/deployment_controller.gd").new()
	ui.deployment.interaction = ui
	ui.add_child(ui.deployment)
	ui.deployment.begin()
