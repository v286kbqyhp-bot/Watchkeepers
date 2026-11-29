extends Node2D
## 平面准星：圆环固定，四条笔直短线沿棋盘轴向同步内外呼吸。
const RADIUS := 17.0
const STROKE := 2.0
var breath_time := 0.0

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		breath_time = 0.0
		return
	breath_time = fmod(breath_time + delta, 1.8)
	queue_redraw()

func _draw() -> void:
	var red := Color(1.0, 0.08, 0.10, 1.0)
	draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 128, red, STROKE, true)
	# 只平移短线，不弯曲、不旋转、不改变长度或透明度。
	var shift := -1.5 * cos(TAU * breath_time / 1.8)
	for quadrant in range(4):
		var axis := Vector2.from_angle(PI * 0.25 + quadrant * PI * 0.5)
		draw_line(axis * (10.0 + shift), axis * (23.0 + shift), red, STROKE, true)

