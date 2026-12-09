extends Control
## 同一战场的选择、移动、攻击预览与命中事件；基础地精可分阶段试跑，完整回合尚未接入。
const Board = preload("res://battle/board/board_state.gd")
const Placeholder = preload("res://battle/presentation/attack_placeholder.gd")
const ElfStaffUnit = preload("res://battle/presentation/elf_staff_unit.gd")
const WeaponTargeting = preload("res://battle/targeting/weapon_targeting.gd")
const AttackRange = preload("res://battle/presentation/attack_range_overlay.gd")
const Ghost = preload("res://battle/presentation/unit_preview_ghost.gd")
const PushPrediction = preload("res://battle/targeting/push_prediction.gd")
const PushOverlay = preload("res://battle/presentation/push_preview_overlay.gd")
const UnitRoster = preload("res://battle/units/battle_unit_roster.gd")
const PixelDigits = preload("res://battle/presentation/pixel_digits.gd")
const ATTACK_ORDER_RED := Color("#f0171f")
const RIBBON_HIT_OFFSET := Vector2(0, -9)
const RIBBON_LOOP_SECONDS := 1.6
const RIBBON_FADE_START := 0.55
const RIBBON_FADE_END := 0.75
const RIBBON_GROW_START := 0.85
const RIBBON_GROW_SECONDS := 0.45
const ENEMY_RIBBON_GUIDE_ALPHA := 0.12
const ENEMY_RIBBON_SWEEP_ALPHA := 0.36
const TurnHud = preload("res://battle/presentation/battle_turn_hud.gd")
var roster: RefCounted
const Combat = preload("res://battle/units/battle_combat.gd")
const ATTACK_BLOCK_HINTS := {
	&"unarmed": "未装备武器，无法攻击。",
	&"spent": "本回合攻击次数已用完，下一回合恢复。",
	&"pit": "地洞中无法攻击，离开地洞后可攻击。",
	&"dust": "沙尘中无法攻击，请先离开沙尘格。",
	&"dying": "濒死角色无法攻击。",
}
const ATTACK_NOTICES := {
	&"unarmed": "未装备武器",
	&"spent": "本回合已行动",
	&"pit": "地洞中无法攻击",
	&"dust": "沙尘中无法攻击",
	&"dying": "濒死角色无法攻击",
}
const HEAL_NOTICES := {
	&"full": "生命已满",
	&"spent": "本回合已行动",
	&"dust": "沙尘中无法治疗",
	&"dying": "濒死时无法自疗",
}
var goblin_phase: Node
var combat: RefCounted
var deployment: Node

func is_deploying() -> bool:
	return is_instance_valid(deployment) and deployment.active
var aimed_unit: Node2D
var observed_enemy: Node2D
var enemy_move_overlay: Node2D
var selection_tile: Polygon2D
var push_overlay: Node2D
## 攻击钮共用剑图标；悬停说明、瞄准和结算读取当前单位的装备。
@export_enum("weapon_sword","weapon_bow","weapon_staff","weapon_hammer") var weapon_id := "weapon_sword":
	get:
		return roster.records[actor].weapon if roster != null and roster.records.has(actor) else weapon_id
	set(value):
		if value not in WeaponTargeting.IDS: return
		weapon_id = value
		if roster != null and roster.records.has(actor):
			roster.edit(actor, "weapon", value)
		elif is_node_ready():
			unit_state_changed.emit()
signal active_unit_changed(unit: Node2D)
signal unit_state_changed
var input_filter: Callable
var input_suspended := false
## 编辑宿主只复用地图坐标与单位属性接口，不运行战斗输入、覆盖层或 HUD。
var editor_only := false
var blocking_controls: Array[Control] = []
var move_parents: Dictionary = {}
var attack_overlay: Node2D
var attack_cells: Array[Vector2i] = []
var aimed_cell := Vector2i(-1,-1)
var last_attack_cell := Vector2i(-1,-1)
var source_cell := Vector2i(-1,-1)
var target_cell := Vector2i(-1,-1)
var host: Control
const InfoPanel = preload("res://battle/presentation/action_info_panel.gd")
var info_panel: InfoPanel
const HoverDescriptions = preload("res://battle/presentation/hover_descriptions.gd")
const GoblinRules = preload("res://battle/ai/goblin_rules.gd")
const UnitTooltip = preload("res://battle/presentation/unit_hover_tooltip.gd")
var unit_tooltip: UnitTooltip
var _expanded_dossier_height := 0.0
var terrain_panel: UnitTooltip
var _last_inspected: Node2D
var hovered_unit: Node2D
var hover_key := ""
var unit_hover_time := 0.0
var unit_hover_mouse_inside := true
# 秒；连续停留达到此值后展示，离开即时隐藏，不使用延迟关闭。
@export var unit_hover_delay := 0.3
@export var terrain_hover_delay := 0.75
@export var actor_display_name := UnitRoster.Catalog.ELF_NAME
@export var actor_unit_type := "陆地"
@export var enemy_display_name := "掠夺地精"
@export var enemy_unit_type := "陆地"
# GM 沿用地精设计文档的掠夺地精试算模板；数据可编辑，不代表 AI 已接入。
@export var enemy_movement_power := 3
@export var enemy_moves_left := 1
var move_ghost: Node2D
const ForgeCatalog := preload("res://forge/forge_catalog.gd")
const PULL_UNAVAILABLE := "牵引暂不能施放"
var attack_previews: Dictionary = {}
var actor: Node2D
var enemy: Node2D
var selected := false
var targeting := false
var over_enemy := false
var attack_button: ActionBall
var heal_button: ActionBall
var _command_diameter := 40.0
var _last_hint_text := ""
var skill_button: ActionBall
var cancel_button: ActionBall
const FieldBadge = preload("res://battle/presentation/field_badge.gd")
var end_turn_button: FieldBadge
var turn_reminder := preload("res://battle/presentation/turn_reminder.gd").new()
var undo_move_button: Button
var restart_button := Button.new()
const Economy = preload("res://economy/prototype.tres")
var _footer_area := Vector2.ZERO
var hud_canvas := Control.new()
var turn_hud: TurnHud
var expedition_receipt: Callable
var collected_chest: Dictionary = {}
var before_result_guide := Callable()
var _return_button: Button
var redeploy_button: Button
var hint: Label
var panel: PanelContainer
var lock_clock := 0.0
var enemy_ribbon_clock := RIBBON_GROW_START
var action_balls: Array[ActionBall] = []
var _held_command: ActionBall
var _release_rise_left := 0.0
var move_overlay: Node2D
var reachable: Dictionary = {}
@export var movement_power := 3
var moves_left := 1
var action_history: Array[Dictionary] = []
var turn_history := preload("res://battle/units/player_action_history.gd").new()
var initial_source_cell: Vector2i
var pop_time := 0.0
var action_visibility := 0.0
const ACTION_HIDE_SECONDS := 0.18
const MoveOverlay = preload("res://battle/presentation/movement_overlay.gd")
const ActionBall = preload("res://battle/presentation/action_ball.gd")
var command_skin := preload("res://battle/presentation/battle_command_skin.gd").new()
const ActionMenuArc = preload("res://battle/presentation/action_menu_arc.gd")
var action_arc: ActionMenuArc
const ActionNotice = preload("res://battle/presentation/unit_action_notice.gd")
var action_notice: ActionNotice
const StatusRow = preload("res://battle/presentation/status_icon_row.gd")
var collector_health_rows: Dictionary = {}
var actor_status_row: Node2D
var enemy_status_row: Node2D
@export var actor_health := 3
@export var actor_max_health := 3
@export var enemy_health := 3
@export var enemy_max_health := 3
# 展示注入入口，未来由单位状态系统供给；不在此推导回合持续时间。
var actor_statuses: Array[String] = []
var enemy_statuses: Array[String] = []

