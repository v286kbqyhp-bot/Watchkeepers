extends Control
## 顶栏显示实时数据，右上角为任务及悬停详情共用的位置。
signal order_hover_changed
const Field = preload("res://battle/presentation/field_skin.gd")
const FieldBadge = preload("res://battle/presentation/field_badge.gd")
const HarvestStrip = preload("res://battle/presentation/harvest_strip.gd")

const RoundCard = preload("res://battle/presentation/battle_round_card.gd")
const Book = RoundCard.Book
const Settlement = preload("res://battle/presentation/battle_settlement.gd")
const SETTLEMENT_SCENE = preload("res://battle/presentation/battle_settlement.tscn")
const DROP_SECONDS := 0.16
const DisplayOptions = preload("res://title/display_options.gd")
const OPTIONS_SCENE := preload("res://title/display_options.tscn")

var preferences_path := DisplayOptions.DEFAULT_PATH
var settings_button := FieldBadge.new()
var settings_overlay := ColorRect.new()
var display_options: DisplayOptions
var budget := HarvestStrip.new()
var tax_label: Label:
	get: return budget.tax_label
var yield_label: Label:
	get: return budget.net_label
var mission_panel := PanelContainer.new()
var round_hovered := false
var _mission := VBoxContainer.new()
var _mission_title := Label.new()
var _mission_goal := Label.new()
var _collector_count := Label.new()
var _mission_bonus := Label.new()
var _mission_tip := Label.new()
var _sword: TextureRect
var _bonus_rows := VBoxContainer.new()
var _hover_caption := Label.new()
var _forecast := PackedInt32Array()

var round_panel := RoundCard.new()
var order_panel := PanelContainer.new()
var round_label: Label:
	get: return round_panel.round_label
var stage_label: Label:
	get: return round_panel.stage_label
var remaining_label: Label:
	get: return round_panel.remaining_label
var order_label := Label.new()
var order_hovered := false
var order_popup := Control.new()
var _sheet := PanelContainer.new()
var _quake_row := PanelContainer.new()
var _attack_row := PanelContainer.new()
var _emergence_row := PanelContainer.new()
var _attack_range := Label.new()
var _emergence_range := Label.new()
var _attacker_icon := TextureRect.new()
var _site_count := Label.new()
var _revealed := 0.0
var _drop: Tween
var result_panel: Settlement = SETTLEMENT_SCENE.instantiate()
var result_label: Label:
	get: return result_panel.outcome_label
var result_detail: Label:
	get: return result_panel.detail_label
