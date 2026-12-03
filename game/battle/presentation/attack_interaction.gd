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
var roster: RefCounted
const Combat = preload("res://battle/units/battle_combat.gd")
var goblin_phase: Node
var combat: RefCounted
var deployment: Node

func is_deploying() -> bool:
	return is_instance_valid(deployment) and deployment.active
var aimed_unit: Node2D
var observed_enemy: Node2D
var enemy_move_overlay: Node2D
var push_overlay: Node2D
@export_enum("weapon_sword","weapon_bow","weapon_staff","weapon_hammer") var weapon_id := "weapon_sword"
signal active_unit_changed(unit: Node2D)
signal unit_state_changed
var input_filter: Callable
var input_suspended := false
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
var info_panel: PanelContainer
const HoverDescriptions = preload("res://battle/presentation/hover_descriptions.gd")
const UnitTooltip = preload("res://battle/presentation/unit_hover_tooltip.gd")
var unit_tooltip: PanelContainer
var hovered_unit: Node2D
var hover_key := ""
var unit_hover_time := 0.0
var unit_hover_mouse_inside := true
# 秒；连续停留达到此值后展示，离开即时隐藏，不使用延迟关闭。
@export var unit_hover_delay := 0.3
@export var actor_display_name := "精灵"
@export var actor_unit_type := "陆地"
@export var enemy_display_name := "掠夺地精"
@export var enemy_unit_type := "陆地"
# GM 沿用地精设计文档的掠夺地精试算模板；数据可编辑，不代表 AI 已接入。
@export var enemy_movement_power := 3
@export var enemy_moves_left := 1
var move_ghost: Node2D
var skill_info := {"title":"技能","description":"尚未装备技能。"}
var attack_previews: Dictionary = {}
var skill_preview: PackedScene
var actor: Node2D
var enemy: Node2D
var selected := false
var targeting := false
var skill_targeting := false
var over_enemy := false
var attack_button: Button
var end_turn_button: Button
var redeploy_button: Button
var hint: Label
var panel: PanelContainer
var lock_clock := 0.0
var action_balls: Array[Button] = []
var move_overlay: Node2D
var reachable: Dictionary = {}
@export var movement_power := 3
var moves_left := 1
var action_history: Array[Dictionary] = []
var initial_source_cell: Vector2i
var pop_time := 0.0
var action_visibility := 0.0
const ACTION_HIDE_SECONDS := 0.18
const MoveOverlay = preload("res://battle/presentation/movement_overlay.gd")
const ActionBall = preload("res://battle/presentation/action_ball.gd")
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
	var world = host.view.get_child(0)
	# 暂时隐藏旧覆盖层，保留数据与实现，方便后续接回部署/意图流程。
	world.deployment.hide()
	world.attack_intent.hide()
	move_overlay = MoveOverlay.new()
	move_overlay.z_index = 1
	world.add_child(move_overlay)
	enemy_move_overlay = MoveOverlay.new()
	enemy_move_overlay.z_index = 1
	enemy_move_overlay.hide()
	world.add_child(enemy_move_overlay)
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
	goblin_phase = preload("res://battle/ai/goblin_phase.gd").new()
	goblin_phase.interaction = self
	add_child(goblin_phase)
	panel = PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 24
	panel.offset_right = -24
	panel.offset_top = -76
	panel.offset_bottom = -16
	add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",20)
	panel.add_child(row)
	for caption in ["攻击", "技能", "取消"]:
		var ball := ActionBall.new()
		ball.text = caption
		ball.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ball.size = Vector2(44,44)
		ball.visible = false
		add_child(ball)
		action_balls.append(ball)
	attack_button = action_balls[0]
	attack_button.disabled = true
	attack_button.pressed.connect(begin_attack)
	action_balls[1].pressed.connect(begin_skill)
	action_balls[2].pressed.connect(deselect_actor)
	hint = Label.new()
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.text = "点击角色选择"
	hint.add_theme_font_size_override("font_size",18)
	row.add_child(hint)
	redeploy_button = Button.new()
	redeploy_button.name = "RedeployButton"
	redeploy_button.text = "重新部署"
	redeploy_button.custom_minimum_size = Vector2(144,48)
	redeploy_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	redeploy_button.add_theme_font_size_override("font_size",20)
	redeploy_button.pressed.connect(func():
		if is_deploying(): deployment.reset_placements()
	)
	redeploy_button.hide()
	add_child(redeploy_button)
	end_turn_button = Button.new()
	end_turn_button.name = "EndTurnButton"
	end_turn_button.text = "结束回合"
	end_turn_button.custom_minimum_size = Vector2(144,48)
	end_turn_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	end_turn_button.add_theme_font_size_override("font_size",20)
	end_turn_button.pressed.connect(func():
		if is_deploying(): deployment.finish()
		else: goblin_phase.end_turn()
	)
	row.add_child(end_turn_button)
	info_panel = InfoPanel.new()
	info_panel.name = "ActionInfoPanel"
	add_child(info_panel)
	info_panel.hide()
	unit_tooltip = UnitTooltip.new()
	unit_tooltip.name = "UnitHoverTooltip"
	add_child(unit_tooltip)
	get_window().mouse_exited.connect(_on_unit_hover_mouse_exit)
	get_window().mouse_entered.connect(func(): unit_hover_mouse_inside = true)
	get_window().focus_exited.connect(_on_collector_focus_exit)
	roster.load_entries(host.level.initial_units())
	goblin_phase.changed.connect(_update_end_turn_button)
	_update_end_turn_button()

