extends Node2D
## 正式战斗单位呈现组件：精灵银甲角色（新波浪红发）+ 悬浮宝石法杖。
## 支持 4 个平行于等轴测棋盘格边的真实立体朝向（前/后双向烘焙 + 水平镜像）、
## 沿格子折线的平滑行走、双小腿涉水遮挡与水波纹、以及法杖奥术特效与目标格爆发。
## 兼容 attack_placeholder.gd 的 tint / selected / flashing / contains 接口。

const Board = preload("res://battle/board/board_state.gd")
const SHADER_PATH := "res://weapons/staff_pixel_preview/staff_pixel.gdshader"
const WATER_MASK_SHADER := preload("res://battle/terrain/water/contact_water_mask.gdshader")
const FX_SCRIPT := preload("res://weapons/staff_pixel_preview/staff_fx_overlay.gd")
const SPELL_IMPACT_PHASE := 0.52 # 弹体到达落点、爆发开始的同一时刻。
const ASSET_DIR := "res://battle/art/units/elf_staff"

# 兼容 attack_placeholder 接口
var tint := Color(0.20, 0.65, 1.0)
var selected := false
var flashing := false

# 4 朝向（平行于等轴测棋盘格边）：
# (+1, 0) 右下 = front; (0, +1) 左下 = front+flip; (0, -1) 右上 = back; (-1, 0) 左上 = back+flip
var facing_dir := Vector2i(1, 0)
var view_mode := "front"
var flip_x := false

var meta: Dictionary = {}
var frame_size := Vector2(80.0, 80.0)
var atk_cols := 6
var atk_rows := 4
var atk_count := 24
var atk_fps := 10.0
const IDLE_FRAME := 0 # 复用已有放手站姿；6～15是施法蓄力，不能作常驻待机。
var cast_start := 16

var walk_cols := 4
var walk_rows := 3
var walk_count := 12
var walk_fps := 12.0

var tex_atk := {}
var tex_data := {}
var tex_walk := {}

var visual_root: Node2D
var flip_root: Node2D
var shadow_node: Node2D
var sprite: Sprite2D
var mat_atk: ShaderMaterial
var mat_walk: ShaderMaterial
var back_fx: Node2D
var front_fx: Node2D
var water_ripple_node: Node2D
var water_ripple_mat: ShaderMaterial
var spell_fx: Node2D

# 动画状态: "idle" | "walk" | "cast"
var anim_state := "idle"
var anim_frame := 0
var frame_accum := 0.0
var elapsed := 0.0
var fx_enabled := true
var ghost_mode := false

# 沿格子边线平滑移动队列（世界坐标点序列）
var walk_path: Array[Vector2] = []
var walk_seg_idx := 0
var walk_seg_t := 0.0
var visual_world_pos := Vector2.ZERO
const WALK_SPEED := 72.0

# 涉水状态
var board_state: Resource
var ground_material: ShaderMaterial
var water_mask_tex: Texture2D
var water_immersion := 0.0
var water_clock := 0.0
const CALF_DEPTH := 5.0

# 攻击释放后的奥术抛射与目标格爆发
var spell_active := false
var spell_t := 0.0
var spell_start_world := Vector2.ZERO
var spell_target_world := Vector2.ZERO
signal spell_impact
signal walk_finished(cell: Vector2i)


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_load_assets()
	_build_nodes()
	visual_world_pos = position
	set_facing_dir(facing_dir)
	_apply_attack_frame(0)


