extends ColorRect
## 战果只读同一张账单。落框、震屏、逐行计数结束后，显示宿主提供的返回入口。
signal screen_shake(offset_px: Vector2)
signal banner_landed
signal tally_finished

const Types = preload("res://art/ui/ui_type.gd")
const RoundCard = preload("res://battle/presentation/battle_round_card.gd")
const Book = RoundCard.Book
const Palette = RoundCard.Palette
const CurrencyAmount = preload("res://art/currency/currency_amount.gd")
const LandingImpact = preload("res://art/ui/landing_impact.gd")
const FloatText = preload("res://art/ui/float_text_effect.gd")
const Rewards = preload("res://levels/mission_rewards.gd")
const RewardItem := preload("res://art/ui/reward_item.gd")
const Economy = preload("res://economy/balance.gd")
const Collector = preload("res://battle/units/crystal_collector.gd")
const COIN_PILE := preload("res://battle/art/settlement/interest-coins.png")
const TAX_CROWN := preload("res://battle/art/settlement/tax-crown.png")
const BLUEPRINT := RewardItem.BLUEPRINT
const CREST := preload("res://art/crests/crest_common_color.png")
const FONT = RoundCard.PIXEL_FONT
const PAPER_INK := Palette.CANVAS
const GREEN_INK := Color("#315c50")
const BROWN_INK := Color("#594c38")
const DROP_TIME := 0.23
const LINE_TIME := 0.31

class LedgerRow extends HBoxContainer:
	var heading := RichTextLabel.new()
	var source_icon: TextureRect
	var counter: CurrencyAmount
	var target := 0
	var items: Array[HBoxContainer] = []

	func reveal(fraction: float) -> void:
		modulate.a = minf(1.0, fraction * 3.0)
		if counter:
			counter.set_amount(roundi(target * fraction))
		for i in items.size():
			var progress := clampf(fraction * items.size() - i, 0.0, 1.0)
			items[i].modulate.a = minf(progress * 2.0, 1.0)
			var art := items[i].get_child(0) as TextureRect
			art.pivot_offset = art.size * 0.5
			art.scale = Vector2.ONE * (1.0 + 0.13 * sin(PI * progress))

	func land() -> void:
		reveal(1.0)
		if counter and target != 0:
			counter.pulse_digits()

@onready var outcome_label: Label = %Outcome
@onready var detail_label: Label = %Detail
@onready var sheet: VBoxContainer = %Sheet
var running := false
var _rows: Array[LedgerRow] = []
var _return_button: Button
var _sequence: Tween
var _fall := 0.0
var _impact_px := Vector2.ZERO
var _compact := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	focus_mode = Control.FOCUS_ALL
	theme = Theme.new()
	theme.default_font = FONT
	theme.default_font_size = 12
	%LeftSword.texture = Book.weapon_plate("weapon_sword")
	%RightSword.texture = %LeftSword.texture
	%TitlePlate.get_node("BannerArt").add_theme_stylebox_override("panel", Book.style(&"banner"))
	var paper_art := Book.paper_frame(Book.RECIPE)
	%Paper.add_child(paper_art)
	%Paper.move_child(paper_art, 0)
	Book.set_rule(%Rule)
	Book.set_rule(%TotalRule)
	Book.set_rule(%RewardRule)
	detail_label.add_theme_color_override("font_color", BROWN_INK)
	sheet.custom_minimum_size.x = 476
	sheet.minimum_size_changed.connect(_place)
	resized.connect(_place)

