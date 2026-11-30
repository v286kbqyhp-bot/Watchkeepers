extends Control
## 同一战场内的攻击输入样稿；无伤害、射程、寻路或 AI 判定。
const Board = preload("res://battle/board/board_state.gd")
const Placeholder = preload("res://battle/presentation/attack_placeholder.gd")
const WeaponTargeting = preload("res://battle/targeting/weapon_targeting.gd")
const AttackRange = preload("res://battle/presentation/attack_range_overlay.gd")
@export_enum("weapon_sword","weapon_bow","weapon_staff","weapon_hammer") var weapon_id := "weapon_sword"
var attack_overlay: Node2D
var attack_cells: Array[Vector2i] = []
var aimed_cell := Vector2i(-1,-1)
var weapon_picker: OptionButton
var collector_picker: OptionButton
var last_attack_cell := Vector2i(-1,-1)
@export var source_cell := Vector2i(1,4)
@export var target_cell := Vector2i(4,4)
var host: Control
const InfoPanel = preload("res://battle/presentation/action_info_panel.gd")
var info_panel: PanelContainer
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
const MoveOverlay = preload("res://battle/presentation/movement_overlay.gd")
const ActionBall = preload("res://battle/presentation/action_ball.gd")
const StatusRow = preload("res://battle/presentation/status_icon_row.gd")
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
	attack_overlay = AttackRange.new()
	attack_overlay.name = "AttackRange"
	attack_overlay.z_index = -1
	attack_overlay.hide()
	world.add_child(attack_overlay)
	actor = Placeholder.new()
	actor.name = "PlayerPlaceholder"
	actor.position = Board.to_world(Vector2(source_cell))
	world.world_objects.add_child(actor)
	world.attach_water_contact(actor)
	move_ghost = Placeholder.new()
	move_ghost.name = "MoveDestinationGhost"
	move_ghost.modulate.a = .35
	move_ghost.hide()
	world.world_objects.add_child(move_ghost)
	world.attach_water_contact(move_ghost)
	enemy = Placeholder.new()
	enemy.name = "GoblinPlaceholder"
	enemy.tint = Color(.22,.75,.30)
	enemy.position = Board.to_world(Vector2(target_cell))
	world.world_objects.add_child(enemy)
	world.attach_water_contact(enemy)
	actor_status_row = StatusRow.new()
	actor_status_row.name = "PlayerStatusIcons"
	add_child(actor_status_row)
	enemy_status_row = StatusRow.new()
	enemy_status_row.name = "EnemyStatusIcons"
	add_child(enemy_status_row)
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
	hint.text = "点击蓝色方块选择角色 · 绿色方块是地精占位"
	hint.add_theme_font_size_override("font_size",18)
	row.add_child(hint)
	collector_picker = OptionButton.new()
	collector_picker.name = "CollectorStatePicker"
	collector_picker.custom_minimum_size = Vector2(190,44)
	for caption in ["采集器 · 完好工作", "采集器 · 受损", "采集器 · 已摧毁"]:
		collector_picker.add_item(caption)
	collector_picker.tooltip_text = "5 完好工作 / 6 受损冒气 / 7 摧毁"
	collector_picker.item_selected.connect(preview_collector_state)
	row.add_child(collector_picker)
	world.state.cell_changed.connect(_sync_collector_picker)
	_sync_collector_picker(Vector2i.ZERO)
	weapon_picker = OptionButton.new()
	weapon_picker.custom_minimum_size = Vector2(130,44)
	for label in WeaponTargeting.NAMES: weapon_picker.add_item(label)
	weapon_picker.select(WeaponTargeting.IDS.find(weapon_id))
	weapon_picker.item_selected.connect(func(index: int): set_weapon(WeaponTargeting.IDS[index]))
	row.add_child(weapon_picker)
	info_panel = InfoPanel.new()
	info_panel.name = "ActionInfoPanel"
	add_child(info_panel)
	info_panel.hide()