func _load_assets() -> void:
	var text := FileAccess.get_file_as_string(ASSET_DIR + "/elf_staff_meta.json")
	var parsed = JSON.parse_string(text)
	if parsed is Dictionary:
		meta = parsed
		var fs = meta.get("frame_size", [80, 80])
		frame_size = Vector2(float(fs[0]), float(fs[1]))
		var atk: Dictionary = meta.get("attack", {})
		atk_count = int(atk.get("frame_count", 24))
		atk_cols = int(atk.get("cols", 6))
		atk_rows = int(atk.get("rows", 4))
		atk_fps = float(atk.get("fps", 10.0))
		cast_start = int(atk.get("cast_start", 16))
		var wk: Dictionary = meta.get("walk", {})
		walk_count = int(wk.get("frame_count", 12))
		walk_cols = int(wk.get("cols", 4))
		walk_rows = int(wk.get("rows", 3))
		walk_fps = float(wk.get("fps", 12.0))

	for vm in ["front", "back"]:
		tex_atk[vm] = load("%s/elf_staff_%s_albedo.png" % [ASSET_DIR, vm])
		tex_data[vm] = load("%s/elf_staff_%s_data.png" % [ASSET_DIR, vm])
		tex_walk[vm] = load("%s/elf_walk_%s_albedo.png" % [ASSET_DIR, vm])


func _build_nodes() -> void:
	# 将实际脚底的 visual_root 提交给外层 Y 排序，不能用提前提交的逻辑终点。
	y_sort_enabled = true
	visual_root = Node2D.new()
	visual_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(visual_root)

	shadow_node = Node2D.new()
	shadow_node.z_index = 0
	shadow_node.draw.connect(_draw_shadow)
	visual_root.add_child(shadow_node)

	flip_root = Node2D.new()
	flip_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visual_root.add_child(flip_root)

	back_fx = FX_SCRIPT.new()
	back_fx.is_back_layer = true
	back_fx.fx_scale = 0.60
	back_fx.z_index = 0
	flip_root.add_child(back_fx)

	sprite = Sprite2D.new()
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.z_index = 0

	mat_atk = ShaderMaterial.new()
	mat_atk.shader = load(SHADER_PATH)
	mat_atk.set_shader_parameter("sheet_grid", Vector2(atk_cols, atk_rows))
	mat_atk.set_shader_parameter("frame_pixels", frame_size)
	mat_atk.set_shader_parameter("wood_bounce_strength", 0.30)
	mat_atk.set_shader_parameter("water_calf_depth", CALF_DEPTH)
	mat_atk.set_shader_parameter("outline_opacity", outline_opacity)

	mat_walk = ShaderMaterial.new()
	mat_walk.shader = load(SHADER_PATH)
	mat_walk.set_shader_parameter("fx_enabled", 0.0)
	mat_walk.set_shader_parameter("sheet_grid", Vector2(walk_cols, walk_rows))
	mat_walk.set_shader_parameter("frame_pixels", frame_size)
	mat_walk.set_shader_parameter("water_calf_depth", CALF_DEPTH)
	mat_walk.set_shader_parameter("outline_opacity", outline_opacity)

	sprite.material = mat_atk
	flip_root.add_child(sprite)

	water_ripple_node = Node2D.new()
	# 水面波纹位于身体后方；接触白边由身体 Shader 绘制，不能盖到露出水面的腿上。
	water_ripple_node.z_index = 0
	water_ripple_mat = ShaderMaterial.new()
	water_ripple_mat.shader = WATER_MASK_SHADER
	water_ripple_node.material = water_ripple_mat
	water_ripple_node.draw.connect(_draw_water_ripples)
	flip_root.add_child(water_ripple_node)
	flip_root.move_child(water_ripple_node,0) # 同 Z 内靠节点顺序维持水波在身体后。

	front_fx = FX_SCRIPT.new()
	front_fx.is_back_layer = false
	front_fx.fx_scale = 0.60
	front_fx.z_index = 0
	flip_root.add_child(front_fx)

	spell_fx = Node2D.new()
	spell_fx.z_index = 10
	spell_fx.draw.connect(_draw_spell_fx)
	add_child(spell_fx)


func bind_battle_water(p_state: Resource, p_ground_mat: ShaderMaterial) -> void:
	board_state = p_state
	ground_material = p_ground_mat
	_sync_water_mask()