func present(receipt: Dictionary, stage: String, completed: int, limit: int, reason: String,
		goal_count: int, portraits: Array[Texture2D], back: Button) -> void:
	if visible: return
	var won: bool = receipt.outcome == &"victory"
	outcome_label.text = "战斗胜利" if won else "战斗失败"
	outcome_label.add_theme_color_override("font_color", Palette.COIN_TEXT if won else Palette.WARN_BORDER)
	detail_label.text = "%s · 已守住 %d/%d 回合" % [stage, completed, limit]
	if not won:
		detail_label.text += " · " + reason
	for portrait in portraits:
		var face := TextureRect.new()
		face.texture = portrait
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.custom_minimum_size = Vector2(32, 36)
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		%Survivors.add_child(face)

	var collector := AtlasTexture.new()
	collector.atlas = Collector.ATLAS
	# 工作图集第一帧，紧贴管道和底座裁去透明留白。
	collector.region = Rect2(14, 19, 46, 68)
	collector.filter_clip = true
	_add_amount("采集所得", "%d/%d 台" % [receipt.surviving, receipt.deployed], collector, receipt.harvest)
	if receipt.opening_balance >= 0:
		_add_amount("存款利息", "本金 %d" % receipt.opening_balance, COIN_PILE, receipt.interest)
	_add_amount("国王税收", "", TAX_CROWN, -receipt.tax)
	if not receipt.get("lost_crests", []).is_empty():
		_new_row("遗失纹章", "、".join(receipt.lost_crests), %Entries, CREST)
	var net := Economy.net_crystals(receipt)
	var balance_note := ""
	if receipt.opening_balance >= 0:
		var balance: int = receipt.opening_balance + net
		balance_note = "税后余额 %d" % balance if balance >= 0 else "待补税款 %d" % -balance
	_add_amount("本次净收益" if receipt.opening_balance >= 0 else "净收益预览", balance_note, null, net, true)
	_add_rewards(receipt, goal_count)
	_return_button = back
	if back:
		back.reparent(%Actions, false)
		back.custom_minimum_size = Vector2(174, 40)
		back.add_theme_font_override("font", FONT)
		back.add_theme_font_size_override("font_size", Types.BODY)
		back.add_theme_constant_override("outline_size", 0)
		for state in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled"]:
			var art: StringName = &"pressed" if state == &"hover_pressed" else state
			back.add_theme_stylebox_override(state, Book.style(&"brass", art, 12, 3))
		back.add_theme_stylebox_override("focus", Book.style(&"focus", &"focus"))
		for ink in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_focus_color"]:
			back.add_theme_color_override(ink, PAPER_INK)
		back.hide()
	else:
		%Actions.hide()
	show()
	grab_focus()
	running = true
	_place()
	if DisplayServer.accessibility_should_reduce_animation():
		finish_tally()
		return
	_sequence = create_tween().set_ignore_time_scale(true)
	_sequence.tween_method(_set_fall, 0.0, 1.0, DROP_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_sequence.tween_method(_shake, 0.0, 1.0, LandingImpact.DURATION)
	for row in _rows:
		var duration := LINE_TIME + 0.12 * maxi(0, row.items.size() - 1)
		_sequence.tween_method(row.reveal, 0.0, 1.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_sequence.tween_callback(row.land)
		_sequence.tween_interval(0.075)
	_sequence.tween_callback(_finish)

func _icon(texture: Texture2D, extent: int) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = texture
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.custom_minimum_size = Vector2.ONE * extent
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon

func _new_row(caption: String, note: String, parent: VBoxContainer, art: Texture2D = null) -> LedgerRow:
	var row := LedgerRow.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	if art:
		row.source_icon = _icon(art, 40)
		row.add_child(row.source_icon)
	_wave_text(row.heading, caption)
	row.add_child(row.heading)
	if parent != %Rewards:
		var detail := _paper_label(note, BROWN_INK)
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(detail)
	row.modulate.a = 0
	_rows.append(row)
	return row

func _add_amount(caption: String, note: String, art: Texture2D, value: int, total := false) -> void:
	var row := _new_row(caption, note, %Total if total else %Entries, art)
	var ink := GREEN_INK
	if value < 0: ink = Palette.WARN_FACE
	row.target = value
	row.counter = CurrencyAmount.new(&"dust", 32 if total else 16, 36 if total else 24, ink, str(value).length())
	row.add_child(row.counter)

func _add_rewards(receipt: Dictionary, goal_count: int) -> void:
	var chest: Dictionary = receipt.get("chest", {})
	var mission_rewards: Dictionary = receipt.mission_rewards
	if not mission_rewards.is_empty() or (goal_count > 0 and chest.is_empty()):
		_add_reward_row(mission_rewards, false, receipt.goals, goal_count)
	if not chest.is_empty():
		_add_reward_row(chest, true)
	%Rewards.visible = %Rewards.get_child_count() > 0
	%RewardRule.visible = %Rewards.visible

func _add_reward_row(rewards: Dictionary, from_chest: bool, goals := PackedStringArray(), goal_count := 0) -> void:
	var row := _new_row("宝箱奖励" if from_chest else "任务奖励", "", %Rewards)
	var flow := HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", 14)
	flow.add_theme_constant_override("v_separation", 2)
	flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(flow)
	if rewards.is_empty(): flow.add_child(_paper_label("无", BROWN_INK))
	for id: String in rewards:
		var item := HBoxContainer.new()
		item.name = id.replace(":", "_")
		item.add_theme_constant_override("separation", 3)
		item.mouse_filter = Control.MOUSE_FILTER_PASS
		var quantity: int = rewards[id]
		var count_text := RewardItem.quantity_text(id, quantity) if from_chest else "×%d" % quantity
		item.accessibility_name = "%s %s" % [Rewards.title(id), count_text]
		item.tooltip_text = item.accessibility_name
		if not from_chest and goal_count > 0:
			item.tooltip_text += "\n附加目标 %d/%d" % [goals.size(), goal_count]
			if not goals.is_empty(): item.tooltip_text += "\n" + "、".join(goals)
		flow.add_child(item)
		row.items.append(item)
		item.add_child(RewardItem.icon(id, 32))
		var count := RichTextLabel.new()
		_wave_text(count, count_text)
		item.add_child(count)

func _wave_text(label: RichTextLabel, caption: String) -> void:
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.fit_content = true
	label.scroll_active = false
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("normal_font", FONT)
	label.add_theme_font_size_override("normal_font_size", 12)
	label.add_theme_color_override("default_color", PAPER_INK)
	label.custom_minimum_size.y = 22
	if not DisplayServer.accessibility_should_reduce_animation():
		label.push_customfx(FloatText.new(1.5), {})
	label.add_text(caption)

func _paper_label(caption: String, ink: Color) -> Label:
	var label := Label.new()
	label.text = caption
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", ink)
	return label

func _set_fall(progress: float) -> void:
	var landed := _fall < 1.0 and progress >= 1.0
	_fall = progress
	_place()
	if landed:
		preload("res://art/audio/game_sfx.gd").play(self, &"heavy_land")
		banner_landed.emit()

func _shake(progress: float) -> void:
	_impact_px = LandingImpact.offset(progress, sheet.scale)
	screen_shake.emit(_impact_px)
	_place()

func _place() -> void:
	if not visible or not is_node_ready(): return
	var compact := size.y < 500
	if compact != _compact:
		_compact = compact
		_set_compact(compact)
	var natural := sheet.get_combined_minimum_size().max(Vector2.ONE)
	var fit := minf((size.x - 16) / natural.x, (size.y - 16) / natural.y)
	var factor := clampf(fit, 0.1, 1.0)
	sheet.size = natural
	sheet.scale = Vector2.ONE * factor
	var at := (size - natural * factor) * 0.5
	at.y = lerpf(-natural.y * factor - 4.0, at.y, _fall)
	sheet.position = at.round() + _impact_px

func _set_compact(compact: bool) -> void:
	# 小视口优先保住 12 像素中文字的原生尺寸。只有仍放不下时才整体缩放。
	%LeftSword.get_parent().custom_minimum_size.y = 54 if compact else 84
	for sword: TextureRect in [%LeftSword, %RightSword]:
		sword.size = Vector2(44, 88) if compact else Vector2(64, 128)
		sword.pivot_offset = Vector2(22, 72) if compact else Vector2(32, 106)
	%RightSword.offset_left = -84 if compact else -104
	%RightSword.offset_right = -40
	%TitlePlate.offset_top = 16 if compact else 32
	%TitlePlate.offset_bottom = 58 if compact else 90
	outcome_label.add_theme_font_size_override("font_size", Types.DISPLAY)
	var margins := %Paper.get_node("Margins") as MarginContainer
	margins.add_theme_constant_override("margin_top", 8 if compact else 16)
	margins.add_theme_constant_override("margin_bottom", 16 if compact else 20)
	%Actions.custom_minimum_size.y = 36 if compact else 54
	if _return_button:
		_return_button.custom_minimum_size.y = 30 if compact else 40
		_return_button.add_theme_font_size_override("font_size", Types.BODY)
	for row in _rows:
		var total := row.get_parent() == %Total
		if row.source_icon: row.source_icon.custom_minimum_size = Vector2.ONE * (24 if compact else 40)
		for item in row.items:
			(item.get_child(0) as TextureRect).custom_minimum_size = Vector2.ONE * (24 if compact else 32)
		if row.counter:
			row.counter.set_digit_size(Types.HEADING if total else Types.BODY)
			row.counter.icon.custom_minimum_size = Vector2.ONE * (32 if total and not compact else 16)

func finish_tally() -> void:
	if not running: return
	if _sequence: _sequence.kill()
	_set_fall(1.0)
	_shake(1.0)
	for row in _rows: row.reveal(1.0)
	_finish()

func _finish() -> void:
	running = false
	if _return_button:
		_return_button.show()
		%Actions.notification(Container.NOTIFICATION_SORT_CHILDREN)
		_return_button.grab_focus()
	tally_finished.emit()

func _gui_input(event: InputEvent) -> void:
	if not running: return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if not event.pressed and not event.canceled: finish_tally()
	elif event.is_action(&"ui_accept"):
		accept_event()
		if not event.is_pressed(): finish_tally()
