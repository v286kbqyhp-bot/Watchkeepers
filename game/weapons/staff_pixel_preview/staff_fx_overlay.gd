extends Node2D
## 像素风动态特效层（在 128x128 逻辑像素空间内绘制，与法杖本体严格共享同一像素网格）。
## 支持前后分层：
##   - is_back_layer = true : 绘制在法杖背后（柔和阶梯光晕、挥杖月牙弧光），绝不糊住宝石切面
##   - is_back_layer = false: 绘制在法杖前方（蓄力聚能星屑、释放瞬间锐利十字星芒）

@export var is_back_layer := false

var fx_enabled := true
var gem_pos := Vector2(64.0, 48.0)
var charge := 0.0
var flash := 0.0
var phase := "idle"
var time_sec := 0.0
var trail_points: Array[Vector2] = []


func update_state(
	p_gem_pos: Vector2,
	p_charge: float,
	p_flash: float,
	p_phase: String,
	p_time: float,
	p_enabled: bool,
	p_trail: Array[Vector2]
) -> void:
	gem_pos = p_gem_pos
	charge = p_charge
	flash = p_flash
	phase = p_phase
	time_sec = p_time
	fx_enabled = p_enabled
	trail_points = p_trail
	queue_redraw()


func _draw() -> void:
	if not fx_enabled:
		return

	var c := gem_pos.floor()

	if is_back_layer:
		_draw_back_fx(c)
	else:
		_draw_front_fx(c)


func _draw_back_fx(c: Vector2) -> void:
	# 1. 位于法杖背后的三层克制像素辉光（衬托通透感，绝不遮盖前方宝石切面）
	var halo_strength := clampf(0.08 + charge * 0.32 + flash * 0.38, 0.0, 0.72)
	if halo_strength > 0.05:
		var r3 := int(round(10.0 + charge * 6.0 + flash * 6.0))
		var r2 := int(round(7.0 + charge * 4.0 + flash * 4.0))
		var r1 := int(round(4.0 + charge * 2.0 + flash * 2.0))
		_draw_pixel_disc(c, r3, Color(0.42, 0.14, 0.85, halo_strength * 0.16))
		_draw_pixel_disc(c, r2, Color(0.62, 0.28, 0.98, halo_strength * 0.24))
		_draw_pixel_disc(c, r1, Color(0.84, 0.62, 1.0, halo_strength * 0.28))

	# 2. 挥出瞬间流畅的像素风月牙斩击弧光（二次贝塞尔插值，由细渐粗、无折线硬角）
	if phase == "cast" and trail_points.size() >= 3:
		var p_start := trail_points[0]
		var p_mid := trail_points[trail_points.size() - 2]
		var p_end := trail_points[trail_points.size() - 1]
		# 向上轻微拱起控制点，还原真实挥杖圆弧
		var ctrl := p_mid + Vector2(6.0, -10.0)
		var arc_alpha := clampf(0.45 + flash * 0.55, 0.0, 1.0)
		var samples := 22
		var prev_pt := p_start
		for i in range(1, samples + 1):
			var t := float(i) / float(samples)
			var omt := 1.0 - t
			var pt := omt * omt * p_start + 2.0 * omt * t * ctrl + t * t * p_end
			# 尾端淡细，前端接近宝石处最亮最厚
			var seg_alpha := pow(t, 1.35) * arc_alpha
			var outer_w := 3 if t > 0.55 else (2 if t > 0.25 else 1)
			var col_outer := Color(0.56, 0.22, 0.96, seg_alpha * 0.68)
			var col_core := Color(0.95, 0.88, 1.0, seg_alpha * 0.96)
			_draw_pixel_line(prev_pt, pt, col_outer, outer_w)
			if t > 0.22:
				_draw_pixel_line(prev_pt, pt, col_core, 1)
			prev_pt = pt


func _draw_front_fx(c: Vector2) -> void:
	# 1. 蓄力聚能星屑（6 颗 1px 像素点沿螺旋轨道汇向宝石）
	if (phase == "raise" or phase == "charge") and charge > 0.15:
		var count := 6
		for i in range(count):
			var seed_phase := float(i) / float(count)
			var cycle := fposmod(time_sec * 1.6 + seed_phase, 1.0)
			var radius := lerpf(19.0, 4.0, cycle) * (0.65 + charge * 0.45)
			var angle := seed_phase * TAU + cycle * 2.1 + time_sec * 0.8
			var pt := (c + Vector2(cos(angle), sin(angle)) * radius).floor()
			var alpha := sin(cycle * PI) * clampf(charge * 1.1, 0.0, 1.0)
			var col := Color(0.96, 0.88, 1.0, alpha) if i % 2 == 0 else Color(0.72, 0.40, 1.0, alpha)
			draw_rect(Rect2(pt, Vector2(1.0, 1.0)), col)

	# 2. 释放瞬间锐利十字星芒（极细 1px 臂，不遮挡宝石切面）
	if flash > 0.42:
		var arm := int(round(4.0 + flash * 8.0))
		var wing_col := Color(0.78, 0.48, 1.0, clampf(flash * 0.60, 0.0, 1.0))
		var core_col := Color(1.0, 0.96, 1.0, clampf(flash * 0.88, 0.0, 1.0))
		# 留出中心 2px 不画实心覆盖，避免糊掉宝石正中心切面
		var gap := 2
		if arm > gap:
			draw_rect(Rect2(Vector2(c.x - arm, c.y), Vector2(arm - gap, 1)), wing_col)
			draw_rect(Rect2(Vector2(c.x + gap + 1, c.y), Vector2(arm - gap, 1)), wing_col)
			draw_rect(Rect2(Vector2(c.x, c.y - arm), Vector2(1, arm - gap)), wing_col)
			draw_rect(Rect2(Vector2(c.x, c.y + gap + 1), Vector2(1, arm - gap)), wing_col)
		var core_arm := maxi(gap + 1, arm / 2)
		draw_rect(Rect2(Vector2(c.x - core_arm, c.y), Vector2(core_arm - gap, 1)), core_col)
		draw_rect(Rect2(Vector2(c.x + gap + 1, c.y), Vector2(core_arm - gap, 1)), core_col)
		draw_rect(Rect2(Vector2(c.x, c.y - core_arm), Vector2(1, core_arm - gap)), core_col)
		draw_rect(Rect2(Vector2(c.x, c.y + gap + 1), Vector2(1, core_arm - gap)), core_col)


func _draw_pixel_disc(center: Vector2, radius: int, col: Color) -> void:
	if radius <= 0 or col.a <= 0.01:
		return
	var r2 := radius * radius
	for dy in range(-radius, radius + 1):
		var span := int(floor(sqrt(float(maxi(0, r2 - dy * dy)))))
		if span >= 0:
			draw_rect(Rect2(Vector2(center.x - span, center.y + dy), Vector2(span * 2 + 1, 1)), col)


func _draw_pixel_line(a: Vector2, b: Vector2, col: Color, thickness: int) -> void:
	var steps := maxi(1, int(ceil(a.distance_to(b))))
	for s in range(steps + 1):
		var p := a.lerp(b, float(s) / float(steps)).floor()
		var half := thickness / 2
		draw_rect(Rect2(p - Vector2(half, half), Vector2(thickness, thickness)), col)