func _update_end_turn_button() -> void:
	redeploy_button.visible = is_deploying()
	var disabled: bool = not goblin_phase.can_end_turn()
	end_turn_button.text = "地精行动中…" if goblin_phase.busy or goblin_phase.advancing else "结束回合"
	end_turn_button.tooltip_text = "先退出编辑模式" if input_suspended else "结算地精预告攻击，自动进入下一回合；地精移动并预告后，轮到玩家行动"
	if is_deploying():
		end_turn_button.text = "完成部署"
		disabled = not deployment.ready_to_finish()
		end_turn_button.tooltip_text = "部署全部角色后，地精先行动并预告"
	# 一帧只写最终状态：临时禁用再启用会清除 BaseButton 尚未松开的按压。
	end_turn_button.disabled = disabled
	# 复用底栏右端，编辑器打开时避让右侧面板，关闭后回到屏幕右下角。
	var right := size.x-24.0
	for control in blocking_controls:
		if not is_instance_valid(control) or not control.is_visible_in_tree(): continue
		var rect := Rect2(get_global_transform().affine_inverse()*control.global_position,control.size)
		if rect.end.x >= size.x-24 and rect.size.y >= size.y*.5:
			right = minf(right,rect.position.x-8)
	panel.offset_right = right-size.x

func begin_attack() -> void:
	if not selected or not is_instance_valid(actor):
		return
	if combat.busy or is_deploying() or goblin_phase.phase == "round_complete": return
	roster.pull_legacy()
	if not combat.can_attack(actor):
		cancel_attack()
		hint.text = "沙尘中无法攻击，请先离开沙尘格。" if roster.records[actor].health > 0 else "濒死角色无法攻击。"
		return
	targeting = true
	skill_targeting = false
	move_ghost.hide()
	attack_button.text = "瞄准"
	refresh_attack_range()
	move_overlay.hide()
	attack_overlay.show()
	hint.text = "紫色格可选 · 指向格子查看红色四角框 · 右键 / Esc 取消"
	queue_redraw()

func cancel_attack() -> void:
	targeting = false
	skill_targeting = false
	attack_overlay.hide()
	push_overlay.clear()
	if combat.busy and combat.pending.has("prediction"):
		push_overlay.update_preview(combat.pending.prediction)
	aimed_cell = Vector2i(-1,-1)
	over_enemy = false
	if roster != null:
		for unit: Node2D in roster.records: unit.flashing = false
	aimed_unit = null
	lock_clock = 0.0
	attack_button.text = "攻击"
	hint.text = "角色已选中 · 点击攻击开始瞄准" if selected else "点击角色选择"
	queue_redraw()

func _world_point(point: Vector2) -> Vector2:
	var factor: float = host.display.size.x / float(host.view.size.x)
	return host.view.canvas_transform.affine_inverse() * ((point-host.display.position)/factor)

func _screen_point(point: Vector2) -> Vector2:
	var factor: float = host.display.size.x / float(host.view.size.x)
	return host.display.position + (host.view.canvas_transform*point)*factor

func _over_board(point: Vector2) -> bool:
	var gpoint := get_global_transform() * point
	var over_stats := false
	for control in blocking_controls:
		if is_instance_valid(control) and control.is_visible_in_tree() and control.get_global_rect().has_point(gpoint): over_stats = true
	return Rect2(Vector2.ZERO,size).has_point(point) and not panel.get_global_rect().has_point(gpoint) and not over_stats and not (info_panel.visible and info_panel.get_global_rect().has_point(gpoint))

func _unit_head_position(unit: Node2D) -> Vector2:
	return unit.get_ui_head_position() if is_instance_valid(unit) else Vector2.ZERO

func _process(delta: float) -> void:
	_update_end_turn_button()
	var point := get_local_mouse_position()
	update_status_icons()
	if is_deploying():
		_update_unit_tooltip(delta,point)
		queue_redraw()
		return
	if selected and is_instance_valid(actor): attack_button.disabled = not combat.can_attack(actor)
	if targeting and is_instance_valid(actor) and not combat.can_attack(actor): cancel_attack()
	refresh_enemy_movement_range()
	if not is_instance_valid(actor) or input_suspended:
		_update_unit_tooltip(delta,point)
		queue_redraw()
		return
	pop_time = minf(pop_time + delta * 5.0, 1.0)
	var show_actions: bool = selected and not targeting and not skill_targeting and not combat.busy and roster.records[actor].health > 0
	action_visibility = move_toward(action_visibility, 1.0 if show_actions else 0.0, delta / (0.20 if show_actions else ACTION_HIDE_SECONDS))
	_layout_action_balls()
	update_info_panel(point)
	_update_unit_tooltip(delta, point)
	move_overlay.visible = selected and not targeting and not skill_targeting and moves_left > 0 and not _movement_locked_after_attack()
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
	lock_clock = fmod(lock_clock+delta,5.4) if over_enemy and was_over else 0.0
	for unit: Node2D in roster.records: unit.flashing = over_enemy and unit == aimed_unit
	queue_redraw()