func _ready() -> void:
	initial_source_cell = source_cell
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_canvas.name = "BattleHUD"
	hud_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud_canvas)
	resized.connect(_fit_hud_canvas)
	_fit_hud_canvas()
	var world = host.view.get_child(0)
	# 暂时隐藏旧覆盖层，保留数据与实现，方便后续接回部署/意图流程。
	world.deployment.hide()
	world.attack_intent.hide()
	selection_tile = Polygon2D.new()
	selection_tile.name = "SelectionTile"
	selection_tile.polygon = Board.diamond(Vector2.ZERO)
	selection_tile.color = Color(0.20, 0.46, 1.0, MoveOverlay.ACTIVE_FILL_ALPHA)
	selection_tile.z_index = world.attack_intent.z_index - 1
	selection_tile.hide()
	move_overlay = MoveOverlay.new()
	move_overlay.selection_tile = selection_tile
	move_overlay.z_index = selection_tile.z_index
	world.add_child(move_overlay)
	enemy_move_overlay = MoveOverlay.new()
	enemy_move_overlay.selection_tile = selection_tile
	enemy_move_overlay.z_index = selection_tile.z_index
	enemy_move_overlay.hide()
	world.add_child(enemy_move_overlay)
	world.add_child(selection_tile)
	attack_overlay = AttackRange.new()
	attack_overlay.name = "AttackRange"
	attack_overlay.z_index = -1
	attack_overlay.hide()
	world.add_child(attack_overlay)
	push_overlay = PushOverlay.new()
	push_overlay.name = "PushPreview"
	push_overlay.z_index = -1
	push_overlay.object_parent = world.world_objects
	world.add_child(push_overlay)
	roster = UnitRoster.new()
	roster.interaction = self
	combat = Combat.new()
	combat.interaction = self
	combat.kill_experience_awarded.connect(_show_kill_experience)
	goblin_phase = preload("res://battle/ai/goblin_phase.gd").new()
	goblin_phase.interaction = self
	add_child(goblin_phase)
	panel = PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	panel.offset_left = 24
	panel.offset_right = -24
	panel.offset_top = -76
	panel.offset_bottom = -16
	hud_canvas.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)
	row.child_entered_tree.connect(command_skin.style_footer_button)
	action_arc = ActionMenuArc.new()
	action_arc.z_index = 1
	add_child(action_arc)
	attack_button = ActionBall.new()
	heal_button = ActionBall.new()
	skill_button = ActionBall.new()
	cancel_button = ActionBall.new()
	attack_button.set_symbol("weapon_sword")
	heal_button.set_symbol("heal")
	heal_button.accessibility_name = "治疗"
	skill_button.set_symbol("skill_pull")
	cancel_button.set_symbol("cancel")
	skill_button.accessibility_name = "牵引"
	cancel_button.accessibility_name = "取消"
	for ball: ActionBall in [attack_button, heal_button, skill_button, cancel_button]:
		ball.z_index = 1
		ball.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ball.size = Vector2(44,44)
		ball.visible = false
		add_child(ball)
	action_balls.assign([attack_button, heal_button, cancel_button])
	attack_button.disabled = true
	heal_button.disabled = true
	skill_button.disabled = true # 锻造能授予牵引，战斗尚无召唤和结算入口。
	skill_button.set_gray(true)
	attack_button.pressed.connect(begin_attack)
	heal_button.pressed.connect(begin_heal)
	cancel_button.pressed.connect(deselect_actor.bind(true))
	action_notice = ActionNotice.new()
	action_notice.name = "UnitActionNotice"
	add_child(action_notice)
	hint = Label.new()
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.clip_text = true
	hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hint.mouse_filter = Control.MOUSE_FILTER_PASS
	hint.text = "点击角色选择"
	hint.add_theme_font_override("font", TurnHud.RoundCard.PIXEL_FONT)
	hint.add_theme_color_override("font_color", TurnHud.Field.WHITE)
	hint.add_theme_font_size_override("font_size", TurnHud.Field.Types.CAPTION)
	TurnHud.RoundCard.open_text(hint)
	row.add_child(hint)
	turn_hud = TurnHud.new()
	turn_hud.name = "BattleTurnHud"
	hud_canvas.add_child(turn_hud)
	turn_hud.set_mission(host.level)
	blocking_controls.append_array([turn_hud.settings_button,turn_hud.budget,turn_hud.budget.popup,turn_hud.round_panel,turn_hud.round_popup,turn_hud.order_panel,turn_hud.mission_panel,turn_hud.order_popup,turn_hud.settings_overlay])
	turn_hud.order_hover_changed.connect(_refresh_attack_order)
	restart_button.name = "RestartLevelButton"
	restart_button.text = "重置  R"
	restart_button.theme = turn_hud.theme
	restart_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	restart_button.pressed.connect(_request_restart)
	row.add_child(restart_button)
	undo_move_button = Button.new()
	undo_move_button.name = "UndoMoveButton"
	undo_move_button.text = "撤回行动  Z"
	undo_move_button.custom_minimum_size = Vector2(112, 48)
	undo_move_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	undo_move_button.accessibility_description = "撤回本回合全队最近一次移动、攻击或治疗"
	undo_move_button.theme = turn_hud.theme
	undo_move_button.pressed.connect(undo_last_action)
	row.add_child(undo_move_button)
	redeploy_button = Button.new()
	redeploy_button.name = "RedeployButton"
	redeploy_button.text = "重新部署"
	redeploy_button.custom_minimum_size = Vector2(144,48)
	redeploy_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	redeploy_button.add_theme_font_override("font", TurnHud.RoundCard.PIXEL_FONT)
	redeploy_button.add_theme_font_size_override("font_size", TurnHud.Field.Types.BODY)
	redeploy_button.pressed.connect(func():
		if is_deploying(): deployment.reset_placements()
	)
	redeploy_button.hide()
	hud_canvas.add_child(redeploy_button)
	end_turn_button = FieldBadge.new()
	end_turn_button.name = "EndTurnButton"
	end_turn_button.text = "结束回合"
	end_turn_button.custom_minimum_size = Vector2(144,48)
	end_turn_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	end_turn_button.add_theme_font_size_override("font_size", TurnHud.Field.Types.BODY)
	end_turn_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	end_turn_button.pressed.connect(func():
		if is_deploying(): deployment.finish()
		else: goblin_phase.end_turn()
	)
	row.add_child(end_turn_button)
	turn_reminder.name = "TurnReminder"
	hud_canvas.add_child(turn_reminder)
	turn_reminder.hide()
	unit_tooltip = UnitTooltip.new()
	unit_tooltip.name = "UnitInformation"
	hud_canvas.add_child(unit_tooltip)
	info_panel = InfoPanel.new()
	info_panel.name = "ActionInfoPanel"
	unit_tooltip.column.add_child(info_panel)
	unit_tooltip.column.move_child(info_panel, 0)
	unit_tooltip.portrait_button.pressed.connect(_toggle_unit_dossier)
	terrain_panel = UnitTooltip.new()
	terrain_panel.name = "TileInformation"
	terrain_panel.terrain = true
	hud_canvas.add_child(terrain_panel)
	resized.connect(_place_dossiers, CONNECT_DEFERRED)
	get_window().mouse_exited.connect(_on_unit_hover_mouse_exit)
	get_window().mouse_entered.connect(func(): unit_hover_mouse_inside = true)
	get_window().focus_exited.connect(_on_collector_focus_exit)
	unit_state_changed.connect(refresh_attack_range)
	host.load_opening_roster(roster)
	if editor_only:
		input_suspended = true
		panel.hide()
		turn_hud.hide()
		move_overlay.hide()
		goblin_phase.process_mode = Node.PROCESS_MODE_DISABLED
	world.state.cell_changed.connect(_on_terrain_changed)
	if not editor_only:
		for cell in world.state.surface_cells("pit"): combat.settle_pit_occupant(cell)
	goblin_phase.changed.connect(_on_enemy_phase_changed)
	goblin_phase.battle_finished.connect(_show_battle_result)
	_refresh_forecast()
	_update_end_turn_button()

func _show_kill_experience(cell: Vector2i, amount: int, shared: bool) -> void:
	var notice := ActionNotice.new()
	notice.name = "KillExperience"
	add_child(notice, true)
	var message := "每人 +%d EXP" if shared else "+%d EXP"
	notice.show_at_world(Board.to_world(cell), message % amount)

func clear_kill_notices() -> void:
	for child in get_children():
		if child is ActionNotice and child != action_notice: child.dismiss()

func has_unclaimed_chest() -> bool:
	var board: Board = host.view.get_child(0).state
	return collected_chest.is_empty() and not board.chests.is_empty()

func collect_round_chest() -> void:
	if editor_only or goblin_phase.is_finished() or is_deploying() or not has_unclaimed_chest(): return
	# 账单记录本关唯一宝箱的奖励，棋盘保留原位箱体。
	var board: Board = host.view.get_child(0).state
	collected_chest = board.chests.values()[0].duplicate(true)

func _show_battle_result(result: StringName) -> void:
	var mission: Resource = host.level.mission
	var receipt: Dictionary
	if expedition_receipt.is_valid():
		receipt = expedition_receipt.call()
	else:
		receipt = Economy.battle_receipt(harvest_projection(), result, goblin_phase.mission_goals(),
			host.preview_setup.get("dust", -1), collected_chest, host.preview_setup.get("crests", []), goblin_phase.rng)
	var portraits: Array[Texture2D] = []
	if result == &"victory":
		for unit in roster.records:
			if roster.records[unit].kind == "player" and roster.records[unit].health > 0:
				portraits.append(unit.idle_portrait())
	var reason := hint.text
	if _return_button == null and get_tree().current_scene == host:
		add_return_button("ReturnToCampButton", "返回营地", func():
			preload("res://art/ui/screen_fade.gd").change_scene(self, "res://camp/camp_scene.tscn"))
	if before_result_guide.is_valid(): await before_result_guide.call()
	if not is_instance_valid(self) or not is_inside_tree(): return
	panel.hide()
	turn_reminder.hide()
	unit_tooltip.hide()
	terrain_panel.hide()
	turn_hud.end_battle_hud()
	update_status_icons()
	await host.play_evacuation()
	if not is_instance_valid(self) or not is_inside_tree(): return
	await turn_hud.reveal_chest(receipt.get("chest", {}))
	if not is_instance_valid(self) or not is_inside_tree(): return
	turn_hud.result_panel.screen_shake.connect(host.set_result_shake)
	turn_hud.result_panel.banner_landed.connect(host.play_settlement_music.bind(result), CONNECT_ONE_SHOT)
	turn_hud.result_panel.present(receipt, turn_hud.stage_label.text, goblin_phase.completed_rounds,
		goblin_phase.turn_limit, reason, mission.bonus_goals.size() if mission != null else 0, portraits, _return_button)

func _request_restart() -> void:
	if restart_button.disabled or editor_only or turn_hud.settings_overlay.visible: return
	host.restart_level()

func _on_terrain_changed(cell: Vector2i) -> void:
	if turn_history.restoring: return
	_refresh_forecast()
	if not editor_only: combat.settle_pit_occupant(cell)
	refresh_moves()
	refresh_attack_range()

func _on_enemy_phase_changed() -> void:
	_refresh_forecast()
	if goblin_phase.busy or goblin_phase.advancing or goblin_phase.is_finished():
		turn_history.steps.clear()
		action_notice.dismiss()
	if goblin_phase.phase == "planning":
		enemy_ribbon_clock = RIBBON_GROW_START
	_update_end_turn_button()
	refresh_attack_range()
	queue_redraw()

## 顶栏与正式战果按同一组开场采集器和当前地形计算。试玩空图收入为零。
func harvest_projection() -> Dictionary:
	var board: Resource = host.view.get_child(0).state
	var sites: Array[Vector2i] = board.flag_cells("collector") if goblin_phase.round_index == 0 else goblin_phase.initial_collectors
	var intact := sites.filter(func(cell): return board.terrain_kind(cell) == "collector" and board.terrain_health(cell) > 0).size()
	var stage_number: int = host.level.level_number
	var amount := Economy.harvest_g(stage_number, intact, sites.size(), goblin_phase.outcome == &"defeat")
	var capacity := Economy.harvest_g(stage_number, sites.size(), sites.size(), false)
	return {"harvest": amount, "tax": host.level.tax_g(), "surviving": intact, "deployed": sites.size(), "capacity":capacity}

