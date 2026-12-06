extends Control
## 像素世界显示容器：只负责实例化、整数缩放和输入转交，不决定地形内容。
signal battle_ui_created(interaction: Control)
const Board = preload("res://battle/board/board_state.gd")
const BOARD_CENTER := Board.CENTER
const EDGE_PADDING := 2.0
## 1280×720 的标准战场以两倍像素显示。
const NATIVE_VIEWPORT := Vector2(640, 360)
const BattleWorld = preload("res://battle/battle_world.gd")
const AttackInteraction = preload("res://battle/presentation/attack_interaction.gd")
const TransferFx = preload("res://battle/presentation/battle_transfer.gd")
const LandingImpact = preload("res://art/ui/landing_impact.gd")
@export var show_attack_interaction := true
@export var show_boundary_on_start := true
## 1.0 对应标准战场占比，窗口过小时仍完整显示边界。
@export_range(0.5,1.0,0.01) var battle_zoom := 1.0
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
var _quake_progress := 1.0
var _quake_tween: Tween
var _opening_party: Array
var preview_setup: Dictionary = {}
var _use_preview_party: bool:
	get: return not AttackInteraction.UnitRoster.defines_party(_opening_party)
var _start_with_deployment := false
var _start_with_reinforcements := false
var _restart_queued := false
@onready var _battle_music: AudioStreamPlayer = get_node_or_null("BattleMusic")

func _ready() -> void:
	_build_battle()
	if _battle_music and not editor_only and show_attack_interaction and load_errors.is_empty():
		get_node("/root/BackgroundMusic").enter_battle(_battle_music)
		_battle_music.play()

func _build_battle() -> void:
	load_errors = level.validation_errors(_use_preview_party) if level != null and level.get_script() == preload("res://levels/level_data.gd") else PackedStringArray(["未指定有效的关卡资源。"])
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
	if level.backdrop != null:
		world.ground.add_backdrop(level.backdrop, level.exterior_river)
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
		interaction.goblin_phase.ground_collapsed.connect(_play_quake_shake)
		battle_ui_created.emit(interaction)
		if _start_with_deployment or not _opening_party.is_empty():
			start_deployment(_start_with_reinforcements)
		elif not editor_only and level.format_version == 2:
			start_deployment.call_deferred()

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
	var fit_scale := minf(available.x / frame_size.x, available.y / frame_size.y)
	var factor := maxf(1.0, floorf(fit_scale))
	view.size = Vector2i(ceil(available/factor)).max(Vector2i(2,2))
	# 棋盘跟随窗口连续缩放。显示纹理切换整数倍率时，用镜头补足两档之间的差额。
	var reference_scale := maxf(1.0, minf(available.x / NATIVE_VIEWPORT.x, available.y / NATIVE_VIEWPORT.y))
	var zoom := minf(reference_scale * battle_zoom, fit_scale) / factor
	_resting_view = Transform2D(0.0,Vector2.ONE*zoom,0.0,(Vector2(view.size)*0.5-BOARD_CENTER*zoom).floor())
	display.size = Vector2(view.size)*factor
	display.position = ((size-display.size)*0.5).floor()
	set_result_shake(_result_shake)

func set_result_shake(offset_px: Vector2) -> void:
	_result_shake = offset_px
	_update_view_offset()

func _play_quake_shake() -> void:
	if DisplayServer.accessibility_should_reduce_animation(): return
	if _quake_tween: _quake_tween.kill()
	_set_quake_progress(0.0)
	_quake_tween = create_tween()
	_quake_tween.tween_method(_set_quake_progress, 0.0, 1.0, LandingImpact.DURATION)

func _set_quake_progress(progress: float) -> void:
	_quake_progress = progress
	_update_view_offset()

func _update_view_offset() -> void:
	var display_factor := display.size.x / float(view.size.x)
	var quake_offset := LandingImpact.offset(_quake_progress, _resting_view.get_scale())
	view.canvas_transform = _resting_view.translated((_result_shake / display_factor).round() + quake_offset)

func intact_collectors() -> Array[Node2D]:
	var world: BattleWorld = view.get_child(0)
	var collectors: Array[Node2D] = []
	for cell in world.collectors:
		var collector: Node2D = world.collectors[cell]
		if world.state.terrain_health(cell) > 0 and collector.visual_state != "destroyed":
			collectors.append(collector)
	return collectors

func play_arrival(party: Array[Node2D], include_collectors := true) -> void:
	var arrivals: Array[Node2D] = []
	if include_collectors:
		arrivals = intact_collectors()
		var world: BattleWorld = view.get_child(0)
		arrivals.append_array(world.chest_views.values())
	arrivals.append_array(party)
	transfer_fx.clear_placement_previews()
	transfer_fx.play_group(arrivals)
	await transfer_fx.wait_until_settled()

func play_evacuation() -> void:
	var evacuees := intact_collectors()
	var world: BattleWorld = view.get_child(0)
	# 趁采集器还盖着格心收起矿晶，机器开始缩小时只露出地面。
	for collector in evacuees:
		world.collector_deposits[Board.from_world(collector.position)].hide()
	if is_instance_valid(evacuation_player) and evacuation_player.has_animation(evacuation_clip):
		if not evacuation_player.is_playing() or evacuation_player.current_animation != evacuation_clip:
			evacuation_player.play(evacuation_clip)
		var finished: StringName = await evacuation_player.animation_finished
		while finished != evacuation_clip:
			finished = await evacuation_player.animation_finished
		return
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

func load_opening_roster(roster: RefCounted) -> void:
	var party: Array[Dictionary] = []
	if _use_preview_party and not editor_only: party = level.enabled_party()
	roster.load_entries(level.initial_units(_use_preview_party), party, preview_setup.get("party", {}) if _use_preview_party else {})
	if not _opening_party.is_empty(): roster.apply_party_loadout(_opening_party)

func apply_party_loadout(party_profiles: Array) -> void:
	_opening_party = party_profiles.duplicate(true)
	var ui := get_node_or_null("AttackInteraction")
	if ui != null and ui.roster != null:
		ui.roster.apply_party_loadout(_opening_party)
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
	if _quake_tween: _quake_tween.kill()
	_quake_progress = 1.0
	_result_shake = Vector2.ZERO
	_build_battle()
	_restart_queued = false