# 使用展开尺寸约束整组，收起动画不改变停靠位置；手动命中读取最终位置。
func _layout_action_balls() -> void:
	var anchor := _screen_point(_unit_head_position(actor))
	var ball_scale: float = host.display.size.x / float(host.view.size.x) / 3.0
	var pop := smoothstep(0.0, 1.0, pop_time)
	var shrink := smoothstep(0.0, 1.0, action_visibility)
	var centers: Array[Vector2] = []
	var bounds := Rect2()
	for i in range(action_balls.size()):
		var offset := Vector2((i-1)*52, -100 - (12 if i == 1 else 0))
		var center := anchor + offset * ball_scale * pop
		centers.append(center)
		var extent := action_balls[i].size * ball_scale
		var rect := Rect2(center - extent*.5, extent)
		bounds = rect if i == 0 else bounds.merge(rect)
	var safe := Rect2(Vector2(8,8), (size-Vector2(16,16)).max(Vector2.ONE))
	if panel.is_visible_in_tree():
		safe.end.y = minf(safe.end.y, panel.position.y-8)
	for control in blocking_controls:
		if not is_instance_valid(control) or not control.is_visible_in_tree(): continue
		var rect := Rect2(get_global_transform().affine_inverse()*control.global_position, control.size)
		# 右侧编辑面板收起或展开时均保留其实际占用宽度。
		if rect.end.x >= size.x-24 and rect.size.y >= size.y*.5:
			safe.end.x = minf(safe.end.x, rect.position.x-8)
	var correction := Vector2(
		clampf(bounds.position.x, safe.position.x, maxf(safe.position.x,safe.end.x-bounds.size.x)),
		clampf(bounds.position.y, safe.position.y, maxf(safe.position.y,safe.end.y-bounds.size.y))
	) - bounds.position
	for i in range(action_balls.size()):
		var ball := action_balls[i]
		ball.visible = selected and action_visibility > 0.001
		ball.scale = Vector2.ONE * ball_scale * maxf(shrink, 0.001)
		ball.position = centers[i] + correction - ball.size*ball.scale*.5
		ball.modulate.a = pop_time

func update_move_preview(point: Vector2) -> void:
	if not is_instance_valid(actor):
		move_ghost.hide()
		return
	var cell := Board.from_world(_world_point(point))
	move_ghost.visible = selected and not targeting and not skill_targeting and _over_board(point) and _ball_at(point) < 0 and not _movement_locked_after_attack() and reachable.has(cell)
	if move_ghost.visible:
		var facing: Vector2i = cell - move_parents.get(cell, source_cell)
		Ghost.place(move_ghost, actor, cell, facing)