var _strip := HBoxContainer.new()
var _order_empty := Label.new()
var _order_key: Array = []
var _right := 0.0
var _last_layout := -1

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 60
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = Theme.new()
	theme.default_font = RoundCard.PIXEL_FONT
	theme.default_font_size = Field.Types.BODY
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_strip)
	settings_button.name = "BattleSettingsButton"
	settings_button.text = "设置"
	settings_button.symbol = FieldBadge.SETTINGS
	settings_button.accessibility_name = "设置"
	settings_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	settings_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	settings_button.pressed.connect(open_settings)
	_strip.add_child(settings_button)
	settings_button.mouse_entered.connect(func(): _hover_caption.visible = not settings_overlay.visible)
	settings_button.mouse_exited.connect(_hover_caption.hide)
	Field.lettering(_hover_caption)
	_hover_caption.text = "设置"
	_hover_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	settings_button.add_child(_hover_caption)
	_hover_caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_hover_caption.offset_top = 2
	_hover_caption.offset_bottom = 2 + _hover_caption.get_combined_minimum_size().y
	_hover_caption.hide()
	budget.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_strip.add_child(budget)
	add_child(budget.popup)
	budget.popup.hide()
	budget.mouse_entered.connect(func(): budget.popup.visible = not settings_overlay.visible)
	budget.mouse_exited.connect(budget.popup.hide)
	_strip.add_spacer(false)
	_strip.add_child(round_panel)
	round_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	round_panel.mouse_default_cursor_shape = Control.CURSOR_HELP
	round_panel.mouse_entered.connect(set_round_hovered.bind(true))
	round_panel.mouse_exited.connect(set_round_hovered.bind(false))
	order_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	order_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_strip.add_child(order_panel)
	var order_badge := PanelContainer.new()
	order_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	order_badge.add_theme_stylebox_override("panel", Field.paper(10, 5))
	order_panel.add_child(order_badge)
	var order_row := HBoxContainer.new()
	order_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	order_row.alignment = BoxContainer.ALIGNMENT_CENTER
	order_row.add_theme_constant_override("separation", 6)
	order_badge.add_child(order_row)
	_sword = Book.icon(&"weapon_sword", 20)
	order_row.add_child(_sword)
	RoundCard.style_label(order_row, order_label, Field.Types.BODY, Field.WHITE)
	order_label.text = "攻击顺序"
	order_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	order_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	order_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	order_label.add_theme_font_override("font", Field.FONT)
	order_label.add_theme_color_override("font_outline_color", Field.INK)
	order_label.add_theme_constant_override("outline_size", 1)
	_strip.move_child(round_panel,-1)
	Field.headline(round_panel.round_label)
	round_panel.round_label.add_theme_constant_override("shadow_offset_y",2)
	order_panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	order_panel.mouse_entered.connect(set_order_hovered.bind(true))
	order_panel.mouse_exited.connect(set_order_hovered.bind(false))
	mission_panel.add_theme_stylebox_override("panel", Field.paper(12, 6))
	add_child(mission_panel)
	mission_panel.name = "MissionDock"
	mission_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mission.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mission.add_theme_constant_override("separation", 4)
	mission_panel.add_child(_mission)
	var mission_row := HBoxContainer.new()
	mission_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mission_row.add_theme_constant_override("separation", 8)
	_mission.add_child(mission_row)
	RoundCard.style_label(mission_row, _mission_title, 12, Field.GOLD)
	_mission_title.text = "任务"
	RoundCard.style_label(mission_row, _mission_goal, Field.Types.BODY, Field.WHITE)
	RoundCard.style_label(mission_row, _collector_count, 12, Field.GREEN_INK)
	Field.printed(_mission_title, Field.GOLD)
	Field.printed(_mission_goal, Field.WHITE, Field.Types.BODY)
	Field.printed(_collector_count, Field.GREEN_INK)
	_bonus_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mission.add_child(_bonus_rows)
	RoundCard.style_label(_mission, _mission_bonus, 12, Field.MUTED)
	_mission_bonus.hide()
	round_panel.details.reparent(_mission)
	RoundCard.style_label(round_panel.details, _mission_tip, 12, Field.FADED)
	for label in [_mission_tip, round_panel.stage_label,round_panel.remaining_label]:
		Field.printed(label,Field.FADED)
	_mission_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	round_panel.details.hide()
	order_popup.clip_contents = true
	order_popup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(order_popup)
	_sheet.add_theme_stylebox_override("panel", Field.cloth())
	order_popup.add_child(_sheet)
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var phases := VBoxContainer.new()
	phases.mouse_filter = Control.MOUSE_FILTER_IGNORE
	phases.add_theme_constant_override("separation", 2)
	_sheet.add_child(phases)
	var quake_rank := Label.new()
	_phase_row(phases, _quake_row, quake_rank, "地震塌陷")
	quake_rank.text = "1"
	_quake_row.hide()
	var attacks := _phase_row(phases, _attack_row, _attack_range, "敌方行动")
	_attacker_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_attacker_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_attacker_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_attacker_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_attacker_icon.custom_minimum_size = Vector2(26, 28)
	attacks.add_child(_attacker_icon)
	var emergence := _phase_row(phases, _emergence_row, _emergence_range, "敌方出现")
	RoundCard.style_label(emergence, _site_count, 12, Field.MUTED)
	RoundCard.style_label(phases, _order_empty, 12, Field.MUTED)
	order_popup.hide()
	add_child(result_panel)
	visibility_changed.connect(func():
		if not is_visible_in_tree(): clear_hover()
	)

	_build_settings()

func update_forecast(tax: int, harvest: int, surviving: int, deployed: int, capacity: int) -> void:
	var amounts := PackedInt32Array([tax, harvest, surviving, deployed, capacity])
	if _forecast == amounts: return
	_forecast = amounts
	_collector_count.text = "采集器 %d/%d" % [surviving, deployed]
	_collector_count.visible = deployed > 0
	budget.update_amounts(tax,harvest,capacity)