func _refresh_forecast() -> void:
	if editor_only: return
	var forecast := harvest_projection()
	turn_hud.update_forecast(forecast.tax, forecast.harvest, forecast.surviving, forecast.deployed,forecast.capacity)

func add_return_button(id: String, caption: String, action: Callable, results_only := false) -> Button:
	var back := Button.new()
	_return_button = back
	back.name = id
	back.text = caption
	back.add_theme_font_size_override("font_size", TurnHud.Field.Types.BODY)
	back.visible = not results_only
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(action)
	var footer := end_turn_button.get_parent()
	footer.add_child(back)
	footer.move_child(back, undo_move_button.get_index())
	_footer_area = Vector2.ZERO
	_layout_footer()
	return back

func _fit_hud_canvas() -> void:
	# 按逻辑视口计算；Godot 负责最后的窗口和高分屏拉伸。
	var fit := minf(size.x / 1280.0, size.y / 720.0)
	var factor := maxf(1.0, fit)
	hud_canvas.scale = Vector2.ONE * factor
	hud_canvas.size = size / factor
	_command_diameter = maxf(34.0, 40.0 * fit)

func _layout_footer() -> void:
	var right := _available_right_edge(16)
	var area := Vector2(right, hud_canvas.size.y)
	var left := _visible_dossier_width() + 18
	if _footer_area == area and is_equal_approx(panel.offset_left, left): return
	_footer_area = area
	var compact := right < 760 or hud_canvas.size.y < 480
	panel.offset_left = left
	panel.offset_right = right - hud_canvas.size.x
	panel.offset_bottom = -8 if compact else -14
	var height := 34 if compact else 42
	panel.offset_top = panel.offset_bottom - height
	var row: HBoxContainer = end_turn_button.get_parent()
	row.add_theme_constant_override("separation", 5 if compact else 8)
	for child in row.get_children():
		if child is Button:
			child.custom_minimum_size = Vector2((68 if compact else 84), height)
	end_turn_button.custom_minimum_size = Vector2((104 if compact else 136), height)

func _update_end_turn_button() -> void:
	if editor_only:
		end_turn_button.disabled = true
		undo_move_button.disabled = true
		restart_button.disabled = true
		return
	restart_button.disabled = combat.busy or goblin_phase.busy or goblin_phase.advancing or goblin_phase.is_finished() or input_suspended
	redeploy_button.visible = is_deploying()
	var disabled: bool = not goblin_phase.can_end_turn()
	end_turn_button.text = "地精行动中…" if goblin_phase.busy or goblin_phase.advancing else "结束回合"
	end_turn_button.accessibility_description = "先退出编辑模式" if input_suspended else "结算地精预告攻击，自动进入下一回合；地精移动并预告后，轮到玩家行动"
	if is_deploying():
		end_turn_button.text = "传送"
		disabled = not deployment.ready_to_finish()
		end_turn_button.accessibility_description = "全部角色就位后，传送队员和采集器到战场"
		if deployment.support_deployment: end_turn_button.accessibility_description = "传送已就位的援军，继续战斗"
	elif goblin_phase.phase == "deployment":
		end_turn_button.text = "传送"
	elif goblin_phase.is_final_round():
		end_turn_button.accessibility_description = "结算最后一轮敌方攻击"
	if goblin_phase.is_finished():
		end_turn_button.text = "战斗已结束"
		end_turn_button.accessibility_description = hint.text
	# 一帧只写最终状态：临时禁用再启用会清除 BaseButton 尚未松开的按压。
	end_turn_button.disabled = disabled
	end_turn_button.accessibility_name = end_turn_button.text
	undo_move_button.disabled = not can_undo_last_action()
	_layout_footer()
	var pending: Array = []
	if not is_deploying() and goblin_phase.phase == "telegraph" and not goblin_phase.busy and not goblin_phase.advancing and not goblin_phase.is_finished():
		for unit: Node2D in roster.records:
			var data: Dictionary = roster.records[unit]
			if data.kind == "player" and data.health > 0 and unit.is_visible_in_tree() and not "dying" in data.statuses and data.history.is_empty() and not combat.has_acted_this_round(unit):
				pending.append(unit)
	end_turn_button.symbol = FieldBadge.ADVANCE if pending.is_empty() else FieldBadge.PENDING
	turn_reminder.update_members(pending,roster.records)
	var phase_rect: Rect2 = hud_canvas.get_global_transform().affine_inverse() * end_turn_button.get_global_rect()
	var hover_pending := end_turn_button.is_hovered() and not end_turn_button.disabled and not turn_hud.settings_overlay.visible
	turn_reminder.place(phase_rect, hover_pending)
	if _last_hint_text != hint.text:
		_last_hint_text = hint.text
		# 资料只显示移动力。实际的限制、瞄准和撤回反馈仍就地给出。
		hint.self_modulate.a = 0.0 if hint.text.begins_with("移动力 ") and hint.text.count(" · ") == 2 else 1.0
		hint.accessibility_description = hint.text
		if host.level.mission != null: hint.accessibility_description += "\n" + host.level.mission.briefing()
	turn_hud.update_round(host.level.level_number, goblin_phase.round_index, goblin_phase.turn_limit, goblin_phase.completed_rounds, goblin_phase.outcome, is_deploying())
	turn_hud.place(_available_right_edge(24.0, true))
	if turn_hud.order_hovered: _refresh_attack_order()

func _refresh_attack_order() -> void:
	var empty_text := "移动后公布顺序"
	if goblin_phase.phase == "telegraph": empty_text = "本轮无待执行攻击"
	elif goblin_phase.phase == "resolving": empty_text = "敌方正在行动"
	var emergence_count := 0
	if goblin_phase.phase == "telegraph" and goblin_phase.reinforcements != null:
		emergence_count = goblin_phase.reinforcements.pending.size()
	turn_hud.update_order(_visible_attack_order(), empty_text, emergence_count, goblin_phase.quake_warning.size())
	queue_redraw()

func _available_right_edge(window_margin: float, at_top := false) -> float:
	var right := hud_canvas.size.x - window_margin
	for control in blocking_controls:
		if not is_instance_valid(control) or not control.is_visible_in_tree() or turn_hud.is_ancestor_of(control): continue
		var rect := hud_canvas.get_global_transform().affine_inverse() * control.get_global_rect()
		var covers_edge := rect.position.y < 16 + turn_hud.round_panel.size.y if at_top else rect.size.y >= hud_canvas.size.y * .5
		if rect.end.x >= hud_canvas.size.x-24 and covers_edge:
			right = minf(right,rect.position.x-8)
	return right

func begin_attack() -> void:
	if editor_only: return
	if not selected or not is_instance_valid(actor):
		return
	if combat.busy or is_deploying() or goblin_phase.phase == "round_complete": return
	roster.pull_legacy()
	if not combat.can_attack(actor):
		cancel_attack()
		return
	targeting = true
	move_ghost.hide()
	refresh_attack_range()
	move_overlay.hide()
	attack_overlay.show()
	hint.text = "紫色格可选 · 指向格子查看红色四角框 · 右键取消"
	queue_redraw()

func cancel_attack() -> void:
	targeting = false
	attack_overlay.hide()
	push_overlay.clear()
	aimed_cell = Vector2i(-1,-1)
	over_enemy = false
	if roster != null:
		for unit: Node2D in roster.records: unit.flashing = false
	aimed_unit = null
	lock_clock = 0.0
	var reason := _refresh_attack_button()
	hint.text = ATTACK_BLOCK_HINTS.get(reason, "角色已选中 · 点击攻击开始瞄准") if selected else "点击角色选择"
	queue_redraw()

func _refresh_attack_button() -> StringName:
	if not editor_only and is_instance_valid(actor):
		command_skin.select(actor.character_id, self)
	var reason: StringName = combat.attack_block_reason(actor)
	attack_button.disabled = not selected or reason != &""
	attack_button.set_gray(attack_button.disabled or targeting)
	heal_button.disabled = not selected or combat.heal_block_reason(actor) != &""
	heal_button.set_gray(heal_button.disabled)
	cancel_button.set_gray(combat.has_acted_this_round(actor))
	var equipped := _has_pull_skill()
	if equipped and not action_balls.has(skill_button):
		action_balls.insert(action_balls.find(cancel_button), skill_button)
	elif not equipped and action_balls.has(skill_button):
		if _held_command == skill_button: _held_command = null
		action_balls.erase(skill_button)
		skill_button.hide()
		if info_panel.content_key == "skill": info_panel.hide()
	match reason:
		&"": attack_button.accessibility_name = "瞄准" if targeting else "攻击"
		&"spent": attack_button.accessibility_name = "已用"
		_: attack_button.accessibility_name = "禁攻"
	return reason

func _world_point(point: Vector2) -> Vector2:
	var factor: float = host.display.size.x / float(host.view.size.x)
	return host.view.canvas_transform.affine_inverse() * ((point-host.display.position)/factor)

func _screen_point(point: Vector2) -> Vector2:
	var factor: float = host.display.size.x / float(host.view.size.x)
	return host.display.position + (host.view.canvas_transform*point)*factor

func _over_board(point: Vector2) -> bool:
	var gpoint := get_global_transform() * point
	if not Rect2(Vector2.ZERO, size).has_point(point): return false
	if is_instance_valid(unit_tooltip) and unit_tooltip.contains_pointer(gpoint): return false
	for control in blocking_controls:
		if is_instance_valid(control) and control.is_visible_in_tree() and control.get_global_rect().has_point(gpoint): return false
	if panel.is_visible_in_tree() and panel.get_global_rect().has_point(gpoint):
		for control in end_turn_button.get_parent().get_children():
			if control is BaseButton and control.is_visible_in_tree() and control.get_global_rect().has_point(gpoint): return false
	return true

func _unit_head_position(unit: Node2D) -> Vector2:
	return unit.get_ui_head_position() if is_instance_valid(unit) else Vector2.ZERO

func _unit_foot_position(unit: Node2D) -> Vector2:
	return unit.visual_root.global_position if unit is ElfStaffUnit else unit.global_position