func _sync_collector_picker(_cell: Vector2i) -> void:
	var state: Resource = host.view.get_child(0).state
	var cells: Array[Vector2i] = state.flag_cells("collector")
	collector_picker.visible = not cells.is_empty()
	if not cells.is_empty():
		collector_picker.select(Board.COLLECTOR_STATES.find(state.get_cell(cells[0]).get("collector_state","working")))

func preview_collector_state(index: int) -> void:
	if index < 0 or index >= Board.COLLECTOR_STATES.size():
		return
	var state: Resource = host.view.get_child(0).state
	for cell in state.flag_cells("collector"):
		state.set_cell(cell, {"collector_state": Board.COLLECTOR_STATES[index]})
	hint.text = "采集器试览：5 完好工作 · 6 受损冒气 · 7 摧毁"

func begin_attack() -> void:
	if not selected:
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
	aimed_cell = Vector2i(-1,-1)
	over_enemy = false
	enemy.flashing = false
	lock_clock = 0.0
	attack_button.text = "攻击"
	hint.text = "角色已选中 · 点击攻击开始瞄准" if selected else "点击蓝色方块选择角色"
	queue_redraw()

func _world_point(point: Vector2) -> Vector2:
	var factor: float = host.display.size.x / float(host.view.size.x)
	return host.view.canvas_transform.affine_inverse() * ((point-host.display.position)/factor)

func _screen_point(point: Vector2) -> Vector2:
	var factor: float = host.display.size.x / float(host.view.size.x)
	return host.display.position + (host.view.canvas_transform*point)*factor

func _over_board(point: Vector2) -> bool:
	return Rect2(Vector2.ZERO,size).has_point(point) and not panel.get_global_rect().has_point(get_global_transform()*point) and not (info_panel.visible and info_panel.get_global_rect().has_point(get_global_transform()*point))

func _process(delta: float) -> void:
	var point := get_local_mouse_position()
	update_status_icons()
	pop_time = minf(pop_time + delta * 5.0, 1.0)
	var anchor := _screen_point(actor.position + Vector2(0,-18))
	# 旧样稿以战场3倍像素缩放为基准；整个按钮连同字和间距一起缩放。
	var ball_scale: float = host.display.size.x / float(host.view.size.x) / 3.0
	for i in range(action_balls.size()):
		var ball := action_balls[i]
		ball.visible = selected
		var offset := Vector2((i-1)*52, -100 - (12 if i == 1 else 0))
		ball.scale = Vector2.ONE * ball_scale
		ball.position = anchor + offset * ball_scale * smoothstep(0.0,1.0,pop_time) - ball.size*ball_scale*.5
		ball.modulate.a = pop_time
	update_info_panel(point)
	move_overlay.visible = selected and not targeting and not skill_targeting and moves_left > 0
	move_overlay.hovered = Board.from_world(_world_point(point)) if _ball_at(point) < 0 else Vector2i(-1,-1)
	var ghost_cell := Board.from_world(_world_point(point))
	move_ghost.visible = selected and not targeting and not skill_targeting and _over_board(point) and _ball_at(point) < 0 and reachable.has(ghost_cell)
	if move_ghost.visible:
		move_ghost.position = Board.to_world(Vector2(ghost_cell))
		move_ghost.tint = actor.tint
	if targeting: refresh_attack_range()
	var can_aim := targeting and _over_board(point) and _ball_at(point) < 0
	var enemy_cell := Board.from_world(enemy.position)
	aimed_cell = Board.from_world(_world_point(point))
	var hits_enemy: bool = can_aim and aimed_cell == enemy_cell
	var valid_aim := can_aim and aimed_cell in attack_cells
	var was_over := over_enemy
	over_enemy = valid_aim and hits_enemy
	attack_overlay.visible = targeting
	attack_overlay.hovered = aimed_cell
	attack_overlay.show_corners = valid_aim
	attack_overlay.queue_redraw()
	lock_clock = fmod(lock_clock+delta,5.4) if over_enemy and was_over else 0.0
	enemy.flashing = over_enemy
	queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_5, KEY_6, KEY_7]:
		preview_collector_state(event.keycode-KEY_5)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_1,KEY_2,KEY_3,KEY_4]:
		var status: String = StatusRow.ORDER[event.keycode-KEY_1]
		if status in actor_statuses: actor_statuses.erase(status)
		else: actor_statuses.append(status)
		update_status_icons()
		hint.text = "状态试览：1 潮湿 · 2 沙尘 · 3 燃烧 · 4 濒死（再次按键关闭）"
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_R, KEY_Z]:
		if event.keycode == KEY_R:
			reset_actions()
		else:
			undo_last_action()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		cancel_attack()
		get_viewport().set_input_as_handled()
	if event is InputEventMouseButton and info_panel.visible and info_panel.get_global_rect().has_point(event.position):
		get_viewport().set_input_as_handled()
		return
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
		get_viewport().set_input_as_handled()
	elif event.button_index == MOUSE_BUTTON_LEFT and _over_board(get_global_transform().affine_inverse()*event.position):
		var point := _world_point(get_global_transform().affine_inverse()*event.position)
		if actor.contains(point) and not selected:
			pop_time = 0.0 if not selected else pop_time
			selected = true
			refresh_moves()
			actor.selected = true
			attack_button.disabled = false
			cancel_attack()
			hint.text = movement_hint()
			get_viewport().set_input_as_handled()
		elif targeting:
			var cell := Board.from_world(point)
			refresh_attack_range()
			if cell in attack_cells:
				last_attack_cell = cell
				cancel_attack()
				hint.text = "已选定目标格 · 点击攻击可重新瞄准"
			else:
				deselect_actor()
			get_viewport().set_input_as_handled()

		elif skill_targeting:
			deselect_actor()
			get_viewport().set_input_as_handled()
		elif selected and not targeting:
			var cell := Board.from_world(point)
			if reachable.has(cell):
				action_history.append({"cell":source_cell,"moves_left":moves_left})
				moves_left -= 1
				source_cell = cell
				actor.position = Board.to_world(Vector2(cell))
				host.view.get_child(0).trigger_sand_dust(cell)
				refresh_moves()
				hint.text = movement_hint()
				get_viewport().set_input_as_handled()

			else:
				deselect_actor()
				get_viewport().set_input_as_handled()

