extends PanelContainer
## 顶栏按缴税、净收入、未采集分段，悬停显示同一份预测的完整收支。
const Field = preload("res://battle/presentation/field_skin.gd")
const Currency = preload("res://art/currency/currency_amount.gd")
const Gauge = preload("res://battle/presentation/harvest_gauge.gd")
var tax_label := Label.new()
var loss_label := Label.new()
var popup := PanelContainer.new()
var gauge := Gauge.new()
var net_label := Label.new()
var _crystal := TextureRect.new()
var _capacity := Label.new()
var _harvest := Label.new()

func _ready() -> void:
	name = "HarvestForecast"
	mouse_default_cursor_shape = Control.CURSOR_HELP
	add_theme_stylebox_override("panel", Field.paper(12, 5))
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override("separation", 8)
	add_child(line)
	_crystal.texture = Currency.CRYSTAL
	_crystal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_crystal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_crystal.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_crystal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(_crystal)
	gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gauge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(gauge)
	popup.name = "HarvestBreakdown"
	popup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	popup.add_theme_stylebox_override("panel", Field.paper(12, 9))
	var lines := VBoxContainer.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_theme_constant_override("separation", 4)
	popup.add_child(lines)
	_amount_row(lines, "满额采集", _capacity)
	_amount_row(lines, "预计采集", _harvest)
	lines.add_child(Field.divider())
	_amount_row(lines, "本关税收", tax_label)
	tax_label.add_theme_color_override("font_color", Field.GOLD)
	_amount_row(lines, "净收入", net_label)
	_amount_row(lines, "未采集", loss_label)
	set_compact(false)

func _amount_row(lines: VBoxContainer, caption: String, amount: Label) -> void:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_child(row)
	var key := Label.new()
	key.text = caption
	key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Field.printed(key, Field.WHITE if amount == net_label else Field.FADED, Field.Types.BODY)
	row.add_child(key)
	Field.printed(amount, Field.WHITE, Field.Types.BODY)
	row.add_child(amount)

func set_compact(value: bool) -> void:
	_crystal.custom_minimum_size = Vector2.ONE * (20 if value else Field.CRYSTAL_ICON_SIZE)
	gauge.set_compact(value)

func update_amounts(tax: int, gross: int, capacity: int) -> void:
	var lost := maxi(0, capacity - gross)
	var net := gross - tax
	# 采集不足时，条内只有本次采集能抵的税，明细仍显示全额税款与实际净收支。
	gauge.set_amounts(mini(tax, gross), maxi(0, net), lost)
	_capacity.text = str(capacity)
	loss_label.text = Gauge.signed_amount(-lost)
	_harvest.text = str(gross)
	tax_label.text = Gauge.signed_amount(-tax)
	net_label.text = Gauge.signed_amount(net)
	net_label.add_theme_color_override("font_color", Field.GREEN_INK if net >= 0 else Field.BLUSH)
	accessibility_name = "水晶收支预计"
	accessibility_description = "满额采集 %d，预计采集 %d，本关税收 %s，净收入 %s，未采集 %s" % [capacity, gross, tax_label.text, net_label.text, loss_label.text]