func _update_selection_tile() -> void:
	var unit := observed_enemy if is_instance_valid(observed_enemy) else actor
	selection_tile.visible = is_instance_valid(unit) and unit.selected and unit.is_visible_in_tree()
	if selection_tile.visible:
		# 移动先提交终点，蓝格只在脚底实际跨过格边时换格。
		var world := selection_tile.get_parent() as Node2D
		var cell := Board.from_world(world.to_local(_unit_foot_position(unit)))
		selection_tile.position = Board.to_world(cell)

func _process(delta: float) -> void:
	if editor_only:
		update_status_icons()
		return
	if goblin_phase.is_finished(): return
	if goblin_phase.phase == "telegraph" and not input_suspended:
		enemy_ribbon_clock = fmod(enemy_ribbon_clock + delta, RIBBON_LOOP_SECONDS)
	_update_end_turn_button()
	var point := get_local_mouse_position()
	update_status_icons()
	if is_deploying():
		update_info_panel(point)
		_update_unit_tooltip(delta,point)
		queue_redraw()
		return
	if selected:
		_refresh_attack_button()
		if targeting and attack_button.disabled: cancel_attack()
	refresh_enemy_movement_range()
	_update_selection_tile()
	if not is_instance_valid(actor) or input_suspended:
		update_info_panel(point)
		_update_unit_tooltip(delta,point)
		queue_redraw()
		return
	pop_time = minf(pop_time + delta * 5.0, 1.0)
	var show_actions: bool = selected and not targeting and not combat.busy and not combat.has_acted_this_round(actor) and roster.records[actor].health > 0
	if show_actions: _release_rise_left = 0.0
	if _release_rise_left > 0.0:
		_release_rise_left = maxf(0.0, _release_rise_left - delta)
	else:
		action_visibility = move_toward(action_visibility, 1.0 if show_actions else 0.0, delta / (0.20 if show_actions else ACTION_HIDE_SECONDS))
	_layout_action_balls()
	_update_command_feedback(_ball_at(point) if unit_hover_mouse_inside else -1)
	update_info_panel(point)
	_update_unit_tooltip(delta, point)
	move_overlay.visible = selected and not targeting and moves_left > 0 and not _movement_locked_after_attack()
	move_overlay.hovered = Board.from_world(_world_point(point)) if _ball_at(point) < 0 else Vector2i(-1,-1)
	update_move_preview(point)
	if targeting: refresh_attack_range()
	var can_aim := targeting and _over_board(point) and _ball_at(point) < 0
	aimed_cell = _attack_cell_at(point)
	aimed_unit = roster.unit_at(aimed_cell)
	var hits_enemy: bool = can_aim and aimed_unit != null and aimed_unit != actor
	var valid_aim := can_aim and aimed_cell in attack_cells
	var was_over := over_enemy
	over_enemy = valid_aim and hits_enemy
	attack_overlay.visible = targeting
	attack_overlay.hovered = aimed_cell
	attack_overlay.show_corners = valid_aim
	attack_overlay.queue_redraw()
	update_push_preview(aimed_cell, valid_aim)
	lock_clock = fmod(lock_clock+delta,RIBBON_LOOP_SECONDS) if over_enemy and was_over else 0.0
	for unit: Node2D in roster.records: unit.flashing = over_enemy and unit == aimed_unit
	queue_redraw()

# 使用展开尺寸约束整组，收起动画不改变停靠位置；手动命中读取最终位置。
func _layout_action_balls() -> void:
	if not is_instance_valid(actor): return
	# 行走和推动会提前提交逻辑终点，菜单跟随当帧的脚底。
	var arc_origin := _screen_point(_unit_foot_position(actor))
	var hud_scale := hud_canvas.scale.x
	var diameter := attack_button.size.x
	var ball_scale := _command_diameter / diameter
	var cell_step := _screen_point(Board.to_world(Vector2.RIGHT)) - _screen_point(Board.to_world(Vector2.ZERO))
	var side_clearance := (absf(cell_step.x) + 2.0 * hud_scale) / ball_scale + diameter * 0.5
	var pop := smoothstep(0.0, 1.0, pop_time)
	var shrink := smoothstep(0.0, 1.0, action_visibility)
	action_arc.set_layout(action_balls.size(), side_clearance)
	var arc_scale := ball_scale * pop
	var bounds := Rect2(arc_origin + action_arc.bounds.position * arc_scale, action_arc.bounds.size * arc_scale)
	for i in range(action_balls.size()):
		var center := arc_origin + action_arc.slots[i] * arc_scale
		var extent := action_balls[i].size * ball_scale
		bounds = bounds.merge(Rect2(center - extent * 0.5, extent))
	var safe := Rect2(Vector2(8,8), (size-Vector2(16,16)).max(Vector2.ONE))
	if panel.is_visible_in_tree():
		safe.end.y = minf(safe.end.y, panel.position.y * hud_scale - 8)
	safe.end.x = _available_right_edge(8.0 / hud_scale) * hud_scale
	safe = _action_room_beside_dossiers(bounds, safe)
	var correction := Vector2(
		clampf(bounds.position.x, safe.position.x, maxf(safe.position.x,safe.end.x-bounds.size.x)),
		clampf(bounds.position.y, safe.position.y, maxf(safe.position.y,safe.end.y-bounds.size.y))
	) - bounds.position
	var corrected := Rect2(bounds.position + correction, bounds.size)
	for chart in [turn_hud.round_panel, turn_hud.order_panel, turn_hud.mission_panel, turn_hud.order_popup]:
		if not chart.is_visible_in_tree(): continue
		var chart_bounds: Rect2 = get_global_transform().affine_inverse() * chart.get_global_rect()
		if corrected.intersects(chart_bounds):
			corrected.position.y = minf(chart_bounds.end.y + 8, safe.end.y - corrected.size.y)
	correction = corrected.position - bounds.position
	action_arc.position = arc_origin + correction
	action_arc.scale = Vector2.ONE * arc_scale
	action_arc.modulate.a = pop_time * shrink
	var show_balls := action_visibility > 0.001
	action_arc.visible = show_balls and arc_scale > 0.001
	for i in range(action_balls.size()):
		var ball := action_balls[i]
		ball.visible = show_balls
		ball.scale = Vector2.ONE * ball_scale * maxf(shrink, 0.001)
		ball.position = action_arc.position + action_arc.slots[i] * arc_scale - ball.size * ball.scale * 0.5
		ball.modulate.a = pop_time

func update_move_preview(point: Vector2) -> void:
	if not is_instance_valid(actor):
		move_ghost.hide()
		return
	var cell := Board.from_world(_world_point(point))
	move_ghost.visible = selected and not targeting and _over_board(point) and _ball_at(point) < 0 and not _movement_locked_after_attack() and reachable.has(cell)
	if move_ghost.visible:
		var facing: Vector2i = cell - move_parents.get(cell, source_cell)
		Ghost.place(move_ghost, actor, cell, facing)

func update_push_preview(cell: Vector2i, valid: bool) -> void:
	if combat.busy: return
	if not targeting or not valid or cell not in attack_cells:
		push_overlay.clear()
		return
	var pull := bool(_active_weapon_modifiers().get("pull_instead_of_push", false))
	var directions := WeaponTargeting.push_directions(weapon_id, source_cell, cell, pull)
	var prediction := PushPrediction.predict_effects(directions, host.view.get_child(0).state, roster.occupied(), roster.fixed_cells())
	# 法杖悬停展示整个十字效果范围；落点虚影和碰撞仍只属于实际受推单位。
	push_overlay.update_preview(prediction, directions if weapon_id == "weapon_staff" else {})

func _attack_cell_at(point: Vector2) -> Vector2i:
	var world_point := _world_point(point)
	# 先确定鼠标真正命中的可见对象，再判断射程；不能跳过非法单位去打背后的格子。
	var picked: Node2D = roster.pick(world_point)
	var target := Board.from_world(picked.position) if picked != null else Vector2i(-1,-1)
	var front_y: float = picked.visual_root.global_position.y if picked != null else -INF
	# 采集器属于地形，但其高出格子的可见部分仍应命中同一地块。
	for cell in host.view.get_child(0).collectors:
		var collector: Node2D = host.view.get_child(0).collectors[cell]
		if collector.is_visible_in_tree() and collector.global_position.y >= front_y and collector.sprite.is_pixel_opaque(collector.sprite.to_local(world_point)):
			target = cell
			front_y = collector.global_position.y
	if target != Vector2i(-1,-1): return target
	return Board.from_world(world_point)