func _sync_water_mask() -> void:
	if ground_material == null or water_ripple_mat == null:
		return
	var current: Texture2D = ground_material.get_shader_parameter("water_field")
	if current != water_mask_tex:
		water_mask_tex = current
		water_ripple_mat.set_shader_parameter("water_field", water_mask_tex)
		for body_material in [mat_atk, mat_walk]:
			body_material.set_shader_parameter("water_field", water_mask_tex)
			body_material.set_shader_parameter("water_field_enabled", water_mask_tex != null)
	water_ripple_node.visible = (water_mask_tex != null) and (not ghost_mode)


# 原生像素，脚底到头顶；UI 使用视觉节点变换，跟随行走而非提前跳到终点。
@export var head_height := 44.0
# 角色外轮廓深色描边不透明度（无量纲倍率 0.0～1.0：0.0 完全隐藏黑色描边，1.0 保留原始 1px 深色描边）
@export_range(0.0, 1.0, 0.05) var outline_opacity := 0.0:
	set(value):
		outline_opacity = clampf(value, 0.0, 1.0)
		if mat_atk != null:
			mat_atk.set_shader_parameter("outline_opacity", outline_opacity)
		if mat_walk != null:
			mat_walk.set_shader_parameter("outline_opacity", outline_opacity)

func get_ui_head_position() -> Vector2:
	return flip_root.to_global(Vector2(0, -head_height))


func contains(point: Vector2) -> bool:
	return Rect2(-12, -44, 24, 48).has_point(visual_root.to_local(point))


func set_facing_dir(dir: Vector2i) -> void:
	var norm := Vector2i(clampi(dir.x, -1, 1), clampi(dir.y, -1, 1))
	if norm == Vector2i.ZERO:
		return
	# 主轴优先：保证朝向严格对齐等轴测棋盘 4 条平行边
	if absi(dir.x) >= absi(dir.y):
		norm = Vector2i(1 if dir.x > 0 else -1, 0)
	else:
		norm = Vector2i(0, 1 if dir.y > 0 else -1)
	facing_dir = norm

	if norm == Vector2i(1, 0):       # 右下 (+X)
		view_mode = "front"
		flip_x = false
	elif norm == Vector2i(0, 1):     # 左下 (+Y)
		view_mode = "front"
		flip_x = true
	elif norm == Vector2i(0, -1):    # 右上 (-Y)
		view_mode = "back"
		flip_x = false
	else:                            # 左上 (-X)
		view_mode = "back"
		flip_x = true

	if flip_root:
		flip_root.scale.x = -1.0 if flip_x else 1.0
	_refresh_textures()


func get_facing_label() -> String:
	if facing_dir == Vector2i(1, 0): return "右下 (+X)"
	if facing_dir == Vector2i(0, 1): return "左下 (+Y)"
	if facing_dir == Vector2i(0, -1): return "右上 (-Y)"
	return "左上 (-X)"


func _foot_px() -> Vector2:
	var vd: Dictionary = meta.get("views", {}).get(view_mode, {})
	var fp = vd.get("walk_foot_px" if anim_state == "walk" else "foot_px", [36.0, 61.0])
	return Vector2(float(fp[0]), float(fp[1]))


func _refresh_textures() -> void:
	if sprite == null:
		return
	var fp := _foot_px()
	sprite.position = -fp.floor()
	if anim_state == "walk":
		sprite.texture = tex_walk[view_mode]
		sprite.hframes = walk_cols
		sprite.vframes = walk_rows
		sprite.material = mat_walk
		mat_walk.set_shader_parameter("water_foot_y", fp.y)
		sprite.frame = anim_frame % walk_count
		back_fx.visible = false
		front_fx.visible = false
	else:
		sprite.texture = tex_atk[view_mode]
		sprite.hframes = atk_cols
		sprite.vframes = atk_rows
		sprite.material = mat_atk
		mat_atk.set_shader_parameter("data_tex", tex_data[view_mode])
		mat_atk.set_shader_parameter("water_foot_y", fp.y)
		back_fx.visible = (not ghost_mode)
		front_fx.visible = (not ghost_mode)
		_apply_attack_frame(anim_frame % atk_count)