func update_push_preview(cell: Vector2i, valid: bool) -> void:
	if combat.busy:
		if combat.pending.has("prediction"): push_overlay.update_preview(combat.pending.prediction)
		else: push_overlay.clear()
		return
	if not targeting or not valid:
		push_overlay.clear()
		return
	var pull := false
	if roster != null and roster.records.has(actor):
		pull = bool(roster.records[actor].get("forge_modifiers", {}).get("pull_instead_of_push", false))
	push_overlay.update_preview(PushPrediction.predict(weapon_id, source_cell, cell, host.view.get_child(0).state, roster.occupied(), roster.fixed_cells(), pull))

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
	if (combat != null and combat.busy) or (goblin_phase != null and (goblin_phase.busy or goblin_phase.advancing)):
		if event is InputEventMouseButton or event is InputEventKey: get_viewport().set_input_as_handled()
		return
	if input_filter.is_valid() and input_filter.call(event): return
	if goblin_phase.phase == "round_complete": return # 底栏按钮仍交给 GUI；棋盘等待下一轮。
	if is_deploying():
		deployment.handle_input(event)
		return
	if event is InputEventMouseMotion:
		_update_unit_tooltip(0.0, get_global_transform().affine_inverse() * event.position)
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_Z:
		undo_last_action()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		cancel_attack()
		_clear_enemy_range()
		get_viewport().set_input_as_handled()
	if event is InputEventMouseButton and info_panel.visible and info_panel.get_global_rect().has_point(event.position):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton:
		for control in blocking_controls:
			if is_instance_valid(control) and control.is_visible_in_tree() and control.get_global_rect().has_point(event.position): return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var ball_index := _ball_at(get_global_transform().affine_inverse()*event.position)
		if ball_index >= 0:
			if event.pressed and not action_balls[ball_index].disabled:
				action_balls[ball_index].pressed.emit()
			get_viewport().set_input_as_handled()
			return # 仅圆内执行操作，圆外交给地面。
	if not event is InputEventMouseButton or not event.pressed:
		return
	if event.button_index == MOUSE_BUTTON_RIGHT:
		cancel_attack()
		_clear_enemy_range()
		get_viewport().set_input_as_handled()
	elif event.button_index == MOUSE_BUTTON_LEFT and _over_board(get_global_transform().affine_inverse()*event.position):
		var point := _world_point(get_global_transform().affine_inverse()*event.position)
		var picked: Node2D = roster.pick(point)
		if picked == null: picked = roster.unit_at(Board.from_world(point))
		if not selected and not targeting and not skill_targeting and picked != null and roster.records[picked].kind == "goblin":
			show_enemy_movement_range(picked)
			get_viewport().set_input_as_handled()
		elif not targeting and not skill_targeting and picked != null and roster.records[picked].kind == "player" and (picked != actor or not selected):
			_clear_enemy_range()
			if picked != actor: roster.activate(picked)
			active_unit_changed.emit(picked)
			pop_time = 0.0 if not selected else pop_time
			selected = true
			refresh_moves()
			actor.selected = true
			attack_button.disabled = false
			cancel_attack()
			hint.text = movement_hint()
			get_viewport().set_input_as_handled()
		elif targeting:
			refresh_attack_range()
			var cell := _attack_cell_at(get_global_transform().affine_inverse()*event.position)
			if cell in attack_cells:
				if not combat.start(actor,cell): return
				last_attack_cell = cell
				cancel_attack()
				_lock_movement_after_attack()
				unit_state_changed.emit()
				hint.text = movement_hint()
			else:
				deselect_actor()
			get_viewport().set_input_as_handled()

		elif skill_targeting:
			deselect_actor()
			get_viewport().set_input_as_handled()
		elif selected and not targeting and is_instance_valid(actor):
			var cell := Board.from_world(point)
			if not _movement_locked_after_attack() and moves_left > 0 and reachable.has(cell):
				var path := _build_cell_path(source_cell, cell)
				action_history.append({"cell":source_cell,"moves_left":moves_left})
				moves_left -= 1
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

func begin_skill() -> void:
	if not selected or is_deploying() or not combat.can_attack(actor): return
	cancel_attack()
	skill_targeting = true
	move_overlay.hide()
	move_ghost.hide()
	hint.text = "尚未装备技能 · 点击地面取消选择"

func current_attack_power() -> int:
	return roster.records[actor].attack_power if roster != null and roster.records.has(actor) else (2 if weapon_id == "weapon_sword" else 1)

func attack_description() -> String:
	var damage := current_attack_power()
	match weapon_id:
		"weapon_sword": return "选择范围：上下左右相邻 1 格。\n伤害：%d（试算）。\n效果：命中目标格，沿攻击方向推动单位 1 格。" % damage
		"weapon_bow": return "选择范围：上下左右直线，遇首个单位或石地停止。\n伤害：%d（试算）。\n效果：命中单位向射击方向推动 1 格；石地不位移。" % damage
		"weapon_staff": return "选择范围：上下左右直线距离 2～4 格，可越过单位与石地。\n伤害：目标格 %d（试算）。\n效果：相邻四格单位各向外推 1 格；目标草地点燃。" % damage
		"weapon_hammer": return "选择范围：上下左右相邻 1 格。\n伤害：%d（试算）。\n效果：命中前方横排三格，沿攻击方向推动 1 格。" % damage
	return ""

func update_info_panel(point: Vector2) -> void:
	var ball := _ball_at(point)
	if not selected or targeting or skill_targeting or ball == 2:
		info_panel.hide()
		return
	if ball not in [0,1]:
		if not (info_panel.visible and info_panel.get_global_rect().has_point(get_global_transform()*point)): info_panel.hide()
		return
	var key: String = weapon_id if ball == 0 else "skill"
	var changed: bool = info_panel.content_key != key
	if ball == 0:
		info_panel.show_info(key,WeaponTargeting.NAMES[WeaponTargeting.IDS.find(weapon_id)]+" · 攻击",attack_description())
	else:
		info_panel.show_info(key,skill_info.title,skill_info.description)
	if changed:
		info_panel.set_preview(attack_previews.get(weapon_id) if ball == 0 else skill_preview)
	var right_side := _screen_point(actor.position).x < size.x*.5
	info_panel.position = Vector2(size.x-info_panel.size.x-20 if right_side else 20,clampf(_screen_point(actor.position).y-170,20,maxf(20,panel.position.y-info_panel.size.y-12)))

func _on_unit_hover_mouse_exit() -> void:
	unit_hover_mouse_inside = false
	_clear_unit_hover()
	_refresh_collector_health_rows(Vector2.ZERO,false)

func _on_collector_focus_exit() -> void:
	_clear_unit_hover()
	_refresh_collector_health_rows(Vector2.ZERO,false)