func _input(event: InputEvent) -> void:
	if turn_hud and turn_hud.settings_overlay.is_visible_in_tree(): return
	if turn_hud and is_instance_valid(turn_hud.chest_reveal):
		if event.is_action_pressed(&"ui_cancel"):
			get_viewport().set_input_as_handled()
			turn_hud.chest_reveal.advance()
		return
	if not editor_only and turn_hud and event.is_action_pressed(&"ui_cancel"):
		_held_command = null
		_update_command_feedback(-1)
		turn_hud.open_settings()
		get_viewport().set_input_as_handled()
		return
	if goblin_phase != null and goblin_phase.is_finished(): return
	if event is InputEventMouse:
		# 编辑器嵌入视口收到自己的鼠标事件时，宿主窗口的 mouse_entered 未必触发。
		unit_hover_mouse_inside = get_viewport().get_visible_rect().has_point(event.position)
	if _held_command != null and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		var original := _held_command
		_held_command = null
		var point: Vector2 = get_global_transform().affine_inverse() * event.position
		var index := _ball_at(point)
		if not event.canceled and index >= 0 and action_balls[index] == original:
			_close_unit_dossier()
			_activate_command(original)
			if not selected or targeting or combat.has_acted_this_round(actor):
				_release_rise_left = ActionBall.RELEASE_RISE_SECONDS
		_update_command_feedback(_ball_at(point))
		get_viewport().set_input_as_handled()
		return
	if turn_hud and turn_hud.settings_button.is_visible_in_tree():
		if event is InputEventMouseButton and turn_hud.settings_button.get_global_rect().has_point(event.position): return
		if event.is_action(&"ui_accept") and turn_hud.settings_button.has_focus(): return
	if not editor_only and event is InputEventMouseButton and is_instance_valid(unit_tooltip):
		if unit_tooltip.contains_pointer(event.position):
			return
		var local_point: Vector2 = get_global_transform().affine_inverse() * event.position
		if event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT] and _over_board(local_point) and _ball_at(local_point) < 0:
			_close_unit_dossier()
	if (combat != null and combat.busy) or (goblin_phase != null and (goblin_phase.busy or goblin_phase.advancing)):
		if not end_turn_button.disabled:
			if event is InputEventMouseButton and (end_turn_button.button_pressed or end_turn_button.get_global_rect().has_point(event.position)):
				return # 把完整按压交给按钮，包括拖出按钮后松开取消。
			if end_turn_button.has_focus() and event.is_action(&"ui_accept"): return
		if event is InputEventMouseButton or event is InputEventKey: get_viewport().set_input_as_handled()
		return
	if input_filter.is_valid() and input_filter.call(event): return
	if editor_only: return
	if event is InputEventKey and event.pressed and not event.echo and not event.is_command_or_control_pressed() and not event.alt_pressed and event.keycode == KEY_R:
		_request_restart()
		get_viewport().set_input_as_handled()
		return
	if goblin_phase.phase == "round_complete": return # 底栏按钮仍交给 GUI；棋盘等待下一轮。
	if is_deploying():
		deployment.handle_input(event)
		return
	if event is InputEventMouseMotion:
		var point: Vector2 = get_global_transform().affine_inverse() * event.position
		_update_command_feedback(_ball_at(point))
		_update_unit_tooltip(0.0, point)
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_Z:
		undo_last_action()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton:
		for control in blocking_controls:
			if is_instance_valid(control) and control.is_visible_in_tree() and control.get_global_rect().has_point(event.position): return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var ball_index := _ball_at(get_global_transform().affine_inverse()*event.position)
		if ball_index >= 0:
			if event.pressed:
				_held_command = action_balls[ball_index]
				_update_command_feedback(ball_index)
			get_viewport().set_input_as_handled()
			return # 仅圆内执行操作，圆外交给地面。
	if not event is InputEventMouseButton or not event.pressed:
		return
	if event.button_index == MOUSE_BUTTON_RIGHT:
		_held_command = null
		cancel_attack()
		_clear_enemy_range()
		get_viewport().set_input_as_handled()
	elif event.button_index == MOUSE_BUTTON_LEFT and _over_board(get_global_transform().affine_inverse()*event.position):
		var point := _world_point(get_global_transform().affine_inverse()*event.position)
		var picked: Node2D = roster.pick(point)
		if picked == null: picked = roster.unit_at(Board.from_world(point))
		var already_acted: bool = combat.has_acted_this_round(picked)
		if not targeting and picked != null and roster.records[picked].kind == "goblin":
			if selected: deselect_actor()
			show_enemy_movement_range(picked)
			get_viewport().set_input_as_handled()
		elif (not targeting and picked != null and roster.records[picked].kind == "player"
				and (picked != actor or not selected or already_acted)):
			_clear_enemy_range()
			if picked != actor: roster.activate(picked)
			active_unit_changed.emit(picked)
			pop_time = 0.0 if not selected else pop_time
			selected = true
			refresh_moves()
			actor.selected = true
			cancel_attack()
			hint.text = movement_hint()
			_clear_unit_hover()
			if already_acted:
				action_notice.show_for(roster.records[picked].row, ATTACK_NOTICES[&"spent"])
			get_viewport().set_input_as_handled()
		elif targeting:
			refresh_attack_range()
			var cell := _attack_cell_at(get_global_transform().affine_inverse()*event.position)
			if cell in attack_cells:
				if not combat.start(actor,cell): return
				last_attack_cell = cell
				hint.text = movement_hint()
			else:
				deselect_actor()
			get_viewport().set_input_as_handled()

		elif selected and not targeting and is_instance_valid(actor):
			var cell := Board.from_world(point)
			var chest_cell: Vector2i = host.view.get_child(0).chest_at(point)
			if picked == null and Board.inside(chest_cell): cell = chest_cell
			if not _movement_locked_after_attack() and moves_left > 0 and reachable.has(cell):
				var path := _build_cell_path(source_cell, cell)
				turn_history.record_move(self, actor)
				action_history.append({"cell":source_cell,"moves_left":moves_left})
				moves_left -= 1
				roster.records[actor].moves_left = moves_left
				source_cell = cell
				actor.position = Board.to_world(Vector2(cell))
				if actor.has_method("walk_along_cells"):
					actor.call("walk_along_cells", path)
				refresh_moves()
				unit_state_changed.emit()
				hint.text = movement_hint()
				get_viewport().set_input_as_handled()

			else:
				deselect_actor()
				get_viewport().set_input_as_handled()
		elif is_instance_valid(observed_enemy):
			_clear_enemy_range()
			get_viewport().set_input_as_handled()

func _update_command_feedback(index: int) -> void:
	var pointed: ActionBall = action_balls[index] if index >= 0 else null
	for ball in action_balls:
		var state := ActionBall.Feedback.REST
		if _held_command != null:
			if ball == _held_command and ball == pointed: state = ActionBall.Feedback.HELD
		elif (pointed == null or pointed == ball) and ball.has_focus() and get_window().has_focus() and ball.is_visible_in_tree() and selected and not targeting and not ball.disabled:
			state = ActionBall.Feedback.HELD if ball.button_pressed else ActionBall.Feedback.HOVER
		elif ball == pointed:
			state = ActionBall.Feedback.HOVER
		ball.set_feedback(state)

func _activate_command(ball: ActionBall) -> void:
	if ball == skill_button: begin_skill()
	elif ball == heal_button: begin_heal()
	elif ball.disabled:
		var reason: StringName = combat.attack_block_reason(actor)
		if ATTACK_NOTICES.has(reason):
			action_notice.show_for(roster.records[actor].row, ATTACK_NOTICES[reason])
	else: ball.pressed.emit()

func begin_heal() -> void:
	if editor_only or not selected or targeting or not roster.records.has(actor): return
	var healed: int = combat.heal_self(actor)
	var row: Node2D = roster.records[actor].row
	if healed == 0:
		var reason: StringName = combat.heal_block_reason(actor)
		if HEAL_NOTICES.has(reason): action_notice.show_for(row, HEAL_NOTICES[reason])
		return
	_refresh_attack_button()
	info_panel.hide()
	hint.text = movement_hint() if moves_left == 0 else "已治疗 · 可选择绿色格移动"
	action_notice.show_for(row, "生命 +%d" % healed)

func begin_skill() -> void:
	if selected and not targeting and not combat.busy and not is_deploying() and _has_pull_skill():
		action_notice.show_for(roster.records[actor].row, PULL_UNAVAILABLE)

func _has_pull_skill() -> bool:
	var modifiers := _active_weapon_modifiers()
	return modifiers.get("weapon_id", weapon_id) == weapon_id and bool(modifiers.get("slime_pull_skill", false))

func current_attack_power() -> int:
	return roster.records[actor].attack_power if roster != null and roster.records.has(actor) else (2 if weapon_id == "weapon_sword" else 1)

func _active_weapon_modifiers() -> Dictionary:
	if roster == null or not roster.records.has(actor): return {}
	return roster.records[actor].get("forge_modifiers", {})

func attack_description() -> String:
	var modifiers := _active_weapon_modifiers()
	var pull := bool(modifiers.get("pull_instead_of_push", false))
	var direction := "逆攻击方向拉动" if pull else "沿攻击方向推动"
	var reach := "上下左右相邻 1 格。"
	var effect: String
	match weapon_id:
		"weapon_sword":
			effect = "命中目标格，%s单位 1 格。" % direction
		"weapon_bow":
			reach = "上下左右直线，遇首个单位、石地、石头或采集器停止。"
			effect = "%s命中单位 1 格。" % direction
		"weapon_staff":
			reach = "同一行或同一列，从第 2 格到棋盘边缘，可越过单位与障碍。"
			var radial := "向落点拉近" if pull else "向外推"
			effect = "相邻四格单位各%s 1 格。目标草地点燃。" % radial
		"weapon_hammer":
			effect = "命中前方横排三格，%s单位 1 格。" % direction
		_: return ""
	var damage := ("目标格 " if weapon_id == "weapon_staff" else "") + ForgeCatalog.attack_text(current_attack_power(), modifiers) + "。"
	var full_health_bonus := int(modifiers.get("sharp_full_hp_bonus", 0))
	if full_health_bonus > 0:
		damage += "攻击满生命值单位时，直接伤害 +%d。" % full_health_bonus
	if modifiers.get("safe_collector", false):
		effect += "本武器攻击不伤害水晶采集器。"
	return "选择范围：%s\n伤害：%s\n效果：%s" % [reach, damage, effect]

func _toggle_unit_dossier() -> void:
	if not is_instance_valid(_pinned_unit()): return
	if unit_tooltip.expanded:
		_close_unit_dossier()
		return
	unit_tooltip.set_expanded(true)
	terrain_panel.hide()
	update_info_panel(get_local_mouse_position())
	_place_dossiers()

func _close_unit_dossier() -> void:
	if not unit_tooltip.expanded: return
	unit_tooltip.set_expanded(false)
	unit_tooltip.portrait_button.release_focus()
	info_panel.hide()
	_place_dossiers()

func update_info_panel(point: Vector2) -> void:
	var inspected := _pinned_unit()
	if not unit_tooltip.expanded or not is_instance_valid(inspected):
		info_panel.hide()
		return
	var index := _ball_at(point)
	var ball: ActionBall = action_balls[index] if index >= 0 else null
	if ball == heal_button:
		var detail := "为自己恢复 %d 点生命，最多回到满血。占用本回合的攻击机会，保留剩余移动。" % Combat.SELF_HEAL_HP
		var reason: StringName = combat.heal_block_reason(actor)
		if HEAL_NOTICES.has(reason): detail = HEAL_NOTICES[reason] + "。\n" + detail
		info_panel.show_info("heal", "治疗", detail)
	elif ball == skill_button:
		var rune := ForgeCatalog.get_rune("rune_xi")
		var detail: String = rune.upgraded_desc if _active_weapon_modifiers().get("slime_damage", false) else rune.base_desc
		info_panel.show_info("skill", rune.name, detail + "\n" + PULL_UNAVAILABLE + "。")
	elif ball == attack_button and ATTACK_BLOCK_HINTS.has(combat.attack_block_reason(inspected)):
		info_panel.show_info("blocked", "无法攻击", ATTACK_BLOCK_HINTS[combat.attack_block_reason(inspected)])
	else:
		_show_attack_demo(inspected)

