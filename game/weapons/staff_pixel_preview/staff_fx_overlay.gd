extends Node2D
## 像素风法杖魔法特效层（参考 MiraForge Free Pixel Portals & Runes 的 Arcane 紫罗兰奥术风格）。
## 所有特效严格锚定在法杖宝石中心，分为背光层与前景层，绝不糊住宝石切面：
##   - is_back_layer = true : 旋转像素符文魔法阵、反向双臂奥术旋涡传送门环、后半圈公转符文、紧凑挥杖月牙弧
##   - is_back_layer = false: 前半圈公转迷你像素符文、螺旋聚能星屑、释放瞬间奥术菱形爆发环与留心十字星芒

@export var is_back_layer := false
@export var fx_scale := 1.0

var fx_enabled := true
var gem_pos := Vector2(64.0, 48.0)
var charge := 0.0
var flash := 0.0
var phase := "idle"
var time_sec := 0.0
var trail_points: Array[Vector2] = []

# 4 种极简 3x3 / 3x5 像素奥术符文点阵（参考 MiraForge Rune Glyphs）
const RUNE_GLYPHS := [
	# 0: 菱晶符
	[Vector2(0, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(0, 1)],
	# 1: 尖顶奥术符
	[Vector2(0, -2), Vector2(-1, -1), Vector2(1, -1), Vector2(0, 0), Vector2(0, 1)],
	# 2: 十字星符
	[Vector2(0, -1), Vector2(-1, 0), Vector2(0, 0), Vector2(1, 0), Vector2(0, 1)],
	# 3: 双弧裂隙符
	[Vector2(-1, -1), Vector2(0, -1), Vector2(0, 0), Vector2(0, 1), Vector2(1, 1)],
]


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
	var s := fx_scale
	var energy := clampf(charge + flash * 0.65, 0.0, 1.25)

	# 1. 极克制的双层像素背光（仅烘托紫晶通透边缘，不画大面积实心圆饼）
	if energy > 0.12:
		var r_out := int(round((7.5 + charge * 4.5 + flash * 3.5) * s))
		var r_in := int(round((4.5 + charge * 2.5 + flash * 2.0) * s))
		_draw_pixel_disc(c, r_out, Color(0.32, 0.10, 0.72, clampf(energy * 0.16, 0.0, 0.22)))
		_draw_pixel_disc(c, r_in, Color(0.62, 0.28, 0.98, clampf(energy * 0.24, 0.0, 0.34)))

	# 2. MiraForge 风格：反向旋转的双臂奥术传送门旋涡环 (Arcane Portal Vortex)
	if charge > 0.14 or flash > 0.15:
		var vortex_alpha := clampf((charge * 0.85 + flash * 0.65), 0.0, 1.0)
		var r_vortex := (7.5 + charge * 5.0 + flash * 2.5) * s
		var base_rot := -time_sec * (2.6 + charge * 2.8)
		for arm in range(2):
			var arm_offset := float(arm) * PI
			var steps := 14
			for i in range(steps):
				var t := float(i) / float(steps - 1)
				var ang := base_rot + arm_offset + t * 2.15
				var rad := r_vortex * lerpf(0.68, 1.06, t)
				var pt := (c + Vector2(cos(ang), sin(ang) * 0.82) * rad).floor()
				var a := sin(t * PI) * vortex_alpha
				var col := Color(0.92, 0.78, 1.0, a * 0.92) if t > 0.55 else Color(0.54, 0.20, 0.96, a * 0.82)
				draw_rect(Rect2(pt, Vector2(1.0, 1.0)), col)

	# 3. 蓄力展开的旋转像素符文魔法阵 (Arcane Rune Circle)
	if charge > 0.28 or flash > 0.25:
		var ring_alpha := clampf((charge - 0.22) * 1.25 + flash * 0.65, 0.0, 0.95)
		var r_ring := (11.5 + charge * 5.0 + flash * 3.5) * s
		var rot := time_sec * 1.45
		var segs := 28
		for i in range(segs):
			# 像素虚线节律：每 4 个点空 1 个，形成清晰符文阵环
			if i % 4 == 3:
				continue
			var ang := rot + float(i) / float(segs) * TAU
			var pt := (c + Vector2(cos(ang), sin(ang) * 0.88) * r_ring).floor()
			var is_node := (i % 7 == 0)
			var col := Color(0.98, 0.90, 1.0, ring_alpha) if is_node else Color(0.66, 0.34, 1.0, ring_alpha * 0.78)
			draw_rect(Rect2(pt, Vector2(1.0, 1.0)), col)

		# 4 个主方位外尖角菱点（旋转魔法阵刻度）
		for k in range(4):
			var ang := rot + float(k) * PI * 0.5
			var dir := Vector2(cos(ang), sin(ang) * 0.88)
			var p1 := (c + dir * (r_ring + 1.5 * s)).floor()
			var p2 := (c + dir * (r_ring + 3.0 * s)).floor()
			draw_rect(Rect2(p1, Vector2(1.0, 1.0)), Color(0.86, 0.66, 1.0, ring_alpha * 0.90))
			draw_rect(Rect2(p2, Vector2(1.0, 1.0)), Color(0.98, 0.94, 1.0, ring_alpha * 0.72))

	# 4. 公转迷你像素符文（后半圈，在法杖背后）
	_draw_orbiting_runes(c, false)

	# 5. 挥出瞬间紧贴法杖顶端的平滑月牙斩击弧光
	if phase == "cast" and trail_points.size() >= 3:
		var p_start := trail_points[0]
		var p_mid := trail_points[trail_points.size() - 2]
		var p_end := trail_points[trail_points.size() - 1]
		var ctrl := p_mid + Vector2(5.0 * s, -8.0 * s)
		var arc_alpha := clampf(0.42 + flash * 0.58, 0.0, 1.0)
		var samples := 18
		var prev_pt := p_start
		for i in range(1, samples + 1):
			var t := float(i) / float(samples)
			var omt := 1.0 - t
			var pt := omt * omt * p_start + 2.0 * omt * t * ctrl + t * t * p_end
			var seg_alpha := pow(t, 1.35) * arc_alpha
			var outer_w := 2 if t > 0.45 else 1
			_draw_pixel_line(prev_pt, pt, Color(0.56, 0.22, 0.96, seg_alpha * 0.68), outer_w)
			if t > 0.28:
				_draw_pixel_line(prev_pt, pt, Color(0.96, 0.90, 1.0, seg_alpha * 0.95), 1)
			prev_pt = pt


func _draw_front_fx(c: Vector2) -> void:
	var s := fx_scale

	# 1. 公转迷你像素符文（前半圈，在法杖前方形成立体环绕）
	_draw_orbiting_runes(c, true)

	# 2. 蓄力聚能星屑（沿螺旋轨迹汇入法杖宝石）
	if (phase == "raise" or phase == "charge") and charge > 0.16:
		var count := 6
		for i in range(count):
			var seed_phase := float(i) / float(count)
			var cycle := fposmod(time_sec * 1.55 + seed_phase, 1.0)
			var radius := lerpf(18.0, 4.0, cycle) * (0.65 + charge * 0.42) * s
			var angle := seed_phase * TAU + cycle * 2.3 + time_sec * 0.85
			var pt := (c + Vector2(cos(angle), sin(angle) * 0.85) * radius).floor()
			var alpha := sin(cycle * PI) * clampf(charge * 1.08, 0.0, 1.0)
			var col := Color(0.98, 0.92, 1.0, alpha) if i % 2 == 0 else Color(0.72, 0.40, 1.0, alpha)
			draw_rect(Rect2(pt, Vector2(1.0, 1.0)), col)

	# 3. 释放瞬间奥术裂隙爆发环 (Arcane Blink / Rift Burst) + 留心十字星芒
	if flash > 0.30:
		var burst_r := (8.0 + (1.0 - flash) * 8.0 + flash * 5.0) * s
		var burst_a := clampf(flash * 0.95, 0.0, 1.0)
		# 八角像素奥术冲击环（仅在法杖宝石四周爆发）
		var corners := [
			Vector2(0, -1), Vector2(0.72, -0.72), Vector2(1, 0), Vector2(0.72, 0.72),
			Vector2(0, 1), Vector2(-0.72, 0.72), Vector2(-1, 0), Vector2(-0.72, -0.72),
		]
		for k in range(corners.size()):
			var p0: Vector2 = c + corners[k] * burst_r
			var p1: Vector2 = c + corners[(k + 1) % corners.size()] * burst_r
			# 每段只画中间 60% 留出像素缺口，呈现干净的奥术光环
			var a0 := p0.lerp(p1, 0.20)
			var a1 := p0.lerp(p1, 0.80)
			_draw_pixel_line(a0, a1, Color(0.84, 0.56, 1.0, burst_a * 0.78), 1)
			draw_rect(Rect2(p0.floor(), Vector2(1.0, 1.0)), Color(1.0, 0.96, 1.0, burst_a))

		# 留心锐利十字星芒（中心留空，绝不遮盖宝石切面）
		var arm := int(round((5.0 + flash * 8.0) * s))
		var gap := maxi(2, int(round(2.5 * s)))
		var wing_col := Color(0.78, 0.48, 1.0, burst_a * 0.65)
		var core_col := Color(1.0, 0.96, 1.0, burst_a * 0.94)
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


func _draw_orbiting_runes(c: Vector2, front_half: bool) -> void:
	if charge < 0.25 and flash < 0.25:
		return
	var s := fx_scale
	var alpha := clampf((charge - 0.20) * 1.15 + flash * 0.7, 0.0, 0.95)
	var orbit_rx := (13.5 + charge * 4.5 + flash * 2.0) * s
	var orbit_ry := (6.5 + charge * 2.0) * s
	var speed := 1.85 + charge * 1.35

	for i in range(4):
		var ang := time_sec * speed + float(i) * PI * 0.5
		var depth := sin(ang)
		if front_half and depth < 0.0:
			continue
		if (not front_half) and depth >= 0.0:
			continue
		var pos := (c + Vector2(cos(ang) * orbit_rx, depth * orbit_ry - 1.5 * s)).floor()
		var depth_a := alpha * (0.95 if front_half else 0.55)
		var col := Color(0.96, 0.88, 1.0, depth_a) if front_half else Color(0.68, 0.36, 1.0, depth_a)
		if s >= 0.8:
			# 标准尺寸绘制完整 3x3 迷你像素符文点阵
			var pts: Array = RUNE_GLYPHS[i % RUNE_GLYPHS.size()]
			for p: Vector2 in pts:
				draw_rect(Rect2(pos + p, Vector2(1.0, 1.0)), col)
		else:
			# 战场微缩尺寸绘制 2px 精致奥术符点，避免糊成一团
			draw_rect(Rect2(pos, Vector2(1.0, 1.0)), col)
			draw_rect(Rect2(pos + Vector2(0.0, -1.0), Vector2(1.0, 1.0)), Color(0.70, 0.38, 1.0, depth_a * 0.75))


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