func begin_skill() -> void:
	if not selected: return
	cancel_attack()
	skill_targeting = true
	move_overlay.hide()
	move_ghost.hide()
	hint.text = "尚未装备技能 · 点击地面取消选择"

func attack_description() -> String:
	match weapon_id:
		"weapon_sword": return "选择范围：上下左右相邻 1 格。\n伤害：2（试算）。\n效果：命中目标格，沿攻击方向推动单位 1 格。"
		"weapon_bow": return "选择范围：上下左右直线，遇首个单位或石地停止。\n伤害：1（试算）。\n效果：命中单位向射击方向推动 1 格；石地不位移。"
		"weapon_staff": return "选择范围：上下左右直线距离 2～4 格，可越过单位与石地。\n伤害：目标格 1（试算）。\n效果：相邻四格单位各向外推 1 格；目标草地点燃。"
		"weapon_hammer": return "选择范围：上下左右相邻 1 格。\n伤害：1（试算）。\n效果：推动 1 格；波及范围待确认。"
	return ""

func update_info_panel(point: Vector2) -> void:
	var ball := _ball_at(point)
	if not selected or ball == 2:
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

func set_weapon(value: String) -> void:
	if value not in WeaponTargeting.IDS: return
	weapon_id = value
	weapon_picker.select(WeaponTargeting.IDS.find(value))
	lock_clock = 0.0
	refresh_attack_range()
	hint.text = "当前武器：" + WeaponTargeting.NAMES[WeaponTargeting.IDS.find(value)]

func refresh_attack_range() -> void:
	var occupied: Array[Vector2i] = [Board.from_world(enemy.position)]
	attack_cells = WeaponTargeting.selection_cells(weapon_id,source_cell,host.view.get_child(0).state,occupied)
	attack_overlay.cells = attack_cells
	attack_overlay.queue_redraw()

