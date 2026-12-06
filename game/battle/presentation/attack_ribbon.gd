extends RefCounted
## 原 attack_interaction.gd 的箭带绘制原样抽取，战场和引导共用颜色、轮廓、厚度与高光。

static func _curve(start: Vector2, control: Vector2, end: Vector2, t: float) -> Vector2:
	return (1.-t)*(1.-t)*start+2.*(1.-t)*t*control+t*t*end

static func paint(canvas: CanvasItem, curve: PackedVector2Array, span: Vector3, scale_factor: float) -> void:
	var start := curve[0]
	var control := curve[1]
	var end := curve[2]
	var distance := start.distance_to(end)
	if span.z <= .001 or span.y <= .001:
		return
	# 弯箭沿弧长查尖端，直箭只需首尾两点。
	var straight := control.is_equal_approx(start.lerp(end, .5))
	var samples := 1 if straight else 100
	var lengths := PackedFloat32Array([0.])
	var previous := start
	for i in range(1, samples + 1):
		var point := _curve(start,control,end,float(i) / samples)
		lengths.append(lengths[-1]+previous.distance_to(point))
		previous = point
	var visible_length := lengths[-1]*span.y
	if visible_length < 1.:
		return
	var width := minf(minf(clampf(scale_factor*4.,6.,16.),distance*.07),visible_length*.12)
	var tip_t := _parameter_at_distance(lengths,visible_length)
	var tip := _curve(start,control,end,tip_t)
	var head_length := minf(width*2.5,visible_length*.45)
	var body_end := _parameter_at_distance(lengths,visible_length-head_length)
	var base := _curve(start,control,end,body_end)
	var tangent := (tip-base).normalized()
	var normal := tangent.orthogonal()
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var middle := PackedVector2Array()
	# 带身由完整多边形构成，不叠黑线；顶面与暗红厚度面表达纸片体积。
	var sections := 1 if straight else 48
	for i in range(sections + 1):
		var fraction := float(i) / sections
		var t := lerpf(span.x,body_end,fraction)
		var point := _curve(start,control,end,t)
		var direction := (2.*(1.-t)*(control-start)+2.*t*(end-control)).normalized()
		var side := direction.orthogonal()
		var taper := lerpf(.72,1.,fraction)
		if i == sections:
			point = base
			side = normal
		middle.append(point)
		left.append(point+side*width*taper)
		right.append(point-side*width*taper)
	var outline := PackedVector2Array(left)
	outline.append(base+normal*width*1.9)
	outline.append(tip)
	outline.append(base-normal*width*1.9)
	for i in range(right.size()-1,-1,-1):
		outline.append(right[i])
	var lower := PackedVector2Array()
	for point in outline:
		lower.append(point+Vector2(0,maxf(2.,scale_factor*1.4)))
	canvas.draw_colored_polygon(lower,Color(.62,.035,.055,span.z*.95))
	canvas.draw_colored_polygon(outline,Color(.94,.09,.12,span.z))
	# 高光用局部三角形带，避免短箭头时整片轮廓退化导致三角化失败。
	for i in range(left.size()-1):
		for triangle in [PackedVector2Array([left[i],left[i+1],middle[i]]), PackedVector2Array([middle[i],left[i+1],middle[i+1]])]:
			if absf((triangle[1]-triangle[0]).cross(triangle[2]-triangle[0])) > 0.0001:
				canvas.draw_primitive(triangle,PackedColorArray([Color(1.,.25,.26,span.z)]),PackedVector2Array())
	canvas.draw_colored_polygon(PackedVector2Array([base+normal*width*1.9,tip,base]),Color(1.,.28,.28,span.z))

static func _parameter_at_distance(lengths: PackedFloat32Array, distance: float) -> float:
	for i in range(1,lengths.size()):
		if lengths[i] >= distance:
			var portion := (distance-lengths[i-1])/maxf(lengths[i]-lengths[i-1],.001)
			return (i-1+portion)/float(lengths.size()-1)
	return 1.