func walk_along_cells(cells: Array[Vector2i]) -> void:
	if cells.size() < 2:
		walk_path.clear()
		visual_root.position = Vector2.ZERO
		return
	walk_path.clear()
	for c: Vector2i in cells:
		walk_path.append(Board.to_world(Vector2(c)))
	walk_seg_idx = 0
	walk_seg_t = 0.0
	visual_world_pos = walk_path[0]
	visual_root.position = visual_world_pos - position
	anim_state = "walk"
	anim_frame = 0
	frame_accum = 0.0
	set_facing_dir(cells[1] - cells[0])
	_refresh_textures()


func snap_to_cell() -> void:
	var at_destination := not walk_path.is_empty() and position.is_equal_approx(walk_path[-1])
	walk_path.clear()
	visual_world_pos = position
	if visual_root:
		visual_root.position = Vector2.ZERO
	if anim_state == "walk":
		anim_state = "idle"
		anim_frame = 0
		_refresh_textures()
		if at_destination: walk_finished.emit(Board.from_world(position))


func play_cast_toward(target_cell: Vector2i, from_cell: Vector2i) -> void:
	snap_to_cell()
	set_facing_dir(target_cell - from_cell)
	anim_state = "cast"
	anim_frame = 0
	spell_active = false
	spell_target_world = Board.to_world(Vector2(target_cell))
	spell_fx.queue_redraw()
	frame_accum = 0.0
	_refresh_textures()
	_apply_attack_frame(anim_frame)


func _release_spell() -> void:
	if not ghost_mode: # 关闭视觉不应阻止法术到达与伤害结算。
		spell_active = true
		spell_t = 0.0
		spell_start_world = flip_root.to_global(_gem_local_pos(anim_frame))
		spell_fx.queue_redraw()


func _process(delta: float) -> void:
	elapsed += delta
	water_clock += delta
	_sync_water_mask()

	# 1. 平行于格子的折线移动插值
	if anim_state == "walk" and walk_path.size() >= 2:
		var a: Vector2 = walk_path[walk_seg_idx]
		var b: Vector2 = walk_path[walk_seg_idx + 1]
		var seg_len := maxf(1.0, a.distance_to(b))
		walk_seg_t += (WALK_SPEED * delta) / seg_len
		while walk_seg_t >= 1.0 and walk_seg_idx < walk_path.size() - 2:
			walk_seg_t -= 1.0
			walk_seg_idx += 1
			a = walk_path[walk_seg_idx]
			b = walk_path[walk_seg_idx + 1]
			var cell_a := Board.from_world(a)
			var cell_b := Board.from_world(b)
			set_facing_dir(cell_b - cell_a)
		if walk_seg_t >= 1.0:
			walk_path.clear()
			visual_world_pos = position
			visual_root.position = Vector2.ZERO
			anim_state = "idle"
			anim_frame = 0
			_refresh_textures()
			walk_finished.emit(Board.from_world(position))
		else:
			visual_world_pos = a.lerp(b, walk_seg_t)
			visual_root.position = visual_world_pos - position
	else:
		visual_world_pos = get_displaced_world_position()
		visual_root.position = visual_world_pos-position

	# 2. 按当前视觉位置更新双小腿涉水深度：站入水格时人物向下沉，使水面裁切线落在格心 y=0 处。
	if board_state != null:
		var cur_cell: Vector2i = Board.from_world(visual_world_pos)
		var wet: bool = Board.inside(cur_cell) and str(board_state.get_cell(cur_cell).get("surface", "plain")) == "water"
		water_immersion = move_toward(water_immersion, 1.0 if wet else 0.0, delta * 5.0)
		flip_root.position.y = roundf(CALF_DEPTH * water_immersion)
		mat_atk.set_shader_parameter("water_immersion", water_immersion)
		mat_walk.set_shader_parameter("water_immersion", water_immersion)

	# 3. 帧推进
	var fps := walk_fps if anim_state == "walk" else atk_fps
	frame_accum += delta * fps
	while frame_accum >= 1.0:
		frame_accum -= 1.0
		if anim_state == "walk":
			anim_frame = (anim_frame + 1) % walk_count
			sprite.frame = anim_frame
		elif anim_state == "cast":
			anim_frame += 1
			if anim_frame >= atk_count:
				anim_state = "idle"
				anim_frame = IDLE_FRAME
			_apply_attack_frame(anim_frame)
			if anim_state == "cast" and anim_frame == cast_start:
				_release_spell()
		else:
			anim_frame = IDLE_FRAME
			_apply_attack_frame(IDLE_FRAME)

	# 4. 攻击释放后的奥术弹与落点爆发
	if spell_active:
		var previous_spell_t := spell_t
		spell_t += delta * 1.45
		if previous_spell_t < SPELL_IMPACT_PHASE and spell_t >= SPELL_IMPACT_PHASE: spell_impact.emit()
		if spell_t >= 1.0:
			spell_active = false
		spell_fx.queue_redraw()

	if anim_state != "walk":
		_sync_staff_fx()

	shadow_node.queue_redraw()
	water_ripple_node.queue_redraw()