func _show_attack_demo(unit: Node2D) -> void:
	var data: Dictionary = roster.records[unit]
	var weapon := str(data.weapon)
	var air: bool = unit.airborne
	if data.kind == "goblin":
		weapon = GoblinRules.profile(data).get("animation", "")
		air = unit.character_id == "dragon"
	elif unit == actor:
		weapon = weapon_id
	if weapon.is_empty():
		info_panel.hide()
		return
	var supplied: PackedScene = attack_previews.get(weapon) if data.kind == "player" else null
	var modifiers: Dictionary = data.get("forge_modifiers", {})
	var pull: bool = data.kind == "player" and modifiers.get("pull_instead_of_push", false)
	var path := HoverDescriptions.attack_recording(unit.character_id, weapon, air, pull) if supplied == null else ""
	var condition := ""
	if int(modifiers.get("sharp_full_hp_bonus", 0)) > 0:
		condition = "锋锐对满血单位额外造成 %d 点伤害。" % modifiers.sharp_full_hp_bonus
	info_panel.show_info(weapon, "攻击演示", condition, supplied, path)

func _on_unit_hover_mouse_exit() -> void:
	unit_hover_mouse_inside = false
	_update_command_feedback(-1)
	turn_hud.clear_hover()
	_clear_unit_hover()
	_refresh_collector_health_rows(Vector2.ZERO,false)

func _on_collector_focus_exit() -> void:
	_held_command = null
	_update_command_feedback(-1)
	turn_hud.clear_hover()
	_clear_unit_hover()
	_refresh_collector_health_rows(Vector2.ZERO,false)

func _clear_unit_hover() -> void:
	hover_key = ""
	hovered_unit = null
	unit_hover_time = 0.0
	if not is_instance_valid(unit_tooltip): return
	info_panel.hide()
	terrain_panel.hide()
	_show_unit_dossier(_pinned_unit())
	_place_dossiers()

func _pinned_unit() -> Node2D:
	if editor_only or turn_hud.settings_overlay.visible or turn_hud.result_panel.visible: return null
	if is_deploying(): return deployment.selected_unit
	if is_instance_valid(observed_enemy): return observed_enemy
	if selected: return actor
	if is_instance_valid(_last_inspected) and roster.records.has(_last_inspected): return _last_inspected
	return actor

func _hover_target_at(point: Vector2) -> Dictionary:
	var global_point := get_global_transform() * point
	if unit_tooltip.contains_pointer(global_point):
		return {}
	if is_deploying():
		for unit: Node2D in deployment.buttons:
			if deployment.buttons[unit].get_global_rect().has_point(global_point):
				return {"key":"unit:%s" % unit.get_instance_id(), "kind":"unit", "unit":unit}
	if not _over_board(point) or _ball_at(point) >= 0: return {}
	var world_point := _world_point(point)
	var ground_cell := Board.from_world(world_point)
	var waves = goblin_phase.reinforcements
	if waves != null:
		var marked_cell: Vector2i = waves.marker_cell_at(world_point)
		if Board.inside(marked_cell):
			return {"key":"cell:%d:%d" % [marked_cell.x, marked_cell.y], "kind":"cell", "cell":marked_cell}
	for unit: Node2D in roster.records:
		var row: Node2D = roster.records[unit].row
		if not row.is_visible_in_tree(): continue
		var local_point: Vector2 = row.to_local(global_point)
		var status: String = row.status_at(local_point)
		if not status.is_empty():
			return {"key":"status:%s:%s" % [unit.get_instance_id(), status], "kind":"status",
				"unit":unit, "status":status, "cell":ground_cell}
		if row.health_rect().has_point(local_point):
			return {"key":"cell:%d:%d" % [ground_cell.x, ground_cell.y], "kind":"cell", "cell":ground_cell} if Board.inside(ground_cell) else {}
	var cell := _attack_cell_at(point)
	if not Board.inside(cell): return {}
	var unit: Node2D = roster.pick(world_point)
	if unit == null and (waves == null or not waves.warns_at(cell)): unit = roster.unit_at(cell)
	if is_instance_valid(unit) and unit.anim_state != "emerging" and Board.from_world(unit.position) == cell:
		return {"key":"unit:%s" % unit.get_instance_id(), "kind":"unit", "unit":unit,
			"cell":ground_cell}
	return {"key":"cell:%d:%d" % [cell.x,cell.y], "kind":"cell", "cell":cell}

func _update_unit_tooltip(delta: float, point: Vector2) -> void:
	if not is_instance_valid(unit_tooltip): return
	if not unit_hover_mouse_inside or (get_viewport() is Window and not get_window().has_focus()) or turn_hud.settings_overlay.visible or turn_hud.result_panel.visible:
		_clear_unit_hover()
		return
	var elapsed := delta / Engine.time_scale if Engine.time_scale > 0 else 0.0
	_advance_hover(elapsed, _hover_target_at(point))

func _advance_hover(delta: float, target: Dictionary) -> void:
	var key := str(target.get("key", ""))
	if key != hover_key:
		hover_key = key
		unit_hover_time = 0.0
	unit_hover_time += delta if not key.is_empty() else 0.0
	var unit := _pinned_unit()
	var status_key := ""
	hovered_unit = target.get("unit")
	if is_instance_valid(unit) and hovered_unit == unit and unit_hover_time >= unit_hover_delay:
		status_key = str(target.get("status", ""))
	_show_unit_dossier(unit, status_key)
	if not unit_tooltip.expanded and target.get("kind","") == "cell" and unit_hover_time >= terrain_hover_delay and Board.inside(target.cell):
		terrain_panel.set_explanation(_terrain_explanation(target.cell))
		terrain_panel.inspect_cell(host.view,target.cell,host.view.get_child(0).state)
		terrain_panel.show()
	else:
		terrain_panel.hide()
	_place_dossiers()

func _show_unit_dossier(unit: Node2D, status_key := "") -> void:
	if not is_instance_valid(unit) or not roster.records.has(unit):
		if editor_only or turn_hud.settings_overlay.visible or goblin_phase.is_finished():
			unit_tooltip.hide()
		else:
			unit_tooltip.show_blank()
		return
	_last_inspected = unit
	var data: Dictionary = roster.records[unit]
	var weapon_data := data
	if unit == actor and data.kind == "player" and str(data.weapon) != weapon_id:
		weapon_data = data.merged({"weapon":weapon_id}, true)
	var moves: int = data.moves_left
	if data.kind == "goblin":
		moves = int(goblin_phase.phase in ["ready","deployment","planning"] and not goblin_phase.last_plans.any(func(plan): return plan.unit_id == data.id))
	if data.movement_locked_after_attack or data.health <= 0: moves = 0
	var full_health_target := true
	if targeting and unit == actor:
		var point := get_local_mouse_position()
		var cell := _attack_cell_at(point)
		if _over_board(point) and cell in attack_cells: full_health_target = _full_health_target_at(cell)
	var experience_total: int = combat.current_crest_experience(data) if data.kind == "player" else -1
	unit_tooltip.set_details(data, data.row.statuses, HoverDescriptions.equipment(weapon_data),
		status_key, moves, combat.has_acted_this_round(unit), full_health_target, experience_total)
	unit_tooltip.show()

func _dossier_width() -> int:
	return clampi(roundi(hud_canvas.size.x * 0.30), 196, 320)

func _dossier_compact() -> bool:
	return hud_canvas.size.x < 740 or hud_canvas.size.y < 480

func _visible_dossier_width() -> float:
	var width := 0.0
	for card: UnitTooltip in [unit_tooltip, terrain_panel]:
		if is_instance_valid(card) and card.visible: width = maxf(width, card.position.x + card.size.x)
	return width

func _place_dossiers() -> void:
	if not unit_tooltip.visible and not terrain_panel.visible: return
	var compact := _dossier_compact()
	var gap := (7.0 if compact else 12.0)
	var width := _dossier_width()
	info_panel.set_compact(width < 265)
	for card: UnitTooltip in [unit_tooltip, terrain_panel]:
		if not card.visible: continue
		card.fit_width(width, compact)
		if card == unit_tooltip:
			var margin := card.get_theme_stylebox("panel").get_minimum_size().x
			var text_width := maxf(width, card.get_combined_minimum_size().x) - margin
			info_panel.description.size.x = text_width
		card.reset_size()
		var bottom := hud_canvas.size.y - gap
		var left := gap
		if card == terrain_panel and unit_tooltip.visible: left += unit_tooltip.size.x + gap
		card.position = Vector2(left, bottom - card.size.y).round()
	if is_deploying() and deployment.palette.is_visible_in_tree():
		var dock_x := 24.0
		for card: UnitTooltip in [unit_tooltip, terrain_panel]:
			if card.visible and card.position.y < deployment.palette.position.y + deployment.palette.size.y:
				dock_x = maxf(dock_x, card.position.x + card.size.x + gap)
		deployment.palette.position.x = dock_x
	if unit_tooltip.expanded:
		_expanded_dossier_height = maxf(_expanded_dossier_height, unit_tooltip.size.y)
	else:
		_expanded_dossier_height = 0.0
	_layout_footer()

func _action_room_beside_dossiers(bounds: Rect2, safe: Rect2) -> Rect2:
	if not selected: return safe
	var right := safe.end.x
	for card: UnitTooltip in [unit_tooltip, terrain_panel]:
		if not card.visible: continue
		var height := maxf(card.size.y, _expanded_dossier_height) if card == unit_tooltip else card.size.y
		var top := (card.position.y + card.size.y - height - 4.0) * hud_canvas.scale.y
		if bounds.end.y > top:
			safe.position.x = maxf(safe.position.x, (card.position.x + card.size.x + 4.0) * hud_canvas.scale.x)
	safe.end.x = maxf(safe.position.x + bounds.size.x, right)
	return safe