func _clear_unit_hover() -> void:
	hover_key = ""
	hovered_unit = null
	unit_hover_time = 0.0
	if is_instance_valid(unit_tooltip): unit_tooltip.hide()

func _unit_details(unit: Node2D) -> Dictionary:
	roster.pull_legacy()
	if roster.records.has(unit): return roster.records[unit]
	var player := unit == actor
	return {
		"name": actor_display_name if player else enemy_display_name,
		"movement_power": movement_power if player else enemy_movement_power,
		"moves_left": moves_left if player else enemy_moves_left,
		"unit_type": actor_unit_type if player else enemy_unit_type,
	}

func _hover_target_at(point: Vector2) -> Dictionary:
	if not _over_board(point) or _ball_at(point) >= 0: return {}
	var global_point := get_global_transform() * point
	for data: Dictionary in roster.records.values():
		var row: Node2D = data.row
		if not row.is_visible_in_tree(): continue
		var local_point: Vector2 = row.to_local(global_point)
		var status: String = row.status_at(local_point)
		if not status.is_empty():
			# 放在整排图标右侧，避免说明框挡住下一个可悬停的图标。
			var icon_right := Vector2(row.total_width()-row.HEALTH_WIDTH*.5,-row.ICON_SIZE*.5)
			return {"key":"status:%s:%s" % [row.get_instance_id(),status], "kind":"status", "status":status,
				"anchor":get_global_transform().affine_inverse()*row.to_global(icon_right)+Vector2(12,0)}
		if row.health_rect().has_point(local_point): return {}
	var world_point := _world_point(point)
	var unit: Node2D = null
	var highest_y := -INF
	for candidate: Node2D in roster.records:
		if is_instance_valid(candidate) and candidate.is_visible_in_tree() and candidate.contains(world_point):
			var foot_y: float = candidate.visual_root.global_position.y if candidate is ElfStaffUnit else candidate.global_position.y
			if foot_y >= highest_y:
				unit = candidate
				highest_y = foot_y
	var factor: float = host.display.size.x / float(host.view.size.x)
	if unit != null:
		return {"key":"unit:%s" % unit.get_instance_id(), "kind":"unit", "unit":unit,
			"anchor":_screen_point(unit.get_ui_head_position())+Vector2(20*factor,0)}
	var cell := Board.from_world(world_point)
	if not Board.inside(cell): return {}
	if HoverDescriptions.terrain(host.view.get_child(0).state.get_cell(cell)).is_empty(): return {}
	return {"key":"cell:%d:%d" % [cell.x,cell.y], "kind":"cell", "cell":cell,
		"anchor":_screen_point(Board.to_world(Vector2(cell))+Vector2(24,-12))+Vector2(12,0)}

func _update_unit_tooltip(delta: float, point: Vector2) -> void:
	if not is_instance_valid(unit_tooltip): return
	if not unit_hover_mouse_inside or not get_window().has_focus():
		_clear_unit_hover()
		return
	_advance_hover(delta, _hover_target_at(point))

# 计时与显示同输入采样分离，测试可注入同一命中结果而不抢占系统光标。
func _advance_hover(delta: float, target: Dictionary) -> void:
	var key := str(target.get("key", ""))
	if key != hover_key:
		hover_key = key
		hovered_unit = target.get("unit")
		unit_hover_time = 0.0
		unit_tooltip.hide()
	if key.is_empty(): return
	unit_hover_time += delta
	if unit_hover_time < unit_hover_delay: return
	if target.kind == "unit":
		unit_tooltip.set_details(_unit_details(target.unit))
	else:
		var details: Dictionary = HoverDescriptions.status(target.status) if target.kind == "status" else HoverDescriptions.terrain(host.view.get_child(0).state.get_cell(target.cell))
		if details.is_empty():
			_clear_unit_hover()
			return
		unit_tooltip.set_explanation(details.title, details.body)
	var anchor: Vector2 = target.anchor
	unit_tooltip.position = Vector2(
		clampf(anchor.x, 8.0, maxf(8.0, size.x-unit_tooltip.size.x-8.0)),
		clampf(anchor.y, 8.0, maxf(8.0, panel.position.y-unit_tooltip.size.y-8.0)))
	unit_tooltip.show()

func set_weapon(value: String) -> void:
	if value not in WeaponTargeting.IDS: return
	weapon_id = value
	if is_instance_valid(actor) and actor.has_method("set_weapon_visual"): actor.set_weapon_visual(value)
	if roster != null and roster.records.has(actor): roster.records[actor].attack_power = 2 if value == "weapon_sword" else 1
	unit_state_changed.emit()
	lock_clock = 0.0
	refresh_attack_range()
	hint.text = "当前武器：" + WeaponTargeting.NAMES[WeaponTargeting.IDS.find(value)]

func refresh_attack_range() -> void:
	var occupied: Array[Vector2i] = []
	if roster != null:
		for cell: Vector2i in roster.occupied(): occupied.append(cell)
	attack_cells.clear()
	if is_instance_valid(actor) and combat.can_attack(actor) and not is_deploying(): attack_cells = WeaponTargeting.selection_cells(weapon_id,source_cell,host.view.get_child(0).state,occupied)
	attack_overlay.cells = attack_cells
	attack_overlay.queue_redraw()