func displayed_statuses(unit: Node2D, explicit: Array[String], player: bool) -> Array[String]:
	var values: Array[String] = explicit.duplicate()
	var state = host.view.get_child(0).state
	var data: Dictionary = state.get_cell(Board.from_world(unit.position))
	if data.get("surface", "plain") == "water": values.append("wet")
	if data.get("sand_dust", false): values.append("dust")
	if data.get("burning", false): values.append("burning")
	if player and data.get("surface", "plain") == "pit": values.append("dying")
	return values

func update_status_icons() -> void:
	var factor: float = host.display.size.x / float(host.view.size.x)
	for pair in [[actor,actor_status_row,actor_statuses,true],[enemy,enemy_status_row,enemy_statuses,false]]:
		var row: Node2D = pair[1]
		row.position = _screen_point(pair[0].position+Vector2(0,-29))
		row.scale = Vector2.ONE * factor
		row.set_statuses(displayed_statuses(pair[0],pair[2],pair[3]))
		row.set_health(actor_health if pair[3] else enemy_health,actor_max_health if pair[3] else enemy_max_health)

func _ball_at(point: Vector2) -> int:
	for i in range(action_balls.size()):
		var ball := action_balls[i]
		if ball.visible and ((point-ball.position)/ball.scale-ball.size*.5).length() <= ball.size.x*.5:
			return i
	return -1

func deselect_actor() -> void:
	cancel_attack()
	selected = false
	actor.selected = false
	move_overlay.hide()
	move_ghost.hide()
	info_panel.hide()
	for ball in action_balls:
		ball.hide()
	hint.text = "点击蓝色角色选择 · R 重置 · Z 撤回上一步移动"

func movement_hint() -> String:
	return "移动力 %d · 剩余移动次数 %d · R 重置 · Z 撤回上一步移动" % [movement_power,moves_left]

func reset_actions() -> void:
	actor_statuses.clear()
	enemy_statuses.clear()
	cancel_attack()
	source_cell = initial_source_cell
	actor.position = Board.to_world(Vector2(source_cell))
	moves_left = 1
	action_history.clear()
	refresh_moves()
	hint.text = "已重置 · " + movement_hint()

func undo_last_action() -> void:
	if action_history.is_empty():
		hint.text = "没有可撤回的行动"
		return
	var previous: Dictionary = action_history.pop_back()
	cancel_attack()
	source_cell = previous.cell
	moves_left = previous.moves_left
	actor.position = Board.to_world(Vector2(source_cell))
	refresh_moves()
	hint.text = "已撤回移动 · " + movement_hint()

func refresh_moves() -> void:
	reachable.clear()
	move_overlay.cells = []
	move_overlay.queue_redraw()
	if moves_left <= 0:
		return
	var distances := {source_cell: 0}
	var frontier: Array[Vector2i] = [source_cell]
	var state = host.view.get_child(0).state
	while not frontier.is_empty():
		var cell: Vector2i = frontier.pop_front()
		if distances[cell] >= movement_power:
			continue
		for step in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var next: Vector2i = cell + step
			if not Board.inside(next) or distances.has(next) or next == target_cell:
				continue
			var data: Dictionary = state.get_cell(next)
			if data.get("surface","plain") == "pit" or data.get("obstacle", "") == "rock" or data.get("collector",false):
				continue
			distances[next] = distances[cell] + 1
			reachable[next] = distances[next]
			frontier.append(next)
	move_overlay.cells = reachable.keys()
	move_overlay.queue_redraw()

func _exit_tree() -> void:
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

func _draw() -> void:
	if not targeting or not _over_board(get_local_mouse_position()) or _ball_at(get_local_mouse_position()) >= 0:
		return
	var start := _screen_point(actor.position+Vector2(0,-12))
	var end := get_local_mouse_position()
	if over_enemy:
		end = _screen_point(enemy.position+Vector2(0,-9))
	elif aimed_cell in attack_cells:
		end = _screen_point(Board.to_world(Vector2(aimed_cell)))
	var distance := start.distance_to(end)
	if distance < 2.:
		return
	var control := (start+end)*.5-Vector2(0,minf(distance*.45,180.))
	var span := ribbon_span()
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
