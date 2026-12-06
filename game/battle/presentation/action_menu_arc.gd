extends Line2D
## 角色脚底是对称轴，弧线沿脚前绕过，左右端收在最外侧圆钮的中心。
const HALF_WIDTH := 60.5
const END_Y := 25.0
const CENTER_Y := 53.0
const MIN_SLOT_DISTANCE := 50.0

var slots := PackedVector2Array()
var bounds := Rect2()
var _path := Curve2D.new()
var _half_width := -1.0

func _init() -> void:
	hide()
	default_color = Color("#a7b4bb")
	width = 4.5
	antialiased = true
	_path.bake_interval = 2.0

func set_layout(count: int, side_clearance: float) -> void:
	var half_width := maxf(HALF_WIDTH, side_clearance)
	if count == 4:
		half_width = maxf(half_width, 1.5 * MIN_SLOT_DISTANCE)
	if slots.size() == count and is_equal_approx(half_width, _half_width): return
	_half_width = half_width

	var left := Vector2(-half_width, END_Y)
	var middle := Vector2(0, CENTER_Y)
	var right := Vector2(half_width, END_Y)
	var end_handle := Vector2(half_width * 0.24, 15)
	var center_handle := Vector2(half_width * 0.33, 0)
	_path.clear_points()
	_path.add_point(left, Vector2.ZERO, end_handle)
	_path.add_point(middle, -center_handle, center_handle)
	_path.add_point(right, Vector2(-end_handle.x, end_handle.y))
	points = _path.get_baked_points()
	bounds = Rect2(left, Vector2(2.0 * half_width, CENTER_Y - END_Y)).grow(width * 0.5)
	if count == 4:
		var inner := _path.sample(1, 1.0 / 3.0)
		slots = PackedVector2Array([left, Vector2(-inner.x, inner.y), inner, right])
	else:
		slots = PackedVector2Array([left, middle, right])