func displayed_statuses(unit: Node2D, explicit: Array[String], player: bool) -> Array[String]:
	var values: Array[String] = explicit.duplicate()
	var state = host.view.get_child(0).state
	var data: Dictionary = state.get_cell(Board.from_world(unit.position))
	if data.get("surface", "plain") == "water": values.append("wet")
	if data.get("sand_dust", false): values.append("dust")
	if data.get("burning", false): values.append("burning")
	var airborne: bool = roster.records.has(unit) and roster.records[unit].unit_type == "空中"
	if player and not airborne and data.get("surface", "plain") == "pit": values.append("dying")
	return values

func update_status_icons() -> void:
	if roster == null: return
	roster.pull_legacy()
	_update_collector_health_rows()
	var factor: float = host.display.size.x / float(host.view.size.x)
	for unit: Node2D in roster.records:
		var data: Dictionary = roster.records[unit]
		var row: Node2D = data.row
		row.visible = unit.visible
		row.position = _screen_point(_unit_head_position(unit)+Vector2(0,-11))
		row.scale = Vector2.ONE * factor
		var statuses: Array[String] = []
		statuses.assign(data.statuses)
		row.set_statuses(displayed_statuses(unit,statuses,data.kind == "player"))
		row.set_health(data.health,data.max_health)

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
	var factor: float = host.display.size.x / float(host.view.size.x)
	for cell in cells:
		if not collector_health_rows.has(cell):
			var row := StatusRow.new()
			row.hide()
			add_child(row)
			collector_health_rows[cell] = row
		var row: Node2D = collector_health_rows[cell]
		row.position = _screen_point(Board.to_world(Vector2(cell))+Vector2(0,-52))
		row.scale = Vector2.ONE*factor
		row.set_health(world.state.terrain_health(cell),1)
		var over_board := pointer_available and _over_board(point) and _ball_at(point) < 0
		var hovered := false
		var collector: Node2D = world.collectors.get(cell)
		if over_board and is_instance_valid(collector) and collector.is_visible_in_tree():
			# 按真实图集当前帧的不透明像素命中，包括伸出所在格的上半部。
			hovered = collector.sprite.is_pixel_opaque(collector.sprite.to_local(_world_point(point)))
		var aimed: bool = over_board and not input_suspended and targeting and is_instance_valid(actor) and cell in attack_cells and _attack_cell_at(point) == cell
		var threatened: bool = world.attack_intent.is_visible_in_tree() and (cell in world.attack_intent.runtime_cells if world.attack_intent.use_runtime_cells else world.state.get_cell(cell).get("threatened",false))
		row.visible = hovered or aimed or threatened

func _ball_at(point: Vector2) -> int:
	if not selected or targeting or skill_targeting or combat.busy or (is_instance_valid(actor) and roster.records[actor].health <= 0):
		return -1
	for i in range(action_balls.size()):
		var ball := action_balls[i]
		if ball.visible and ((point-ball.position)/ball.scale-ball.size*.5).length() <= ball.size.x*.5:
			return i
	return -1

func deselect_actor() -> void:
	cancel_attack()
	_clear_enemy_range()
	selected = false
	action_visibility = 0.0
	if is_instance_valid(actor): actor.selected = false
	move_overlay.hide()
	move_ghost.hide()
	info_panel.hide()
	for ball in action_balls:
		ball.hide()
	hint.text = "点击角色选择 · Z 撤回上一步移动"

func _clear_enemy_range() -> void:
	if is_instance_valid(observed_enemy): observed_enemy.selected = false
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

func _lock_movement_after_attack() -> void:
	if not roster.records.has(actor): return
	roster.records[actor].movement_locked_after_attack = true
	moves_left = 0
	roster.records[actor].moves_left = 0
	action_history.clear()
	refresh_moves()
	move_overlay.hide()
	move_ghost.hide()

func movement_hint() -> String:
	if _movement_locked_after_attack(): return "已攻击 · 本回合不能移动"
	return "移动力 %d · 剩余移动次数 %d · Z 撤回上一步移动" % [movement_power,moves_left]

func move_actor_to_cell(cell: Vector2i) -> void:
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
	var guard := 0
	while cur != from_cell and move_parents.has(cur) and guard < 32:
		path.append(cur)
		cur = move_parents[cur]
		guard += 1
	path.append(from_cell)
	path.reverse()
	return path


func _can_restore_cell(cell: Vector2i) -> bool:
	if not Board.inside(cell): return false
	var occupant: Node2D = roster.unit_at(cell)
	if occupant != null and occupant != actor: return false
	var data: Dictionary = host.view.get_child(0).state.get_cell(cell)
	return data.get("obstacle","") != "rock" and data.get("surface","plain") != "stone" and (data.get("surface","plain") != "pit" or actor_unit_type == "空中")

