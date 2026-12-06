extends PanelContainer
## 右侧任务框显示本关的存活要求和有奖励的额外任务。
const Field = preload("res://battle/presentation/field_skin.gd")
const Mission = preload("res://levels/island_mission.gd")
const Economy = preload("res://economy/prototype.tres")
const RewardItem = preload("res://art/ui/reward_item.gd")

var title := Label.new()
var rows := GridContainer.new()

func _ready() -> void:
	name = "MissionDock"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var font := FontVariation.new()
	font.base_font = Field.FONT
	font.spacing_top = -1
	font.spacing_bottom = -1
	theme = Theme.new()
	theme.set_font("font", "Label", font)
	theme.set_color("font_color", "Label", Field.WHITE)
	set_compact(false)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 0)
	add_child(column)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_theme_color_override("font_color", Field.GOLD)
	title.text = "任务"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	rows.columns = 2
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override("h_separation", 5)
	rows.add_theme_constant_override("v_separation", 0)
	column.add_child(rows)

func set_compact(compact: bool) -> void:
	theme.set_font_size("font_size", "Label", 11 if compact else Field.Types.CAPTION)
	add_theme_stylebox_override("panel", Field.paper(7, 2 if compact else 3))

func set_mission(mission: Mission) -> void:
	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	if mission != null:
		if mission.require_party_survival:
			_add_row("全员存活", "", 0)
		for goal in mission.bonus_goals:
			var requirement := mission.goal_text(goal)
			if not requirement.is_empty():
				var item := mission.reward_item(goal)
				_add_row(requirement, item, Economy.objective_items(mission.reward_for(goal))[item])
	visible = rows.get_child_count() > 0

func _add_row(requirement: String, item: String, quantity: int) -> void:
	var description := Label.new()
	description.mouse_filter = Control.MOUSE_FILTER_IGNORE
	description.text = requirement
	description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_child(description)
	var reward := HBoxContainer.new()
	reward.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reward.alignment = BoxContainer.ALIGNMENT_END
	reward.add_theme_constant_override("separation", 2)
	rows.add_child(reward)
	if quantity <= 0: return
	reward.accessibility_name = "%s ×%d" % [Mission.Rewards.title(item), quantity]
	var amount := Label.new()
	amount.text = "×%d" % quantity
	if item == Mission.Rewards.NEW_LEGENDARY:
		amount.text = "传奇纹章 " + amount.text
		amount.tooltip_text = reward.accessibility_name
	else:
		amount.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var icon := Field.Book.icon(&"coin", 12) if item == Mission.Rewards.COIN else RewardItem.icon(item, 12)
		icon.custom_minimum_size = Vector2(11, 11)
		reward.add_child(icon)
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	reward.add_child(amount)
