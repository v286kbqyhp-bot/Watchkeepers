extends Node2D
## 攻击交互占位物；不承担单位属性或伤害计算。
var tint := Color(.20,.65,1.)
var selected := false
var flashing := false
var clock := 0.0
var ghost_mode := false

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()

func get_ui_head_position() -> Vector2:
	return to_global(Vector2(0, -18))

func contains(point: Vector2) -> bool:
	return Rect2(-9,-20,18,22).has_point(to_local(point))

func _draw() -> void:
	if not ghost_mode: draw_ellipse_shadow()
	if selected:
		draw_polyline(PackedVector2Array([Vector2(0,-5),Vector2(13,1),Vector2(0,7),Vector2(-13,1),Vector2(0,-5)]),Color(.7,.9,1.),1.)
	var white_mix := (0.5-0.5*cos(clock*TAU*2.5))*.95 if flashing else 0.
	draw_rect(Rect2(-8,-18,16,18),tint.lerp(Color.WHITE,white_mix))
	draw_rect(Rect2(-8,-18,16,3),tint.lightened(.2).lerp(Color.WHITE,white_mix))

func draw_ellipse_shadow() -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(-11,0),Vector2(0,-4),Vector2(11,0),Vector2(0,5)]),Color(0,0,0,.22))