func reset_actions() -> void:
	if not is_instance_valid(actor): return
	if not _can_restore_cell(initial_source_cell):
		hint.text = "初始格已被单位或地形阻挡，无法重置位置"
		return
	roster.records[actor].movement_locked_after_attack = false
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

func undo_last_action() -> void:
	if not is_instance_valid(actor): return
	if _movement_locked_after_attack():
		hint.text = "已攻击，不能撤回此前移动"
		return
	if not action_history.is_empty():
		if not _can_restore_cell(action_history.back().cell):
			hint.text = "原位置已被单位或地形阻挡，无法撤回"
			return
	if action_history.is_empty():
		hint.text = "没有可撤回的行动"
		return
	var previous: Dictionary = action_history.pop_back()
	cancel_attack()
	source_cell = previous.cell
	moves_left = previous.moves_left
	actor.position = Board.to_world(Vector2(source_cell))
	if actor.has_method("snap_to_cell"):
		actor.call("snap_to_cell")
	refresh_moves()
	unit_state_changed.emit()
	hint.text = "已撤回移动 · " + movement_hint()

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
			if not Board.inside(next) or distances.has(next) or occupied.has(next):
				continue
			var data: Dictionary = state.get_cell(next)
			if (data.get("surface","plain") == "pit" and actor_unit_type != "空中") or data.get("obstacle", "") == "rock" or data.get("collector",false):
				continue
			distances[next] = distances[cell] + 1
			move_parents[next] = cell
			reachable[next] = distances[next]
			frontier.append(next)
	move_overlay.cells = reachable.keys()
	move_overlay.queue_redraw()

func _exit_tree() -> void:
	if roster != null:
		for unit: Node2D in roster.records:
			if is_instance_valid(unit): unit.queue_free()
	if is_instance_valid(push_overlay): push_overlay.queue_free()
	if is_instance_valid(move_ghost): move_ghost.queue_free()
	if is_instance_valid(actor):
		actor.queue_free()
	if is_instance_valid(enemy):
		enemy.queue_free()

func ribbon_span() -> Vector3:
	# 尾部永远固定在我方角色，只推进箭头尖端；禁止移动短截箭头。
	if not over_enemy or lock_clock < 1.4:
		return Vector3(0,1,1)
	if lock_clock < 2.0:
		return Vector3(0,1,1.-smoothstep(1.4,2.,lock_clock))
	if lock_clock < 2.4:
		return Vector3(0,0,0)
	if lock_clock < 4.8:
		return Vector3(0,smoothstep(2.4,4.8,lock_clock),1)
	# 完整箭头停留，跨周期继续停留后整体渐隐，不跳回短截。
	return Vector3(0,1,1)

func _curve(start: Vector2, control: Vector2, end: Vector2, t: float) -> Vector2:
	return (1.-t)*(1.-t)*start+2.*(1.-t)*t*control+t*t*end

func _attack_curve_points(point: Vector2) -> PackedVector2Array:
	if not targeting or input_suspended or not is_instance_valid(actor) or not unit_hover_mouse_inside or not _over_board(point) or _ball_at(point) >= 0:
		return PackedVector2Array()
	var start := _screen_point(_unit_head_position(actor)+Vector2(0,12))
	var end := point
	var cell := _attack_cell_at(point)
	var target: Node2D = roster.unit_at(cell)
	if cell in attack_cells:
		end = _screen_point(target.position+Vector2(0,-9)) if target != null and target != actor else _screen_point(Board.to_world(Vector2(cell)))
	var distance := start.distance_to(end)
	if distance < 2.: return PackedVector2Array()
	return PackedVector2Array([start,(start+end)*.5-Vector2(0,minf(distance*.45,180.)),end])

func attack_power_hint(point: Vector2) -> Dictionary:
	# 攻击力与攻击说明读取同一单位实例；不推导潮湿倍率或最终伤害。
	var curve := _attack_curve_points(point)
	if curve.is_empty() or _attack_cell_at(point) not in attack_cells: return {}
	var span := ribbon_span()
	if span.z <= .001 or span.y <= .001: return {}
	var factor: float = host.display.size.x / float(host.view.size.x)
	var pixel_size := maxi(3,roundi(12.*factor/PixelDigits.HEIGHT))
	var text := str(current_attack_power())
	var extent := PixelDigits.measure(text,pixel_size)
	# 固定在整条弧线中段上方，避免随箭头重绘动画左右漂移。
	var position := _curve(curve[0],curve[1],curve[2],.5)-Vector2(extent.x*.5,extent.y+7.*factor)
	return {"text":text,"position":position.round(),"size":extent,"pixel_size":pixel_size,"color":Color(.94,.09,.12,span.z)}

func _draw() -> void:
	_draw_enemy_attack_previews()
	_draw_attack_ribbon(get_local_mouse_position())

