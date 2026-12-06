extends VBoxContainer
## 与战场收支条共用墨绿底色和填充色，累计经验对应同一条刻度。
const Combat = preload("res://battle/units/battle_combat.gd")
const Field = preload("res://battle/presentation/field_skin.gd")
const Gauge = preload("res://battle/presentation/harvest_gauge.gd")
const MILESTONES := [Combat.CREST_LEVEL_1_EXP, Combat.CREST_LEVEL_2_EXP]

var meter := ProgressBar.new()
var _labels: Array[Label] = []
var _ticks: Array[ColorRect] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 0)
	var captions := Control.new()
	captions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(captions)
	meter.accessibility_name = "纹章经验"
	meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meter.max_value = Combat.CREST_LEVEL_2_EXP
	meter.show_percentage = false
	meter.custom_minimum_size.y = 5
	var track := StyleBoxFlat.new()
	track.bg_color = Gauge.TROUGH
	var fill := StyleBoxFlat.new()
	fill.bg_color = Gauge.GREEN
	meter.add_theme_stylebox_override("background", track)
	meter.add_theme_stylebox_override("fill", fill)
	add_child(meter)
	for i in MILESTONES.size():
		var label := Label.new()
		label.text = "LV%d" % (i + 1)
		Field.printed(label, Field.MUTED, Field.Types.CAPTION)
		captions.add_child(label)
		label.reset_size()
		_labels.append(label)
		var tick := ColorRect.new()
		tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tick.color = Field.GOLD_LINE
		meter.add_child(tick)
		_ticks.append(tick)
	captions.custom_minimum_size.y = _labels[0].size.y
	meter.resized.connect(_place_marks)
	meter.value_changed.connect(_highlight_marks)
	_place_marks()
	_highlight_marks(meter.value)

func _place_marks() -> void:
	for i in MILESTONES.size():
		var x := clampf(roundf(meter.size.x * MILESTONES[i] / meter.max_value), 0, maxf(0, meter.size.x - 1))
		var label := _labels[i]
		label.position.x = maxf(0, minf(x - floorf(label.size.x / 2), meter.size.x - label.size.x))
		_ticks[i].position = Vector2(x, 0)
		_ticks[i].size = Vector2(1, meter.size.y)

func _highlight_marks(amount: float) -> void:
	for i in MILESTONES.size():
		_labels[i].add_theme_color_override("font_color", Field.GOLD if amount >= MILESTONES[i] else Field.MUTED)

func set_total(total: int) -> void:
	visible = total >= 0
	meter.value = total
