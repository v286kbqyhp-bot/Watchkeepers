extends Control
## 像素世界显示容器：只负责实例化、整数缩放和输入转交，不决定地形内容。
signal battle_ui_created(interaction: Control)
const Board = preload("res://battle/board/board_state.gd")
const BOARD_CENTER := Board.CENTER
const EDGE_PADDING := 2.0
const BattleWorld = preload("res://battle/battle_world.gd")
const AttackInteraction = preload("res://battle/presentation/attack_interaction.gd")
const TransferFx = preload("res://battle/presentation/battle_transfer.gd")
@export var show_attack_interaction := true
@export var show_boundary_on_start := true
## 战场镜头缩放；0.9 表示比原视野缩小 10%，显示层仍保持整数像素倍率。
@export_range(0.5,1.0,0.01) var battle_zoom := 0.9
@export var level: Resource = preload("res://levels/default_level.tres")
## 可选的专用撤离片段。普通战斗使用共用的光束时间线。
@export var evacuation_player: AnimationPlayer
@export var evacuation_clip: StringName = &"evacuation"
@export var victory_music: AudioStream
@export var defeat_music: AudioStream
var board: Resource
var load_errors := PackedStringArray()
var view: SubViewport
var display: TextureRect
var frame_size := Board.BOUNDS.size
var editor_only := false
var transfer_fx: TransferFx
var _resting_view := Transform2D.IDENTITY
var _result_shake := Vector2.ZERO
var _opening_party: Array
var _start_with_deployment := false
var _start_with_reinforcements := false
var _restart_queued := false
@onready var _battle_music: AudioStreamPlayer = get_node_or_null("BattleMusic")

func _ready() -> void:
	_build_battle()
	if _battle_music and not editor_only and show_attack_interaction and load_errors.is_empty():
		_battle_music.play()

func _build_battle() -> void:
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
	world.show_boundary_during_deployment = show_boundary_on_start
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
		if not editor_only:
			transfer_fx = TransferFx.new()
			transfer_fx.name = "BattleTransfer"
			world.add_child(transfer_fx)
		var interaction := AttackInteraction.new()
		interaction.name = "AttackInteraction"
		interaction.host = self
		interaction.editor_only = editor_only
		add_child(interaction)
		battle_ui_created.emit(interaction)
		if not editor_only and level.format_version == 2: start_deployment.call_deferred()

func _measure_frame() -> Vector2:
	if view.get_child_count() == 0:
		return Board.BOUNDS.size
	var world := view.get_child(0).get_node("Ground")
	for layer_name in ["LaserBoundaryRear", "LaserBoundaryFront", "ExteriorFlowers"]:
		if not world.has_node(layer_name):
			return Board.BOUNDS.size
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
	var fit_zoom := minf(float(view.size.x) / frame_size.x,float(view.size.y) / frame_size.y)
	var zoom := minf(battle_zoom,fit_zoom)
	_resting_view = Transform2D(0.0,Vector2.ONE*zoom,0.0,(Vector2(view.size)*0.5-BOARD_CENTER*zoom).floor())
	display.size = Vector2(view.size)*factor
	display.position = ((size-display.size)*0.5).floor()
	set_result_shake(_result_shake)

func set_result_shake(offset_px: Vector2) -> void:
	_result_shake = offset_px
	var display_factor := display.size.x / float(view.size.x)
	view.canvas_transform = _resting_view.translated((offset_px / display_factor).round())

func intact_collectors() -> Array[Node2D]:
	var world: BattleWorld = view.get_child(0)
	var collectors: Array[Node2D] = []
	for cell in world.collectors:
		var collector: Node2D = world.collectors[cell]
		if world.state.terrain_health(cell) > 0 and collector.visual_state != "destroyed":
			collectors.append(collector)
	return collectors

func play_arrival(party: Array[Node2D]) -> void:
	var arrivals := intact_collectors()
	arrivals.append_array(party)
	transfer_fx.clear_placement_previews()
	transfer_fx.play_group(arrivals)
	await transfer_fx.wait_until_settled()

func play_evacuation() -> void:
	if is_instance_valid(evacuation_player) and evacuation_player.has_animation(evacuation_clip):
		if not evacuation_player.is_playing() or evacuation_player.current_animation != evacuation_clip:
			evacuation_player.play(evacuation_clip)
		var finished: StringName = await evacuation_player.animation_finished
		while finished != evacuation_clip:
			finished = await evacuation_player.animation_finished
		return
	var evacuees := intact_collectors()
	var ui := get_node("AttackInteraction")
	for unit: Node2D in ui.roster.records:
		var data: Dictionary = ui.roster.records[unit]
		if data.kind == "player" and data.get("deployed", true) and unit.is_visible_in_tree():
			evacuees.append(unit)
	transfer_fx.play_group(evacuees, true)
	await transfer_fx.wait_until_settled()

func play_settlement_music(outcome: StringName) -> void:
	if not _battle_music: return
	_battle_music.stream = victory_music if outcome == &"victory" else defeat_music
	if _battle_music.stream: _battle_music.play()

func _process(_delta: float) -> void:
	if not is_instance_valid(display) or view.get_child_count() == 0:
		return
	var factor := display.size.x / float(view.size.x)
	var point := view.canvas_transform.affine_inverse() * ((get_local_mouse_position()-display.position)/factor)
	view.get_child(0).hover_at(point)

func apply_party_loadout(party_profiles: Array) -> void:
	var ui := get_node_or_null("AttackInteraction")
	if ui != null and ui.roster != null and ui.roster.has_method("apply_party_loadout"):
		_opening_party = party_profiles.duplicate(true)
		ui.roster.apply_party_loadout(party_profiles)
		start_deployment()

func start_deployment(with_reinforcements: bool = false) -> void:
	var ui := get_node_or_null("AttackInteraction")
	if ui == null or is_instance_valid(ui.deployment): return
	_start_with_deployment = true
	_start_with_reinforcements = with_reinforcements
	ui.deployment = preload("res://battle/units/deployment_controller.gd").new()
	ui.deployment.interaction = ui
	ui.add_child(ui.deployment)
	ui.deployment.begin()
	if with_reinforcements or level.mission != null or not level.reinforcement_waves.is_empty():
		ui.goblin_phase.enable_reinforcements()
		ui.deployment.refresh()

func restart_level() -> void:
	if editor_only or _restart_queued: return
	_restart_queued = true
	_rebuild_attempt.call_deferred()

func _rebuild_attempt() -> void:
	var ui := get_node_or_null("AttackInteraction")
	if not is_instance_valid(ui) or ui.goblin_phase.is_finished():
		_restart_queued = false
		return
	for node in [ui, display, view]:
		remove_child(node)
		node.queue_free()
	_result_shake = Vector2.ZERO
	_build_battle()
	var fresh := get_node("AttackInteraction")
	if not _opening_party.is_empty(): fresh.roster.apply_party_loadout(_opening_party)
	if _start_with_deployment: start_deployment(_start_with_reinforcements)
	_restart_queued = false