func enemy_attack_previews() -> Array[Dictionary]:
	var previews: Array[Dictionary] = []
	if goblin_phase == null or goblin_phase.phase != "telegraph" or input_suspended: return previews
	var state = host.view.get_child(0).state
	for unit in goblin_phase.intentions:
		if not is_instance_valid(unit) or not roster.records.has(unit): continue
		var intent: Dictionary = goblin_phase.intentions[unit]
		var origin := Board.from_world(unit.position)
		if intent.cancelled or goblin_phase.Rules.cannot_attack(roster.records[unit],state,origin): continue
		# 与结算共用保存的方向/距离，不读取受击转身，也不追踪原目标单位。
		var aim: Vector2i = origin+intent.direction*intent.distance
		if not Board.inside(aim): continue
		var start := _screen_point(_unit_head_position(unit)+Vector2(0,12))
		var target: Node2D = roster.unit_at(aim)
		var end := _screen_point(target.position+Vector2(0,-9)) if target != null else _screen_point(Board.to_world(Vector2(aim)))
		var distance := start.distance_to(end)
		if distance < 2.: continue
		previews.append({"unit":unit,"origin":origin,"aim":aim,"curve":PackedVector2Array([start,(start+end)*.5-Vector2(0,minf(distance*.45,180.)),end])})
	return previews

func _draw_enemy_attack_previews() -> void:
	for preview in enemy_attack_previews():
		# 复用玩家已确认红色纸带箭头；预告常驻，不使用瞄准时的淡出重播。
		_draw_curve_ribbon(preview.curve,Vector3(0,1,1))

func _draw_attack_ribbon(mouse_point: Vector2) -> void:
	var curve := _attack_curve_points(mouse_point)
	if curve.is_empty(): return
	_draw_curve_ribbon(curve,ribbon_span())
	var power := attack_power_hint(mouse_point)
	if not power.is_empty():
		PixelDigits.paint(self,power.position,power.text,power.pixel_size,power.color)

func _draw_curve_ribbon(curve: PackedVector2Array, span: Vector3) -> void:
	var start := curve[0]
	var control := curve[1]
	var end := curve[2]
	var distance := start.distance_to(end)
	if span.z <= .001 or span.y <= .001:
		return
	var scale_factor: float = host.display.size.x / float(host.view.size.x)
	# 以实际弧长推进尖端，保持尾部固定，并避免短箭头头部折回。
	var lengths := PackedFloat32Array([0.])
	var previous := start
	for i in range(1,101):
		var point := _curve(start,control,end,i/100.)
		lengths.append(lengths[-1]+previous.distance_to(point))
		previous = point
	var visible_length := lengths[-1]*span.y
	if visible_length < 1.:
		return
	var width := minf(minf(clampf(scale_factor*4.,6.,16.),distance*.07),visible_length*.12)
	var tip_t := _parameter_at_distance(lengths,visible_length)
	var tip := _curve(start,control,end,tip_t)
	var head_length := minf(width*2.5,visible_length*.45)
	var body_end := _parameter_at_distance(lengths,visible_length-head_length)
	var base := _curve(start,control,end,body_end)
	var tangent := (tip-base).normalized()
	var normal := tangent.orthogonal()
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var middle := PackedVector2Array()
	# 带身由完整多边形构成，不叠黑线；顶面与暗红厚度面表达纸片体积。
	for i in range(49):
		var t := lerpf(span.x,body_end,i/48.)
		var point := _curve(start,control,end,t)
		var direction := (2.*(1.-t)*(control-start)+2.*t*(end-control)).normalized()
		var side := direction.orthogonal()
		var taper := lerpf(.72,1.,i/48.)
		if i == 48:
			point = base
			side = normal
		middle.append(point)
		left.append(point+side*width*taper)
		right.append(point-side*width*taper)
	var outline := PackedVector2Array(left)
	outline.append(base+normal*width*1.9)
	outline.append(tip)
	outline.append(base-normal*width*1.9)
	for i in range(right.size()-1,-1,-1):
		outline.append(right[i])
	var lower := PackedVector2Array()
	for point in outline:
		lower.append(point+Vector2(0,maxf(2.,scale_factor*1.4)))
	draw_colored_polygon(lower,Color(.62,.035,.055,span.z*.95))
	draw_colored_polygon(outline,Color(.94,.09,.12,span.z))
	# 高光用局部三角形带，避免短箭头时整片轮廓退化导致三角化失败。
	for i in range(left.size()-1):
		for triangle in [PackedVector2Array([left[i],left[i+1],middle[i]]), PackedVector2Array([middle[i],left[i+1],middle[i+1]])]:
			if absf((triangle[1]-triangle[0]).cross(triangle[2]-triangle[0])) > 0.0001:
				draw_primitive(triangle,PackedColorArray([Color(1.,.25,.26,span.z)]),PackedVector2Array())
	draw_colored_polygon(PackedVector2Array([base+normal*width*1.9,tip,base]),Color(1.,.28,.28,span.z))

func _parameter_at_distance(lengths: PackedFloat32Array, distance: float) -> float:
	for i in range(1,lengths.size()):
		if lengths[i] >= distance:
			var portion := (distance-lengths[i-1])/maxf(lengths[i]-lengths[i-1],.001)
			return (i-1+portion)/float(lengths.size()-1)
	return 1.
