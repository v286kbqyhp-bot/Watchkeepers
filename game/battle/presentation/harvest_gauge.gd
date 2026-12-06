extends Control
## 满额产量从左到右分为本次采集用于缴税的部分、税后净收入、未采集量。
const Field = preload("res://battle/presentation/field_skin.gd")
const GREEN := Color("#5cc276")
const GRAY := Color("#6a7069")
const FILLS := [Field.GOLD, GREEN, GRAY]
const SHADOWS := [Field.GOLD_LINE, Color("#3d8c54"), Color("#4c524c")]
const TROUGH := Color("#0f1714")
const GOLD_TRIM := Color("#8c7c52")
const BORDER := 2
const LABEL_PADDING := 7

var tax_label := Label.new()
var net_label := Label.new()
var loss_label := Label.new()
var _labels: Array[Label] = [tax_label, net_label, loss_label]
var _tax_paid := 0
var _net_income := 0
var lost := 0
var _compact := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for label in _labels:
		Field.printed(label, Field.WHITE if label == loss_label else Field.INK, Field.Types.EMPHASIS)
		add_child(label)
	resized.connect(_layout_labels)
	set_compact(_compact)

func set_compact(compact: bool) -> void:
	_compact = compact
	custom_minimum_size = Vector2(172, 29) if compact else Vector2(248, 30)
	_layout_labels()

static func signed_amount(value: int) -> String:
	if value < 0: return "−%d" % -value
	if value > 0: return "+%d" % value
	return "0"

func set_amounts(tax_paid: int, net_income: int, uncollected: int) -> void:
	_tax_paid = tax_paid
	_net_income = net_income
	lost = uncollected
	tax_label.text = signed_amount(-tax_paid)
	net_label.text = signed_amount(net_income)
	loss_label.text = signed_amount(-uncollected)
	_layout_labels()
	queue_redraw()

func _segment_widths() -> Vector3i:
	var width := floori(size.x) - BORDER * 2
	var total := _tax_paid + _net_income + lost
	if total == 0 or width < 3:
		return Vector3i.ZERO
	# 共用累计分界点，取整后仍铺满内槽，每个非零段至少保留一个像素。
	var net_min := mini(_net_income, 1)
	var loss_min := mini(lost, 1)
	var tax_end := clampi(roundi(float(width) * _tax_paid / total), mini(_tax_paid, 1), width - net_min - loss_min)
	var net_end := clampi(roundi(float(width) * (_tax_paid + _net_income) / total), tax_end + net_min, width - loss_min)
	return Vector3i(tax_end, net_end - tax_end, width - net_end)

func _layout_labels() -> void:
	if not tax_label.is_inside_tree(): return
	var widths := _segment_widths()
	var x := BORDER
	for i in _labels.size():
		var label := _labels[i]
		label.reset_size()
		label.visible = widths[i] >= label.size.x + 2 * LABEL_PADDING
		label.position = Vector2(x + (widths[i] - label.size.x) * 0.5, (size.y - label.size.y) * 0.5).round()
		x += widths[i]

func _draw() -> void:
	var w := floori(size.x)
	var h := floori(size.y)
	if w <= 6 or h <= 4: return
	draw_rect(Rect2(0, 1, w, h - 2), Field.INK)
	draw_rect(Rect2(1, 0, w - 2, h), Field.INK)
	draw_rect(Rect2(1, 1, w - 2, h - 2), GOLD_TRIM)
	var inner_h := h - 2 * BORDER
	draw_rect(Rect2(BORDER, BORDER, w - 2 * BORDER, inner_h), TROUGH)
	var widths := _segment_widths()
	var x := BORDER
	for i in FILLS.size():
		var width := widths[i]
		if width == 0: continue
		draw_rect(Rect2(x, BORDER, width, inner_h), FILLS[i])
		draw_rect(Rect2(x, BORDER, width, 1), FILLS[i].lightened(0.20))
		draw_rect(Rect2(x, h - BORDER - 2, width, 2), SHADOWS[i])
		if x > BORDER and width > 1:
			draw_rect(Rect2(x, BORDER, 1, inner_h), Field.INK)
		x += width