func get_displaced_world_position() -> Vector2:
	return position

func _apply_attack_frame(idx: int) -> void:
	var frames: Array = meta.get("views", {}).get(view_mode, {}).get("frames", [])
	var fmeta: Dictionary = frames[idx] if idx < frames.size() else {}
	var charge := float(fmeta.get("charge", 0.2))
	if anim_state == "idle":
		charge = float(fmeta.get("charge", 0.08))
	var flash := float(fmeta.get("flash", 0.0)) if anim_state == "cast" else 0.0
	sprite.frame = idx
	mat_atk.set_shader_parameter("fx_enabled", 1.0 if (fx_enabled and not ghost_mode) else 0.0)
	mat_atk.set_shader_parameter("charge", charge)
	mat_atk.set_shader_parameter("flash", flash)
	mat_atk.set_shader_parameter("time_sec", elapsed)


func _gem_local_pos(idx: int) -> Vector2:
	var frames: Array = meta.get("views", {}).get(view_mode, {}).get("frames", [])
	if frames.is_empty():
		return Vector2(18, -24)
	var fmeta: Dictionary = frames[clampi(idx, 0, frames.size() - 1)]
	var gp = fmeta.get("gem_px", [50.0, 36.0])
	return Vector2(float(gp[0]), float(gp[1])) - _foot_px().floor()


func _gem_visual_offset(idx: int) -> Vector2:
	var g := _gem_local_pos(idx)
	return Vector2(-g.x if flip_x else g.x, g.y)


func _sync_staff_fx() -> void:
	if ghost_mode:
		return
	var frames: Array = meta.get("views", {}).get(view_mode, {}).get("frames", [])
	var fmeta: Dictionary = frames[anim_frame] if anim_frame < frames.size() else {}
	var phase := str(fmeta.get("phase", "charge")) if anim_state == "cast" else "idle"
	var charge := float(fmeta.get("charge", 0.3)) if anim_state == "cast" else float(fmeta.get("charge", 0.08))
	var flash := float(fmeta.get("flash", 0.0)) if anim_state == "cast" else 0.0
	var c := _gem_local_pos(anim_frame)
	var trail: Array[Vector2] = []
	for back in range(2, -1, -1):
		trail.append(_gem_local_pos(posmod(anim_frame - back, atk_count)) if anim_state == "cast" else c)
	back_fx.update_state(c, charge, flash, phase, elapsed, fx_enabled, trail)
	front_fx.update_state(c, charge, flash, phase, elapsed, fx_enabled, trail)


func _draw_shadow() -> void:
	var dry := clampf(1.0 - water_immersion, 0.0, 1.0)
	if dry <= 0.02 or ghost_mode:
		return
	shadow_node.draw_rect(Rect2(Vector2(-7, -2), Vector2(14, 4)), Color(0.05, 0.07, 0.08, 0.34 * dry))
	shadow_node.draw_rect(Rect2(Vector2(-5, -3), Vector2(10, 6)), Color(0.05, 0.07, 0.08, 0.22 * dry))