func set_weapon(value: String) -> void:
	if value not in WeaponTargeting.IDS: return
	weapon_id = value
	lock_clock = 0.0
	hint.text = "当前武器：" + WeaponTargeting.NAMES[WeaponTargeting.IDS.find(value)]

func refresh_attack_range() -> void:
	var occupied: Array[Vector2i] = []
	if roster != null:
		for cell: Vector2i in roster.occupied(): occupied.append(cell)
	attack_cells.clear()
	if _refresh_attack_button() == &"" and is_instance_valid(actor): attack_cells = WeaponTargeting.selection_cells(weapon_id,source_cell,host.view.get_child(0).state,occupied)
	attack_overlay.cells = attack_cells
	attack_overlay.queue_redraw()

func displayed_statuses(unit: Node2D, explicit: Array[String]) -> Array[String]:
	var values: Array[String] = explicit.duplicate()
	var state = host.view.get_child(0).state
	var data: Dictionary = state.get_cell(Board.from_world(unit.position))
	if data.get("surface", "plain") == "water": values.append("wet")
	if data.get("sand_dust", false): values.append("dust")
	if data.get("burning", false): values.append("burning")
	return values

func update_status_icons() -> void:
	if roster == null: return
	roster.pull_legacy()
	_update_collector_health_rows()
	var finished: bool = goblin_phase.is_finished()
	for unit: Node2D in roster.records:
		var data: Dictionary = roster.records[unit]
		var row: Node2D = data.row
		row.visible = not finished and unit.is_visible_in_tree() and unit.anim_state != "emerging" \
			and (host.transfer_fx == null or not host.transfer_fx.is_playing(unit))
		_place_status_row(row, _unit_head_position(unit))
		var statuses: Array[String] = []
		statuses.assign(data.statuses)
		row.set_statuses(displayed_statuses(unit,statuses))
		row.set_health(data.health,data.max_health)

func _place_status_row(row: Node2D, head: Vector2) -> void:
	row.position = _screen_point(head + Vector2(0,-11))
	row.scale = Vector2.ONE * (host.display.size.x / float(host.view.size.x))

func _layout_status_rows() -> void:
	# 引导暂停期间的窗口缩放只重排现有 HUD，不推进状态、动画或悬停判断。
	if roster == null: return
	for unit: Node2D in roster.records:
		_place_status_row(roster.records[unit].row, _unit_head_position(unit))
	var world = host.view.get_child(0)
	for cell: Vector2i in collector_health_rows:
		var collector: Node2D = world.collectors.get(cell)
		if is_instance_valid(collector):
			_place_status_row(collector_health_rows[cell], collector.get_ui_head_position())

func _update_collector_health_rows() -> void:
	_refresh_collector_health_rows(get_local_mouse_position(),unit_hover_mouse_inside and get_window().has_focus())

# 输入坐标与窗口状态由调用方提供；运行与测试共用显示条件，不读取上一帧瞄准结果。
func _refresh_collector_health_rows(point: Vector2, pointer_available: bool) -> void:
	var world = host.view.get_child(0)
	var cells: Array[Vector2i] = world.state.flag_cells("collector")
	for cell in collector_health_rows.keys():
		if cell not in cells:
			collector_health_rows[cell].queue_free()
			collector_health_rows.erase(cell)
	var finished: bool = goblin_phase.is_finished()
	for cell in cells:
		if not collector_health_rows.has(cell):
			var row := StatusRow.new()
			row.hide()
			add_child(row)
			collector_health_rows[cell] = row
		var row: Node2D = collector_health_rows[cell]
		var collector: Node2D = world.collectors.get(cell)
		if finished or not is_instance_valid(collector) or not collector.is_visible_in_tree() \
			or (host.transfer_fx != null and host.transfer_fx.is_playing(collector)):
			row.hide()
			continue
		_place_status_row(row, collector.get_ui_head_position())
		row.set_health(world.state.terrain_health(cell),1)
		var over_board := pointer_available and _over_board(point) and _ball_at(point) < 0
		var hovered := false
		if over_board:
			# 按真实图集当前帧的不透明像素命中，包括伸出所在格的上半部。
			hovered = collector.sprite.is_pixel_opaque(collector.sprite.to_local(_world_point(point)))
		var aimed: bool = over_board and not input_suspended and targeting and is_instance_valid(actor) and cell in attack_cells and _attack_cell_at(point) == cell
		var threatened: bool = world.attack_intent.is_visible_in_tree() and (cell in world.attack_intent.runtime_cells if world.attack_intent.use_runtime_cells else world.state.get_cell(cell).get("threatened",false))
		row.visible = hovered or aimed or threatened

func _ball_at(point: Vector2) -> int:
	if not selected or targeting or input_suspended or is_deploying() or combat.busy or goblin_phase.busy or goblin_phase.advancing or goblin_phase.is_finished():
		return -1
	if not roster.records.has(actor) or combat.has_acted_this_round(actor) or roster.records[actor].health <= 0:
		return -1
	for i in range(action_balls.size()):
		var ball := action_balls[i]
		if ball.visible and ((point-ball.position)/ball.scale-ball.size*.5).length() <= ball.size.x*.5:
			return i
	return -1

func deselect_actor(animate_commands := false) -> void:
	_held_command = null
	selected = false
	cancel_attack()
	_clear_enemy_range()
	if not animate_commands:
		_release_rise_left = 0.0
		action_visibility = 0.0
		action_arc.hide()
		for ball in action_balls: ball.hide()
	if is_instance_valid(actor): actor.selected = false
	selection_tile.hide()
	move_overlay.hide()
	move_ghost.hide()
	info_panel.hide()
	hint.text = "点击角色选择 · Z 撤回上一步行动"

func _clear_enemy_range() -> void:
	if is_instance_valid(observed_enemy):
		observed_enemy.selected = false
		selection_tile.hide()
	observed_enemy = null
	if is_instance_valid(enemy_move_overlay): enemy_move_overlay.hide()

func show_enemy_movement_range(unit: Node2D) -> void:
	_clear_enemy_range()
	if not roster.records.has(unit) or roster.records[unit].health <= 0: return
	observed_enemy = unit
	unit.selected = true
	refresh_enemy_movement_range()

func refresh_enemy_movement_range() -> void:
	if not is_instance_valid(observed_enemy) or not roster.records.has(observed_enemy):
		_clear_enemy_range()
		return
	var data: Dictionary = roster.records[observed_enemy]
	if data.health <= 0 or input_suspended or goblin_phase.busy:
		_clear_enemy_range()
		return
	var origin := Board.from_world(observed_enemy.position)
	var occupied: Dictionary = roster.occupied()
	var paths := preload("res://battle/ai/goblin_planner.gd").reachable(origin,data,host.view.get_child(0).state,occupied)
	enemy_move_overlay.cells = []
	for cell in paths:
		if cell != origin and not occupied.has(cell): enemy_move_overlay.cells.append(cell)
	enemy_move_overlay.hovered = Vector2i(-1,-1)
	enemy_move_overlay.show()
	enemy_move_overlay.queue_redraw()

func _movement_locked_after_attack() -> bool:
	return roster != null and roster.records.has(actor) and roster.records[actor].movement_locked_after_attack

func movement_hint() -> String:
	var movement := "移动力 %d · 剩余移动次数 %d · Z 撤回上一步行动" % [movement_power,moves_left]
	if _movement_locked_after_attack(): movement = "本回合不能再移动"
	var reason: String = ATTACK_BLOCK_HINTS.get(combat.attack_block_reason(actor), "")
	return movement if reason.is_empty() else movement + " · " + reason

func move_actor_to_cell(cell: Vector2i) -> void:
	if editor_only: return
	if not is_instance_valid(actor) or not Board.inside(cell):
		return
	var prev := source_cell
	source_cell = cell
	actor.position = Board.to_world(Vector2(cell))
	if actor.has_method("set_facing_dir") and cell != prev:
		actor.call("set_facing_dir", cell - prev)
	if actor.has_method("snap_to_cell"):
		actor.call("snap_to_cell")
	refresh_moves()
	unit_state_changed.emit()


func _build_cell_path(from_cell: Vector2i, to_cell: Vector2i) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	var cur := to_cell
	while cur != from_cell:
		if not move_parents.has(cur): return []
		path.append(cur)
		cur = move_parents[cur]
	path.append(from_cell)
	path.reverse()
	return path


func _terrain_explanation(cell: Vector2i) -> Dictionary:
	if cell in goblin_phase.quake_warning:
		return {"title":"地震预警", "body":"本轮敌方出手前塌陷。陆地单位会坠落，空中单位可安全停留。"}
	var waves = goblin_phase.reinforcements
	if waves != null and waves.warns_at(cell):
		var template: String = waves.pending[cell]
		var enemy_name: String = "地精" if template == "goblin_raider" else UnitRoster.defaults(template).name
		var blocked: bool = roster.unit_at(cell) != null or not waves.state.terrain_kind(cell).is_empty()
		var body := "洞口已被堵住，%s暂时无法钻出。" if blocked else "这里下一回合会钻出%s。"
		return {"title":"出怪点", "body":body % enemy_name}
	var details := HoverDescriptions.terrain(host.view.get_child(0).state.get_cell(cell))
	var mission: Resource = host.level.mission
	if mission != null and cell == mission.defended_cell and "protect_cell" in mission.bonus_goals and not details.is_empty():
		details.body += "\n本关附加目标：" + mission.goal_text("protect_cell") + "。"
	return details

func _can_restore_cell(cell: Vector2i) -> bool:
	var occupant: Node2D = roster.unit_at(cell)
	if occupant != null and occupant != actor: return false
	return host.view.get_child(0).state.terrain_allows_entry(cell, true, actor_unit_type == "空中")

func reset_actions() -> void:
	if not is_instance_valid(actor): return
	if not _can_restore_cell(initial_source_cell):
		hint.text = "初始格已被单位或地形阻挡，无法重置位置"
		return
	turn_history.steps.clear()
	roster.records[actor].movement_locked_after_attack = false
	roster.records[actor].last_attack_round = -1
	actor_statuses.clear()
	cancel_attack()
	source_cell = initial_source_cell
	actor.position = Board.to_world(Vector2(source_cell))
	if actor.has_method("snap_to_cell"):
		actor.call("snap_to_cell")
	moves_left = 1
	action_history.clear()
	refresh_moves()
	unit_state_changed.emit()
	hint.text = "已重置 · " + movement_hint()

