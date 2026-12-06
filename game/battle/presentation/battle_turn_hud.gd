extends Control
## 战斗顶栏。右侧任务清单按内容收紧，回合详情单独悬停展开。
signal order_hover_changed
const Field = preload("res://battle/presentation/field_skin.gd")
const BookPopup := preload("res://art/ui/book_popup.gd")
const HarvestStrip = preload("res://battle/presentation/harvest_strip.gd")
const MissionObjectives = preload("res://battle/presentation/mission_objectives.gd")

const RoundCard = preload("res://battle/presentation/battle_round_card.gd")
const Book = RoundCard.Book
const Settlement = preload("res://battle/presentation/battle_settlement.gd")
const SETTLEMENT_SCENE = preload("res://battle/presentation/battle_settlement.tscn")
const ChestReveal := preload("res://battle/presentation/chest_reveal.gd")
const DROP_SECONDS := 0.16
const DisplayOptions = preload("res://title/display_options.gd")
const FieldDisplaySettings := preload("res://battle/presentation/field_display_settings.gd")

var preferences_path := DisplayOptions.DEFAULT_PATH
var settings_button := BookPopup.settings_entry("BattleSettingsButton", open_settings)
var settings_overlay := FieldDisplaySettings.new("BattleSettings")
var display_options: DisplayOptions
var budget := HarvestStrip.new()
var tax_label: Label:
	get: return budget.tax_label
var yield_label: Label:
	get: return budget.net_label
var mission_panel := MissionObjectives.new()
var round_popup := PanelContainer.new()
var round_hovered := false
var _round_tip := Label.new()
var _sword: TextureRect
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
var chest_reveal: ChestReveal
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
	_strip.add_child(settings_button)
	budget.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_strip.add_child(budget)
	add_child(budget.popup)
	budget.popup.hide()
	budget.mouse_entered.connect(func(): budget.popup.visible = not settings_overlay.visible)
	budget.mouse_exited.connect(budget.popup.hide)
	_strip.add_spacer(false).mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	add_child(mission_panel)
	round_popup.name = "RoundBreakdown"
	round_popup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	round_popup.add_theme_stylebox_override("panel", Field.paper(9, 4))
	add_child(round_popup)
	round_panel.details.reparent(round_popup)
	RoundCard.style_label(round_panel.details, _round_tip, Field.Types.CAPTION, Field.FADED)
	for label in [_round_tip, round_panel.stage_label, round_panel.remaining_label]:
		Field.printed(label, Field.FADED)
	_round_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	round_popup.hide()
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
	budget.update_amounts(tax, harvest, capacity)

## 单条审阅入口；后续首次触发及存档记忆在作者验收后接入。
func show_harvest_guide() -> CanvasLayer:
	return show_battle_guides(["harvest"])

func show_battle_guides(lessons: Array) -> CanvasLayer:
	if get_viewport().has_meta(&"spotlight_guide"):
		var current: CanvasLayer = get_viewport().get_meta(&"spotlight_guide")
		if is_instance_valid(current): return current
	var guide := preload("res://battle/presentation/battle_guide.gd").new()
	add_child(guide)
	guide.present(self, lessons)
	return guide

func set_mission(level: Resource) -> void:
	mission_panel.set_mission(level.mission)
	_round_tip.text = level.mission.opening_tip if level.mission != null else ""
	_round_tip.visible = not _round_tip.text.is_empty()

func set_round_hovered(value: bool) -> void:
	if round_hovered == value or (value and (settings_overlay.visible or not round_panel.is_visible_in_tree())): return
	round_hovered = value
	round_popup.visible = value

func clear_hover() -> void:
	set_order_hovered(false)
	set_round_hovered(false)
	budget.popup.hide()

func _build_settings() -> void:
	settings_overlay.mount(self)
	display_options = settings_overlay.options
	settings_overlay.closed.connect(settings_button.grab_focus)
	settings_overlay.visibility_changed.connect(func():
		result_panel.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED if settings_overlay.visible else Control.FOCUS_BEHAVIOR_INHERITED
	)

func open_settings() -> void:
	clear_hover()
	get_parent().move_child(self, -1)
	settings_overlay.open(preferences_path)

func close_settings() -> void:
	settings_overlay.close()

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
	budget.hide()
	round_panel.hide()
	order_panel.hide()
	mission_panel.hide()
	order_popup.hide()
	move_child(_strip, -1)

func reveal_chest(contents: Dictionary) -> void:
	if contents.is_empty(): return
	chest_reveal = ChestReveal.new()
	settings_button.hide()
	add_child(chest_reveal)
	chest_reveal.present(contents)
	await chest_reveal.finished
	chest_reveal.hide()
	chest_reveal.queue_free()
	chest_reveal = null
	settings_button.show()

func set_order_hovered(value: bool) -> void:
	if order_hovered == value or (value and (settings_overlay.visible or not order_panel.is_visible_in_tree())): return
	order_hovered = value
	order_label.add_theme_color_override("font_color", Field.GOLD if value else Field.WHITE)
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
	var popup_width := 176 if compact else 236
	var top := 6 if compact else 12
	if _last_layout != int(compact):
		_last_layout = int(compact)
		_strip.add_theme_constant_override("separation", 8 if compact else 12)
		round_panel.custom_minimum_size.x = 84 if compact else 142
		settings_button.custom_minimum_size = Vector2.ONE * (40 if compact else 44)
		budget.set_compact(compact)
		mission_panel.set_compact(compact)
		order_panel.custom_minimum_size.y = 32
		_sword.custom_minimum_size = Vector2.ONE * (20 if compact else 24)
	height = maxi(height, ceili(_strip.get_combined_minimum_size().y))
	_strip.position = Vector2(margin, top)
	_strip.size = Vector2(maxf(_strip.get_combined_minimum_size().x, right - margin), height)
	budget.popup.custom_minimum_size.x = 145 if compact else 170
	budget.popup.reset_size()
	budget.popup.position = (_strip.position + Vector2(budget.position.x, budget.get_rect().end.y + 4)).round()

	var dock_top := top + height + 5
	var round_popup_top := float(dock_top)
	if mission_panel.visible:
		mission_panel.reset_size()
		mission_panel.position = Vector2(right - mission_panel.size.x, dock_top).round()
		round_popup_top = mission_panel.get_rect().end.y + 3
	if round_hovered:
		round_popup.custom_minimum_size.x = popup_width
		round_popup.reset_size()
		round_popup.position = Vector2(right - round_popup.size.x, round_popup_top).round()
	if order_popup.visible:
		_sheet.custom_minimum_size.x = popup_width
		_sheet.reset_size()
		var popup_right := _strip.position.x + order_panel.get_rect().end.x
		if mission_panel.visible:
			popup_right = minf(popup_right, mission_panel.position.x - 5)
		order_popup.position = Vector2(maxf(0, popup_right - _sheet.size.x), dock_top).round()
		order_popup.size = Vector2(_sheet.size.x, ceilf(_sheet.size.y * _revealed))