func _draw_water_ripples() -> void:
	if water_immersion <= 0.01 or ghost_mode:
		return
	var waterline := -CALF_DEPTH * water_immersion
	var legs: Array[Vector2] = []
	if anim_state == "walk":
		var phase_ang := float(anim_frame) / float(walk_count) * TAU
		var stride := sin(phase_ang) * 2.2
		legs.append(Vector2(-2.5 + stride, waterline + 0.2))
		legs.append(Vector2(2.5 - stride, waterline - 0.2))
	else:
		legs.append(Vector2(-5.0, waterline + 0.3))
		legs.append(Vector2(4.5, waterline + 0.1))

	for leg_idx in range(legs.size()):
		var leg_c: Vector2 = legs[leg_idx]
		var leg_offset := float(leg_idx) * 0.42
		for i in range(18):
			var angle := float(i) / 18.0 * TAU
			if sin(angle * 4.0 + water_clock * 2.4 + leg_offset * TAU) < -0.52:
				continue
			if sin(angle) < -0.15 and absf(cos(angle) * 3.8) < 3.0:
				continue
			var next := float(i + 1) / 18.0 * TAU
			var rx := 3.8 + sin(angle * 3.0 + water_clock * 2.0) * 0.3
			var a := (leg_c + Vector2(cos(angle) * rx, sin(angle) * 3.2 * Board.SLOPE)).round()
			var b := (leg_c + Vector2(cos(next) * rx, sin(next) * 3.2 * Board.SLOPE)).round()
			water_ripple_node.draw_line(a, b, Color(0.88, 0.97, 0.94, water_immersion * 0.88), 1.0)
		for ring in range(2):
			var phase := fposmod(water_clock * 0.62 + float(ring) * 0.5 + leg_offset, 1.0)
			var rx := 4.8 + phase * 6.8
			var ry := rx * 0.84 * Board.SLOPE
			for i in range(18):
				if i % 4 == ring:
					continue
				var ang := float(i) / 18.0 * TAU
				if sin(ang) < -0.15 and absf(cos(ang) * rx) < 3.2:
					continue
				var nxt := float(i + 1) / 18.0 * TAU
				var p0 := (leg_c + Vector2(cos(ang) * rx, sin(ang) * ry)).round()
				var p1 := (leg_c + Vector2(cos(nxt) * rx, sin(nxt) * ry)).round()
				water_ripple_node.draw_line(p0, p1, Color(0.76, 0.93, 0.90, (1.0 - phase) * 0.42 * water_immersion), 1.0)