func set_mission(level: Resource) -> void:
	_mission_goal.text = "守住 %d 回合" % level.turn_limit
	var goals := PackedStringArray()
	for row in _bonus_rows.get_children():
		_bonus_rows.remove_child(row)
		row.queue_free()
	if level.mission != null:
		for goal in level.mission.bonus_goals:
			var title: String = level.mission.goal_text(goal)
			goals.append(title)
			var row := HBoxContainer.new()
			row.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_bonus_rows.add_child(row)
			row.add_child(Book.icon(&"coin",16))
			var pay := Label.new()
			RoundCard.style_label(row,pay,12,Field.PRINT)
			Field.printed(pay)
			pay.text = "×%d" % preload("res://economy/prototype.tres").objective_coins
			var label := Label.new()
			RoundCard.style_label(row,label,12,Field.PRINT)
			Field.printed(label)
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			label.text = title
	_mission_bonus.text = "附加目标\n" + "\n".join(goals)
	_bonus_rows.visible = not goals.is_empty()
	_mission_tip.text = level.mission.opening_tip if level.mission != null else ""
	_mission_tip.visible = not _mission_tip.text.is_empty()

func set_round_hovered(value: bool) -> void:
	if round_hovered == value or (value and settings_overlay.visible): return
	round_hovered = value
	_round_or_mission()

func _round_or_mission() -> void:
	mission_panel.visible = not result_panel.visible or round_hovered
	round_panel.details.visible = round_hovered

func clear_hover() -> void:
	set_order_hovered(false)
	set_round_hovered(false)
	budget.popup.hide()
	_hover_caption.hide()

func _build_settings() -> void:
	settings_overlay.name = "BattleSettings"
	settings_overlay.color = Color(Field.INK, .76)
	settings_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(settings_overlay)
	settings_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	settings_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	display_options = OPTIONS_SCENE.instantiate()
	center.add_child(display_options)
	display_options.show()
	display_options.add_theme_stylebox_override("panel", Field.cloth(18,14))
	display_options.custom_minimum_size.x = 258
	display_options.get_node("Rows/Heading").text = "设置"
	for picker in [display_options.mode, display_options.window_sizes]:
		picker.get_popup().add_theme_font_override("font", RoundCard.PIXEL_FONT)
		picker.get_popup().add_theme_font_size_override("font_size", Field.Types.BODY)
	var back := Button.new()
	back.name = "ResumeBattle"
	back.text = "返回战斗"
	back.pressed.connect(close_settings)
	display_options.get_node("Rows").add_child(back)
	for control in [back,display_options.mode,display_options.window_sizes]: Field.button(control)
	var error := Label.new()
	error.text = "显示设置未能保存。"
	error.hide()
	display_options.get_node("Rows").add_child(error)
	display_options.save_failed.connect(error.show)
	display_options.changed.connect(func():
		var controls := [display_options.mode, back] if display_options.window_sizes.disabled else [display_options.mode, display_options.window_sizes, back]
		for i in controls.size():
			var control: Control = controls[i]
			control.focus_next = control.get_path_to(controls[(i + 1) % controls.size()])
			control.focus_previous = control.get_path_to(controls[posmod(i - 1, controls.size())])
			control.focus_neighbor_top = control.focus_previous
			control.focus_neighbor_bottom = control.focus_next
	)
	settings_overlay.hide()

func open_settings() -> void:
	clear_hover()
	get_parent().move_child(self, -1)
	settings_overlay.show()
	display_options.configure(preferences_path, false)
	display_options.mode.grab_focus()

func close_settings() -> void:
	settings_overlay.hide()
	settings_button.grab_focus()

func _phase_row(parent: Control, card: PanelContainer, rank: Label, caption: String) -> HBoxContainer:
	card.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	parent.add_child(card)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	card.add_child(row)
	RoundCard.style_label(row, rank, 12, Field.GOLD)
	rank.custom_minimum_size.x = 28
	var label := Label.new()
	RoundCard.style_label(row, label, 12, Field.WHITE)
	label.text = caption
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return row

