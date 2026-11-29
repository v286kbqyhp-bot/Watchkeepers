extends Control
## 宝石法杖像素风动态表现独立预览场景（不替换任何正式游戏资源）。
## 同屏展示 1x 实际游戏尺寸、2x、3x 放大审阅与 3x 无特效对照，支持暂停、逐帧、变速与特效开关。

const ALBEDO_PATH := "res://weapons/staff_pixel_preview/staff_albedo.png"
const DATA_PATH := "res://weapons/staff_pixel_preview/staff_data.png"
const META_PATH := "res://weapons/staff_pixel_preview/staff_anim_meta.json"
const SHADER_PATH := "res://weapons/staff_pixel_preview/staff_pixel.gdshader"
const FX_SCRIPT := preload("res://weapons/staff_pixel_preview/staff_fx_overlay.gd")

const PHASE_CN := {
	"idle": "待机",
	"raise": "抬杖",
	"charge": "蓄力",
	"cast": "挥出",
	"recover": "收回",
}

const BG_THEMES := [
	{"name": "中性暗灰", "bg": Color(0.11, 0.12, 0.15), "card": Color(0.15, 0.16, 0.20), "text": Color(0.92, 0.93, 0.96)},
	{"name": "森林暗地", "bg": Color(0.10, 0.15, 0.12), "card": Color(0.13, 0.20, 0.16), "text": Color(0.90, 0.95, 0.91)},
	{"name": "浅灰对照", "bg": Color(0.68, 0.70, 0.73), "card": Color(0.76, 0.78, 0.81), "text": Color(0.12, 0.14, 0.18)},
]

var meta: Dictionary = {}
var frames_meta: Array = []
var frame_count := 24
var cols := 6
var rows := 4
var frame_size := Vector2(128.0, 128.0)
var base_fps := 14.0

var paused := false
var fx_enabled := true
var speed_scale := 1.0
var bg_index := 0
var elapsed := 0.0
var current_frame := 0

var bg_rect: ColorRect
var status_label: Label
var theme_labels: Array[Label] = []
var card_bgs: Array[ColorRect] = []
var view_slots: Array[Dictionary] = []
var albedo_tex: Texture2D
var data_tex: Texture2D
var staff_shader: Shader


func _ready() -> void:
	_load_assets()
	_build_ui()
	_apply_bg_theme()
	_apply_frame(0)


func _load_assets() -> void:
	albedo_tex = load(ALBEDO_PATH)
	data_tex = load(DATA_PATH)
	staff_shader = load(SHADER_PATH)

	var text := FileAccess.get_file_as_string(META_PATH)
	var parsed = JSON.parse_string(text)
	if parsed is Dictionary:
		meta = parsed
		frame_count = int(meta.get("frame_count", 24))
		cols = int(meta.get("cols", 6))
		rows = int(meta.get("rows", 4))
		base_fps = float(meta.get("fps", 14.0))
		var fs = meta.get("frame_size", [128, 128])
		frame_size = Vector2(float(fs[0]), float(fs[1]))
		frames_meta = meta.get("frames", [])


