extends Line2D
## 以角色脚底为原点。按参考图中 58 像素的圆钮折算到本作 44 像素的按钮坐标。
const TIP := Vector2(-65, -54)
const BEND := Vector2(-70, -25)
const LOWER_LEFT := Vector2(-56, 26)
const LOWER_RIGHT := Vector2(65, 24)
const MIN_SLOT_DISTANCE := 50.0 # 44 像素圆钮之间保留 6 像素银线。

var slots := PackedVector2Array()
var bounds := Rect2()
var _path := Curve2D.new()
var _rise := -1.0
var _side_clearance := -1.0

func _init() -> void:
	hide()
	default_color = Color("#a7b4bb")
	width = 4.5
	antialiased = true
	# 从身体左侧的细尖绕过脚前，到脚的右下方收住。第四枚按钮使用左侧转折点。
	_path.bake_interval = 2.0
	_path.add_point(TIP, Vector2.ZERO, Vector2(-3, 8))
	_path.add_point(BEND, Vector2(0, -10), Vector2(0, 21))
	# 两侧圆钮避开等距棋盘相邻格的中心，留出直接选择与移动的落点。
	_path.add_point(LOWER_LEFT, Vector2(-10, -16), Vector2(14, 15))
	_path.add_point(Vector2(5, 53), Vector2(-21, 0), Vector2(21, 0))
	_path.add_point(LOWER_RIGHT, Vector2(-16, 16))
	var taper := Curve.new()
	taper.add_point(Vector2.ZERO)
	taper.add_point(Vector2(_path.get_closest_offset(_path.get_point_position(2)) / _path.get_baked_length(), 1.0))
	taper.add_point(Vector2.ONE)
	width_curve = taper

func set_layout(count: int, body_height: float, side_clearance: float) -> void:
	# 原图的弧尖约到脚底至头顶的 58%。小窗保留按钮点击面积，只压低脚底以上的弧段。
	var rise := clampf(body_height * 0.58, 0.0, -TIP.y)
	if slots.size() == count and is_equal_approx(rise, _rise) and is_equal_approx(side_clearance, _side_clearance): return
	_rise = rise
	_side_clearance = side_clearance
	# 圆钮放大后，两端沿原弧线的方向避开相邻格的中心。
	var left := LOWER_LEFT * maxf(1.0, side_clearance / absf(LOWER_LEFT.x))
	var right := LOWER_RIGHT * maxf(1.0, side_clearance / LOWER_RIGHT.x)
	_path.set_point_position(2, left)
	_path.set_point_position(4, right)
	var bend_y := maxf(BEND.y, -rise * 0.8)
	var dy := left.y - bend_y
	var min_dx := sqrt(maxf(0.0, MIN_SLOT_DISTANCE * MIN_SLOT_DISTANCE - dy * dy))
	var bend_x := minf(BEND.x, left.x - min_dx)
	_path.set_point_position(0, Vector2(TIP.x + bend_x - BEND.x, -rise))
	_path.set_point_position(1, Vector2(bend_x, bend_y))
	var handle := (rise + bend_y) * 0.5
	_path.set_point_out(0, Vector2(-3, minf(8, handle)))
	_path.set_point_in(1, Vector2(0, -minf(10, handle)))
	points = _path.get_baked_points()
	bounds = Rect2(points[0], Vector2.ZERO)
	for point in points:
		bounds = bounds.expand(point)
	bounds = bounds.grow(width * 0.5)
	slots.resize(count)
	for i in count:
		slots[i] = _path.get_point_position(_path.point_count - count + i)