func _draw_spell_fx() -> void:
	if not fx_enabled or not spell_active or ghost_mode:
		return
	var start_l := spell_start_world - position
	var end_l := spell_target_world - position

	if spell_t < SPELL_IMPACT_PHASE:
		var u := spell_t / SPELL_IMPACT_PHASE
		var arc_h := 22.0
		var pos := start_l.lerp(end_l, u) + Vector2(0.0, -sin(u * PI) * arc_h)
		for s in range(1, 7):
			var tu := maxf(0.0, u - float(s) * 0.045)
			var tp := (start_l.lerp(end_l, tu) + Vector2(0.0, -sin(tu * PI) * arc_h)).floor()
			var ta := (1.0 - float(s) / 7.0) * 0.85
			var col := Color(0.92, 0.80, 1.0, ta) if s <= 2 else Color(0.58, 0.24, 0.98, ta * 0.85)
			spell_fx.draw_rect(Rect2(tp, Vector2(2, 2) if s <= 2 else Vector2(1, 1)), col)
		var ground_p := start_l.lerp(end_l, u).floor() + Vector2(0, 2)
		spell_fx.draw_rect(Rect2(ground_p + Vector2(-3, -1), Vector2(6, 2)), Color(0.06, 0.04, 0.12, 0.32))
		var c := pos.floor()
		_draw_px_diamond(c, 4, Color(0.24, 0.08, 0.48, 0.85))
		_draw_px_diamond(c, 3, Color(0.68, 0.34, 1.0, 0.96))
		_draw_px_diamond(c, 1, Color(1.0, 0.96, 1.0, 1.0))
	else:
		var iu := (spell_t - SPELL_IMPACT_PHASE) / (1.0 - SPELL_IMPACT_PHASE)
		var fade := clampf(1.0 - pow(iu, 1.3), 0.0, 1.0)
		var hit := end_l.floor()
		var rx := 6.0 + iu * 16.0
		var ry := rx * Board.SLOPE
		for i in range(28):
			if i % 4 == 3:
				continue
			var ang := iu * 2.2 + float(i) / 28.0 * TAU
			var pt := (hit + Vector2(cos(ang) * rx, sin(ang) * ry)).floor()
			var col := Color(0.98, 0.92, 1.0, fade) if i % 7 == 0 else Color(0.66, 0.32, 1.0, fade * 0.88)
			spell_fx.draw_rect(Rect2(pt, Vector2(1, 1)), col)
		if iu < 0.55:
			var core_a := 1.0 - iu / 0.55
			var pillar_h := int(round(14.0 * core_a + 4.0))
			spell_fx.draw_rect(Rect2(hit + Vector2(-2, -pillar_h), Vector2(5, pillar_h + 2)), Color(0.62, 0.28, 1.0, core_a * 0.45))
			spell_fx.draw_rect(Rect2(hit + Vector2(-1, -pillar_h - 2), Vector2(3, pillar_h + 3)), Color(0.96, 0.90, 1.0, core_a * 0.88))
			_draw_px_diamond(hit, int(round(3.0 + core_a * 3.0)), Color(0.86, 0.64, 1.0, core_a * 0.85))
		var iso_dirs: Array[Vector2] = [Vector2(18, 9), Vector2(-18, -9), Vector2(18, -9), Vector2(-18, 9)]
		for d: Vector2 in iso_dirs:
			var p0 := hit + d * (0.22 + iu * 0.48)
			var p1 := hit + d * (0.48 + iu * 0.68)
			var perp := Vector2(-d.y, d.x).normalized() * 3.0
			_draw_px_line(p0, p1, Color(0.70, 0.36, 1.0, fade * 0.85), 2)
			_draw_px_line(p0, p1, Color(0.98, 0.94, 1.0, fade * 0.95), 1)
			_draw_px_line(p1 - d * 0.14 + perp, p1, Color(0.95, 0.86, 1.0, fade * 0.90), 1)
			_draw_px_line(p1 - d * 0.14 - perp, p1, Color(0.95, 0.86, 1.0, fade * 0.90), 1)
		for k in range(6):
			var ang := float(k) / 6.0 * TAU + 0.4
			var sx := cos(ang) * (4.0 + iu * 14.0)
			var sy := sin(ang) * (2.0 + iu * 7.0) - sin(iu * PI) * (10.0 + float(k % 3) * 4.0)
			var pt := (hit + Vector2(sx, sy)).floor()
			var col := Color(1.0, 0.95, 1.0, fade) if k % 2 == 0 else Color(0.74, 0.42, 1.0, fade)
			spell_fx.draw_rect(Rect2(pt, Vector2(1, 1)), col)


func _draw_px_diamond(center: Vector2, r: int, col: Color) -> void:
	for dy in range(-r, r + 1):
		var span := r - absi(dy)
		spell_fx.draw_rect(Rect2(Vector2(center.x - span, center.y + dy), Vector2(span * 2 + 1, 1)), col)


func _draw_px_line(a: Vector2, b: Vector2, col: Color, thickness: int) -> void:
	var steps := maxi(1, int(ceil(a.distance_to(b))))
	for s in range(steps + 1):
		var p := a.lerp(b, float(s) / float(steps)).floor()
		var half := thickness / 2
		spell_fx.draw_rect(Rect2(p - Vector2(half, half), Vector2(thickness, thickness)), col)