func _build_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	bg_rect = ColorRect.new()
	bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg_rect)

	var root_vbox := VBoxContainer.new()
	root_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_vbox.add_theme_constant_override("separation", 12)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	add_child(margin)
	margin.add_child(root_vbox)

	# 顶部标题与状态栏
	var title := Label.new()
	title.text = "宝石法杖 · 像素风动态样稿预览（3D 离线烘焙多通道序列帧 + Godot 2D Shader）"
	title.add_theme_font_size_override("font_size", 18)
	root_vbox.add_child(title)
	theme_labels.append(title)

	status_label = Label.new()
	status_label.add_theme_font_size_override("font_size", 14)
	root_vbox.add_child(status_label)
	theme_labels.append(status_label)

	# 中部四视图横向对比区
	var views_hbox := HBoxContainer.new()
	views_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	views_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	views_hbox.add_theme_constant_override("separation", 18)
	root_vbox.add_child(views_hbox)

	# 左侧竖排：1x 实际游戏尺寸 + 2x 中景视图
	var left_col := VBoxContainer.new()
	left_col.alignment = BoxContainer.ALIGNMENT_CENTER
	left_col.add_theme_constant_override("separation", 14)
	views_hbox.add_child(left_col)

	_add_view_card(left_col, "1x 实际游戏尺寸 (128×128)", 1, true, true)
	_add_view_card(left_col, "2x 整数倍视图 (256×256)", 2, true, false)

	# 中间：3x 放大审阅（开启实时 Shader 与特效）
	_add_view_card(views_hbox, "3x 放大审阅 · 实时 Shader + 特效", 3, true, false)

	# 右侧：3x 纯烘焙本体对照（强制关闭特效）
	_add_view_card(views_hbox, "3x 纯烘焙对照 · 关闭 Shader / 特效", 3, false, false)

	# 底部交互按钮栏
	var controls := HBoxContainer.new()
	controls.alignment = BoxContainer.ALIGNMENT_CENTER
	controls.add_theme_constant_override("separation", 10)
	root_vbox.add_child(controls)

	_add_button(controls, "暂停 / 继续 [Space]", func(): paused = not paused; _update_status())
	_add_button(controls, "上一帧 [←]", func(): step_frame(-1))
	_add_button(controls, "下一帧 [→]", func(): step_frame(1))
	_add_button(controls, "开关特效 [E]", func(): fx_enabled = not fx_enabled; _apply_frame(current_frame))
	_add_button(controls, "1.0x [1]", func(): speed_scale = 1.0; _update_status())
	_add_button(controls, "0.5x [2]", func(): speed_scale = 0.5; _update_status())
	_add_button(controls, "0.25x [3]", func(): speed_scale = 0.25; _update_status())
	_add_button(controls, "切换底色 [B]", func(): bg_index = (bg_index + 1) % BG_THEMES.size(); _apply_bg_theme())
	_add_button(controls, "重播 [R]", func(): elapsed = 0.0; _apply_frame(0))


func _add_button(parent: Control, text: String, cb: Callable) -> void:
	var btn := Button.new()
	btn.text = text
	btn.focus_mode = Control.FOCUS_NONE
	btn.pressed.connect(cb)
	parent.add_child(btn)


func _add_view_card(parent: Control, caption: String, zoom: int, allow_fx: bool, show_tile_ref: bool) -> void:
	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 6)
	parent.add_child(vbox)

	var lbl := Label.new()
	lbl.text = caption
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 13)
	vbox.add_child(lbl)
	theme_labels.append(lbl)

	var box_size := frame_size * float(zoom)
	var holder := Control.new()
	holder.custom_minimum_size = box_size
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	holder.clip_contents = true
	vbox.add_child(holder)

	var card_bg := ColorRect.new()
	card_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.add_child(card_bg)
	card_bgs.append(card_bg)

	# 在 1x 实际游戏尺寸框内画一个 64×64 的淡参考格，便于评估战棋单格比例
	if show_tile_ref:
		var ref_box := ReferenceRect.new()
		ref_box.position = Vector2(32, 48)
		ref_box.size = Vector2(64, 64)
		ref_box.border_color = Color(0.55, 0.72, 0.90, 0.45)
		ref_box.border_width = 1.0
		ref_box.editor_only = false
		holder.add_child(ref_box)

	var root_2d := Node2D.new()
	root_2d.scale = Vector2(zoom, zoom)
	root_2d.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	holder.add_child(root_2d)

	var fx_back := Node2D.new()
	fx_back.set_script(FX_SCRIPT)
	fx_back.set("is_back_layer", true)
	root_2d.add_child(fx_back)

	var sprite := Sprite2D.new()
	sprite.texture = albedo_tex
	sprite.centered = false
	sprite.hframes = cols
	sprite.vframes = rows
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	var mat := ShaderMaterial.new()
	mat.shader = staff_shader
	mat.set_shader_parameter("data_tex", data_tex)
	mat.set_shader_parameter("sheet_grid", Vector2(cols, rows))
	mat.set_shader_parameter("frame_pixels", frame_size)
	sprite.material = mat
	root_2d.add_child(sprite)

	var fx_front := Node2D.new()
	fx_front.set_script(FX_SCRIPT)
	fx_front.set("is_back_layer", false)
	root_2d.add_child(fx_front)

	view_slots.append({
		"sprite": sprite,
		"material": mat,
		"fx_back": fx_back,
		"fx_front": fx_front,
		"allow_fx": allow_fx,
	})


func _apply_bg_theme() -> void:
	var theme_dict: Dictionary = BG_THEMES[bg_index]
	bg_rect.color = theme_dict["bg"]
	for c in card_bgs:
		c.color = theme_dict["card"]
	var txt_col: Color = theme_dict["text"]
	for lbl in theme_labels:
		lbl.add_theme_color_override("font_color", txt_col)
	_update_status()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE:
				paused = not paused
				_update_status()
			KEY_LEFT, KEY_COMMA:
				step_frame(-1)
			KEY_RIGHT, KEY_PERIOD:
				step_frame(1)
			KEY_E:
				fx_enabled = not fx_enabled
				_apply_frame(current_frame)
			KEY_1:
				speed_scale = 1.0
				_update_status()
			KEY_2:
				speed_scale = 0.5
				_update_status()
			KEY_3:
				speed_scale = 0.25
				_update_status()
			KEY_B:
				bg_index = (bg_index + 1) % BG_THEMES.size()
				_apply_bg_theme()
			KEY_R:
				elapsed = 0.0
				_apply_frame(0)