func _undo_block_reason() -> String:
	if editor_only or input_suspended or is_deploying() or combat.busy or goblin_phase.busy or goblin_phase.advancing or goblin_phase.phase not in ["ready", "telegraph"]:
		return "当前阶段无法撤回行动"
	return turn_history.block_reason(self)

func can_undo_last_action() -> bool:
	return _undo_block_reason().is_empty()

func undo_last_action() -> void:
	var reason := _undo_block_reason()
	if not reason.is_empty():
		hint.text = reason
		return
	var kind := turn_history.undo(self)
	hint.text = "已撤回" + kind

func refresh_moves() -> void:
	reachable.clear()
	move_parents.clear()
	move_overlay.cells = []
	move_overlay.queue_redraw()
	if moves_left <= 0 or not is_instance_valid(actor) or _movement_locked_after_attack():
		return
	if roster.records[actor].health <= 0: return
	var occupied: Dictionary = roster.occupied() if roster != null else {}
	occupied.erase(source_cell)
	var distances := {source_cell: 0}
	var frontier: Array[Vector2i] = [source_cell]
	var state = host.view.get_child(0).state
	while not frontier.is_empty():
		var cell: Vector2i = frontier.pop_front()
		if distances[cell] >= movement_power:
			continue
		for step in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var next: Vector2i = cell + step
			if distances.has(next) or not state.terrain_allows_entry(next, true, actor_unit_type == "空中"):
				continue
			var occupant: Node2D = occupied.get(next)
			if occupant != null and roster.records[occupant].kind != "player":
				continue
			distances[next] = distances[cell] + 1
			move_parents[next] = cell
			frontier.append(next)
			# 队友格计入步数和行走路径，绿色范围只显示可停留的空格。
			if occupant == null:
				reachable[next] = distances[next]
	move_overlay.cells = reachable.keys()
	move_overlay.queue_redraw()

func _exit_tree() -> void:
	if roster != null:
		for unit: Node2D in roster.records:
			if is_instance_valid(unit): unit.queue_free()
	if is_instance_valid(push_overlay): push_overlay.queue_free()
	if is_instance_valid(selection_tile): selection_tile.queue_free()
	if is_instance_valid(move_ghost): move_ghost.queue_free()
	if is_instance_valid(actor):
		actor.queue_free()
	if is_instance_valid(enemy):
		enemy.queue_free()

func ribbon_span() -> Vector3:
	return _locked_ribbon_span(lock_clock) if over_enemy else Vector3(0,1,1)

## 双方共用锁定动画。箭尾固定在出手者，尖端沿箭身推进。
static func _locked_ribbon_span(clock: float) -> Vector3:
	if clock < RIBBON_FADE_START:
		return Vector3(0,1,1)
	if clock < RIBBON_FADE_END:
		return Vector3(0,1,1.-smoothstep(RIBBON_FADE_START,RIBBON_FADE_END,clock))
	if clock < RIBBON_GROW_START:
		return Vector3(0,0,0)
	if clock < RIBBON_GROW_START + RIBBON_GROW_SECONDS:
		return Vector3(0,smoothstep(RIBBON_GROW_START,RIBBON_GROW_START + RIBBON_GROW_SECONDS,clock),1)
	# 完整箭头停留，跨周期继续停留后整体渐隐，不跳回短截。
	return Vector3(0,1,1)

func _curve(start: Vector2, control: Vector2, end: Vector2, t: float) -> Vector2:
	return (1.-t)*(1.-t)*start+2.*(1.-t)*t*control+t*t*end

func _attack_curve_points(point: Vector2) -> PackedVector2Array:
	if not targeting or input_suspended or not is_instance_valid(actor) or not unit_hover_mouse_inside or not _over_board(point) or _ball_at(point) >= 0:
		return PackedVector2Array()
	var cell := _attack_cell_at(point)
	var in_range := cell in attack_cells
	if weapon_id == "weapon_staff" and not in_range:
		return PackedVector2Array()
	return _ribbon_points(actor, cell if in_range else Vector2i(-1,-1), weapon_id == "weapon_bow", point)

func _ribbon_points(unit: Node2D, cell: Vector2i, straight: bool, cursor := Vector2.ZERO) -> PackedVector2Array:
	# 弓箭两端取相同的离地高度，近身和向后射击也与棋盘行列平行。
	var tail: Vector2
	if straight:
		tail = unit.visual_root.global_position + RIBBON_HIT_OFFSET
	else:
		tail = _unit_head_position(unit) + Vector2(0,12)
	var start := _screen_point(tail)
	var end := cursor
	if Board.inside(cell):
		var hit := Board.to_world(Vector2(cell))
		if straight:
			hit += RIBBON_HIT_OFFSET
		else:
			var target: Node2D = roster.unit_at(cell)
			if target != null and target != unit: hit = target.position + RIBBON_HIT_OFFSET
		end = _screen_point(hit)
	var distance := start.distance_to(end)
	if distance < 2.: return PackedVector2Array()
	var control := start.lerp(end, .5)
	if not straight: control.y -= minf(distance * .45, 180.)
	return PackedVector2Array([start, control, end])

func attack_power_hint(point: Vector2) -> Dictionary:
	var curve := _attack_curve_points(point)
	if curve.is_empty(): return {}
	var cell := _attack_cell_at(point)
	if cell not in attack_cells: return {}
	var span := ribbon_span()
	if span.z <= .001 or span.y <= .001: return {}
	var factor: float = host.display.size.x / float(host.view.size.x)
	var pixel_size := maxi(3,roundi(12.*factor/PixelDigits.HEIGHT))
	var text := ForgeCatalog.attack_text(current_attack_power(), _active_weapon_modifiers(), _full_health_target_at(cell))
	var extent := PixelDigits.measure(text,pixel_size)
	# 固定在整条箭身中段上方，避免随箭头重绘动画左右漂移。
	var span_vector: Vector2 = curve[2] - curve[0]
	var half_span := minf(0.5, extent.x * 0.5 / maxf(1.0, absf(span_vector.x)))
	var lift := half_span * absf(span_vector.y)
	var position := _curve(curve[0],curve[1],curve[2],.5)-Vector2(extent.x*.5,extent.y+7.*factor+lift)
	return {"text":text,"position":position.round(),"size":extent,"pixel_size":pixel_size,"color":Color(.94,.09,.12,span.z)}

func _full_health_target_at(cell: Vector2i) -> bool:
	var target: Node2D = roster.unit_at(cell)
	return target != null and ForgeCatalog.full_health_unit(roster.records[target])

func _draw() -> void:
	if editor_only: return
	_draw_enemy_attack_previews()
	_draw_attack_ribbon(get_local_mouse_position())
	for entry in attack_order_numbers():
		PixelDigits.paint(self, entry.position, entry.text, entry.pixel_size, ATTACK_ORDER_RED)

func attack_order_numbers() -> Array[Dictionary]:
	var numbers: Array[Dictionary] = []
	var order := _visible_attack_order()
	if order.is_empty(): return numbers
	var factor: float = host.display.size.x / float(host.view.size.x)
	var pixel_size := maxi(2, roundi(2.0 * factor))
	var first_attack := 1 if goblin_phase.quake_warning.is_empty() else 2
	for i in order.size():
		var unit: Node2D = order[i]
		var text := str(i + first_attack)
		var extent := PixelDigits.measure(text, pixel_size)
		var origin := _screen_point(unit.get_attack_order_anchor()) - extent * .5
		numbers.append({"unit": unit, "text": text, "position": origin.round(), "pixel_size": pixel_size})
	return numbers

func _visible_attack_order() -> Array:
	if not is_instance_valid(turn_hud) or not turn_hud.order_hovered or input_suspended: return []
	return goblin_phase.attack_order().filter(func(unit): return unit.is_visible_in_tree() and unit.anim_state != "emerging")

func enemy_attack_previews() -> Array[Dictionary]:
	var previews: Array[Dictionary] = []
	if goblin_phase == null or goblin_phase.phase != "telegraph" or input_suspended: return previews
	var state = host.view.get_child(0).state
	for unit in goblin_phase.intentions:
		if not is_instance_valid(unit) or not roster.records.has(unit): continue
		var intent: Dictionary = goblin_phase.intentions[unit]
		var origin := Board.from_world(unit.position)
		if intent.cancelled or goblin_phase.Rules.cannot_attack(roster.records[unit],state,origin): continue
		# 与结算共用锁定方向；射箭从当前占格动态查找首个阻挡。
		var aim: Vector2i = goblin_phase.intent_aim(unit,intent)
		if aim == origin or not Board.inside(aim): continue
		var curve := _ribbon_points(unit, aim, intent.attack.get("ray", false))
		if not curve.is_empty():
			previews.append({"unit":unit,"origin":origin,"aim":aim,"curve":curve})
	return previews

func _draw_enemy_attack_previews() -> void:
	var sweep := _locked_ribbon_span(enemy_ribbon_clock)
	sweep.z *= ENEMY_RIBBON_SWEEP_ALPHA
	for preview in enemy_attack_previews():
		# 亮部淡出或刚开始伸展时，浅色全长箭头仍指明落点。
		_draw_curve_ribbon(preview.curve,Vector3(0,1,ENEMY_RIBBON_GUIDE_ALPHA))
		_draw_curve_ribbon(preview.curve,sweep)

func _draw_attack_ribbon(mouse_point: Vector2) -> void:
	var curve := _attack_curve_points(mouse_point)
	if curve.is_empty(): return
	_draw_curve_ribbon(curve,ribbon_span())
	var power := attack_power_hint(mouse_point)
	if not power.is_empty():
		PixelDigits.paint(self,power.position,power.text,power.pixel_size,power.color)

func _draw_curve_ribbon(curve: PackedVector2Array, span: Vector3) -> void:
	preload("res://battle/presentation/attack_ribbon.gd").paint(self, curve, span, host.display.size.x / float(host.view.size.x))