func update_round(level_number: int, current: int, total: int, completed: int, outcome: StringName, deploying: bool) -> void:
	round_panel.show_progress(level_number, current, total, completed, not outcome.is_empty(), deploying)

func end_battle_hud() -> void:
	clear_hover()
	_strip.hide()
	mission_panel.hide()
	order_popup.hide()
	settings_overlay.hide()

func set_order_hovered(value: bool) -> void:
	if order_hovered == value or (value and (settings_overlay.visible or not order_panel.is_visible_in_tree())): return
	order_hovered = value
	order_label.add_theme_color_override("font_color", Field.GOLD if value else Field.WHITE)
	_round_or_mission()
	if _drop: _drop.kill()
	_revealed = 0.0
	order_popup.size.y = 0
	order_popup.visible = value
	order_hover_changed.emit()
	if not value: return
	if DisplayServer.accessibility_should_reduce_animation():
		_reveal(1.0)
		return
	_drop = create_tween().set_ignore_time_scale(true)
	_drop.tween_method(_reveal, 0.0, 1.0, DROP_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _reveal(amount: float) -> void:
	_revealed = amount
	order_popup.size.y = ceilf(_sheet.size.y * amount)

func update_order(units: Array, empty_text: String, emergence_count: int, quake_count := 0) -> void:
	if not order_hovered: return
	var first: Node2D = units.front() if not units.is_empty() else null
	var key := [units.size(), first.get_instance_id() if first else 0, emergence_count, quake_count, empty_text]
	if key == _order_key: return
	_order_key = key
	_quake_row.visible = quake_count > 0
	var first_attack := 2 if _quake_row.visible else 1
	_attack_row.visible = first != null
	if first:
		_attack_range.text = str(first_attack) if units.size() == 1 else "%d–%d" % [first_attack, first_attack + units.size() - 1]
		_attacker_icon.texture = first.idle_portrait()
	_emergence_row.visible = emergence_count > 0
	if _emergence_row.visible:
		# 全部洞口在敌方攻击后同一阶段尝试出土，共用一个顺位。
		_emergence_range.text = str(units.size() + first_attack)
		_site_count.text = "%d处" % emergence_count
	_order_empty.visible = units.is_empty() and emergence_count == 0 and quake_count == 0
	_order_empty.text = empty_text
	place(_right)

func place(right: float) -> void:
	_right = right
	var compact := right < 740 or size.y < 480
	var margin := 10 if compact else 20
	var height := 40 if compact else 48
	var dock_width := 176 if compact else 236
	var top := 6 if compact else 12
	if _last_layout != int(compact):
		_last_layout = int(compact)
		_strip.add_theme_constant_override("separation", 8 if compact else 12)
		round_panel.custom_minimum_size.x = 84 if compact else 142
		round_panel.round_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		settings_button.custom_minimum_size = Vector2.ONE * (40 if compact else 44)
		budget.set_compact(compact)
		order_panel.custom_minimum_size.y = 40
		_sword.custom_minimum_size = Vector2.ONE * (20 if compact else 24)
	height = maxi(height, ceili(_strip.get_combined_minimum_size().y))

	_strip.position = Vector2(margin, top)
	_strip.size = Vector2(maxf(_strip.get_combined_minimum_size().x, right - margin), height)

	budget.popup.custom_minimum_size.x = 145 if compact else 170
	budget.popup.reset_size()
	budget.popup.position = (_strip.position + Vector2(budget.position.x, budget.position.y+budget.size.y+4)).round()

	mission_panel.custom_minimum_size.x = dock_width
	mission_panel.reset_size()
	var dock_top := (top + height + 5)
	mission_panel.position = Vector2(right - mission_panel.size.x, dock_top).round()
	if order_popup.visible:
		_sheet.custom_minimum_size.x = dock_width
		_sheet.reset_size()

		var sword_right := _strip.position.x + (order_panel.position.x + order_panel.size.x)
		var popup_right := minf(sword_right, mission_panel.position.x - 5)
		order_popup.position = Vector2(maxf(0,popup_right - _sheet.size.x), dock_top).round()
		order_popup.size = Vector2(_sheet.size.x, ceilf(_sheet.size.y * _revealed))