func step_frame(delta_f: int) -> void:
	paused = true
	var next_f := posmod(current_frame + delta_f, frame_count)
	elapsed = float(next_f) / base_fps
	_apply_frame(next_f)


func set_preview_state(p_frame: int, p_fx: bool, p_bg_idx: int = -1) -> void:
	paused = true
	fx_enabled = p_fx
	if p_bg_idx >= 0:
		bg_index = p_bg_idx % BG_THEMES.size()
		_apply_bg_theme()
	elapsed = float(posmod(p_frame, frame_count)) / base_fps
	_apply_frame(posmod(p_frame, frame_count))


func _process(delta: float) -> void:
	if not paused:
		elapsed += delta * speed_scale
		var f := int(floor(elapsed * base_fps)) % frame_count
		_apply_frame(f)
	else:
		# 暂停时也保持当前帧渲染同步
		_update_shaders_only()


func _apply_frame(frame_idx: int) -> void:
	current_frame = clampi(frame_idx, 0, frame_count - 1)
	var fmeta: Dictionary = frames_meta[current_frame] if current_frame < frames_meta.size() else {}
	var phase := str(fmeta.get("phase", "idle"))
	var charge := float(fmeta.get("charge", 0.0))
	var flash := float(fmeta.get("flash", 0.0))
	var gpx = fmeta.get("gem_px", [64.0, 48.0])
	var gem_pos := Vector2(float(gpx[0]), float(gpx[1]))

	# 收集最近 4 帧的宝石轨迹点，供挥出阶段绘制像素风斩击光弧
	var trail: Array[Vector2] = []
	for back in range(3, -1, -1):
		var idx := posmod(current_frame - back, frame_count)
		if idx < frames_meta.size():
			var pt = frames_meta[idx].get("gem_px", [64.0, 48.0])
			trail.append(Vector2(float(pt[0]), float(pt[1])))

	for slot in view_slots:
		var sprite: Sprite2D = slot["sprite"]
		var mat: ShaderMaterial = slot["material"]
		var fx_back: Node2D = slot["fx_back"]
		var fx_front: Node2D = slot["fx_front"]
		var use_fx := fx_enabled and bool(slot["allow_fx"])

		sprite.frame = current_frame
		mat.set_shader_parameter("fx_enabled", 1.0 if use_fx else 0.0)
		mat.set_shader_parameter("charge", charge)
		mat.set_shader_parameter("flash", flash)
		mat.set_shader_parameter("time_sec", elapsed)

		fx_back.call("update_state", gem_pos, charge, flash, phase, elapsed, use_fx, trail)
		fx_front.call("update_state", gem_pos, charge, flash, phase, elapsed, use_fx, trail)

	_update_status()


func _update_shaders_only() -> void:
	for slot in view_slots:
		var mat: ShaderMaterial = slot["material"]
		var use_fx := fx_enabled and bool(slot["allow_fx"])
		mat.set_shader_parameter("fx_enabled", 1.0 if use_fx else 0.0)


func _update_status() -> void:
	if status_label == null:
		return
	var fmeta: Dictionary = frames_meta[current_frame] if current_frame < frames_meta.size() else {}
	var phase := str(fmeta.get("phase", "idle"))
	var phase_cn := str(PHASE_CN.get(phase, phase))
	var charge := float(fmeta.get("charge", 0.0))
	var flash := float(fmeta.get("flash", 0.0))
	var bg_name := str(BG_THEMES[bg_index]["name"])
	var state_txt := "已暂停" if paused else "播放中"
	var fx_txt := "开启" if fx_enabled else "关闭"
	status_label.text = "阶段: %s (%02d/%02d)  |  状态: %s (%.2fx)  |  蓄力: %.2f  闪光: %.2f  |  特效: %s  |  底色: %s  |  FPS: %d" % [
		phase_cn,
		current_frame,
		frame_count - 1,
		state_txt,
		speed_scale,
		charge,
		flash,
		fx_txt,
		bg_name,
		Engine.get_frames_per_second(),
	]
