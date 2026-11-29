extends Control
## 商店 Balatro 风格 UI 交互与成品纹章／符文整合审阅场景。
## 仅用于 tests/ 实机预览：复用 game/shop/background_review.tscn、
## game/runes/types/ 五枚成品符文与 game/art/crests/ 普通纹章；
## 传奇纹章样稿仅从 docs/art/crests/ 只读预览加载，不写入正式 game/ 资源。

const BG_SCENE := preload("res://shop/background_review.tscn")
const CREST_HOVER := preload("res://art/crests/crest_hover_view.gd")
const CREST_COMMON_TEX := preload("res://art/crests/crest_common_color.png")
const CREST_COMMON_MAT := preload("res://art/crests/crest_common_glint.tres")
const ECONOMY := preload("res://economy/prototype.tres")

const RUNE_ALPHA_GLOW_CODE := """
shader_type canvas_item;
render_mode unshaded;

uniform float glow_strength : hint_range(0.0, 2.0) = 0.55;
uniform float glow_radius : hint_range(1.0, 12.0) = 1.6;
uniform vec3 warm_tint = vec3(1.02, 0.96, 0.89);

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	vec3 bloom = vec3(0.0);
	float bloom_a = 0.0;
	float total = 0.0;
	for (int y = -2; y <= 2; y++) {
		for (int x = -2; x <= 2; x++) {
			vec2 offset = vec2(float(x), float(y));
			float weight = exp(-dot(offset, offset) / 3.0);
			vec4 s = texture(TEXTURE, UV + offset * TEXTURE_PIXEL_SIZE * glow_radius);
			vec3 hi = max(s.rgb - vec3(0.58), vec3(0.0)) * s.a;
			bloom += hi * weight;
			bloom_a += max(max(hi.r, hi.g), hi.b) * weight;
			total += weight;
		}
	}
	vec3 halo = (bloom / total) * glow_strength;
	float halo_a = clamp((bloom_a / total) * glow_strength * 1.25, 0.0, 0.72);
	float out_a = clamp(base.a + halo_a * (1.0 - base.a), 0.0, 1.0);
	vec3 base_graded = base.rgb * warm_tint;
	vec3 out_rgb = base_graded * base.a + halo;
	if (out_a > 0.001) {
		out_rgb /= out_a;
	}
	COLOR = vec4(out_rgb, out_a);
}
"""

const DESIGN_SIZE := Vector2(1280.0, 720.0)
const REFRESH_COST_G := 2

const RUNE_POOL := [
	{
		"id": "rune_sharp",
		"name": "锋锐符文",
		"rarity": "符文",
		"rarity_color": Color("#4ba3d9"),
		"price_key": "rune",
		"scene": "res://runes/types/rune_sharp.tscn",
		"desc": "攻击满生命值的目标时，直接伤害 +1。",
	},
	{
		"id": "rune_flame",
		"name": "烈焰符文",
		"rarity": "符文",
		"rarity_color": Color("#d95338"),
		"price_key": "rune",
		"scene": "res://runes/types/rune_flame.tscn",
		"desc": "赋予火焰特性，可引燃草地并免疫火焰伤害。",
	},
	{
		"id": "rune_value",
		"name": "价值符文",
		"rarity": "符文",
		"rarity_color": Color("#d99c30"),
		"price_key": "rune",
		"scene": "res://runes/types/rune_value.tscn",
		"desc": "出售时额外获得 1 g 水晶粉尘。",
	},
	{
		"id": "rune_tough",
		"name": "逆转符文",
		"rarity": "符文",
		"rarity_color": Color("#9d58d9"),
		"price_key": "rune",
		"scene": "res://runes/types/rune_tough.tscn",
		"desc": "强化武器特殊推拉与位移反制效果。",
	},
	{
		"id": "rune_xi",
		"name": "牵引符文",
		"rarity": "符文",
		"rarity_color": Color("#38a86b"),
		"price_key": "rune",
		"scene": "res://runes/types/rune_xi.tscn",
		"desc": "攻击命中时将目标朝自身方向拉近 1 格。",
	},
]

const CREST_SLOTS := [
	{
		"id": "crest_common",
		"name": "普通纹章",
		"rarity": "普通纹章",
		"rarity_color": Color("#95a3ad"),
		"price_key": "common_crest",
		"desc": "角色出征必需。击杀地精积累经验并抽取升级效果。",
		"kind": "common",
	},
	{
		"id": "crest_sky",
		"name": "天空纹章",
		"rarity": "传奇纹章",
		"rarity_color": Color("#e0a63a"),
		"price_key": "legendary_crest",
		"desc": "持有者成为空中单位，可自由越过并停留在水地与地洞上方。",
		"kind": "docs_sky",
	},
]

# 上排 4 只红绒盒中心 X（对应 1280x720 设计坐标，来自 background_review 盒体实测）
const SLOT_CENTERS_X := [176.0, 418.0, 662.0, 904.0]
const GOODS_CENTER_Y := 486.0
const ACTION_BAR_Y := 548.0
const ACTION_BAR_W := 184.0
const ACTION_BAR_H := 32.0


class WaveFloatEffect extends RichTextEffect:
	var bbcode := "juice_wave"

	func _process_custom_fx(char_fx: CharFXTransform) -> bool:
		char_fx.offset.y += sin(char_fx.elapsed_time * 3.8 + char_fx.relative_index * 0.9) * 2.4
		return true


class JuiceButton extends Control:
	signal pressed
	signal toggled(is_on: bool)

	var toggle_mode := false
	var button_pressed := false
	var disabled := false
	var face_color := Color("#f3e3c0")
	var base_color := Color("#b39362")
	var text_color := Color("#2b1b11")
	var shadow_text_color := Color(0.08, 0.05, 0.04, 0.45)
	var border_color := Color(0, 0, 0, 0)
	var depth_px := 4.0
	var corner_px := 7
	var hover_tilt_deg := 1.4

	var _shadow_panel: Panel
	var _base_panel: Panel
	var _face_panel: Panel
	var _content: Control
	var _hovered := false
	var _held := false
	var _scale_val := 1.0
	var _scale_vel := 0.0
	var _press_val := 0.0
	var _rot_val := 0.0
	var _shake_time := 0.0
	var _elapsed := 0.0
	var _phase := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_shadow_panel = Panel.new()
		_shadow_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_shadow_panel)

		_base_panel = Panel.new()
		_base_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_base_panel)

		_face_panel = Panel.new()
		_face_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_face_panel)

		_content = Control.new()
		_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_face_panel.add_child(_content)

	func _ready() -> void:
		_phase = randf() * TAU
		mouse_entered.connect(_on_enter)
		mouse_exited.connect(_on_exit)
		resized.connect(_sync_layout)
		_rebuild_styles()
		_sync_layout()

	func get_content_root() -> Control:
		return _content

	func set_colors(p_face: Color, p_base: Color, p_text: Color, p_border := Color(0, 0, 0, 0)) -> void:
		face_color = p_face
		base_color = p_base
		text_color = p_text
		border_color = p_border
		_rebuild_styles()

	func set_disabled_state(v: bool) -> void:
		disabled = v
		mouse_default_cursor_shape = Control.CURSOR_ARROW if disabled else Control.CURSOR_POINTING_HAND
		if disabled:
			_held = false
			_hovered = false
		_rebuild_styles()

	func trigger_pop(strength := 0.14) -> void:
		_scale_vel += strength * 14.0

	func trigger_shake() -> void:
		_shake_time = 0.28

	func _make_box(col: Color, outline := Color(0, 0, 0, 0), outline_w := 0) -> StyleBoxFlat:
		var s := StyleBoxFlat.new()
		s.bg_color = col
		# 硬朗像素 45° 切角 + 关闭抗锯齿，与 640x360 放大 2 倍的像素柜台线条语言统一
		s.set_corner_radius_all(corner_px)
		s.corner_detail = 1
		s.anti_aliasing = false
		if outline.a > 0.01 and outline_w > 0:
			s.border_color = outline
			s.set_border_width_all(outline_w)
		return s

	func _rebuild_styles() -> void:
		if _face_panel == null:
			return
		var f := Color("#3a302d") if disabled else face_color
		var b := Color("#211a18") if disabled else base_color
		if not disabled:
			if _held and _hovered:
				f = f.darkened(0.10)
			elif _hovered:
				f = f.lightened(0.09)
		_shadow_panel.add_theme_stylebox_override(&"panel", _make_box(Color(0.03, 0.02, 0.04, 0.52)))
		_base_panel.add_theme_stylebox_override(&"panel", _make_box(b))
		var b_col := border_color
		var b_w := 2 if b_col.a > 0.01 else 0
		if _hovered and not disabled:
			b_col = Color("#f0cf82") if b_w > 0 else Color(1.0, 0.94, 0.80, 0.45)
			b_w = 2
		_face_panel.add_theme_stylebox_override(&"panel", _make_box(f, b_col, b_w))

	func _sync_layout() -> void:
		if _face_panel == null:
			return
		pivot_offset = size * 0.5
		var face_h := maxf(8.0, size.y - depth_px)
		_shadow_panel.position = Vector2(0.0, depth_px + 2.0)
		_shadow_panel.size = Vector2(size.x, face_h)
		_base_panel.position = Vector2(0.0, depth_px)
		_base_panel.size = Vector2(size.x, face_h)
		_face_panel.size = Vector2(size.x, face_h)
		_content.size = Vector2(size.x, face_h)

	func _on_enter() -> void:
		if disabled:
			return
		_hovered = true
		_scale_vel += 1.4
		_rebuild_styles()

	func _on_exit() -> void:
		_hovered = false
		_rebuild_styles()

	func _gui_input(event: InputEvent) -> void:
		if disabled:
			return
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_held = true
				_scale_vel -= 2.2
				_rebuild_styles()
			else:
				var should_fire := _held and _hovered
				_held = false
				_rebuild_styles()
				if should_fire:
					_scale_vel += 2.8
					if toggle_mode:
						button_pressed = not button_pressed
						toggled.emit(button_pressed)
					pressed.emit()
			accept_event()

	func _process(delta: float) -> void:
		_elapsed += delta
		var dt := minf(delta, 0.05)
		var target_scale := 1.0
		if not disabled:
			if _held and _hovered:
				target_scale = 0.96
			elif _hovered:
				target_scale = 1.045
		# Balatro 风格阻尼弹簧
		var force := (target_scale - _scale_val) * 260.0
		_scale_vel = (_scale_vel + force * dt) * exp(-18.0 * dt)
		_scale_val += _scale_vel * dt
		scale = Vector2.ONE * _scale_val

		var target_press := 1.0 if (_held and _hovered and not disabled) else 0.0
		_press_val = lerpf(_press_val, target_press, 1.0 - exp(-32.0 * dt))
		var shake_x := 0.0
		if _shake_time > 0.0:
			_shake_time = maxf(0.0, _shake_time - dt)
			shake_x = sin(_shake_time * 58.0) * 5.0 * (_shake_time / 0.28)
		_face_panel.position = Vector2(shake_x, _press_val * depth_px)
		_base_panel.position.x = shake_x
		_shadow_panel.position.x = shake_x

		var target_rot := 0.0
		if _hovered and not disabled and not _held:
			target_rot = deg_to_rad(hover_tilt_deg) * sin(_elapsed * 4.2 + _phase)
		_rot_val = lerpf(_rot_val, target_rot, 1.0 - exp(-16.0 * dt))
		rotation = _rot_val


var bg_review: Node2D
var ui_stage: Control
var ui_font: SystemFont
var rune_alpha_shader: Shader
var balance_g := 24
var displayed_balance := 24.0
var balance_label: Label
var balance_card: Panel
var balance_pop := 0.0
var balance_flash := Color.TRANSPARENT
var sell_mode := false
var rune_cursor := 2

var offers: Array[Dictionary] = []
var sold_slots := {}
var locked_slots := {}
var slot_roots: Array[Control] = []
var slot_goods_hosts: Array[Control] = []
var slot_rune_nodes: Array[Node3D] = []
var slot_rune_viewports: Array[SubViewport] = []
var slot_rune_shadows: Array[Polygon2D] = []
var slot_rune_hovered: Array[bool] = []
var slot_rune_lift: Array[float] = []
var slot_price_btns: Array[JuiceButton] = []
var slot_price_labels: Array[Label] = []
var slot_lock_btns: Array[JuiceButton] = []
var slot_lock_labels: Array[Label] = []
var slot_bar_nodes: Array[Control] = []

var mode_btn: JuiceButton
var mode_big_rtl: RichTextLabel
var mode_small_lbl: Label
var refresh_btn: JuiceButton
var refresh_cost_lbl: Label
var settings_btn: JuiceButton
var tooltip_card: Panel
var tooltip_name: Label
var tooltip_tag_panel: Panel
var tooltip_tag_lbl: Label
var tooltip_desc: Label
var tooltip_price: Label
var tooltip_visible_target := false
var tooltip_scale := 0.85
var active_hover_slot := -1
var sale_banner: Panel
var sale_banner_y := -120.0
var fx_layer: Control
var floating_texts: Array[Dictionary] = []


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("#120d11"))
	ui_font = SystemFont.new()
	ui_font.font_names = PackedStringArray(["PingFang SC", "Hiragino Sans GB", "Microsoft YaHei", "Noto Sans CJK SC", "sans-serif"])
	ui_font.font_weight = 700
	ui_font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	rune_alpha_shader = Shader.new()
	rune_alpha_shader.code = RUNE_ALPHA_GLOW_CODE

	bg_review = BG_SCENE.instantiate()
	add_child(bg_review)
	_apply_shop_visual_hierarchy()
	get_window().title = "商店 · Balatro 动效 UI + 成品符文／纹章审阅（按 R 重置）"

	ui_stage = Control.new()
	ui_stage.name = "UIStage"
	ui_stage.size = DESIGN_SIZE
	ui_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ui_stage)

	fx_layer = Control.new()
	fx_layer.name = "FXLayer"
	fx_layer.size = DESIGN_SIZE
	fx_layer.z_index = 40
	fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_stage.add_child(fx_layer)

	_init_offers()
	_build_top_bar()
	_build_right_controls()
	_build_slots()
	_build_tooltip()
	_build_sale_banner()

	resized.connect(_fit_ui)
	get_viewport().size_changed.connect(_fit_ui)
	_fit_ui()


func _fit_ui() -> void:
	var view_size := get_viewport().get_visible_rect().size
	if view_size.x <= 0.0 or view_size.y <= 0.0:
		return
	var factor := minf(view_size.x / DESIGN_SIZE.x, view_size.y / DESIGN_SIZE.y)
	ui_stage.scale = Vector2.ONE * factor
	ui_stage.position = ((view_size - DESIGN_SIZE * factor) * 0.5).floor()


func _apply_shop_visual_hierarchy() -> void:
	# 仅在运行实例上做主次光影分级，不修改 game/shop/background_review/ 源文件：
	# 1. 背景货架与瓶罐退后成暗夜衬景，保留吊灯烛火暖亮，避免上半屏抢商品焦点
	if bg_review == null or not ("layer_groups" in bg_review):
		return
	var groups: Dictionary = bg_review.layer_groups
	for group_name in ["CeilingBackground", "Shelves", "Stock"]:
		if not groups.has(group_name):
			continue
		var is_stock: bool = (group_name == "Stock")
		var exp_mul := 0.56 if is_stock else 0.64
		var tint_mul := Vector3(0.88, 0.86, 0.96) if is_stock else Vector3(0.90, 0.88, 0.95)
		for child in (groups[group_name] as Node).get_children():
			if child is Sprite2D and child.material is ShaderMaterial:
				var mat := child.material as ShaderMaterial
				var cur_exp := float(mat.get_shader_parameter("exposure"))
				if cur_exp <= 0.01:
					cur_exp = 1.0
				mat.set_shader_parameter("exposure", cur_exp * exp_mul)
				var cur_tint: Vector3 = mat.get_shader_parameter("albedo_tint")
				if cur_tint == Vector3.ZERO:
					cur_tint = Vector3.ONE
				mat.set_shader_parameter("albedo_tint", cur_tint * tint_mul)
				if is_stock:
					var cur_spec := float(mat.get_shader_parameter("specular_strength"))
					mat.set_shader_parameter("specular_strength", cur_spec * 0.45)

	# 2. 在货架与前柜之间叠一层柔和冷夜薄雾（吊灯在 z=4 之上不受遮挡，前景柜台在 z=3 之上保持通透清晰）
	if groups.has("CounterSeparation"):
		var veil_grad := Gradient.new()
		veil_grad.offsets = PackedFloat32Array([0.0, 0.65, 1.0])
		veil_grad.colors = PackedColorArray([
			Color(0.05, 0.03, 0.08, 0.24),
			Color(0.05, 0.03, 0.08, 0.34),
			Color(0.04, 0.02, 0.07, 0.46),
		])
		var veil_tex := GradientTexture2D.new()
		veil_tex.width = 4
		veil_tex.height = 205
		veil_tex.fill = GradientTexture2D.FILL_LINEAR
		veil_tex.fill_from = Vector2(0.5, 0.0)
		veil_tex.fill_to = Vector2(0.5, 1.0)
		veil_tex.gradient = veil_grad
		var veil := Sprite2D.new()
		veil.name = "BackgroundDepthVeil"
		veil.centered = false
		veil.position = Vector2(0, 0)
		veil.scale = Vector2(160.0, 1.0)
		veil.texture = veil_tex
		var veil_mat := CanvasItemMaterial.new()
		veil_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		veil.material = veil_mat
		(groups["CounterSeparation"] as Node).add_child(veil)

	# 3. 前景柜台盒体分级：上排丝绒压成吸光暗酒红以托出商品，下排空盒压暗半档不抢戏
	if groups.has("ForegroundCounter"):
		for child in (groups["ForegroundCounter"] as Node).get_children():
			if not (child is Sprite2D and child.material is ShaderMaterial):
				continue
			var mat := child.material as ShaderMaterial
			var key := String(child.name)
			var lower := key.to_lower()
			var cur_exp := float(mat.get_shader_parameter("exposure"))
			if cur_exp <= 0.01:
				cur_exp = 1.0
			var cur_tint: Vector3 = mat.get_shader_parameter("albedo_tint")
			if cur_tint == Vector3.ZERO:
				cur_tint = Vector3.ONE
			if key.begins_with("Box_1_"):
				# 下排当前为空盒，整体沉入阴影等待后续摆货
				mat.set_shader_parameter("exposure", cur_exp * 0.56)
				mat.set_shader_parameter("albedo_tint", cur_tint * Vector3(0.84, 0.76, 0.84))
			elif key.begins_with("Box_0_"):
				if lower.contains("lid_pad") or lower.contains("floor_pad"):
					# 上排红绒压深为暗酒红丝绒，让发光符文与浅色纹章成为绝对主角
					mat.set_shader_parameter("exposure", cur_exp * 0.68)
					mat.set_shader_parameter("albedo_tint", Vector3(0.76, 0.50, 0.58))
				elif lower.contains("hinge") or lower.contains("clasp") or lower.contains("trim"):
					mat.set_shader_parameter("exposure", cur_exp * 0.80)
			elif key.begins_with("Counter_"):
				mat.set_shader_parameter("exposure", cur_exp * 0.92)


func _init_offers() -> void:
	offers = [
		RUNE_POOL[0].duplicate(true),
		RUNE_POOL[1].duplicate(true),
		CREST_SLOTS[0].duplicate(true),
		CREST_SLOTS[1].duplicate(true),
	]
	sold_slots.clear()
	locked_slots.clear()
	locked_slots[1] = true # 演示 1 格已锁态，方便直观对比开锁与闭锁


func _price_of(item: Dictionary) -> int:
	return ECONOMY.price_g(String(item.price_key), 1)


func _make_label(text: String, font_size: int, color: Color, align := HORIZONTAL_ALIGNMENT_CENTER, shadow := true) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override(&"font", ui_font)
	l.add_theme_font_size_override(&"font_size", font_size)
	l.add_theme_color_override(&"font_color", color)
	if shadow:
		l.add_theme_color_override(&"font_shadow_color", Color(0.06, 0.03, 0.04, 0.65))
		l.add_theme_constant_override(&"shadow_offset_x", 0)
		l.add_theme_constant_override(&"shadow_offset_y", 2)
		l.add_theme_constant_override(&"shadow_outline_size", 0)
	return l


func _make_crystal_icon(sz: float, col := Color("#5fe4f7")) -> Control:
	# 精致多面水晶粉尘几何标记（无外部缺失贴图依赖，与晶石符文视觉同源）
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(sz, sz)
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var poly := Polygon2D.new()
	var c := sz * 0.5
	var r := sz * 0.44
	poly.polygon = PackedVector2Array([
		Vector2(c, c - r),
		Vector2(c + r * 0.72, c - r * 0.15),
		Vector2(c + r * 0.42, c + r * 0.85),
		Vector2(c - r * 0.42, c + r * 0.85),
		Vector2(c - r * 0.72, c - r * 0.15),
	])
	poly.color = col
	holder.add_child(poly)
	var facet := Polygon2D.new()
	facet.polygon = PackedVector2Array([
		Vector2(c, c - r * 0.92),
		Vector2(c + r * 0.30, c - r * 0.10),
		Vector2(c, c + r * 0.45),
		Vector2(c - r * 0.35, c - r * 0.12),
	])
	facet.color = Color(0.86, 0.99, 1.0, 0.82)
	holder.add_child(facet)
	return holder


func _build_top_bar() -> void:
	# 右上角粉尘余额牌（像素切角 + 暗古铜边）
	balance_card = Panel.new()
	balance_card.position = Vector2(962.0, 14.0)
	balance_card.size = Vector2(218.0, 44.0)
	balance_card.pivot_offset = balance_card.size * 0.5
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.11, 0.08, 0.09, 0.94)
	style.border_color = Color("#9f7b46")
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	style.corner_detail = 1
	style.anti_aliasing = false
	style.shadow_color = Color(0.02, 0.01, 0.03, 0.55)
	style.shadow_size = 3
	style.shadow_offset = Vector2(0, 3)
	balance_card.add_theme_stylebox_override(&"panel", style)
	ui_stage.add_child(balance_card)

	var hbox := HBoxContainer.new()
	hbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hbox.add_theme_constant_override(&"separation", 8)
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	balance_card.add_child(hbox)

	hbox.add_child(_make_crystal_icon(20.0))
	var title_lbl := _make_label("粉尘", 17, Color("#c9b79f"), HORIZONTAL_ALIGNMENT_LEFT)
	hbox.add_child(title_lbl)
	balance_label = _make_label("%d g" % balance_g, 22, Color("#8ceeff"), HORIZONTAL_ALIGNMENT_RIGHT)
	balance_label.custom_minimum_size = Vector2(74, 34)
	hbox.add_child(balance_label)

	# 最右侧设置入口按钮（SettingsReserved）
	settings_btn = JuiceButton.new()
	settings_btn.position = Vector2(1194.0, 14.0)
	settings_btn.size = Vector2(52.0, 44.0)
	settings_btn.corner_px = 4
	settings_btn.set_colors(Color("#362620"), Color("#1e1411"), Color("#e8d9c0"), Color("#85633c"))
	var gear_lbl := _make_label("⚙", 22, Color("#e8d9c0"))
	gear_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	settings_btn.get_content_root().add_child(gear_lbl)
	settings_btn.pressed.connect(func() -> void:
		_spawn_float_text("按 R 重置试玩 · Space 暂停烛光", Vector2(1010, 74), Color("#f6dea8"))
	)
	ui_stage.add_child(settings_btn)


func _build_right_controls() -> void:
	# 购买 / 出售切换主按钮（收稳色度与体量，不和展柜商品抢视觉重心）
	mode_btn = JuiceButton.new()
	mode_btn.position = Vector2(1106.0, 420.0)
	mode_btn.size = Vector2(148.0, 102.0)
	mode_btn.depth_px = 5.0
	mode_btn.corner_px = 4
	mode_btn.hover_tilt_deg = 1.8
	mode_btn.set_colors(Color("#8c2f2d"), Color("#4f1716"), Color("#fff4e3"), Color("#c98863"))
	mode_btn.pressed.connect(_toggle_sell_mode)
	ui_stage.add_child(mode_btn)

	mode_big_rtl = RichTextLabel.new()
	mode_big_rtl.bbcode_enabled = true
	mode_big_rtl.scroll_active = false
	mode_big_rtl.fit_content = false
	mode_big_rtl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mode_big_rtl.position = Vector2(10, 14)
	mode_big_rtl.size = Vector2(128, 48)
	mode_big_rtl.add_theme_font_override(&"normal_font", ui_font)
	mode_big_rtl.add_theme_font_size_override(&"normal_font_size", 32)
	mode_big_rtl.add_theme_color_override(&"default_color", Color("#fff4e2"))
	mode_big_rtl.add_theme_color_override(&"font_shadow_color", Color(0.12, 0.03, 0.04, 0.72))
	mode_big_rtl.add_theme_constant_override(&"shadow_offset_y", 2)
	mode_big_rtl.install_effect(WaveFloatEffect.new())
	mode_btn.get_content_root().add_child(mode_big_rtl)

	mode_small_lbl = _make_label("切至出售", 15, Color(0.98, 0.89, 0.78, 0.72), HORIZONTAL_ALIGNMENT_RIGHT)
	mode_small_lbl.position = Vector2(12, 66)
	mode_small_lbl.size = Vector2(124, 22)
	mode_btn.get_content_root().add_child(mode_small_lbl)
	_sync_mode_button()

	# 刷新按钮（沉稳靛青漆木感）
	refresh_btn = JuiceButton.new()
	refresh_btn.position = Vector2(1106.0, 540.0)
	refresh_btn.size = Vector2(148.0, 80.0)
	refresh_btn.depth_px = 5.0
	refresh_btn.corner_px = 4
	refresh_btn.hover_tilt_deg = 1.6
	refresh_btn.set_colors(Color("#245773"), Color("#133142"), Color("#f2f9ff"), Color("#68a7c4"))
	refresh_btn.pressed.connect(_on_refresh_pressed)
	ui_stage.add_child(refresh_btn)

	var rf_top := _make_label("↻ 刷新", 24, Color("#f7fbff"))
	rf_top.position = Vector2(0, 9)
	rf_top.size = Vector2(148, 32)
	refresh_btn.get_content_root().add_child(rf_top)

	var rf_cost_row := HBoxContainer.new()
	rf_cost_row.position = Vector2(0, 42)
	rf_cost_row.size = Vector2(148, 22)
	rf_cost_row.alignment = BoxContainer.ALIGNMENT_CENTER
	rf_cost_row.add_theme_constant_override(&"separation", 5)
	rf_cost_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	refresh_btn.get_content_root().add_child(rf_cost_row)
	rf_cost_row.add_child(_make_crystal_icon(14.0))
	refresh_cost_lbl = _make_label("%d g" % REFRESH_COST_G, 17, Color("#bdeeff"))
	rf_cost_row.add_child(refresh_cost_lbl)


func _build_slots() -> void:
	slot_roots.resize(4)
	slot_goods_hosts.resize(4)
	slot_rune_nodes.resize(4)
	slot_rune_viewports.resize(4)
	slot_rune_shadows.resize(4)
	slot_rune_hovered.resize(4)
	slot_rune_lift.resize(4)
	slot_price_btns.resize(4)
	slot_price_labels.resize(4)
	slot_lock_btns.resize(4)
	slot_lock_labels.resize(4)
	slot_bar_nodes.resize(4)

	for i in 4:
		var root_node := Control.new()
		root_node.name = "ShopSlot_%d" % i
		root_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ui_stage.add_child(root_node)
		slot_roots[i] = root_node

		var host := Control.new()
		host.name = "GoodsHost"
		host.position = Vector2(SLOT_CENTERS_X[i] - 58.0, GOODS_CENTER_Y - 58.0)
		host.size = Vector2(116.0, 116.0)
		host.pivot_offset = host.size * 0.5
		host.mouse_filter = Control.MOUSE_FILTER_PASS
		host.mouse_entered.connect(_on_slot_hover.bind(i, true))
		host.mouse_exited.connect(_on_slot_hover.bind(i, false))
		root_node.add_child(host)
		slot_goods_hosts[i] = host
		slot_rune_hovered[i] = false
		slot_rune_lift[i] = 0.0

		# 下方操作条：暗胡桃嵌铜铭牌价签 + 克制暗木/古铜锁钮，不再抢上方商品高光
		var bar := HBoxContainer.new()
		bar.position = Vector2(SLOT_CENTERS_X[i] - ACTION_BAR_W * 0.5, ACTION_BAR_Y)
		bar.size = Vector2(ACTION_BAR_W, ACTION_BAR_H)
		bar.add_theme_constant_override(&"separation", 6)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root_node.add_child(bar)
		slot_bar_nodes[i] = bar

		var price_btn := JuiceButton.new()
		price_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		price_btn.custom_minimum_size = Vector2(88.0, ACTION_BAR_H)
		price_btn.depth_px = 3.0
		price_btn.corner_px = 3
		price_btn.set_colors(Color("#36251d"), Color("#1d130f"), Color("#f5e5c7"), Color("#9e7949"))
		price_btn.pressed.connect(_on_buy_slot.bind(i))
		price_btn.mouse_entered.connect(_on_slot_hover.bind(i, true))
		price_btn.mouse_exited.connect(_on_slot_hover.bind(i, false))
		bar.add_child(price_btn)
		slot_price_btns[i] = price_btn

		var p_row := HBoxContainer.new()
		p_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		p_row.alignment = BoxContainer.ALIGNMENT_CENTER
		p_row.add_theme_constant_override(&"separation", 5)
		p_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		price_btn.get_content_root().add_child(p_row)
		p_row.add_child(_make_crystal_icon(14.0, Color("#5ee4f7")))
		var p_lbl := _make_label("4 g", 17, Color("#f5e6c8"), HORIZONTAL_ALIGNMENT_LEFT, true)
		p_row.add_child(p_lbl)
		slot_price_labels[i] = p_lbl

		var lock_btn := JuiceButton.new()
		lock_btn.toggle_mode = true
		lock_btn.button_pressed = locked_slots.has(i)
		lock_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lock_btn.custom_minimum_size = Vector2(88.0, ACTION_BAR_H)
		lock_btn.depth_px = 3.0
		lock_btn.corner_px = 3
		lock_btn.toggled.connect(_on_lock_toggled.bind(i))
		bar.add_child(lock_btn)
		slot_lock_btns[i] = lock_btn

		var l_lbl := _make_label("锁定", 16, Color("#b8a690"))
		l_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		lock_btn.get_content_root().add_child(l_lbl)
		slot_lock_labels[i] = l_lbl

		_populate_slot_visual(i, false)
		_sync_slot_buttons(i)


func _populate_slot_visual(slot: int, animate_pop: bool) -> void:
	var host := slot_goods_hosts[slot]
	for child in host.get_children():
		child.queue_free()
	slot_rune_nodes[slot] = null
	slot_rune_viewports[slot] = null
	slot_rune_shadows[slot] = null

	if sold_slots.has(slot):
		return

	var item := offers[slot]
	if item.has("scene"):
		# 盒内红绒面上的柔和接影（与纹章投影一致，悬停浮起时略收细）
		var sh := Polygon2D.new()
		var pts := PackedVector2Array()
		for k in 20:
			var a := TAU * float(k) / 20.0
			pts.append(Vector2(cos(a) * 28.0, sin(a) * 10.0))
		sh.polygon = pts
		sh.position = Vector2(58.0, 90.0)
		sh.color = Color(0.05, 0.01, 0.03, 0.54)
		host.add_child(sh)
		slot_rune_shadows[slot] = sh

		# 3D 发光晶石符文：低分辨率像素化 SubViewport + 暖烛光统一 + 透明保 Alpha 发光
		var vp := SubViewport.new()
		vp.size = Vector2i(52, 52)
		vp.own_world_3d = true
		vp.transparent_bg = true
		vp.msaa_3d = Viewport.MSAA_DISABLED
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		host.add_child(vp)

		var world := Node3D.new()
		vp.add_child(world)

		var env := WorldEnvironment.new()
		env.environment = Environment.new()
		env.environment.background_mode = Environment.BG_CLEAR_COLOR
		env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.environment.ambient_light_color = Color(0.62, 0.50, 0.56)
		env.environment.ambient_light_energy = 0.55
		world.add_child(env)

		var key := DirectionalLight3D.new()
		key.rotation_degrees = Vector3(-48, -22, 0)
		key.light_color = Color(1.0, 0.84, 0.64)
		key.light_energy = 1.35
		world.add_child(key)

		var rim := DirectionalLight3D.new()
		rim.rotation_degrees = Vector3(32, 115, 0)
		rim.light_color = Color(0.88, 0.78, 0.96)
		rim.light_energy = 0.72
		world.add_child(rim)

		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = 2.72
		world.add_child(cam)
		cam.position = Vector3(0.0, 4.2, 3.0)
		cam.look_at(Vector3.ZERO)

		var rune: Node3D = load(String(item.scene)).instantiate()
		rune.motion_phase = slot * 1.3
		world.add_child(rune)
		slot_rune_nodes[slot] = rune
		slot_rune_viewports[slot] = vp

		var rect := TextureRect.new()
		rect.texture = vp.get_texture()
		rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.position = Vector2(10, 10)
		rect.size = Vector2(96, 96)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var glow := ShaderMaterial.new()
		glow.shader = rune_alpha_shader
		rect.material = glow
		host.add_child(rect)
	else:
		# 成品纹章：直接挂载作者的 CrestHoverView（略收小留出暗酒红绒呼吸框）
		var crest := CREST_HOVER.new()
		crest.position = Vector2(16, 14)
		crest.size = Vector2(84, 84)
		crest.idle_phase = slot * 1.4
		if String(item.kind) == "common":
			crest.crest_texture = CREST_COMMON_TEX
			crest.crest_material = CREST_COMMON_MAT.duplicate()
		else:
			var sky_col := ImageTexture.create_from_image(
				Image.load_from_file(ProjectSettings.globalize_path("res://../docs/art/crests/sky-v4/crest_sky_color.png"))
			)
			var sky_nrm := ImageTexture.create_from_image(
				Image.load_from_file(ProjectSettings.globalize_path("res://../docs/art/crests/sky-v1/crest_sky_normal.png"))
			)
			var sky_msk := ImageTexture.create_from_image(
				Image.load_from_file(ProjectSettings.globalize_path("res://../docs/art/crests/sky-v1/crest_sky_highlight_mask.png"))
			)
			var sky_mat: ShaderMaterial = CREST_COMMON_MAT.duplicate()
			sky_mat.set_shader_parameter("crest_normal", sky_nrm)
			sky_mat.set_shader_parameter("highlight_mask", sky_msk)
			crest.crest_texture = sky_col
			crest.crest_material = sky_mat
		crest.mouse_entered.connect(_on_slot_hover.bind(slot, true))
		crest.mouse_exited.connect(_on_slot_hover.bind(slot, false))
		host.add_child(crest)

	if animate_pop:
		host.scale = Vector2.ONE * 0.25
		host.modulate.a = 0.0
		var tw := create_tween().set_parallel(true)
		tw.tween_property(host, "scale", Vector2.ONE, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(host, "modulate:a", 1.0, 0.18)


func _sync_slot_buttons(slot: int) -> void:
	var item := offers[slot]
	var price := _price_of(item)
	var is_sold := sold_slots.has(slot)
	var is_locked := locked_slots.has(slot)
	var pbtn := slot_price_btns[slot]
	var plbl := slot_price_labels[slot]
	var lbtn := slot_lock_btns[slot]
	var llbl := slot_lock_labels[slot]

	if is_sold:
		pbtn.set_disabled_state(true)
		plbl.text = "已购"
		plbl.add_theme_color_override(&"font_color", Color("#b2a59c"))
	elif sell_mode:
		pbtn.set_disabled_state(true)
		plbl.text = "%d g" % price
		plbl.add_theme_color_override(&"font_color", Color("#b2a59c"))
	else:
		pbtn.set_disabled_state(false)
		plbl.text = "%d g" % price
		var affordable := balance_g >= price
		pbtn.set_colors(
			Color("#36251d") if affordable else Color("#3c2320"),
			Color("#1d130f") if affordable else Color("#221210"),
			Color("#f5e6c8") if affordable else Color("#e88c7e"),
			Color("#9e7949") if affordable else Color("#7d453d")
		)
		plbl.add_theme_color_override(&"font_color", Color("#f5e6c8") if affordable else Color("#f0988a"))

	lbtn.button_pressed = is_locked
	lbtn.set_disabled_state(is_sold or sell_mode)
	if is_sold or sell_mode:
		llbl.text = "锁定"
		llbl.add_theme_color_override(&"font_color", Color("#7d716a"))
	elif is_locked:
		lbtn.set_colors(Color("#8c6222"), Color("#4f340e"), Color("#fff2d4"), Color("#e0b861"))
		llbl.text = "已锁"
		llbl.add_theme_color_override(&"font_color", Color("#fff2d4"))
		llbl.add_theme_color_override(&"font_shadow_color", Color(0.14, 0.08, 0.02, 0.65))
	else:
		lbtn.set_colors(Color("#291d19"), Color("#17100e"), Color("#b8a690"), Color("#5c4438"))
		llbl.text = "锁定"
		llbl.add_theme_color_override(&"font_color", Color("#b8a690"))
		llbl.add_theme_color_override(&"font_shadow_color", Color(0.04, 0.02, 0.03, 0.65))


func _sync_all_buttons() -> void:
	for i in 4:
		_sync_slot_buttons(i)
	var all_runes_locked := locked_slots.has(0) and locked_slots.has(1)
	refresh_btn.set_disabled_state(sell_mode or all_runes_locked or balance_g < REFRESH_COST_G)


func _sync_mode_button() -> void:
	if sell_mode:
		mode_btn.set_colors(Color("#236b50"), Color("#133d2e"), Color("#f0fff7"), Color("#68c29c"))
		mode_big_rtl.text = "[center][juice_wave]出售[/juice_wave][/center]"
		mode_small_lbl.text = "切回购买"
	else:
		mode_btn.set_colors(Color("#8c2f2d"), Color("#4f1716"), Color("#fff4e3"), Color("#c98863"))
		mode_big_rtl.text = "[center][juice_wave]购买[/juice_wave][/center]"
		mode_small_lbl.text = "切至出售"


func _build_tooltip() -> void:
	tooltip_card = Panel.new()
	tooltip_card.position = Vector2(24.0, 266.0)
	tooltip_card.size = Vector2(360.0, 126.0)
	tooltip_card.pivot_offset = Vector2(180.0, 126.0)
	tooltip_card.z_index = 25
	tooltip_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tooltip_card.modulate.a = 0.0
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.09, 0.06, 0.08, 0.95)
	st.border_color = Color("#b38a4c")
	st.set_border_width_all(2)
	st.set_corner_radius_all(4)
	st.corner_detail = 1
	st.anti_aliasing = false
	st.shadow_color = Color(0.02, 0.01, 0.03, 0.68)
	st.shadow_size = 6
	st.shadow_offset = Vector2(0, 4)
	tooltip_card.add_theme_stylebox_override(&"panel", st)
	ui_stage.add_child(tooltip_card)

	tooltip_name = _make_label("", 22, Color("#fff3db"), HORIZONTAL_ALIGNMENT_LEFT)
	tooltip_name.position = Vector2(18, 12)
	tooltip_name.size = Vector2(210, 30)
	tooltip_card.add_child(tooltip_name)

	tooltip_tag_panel = Panel.new()
	tooltip_tag_panel.position = Vector2(246, 14)
	tooltip_tag_panel.size = Vector2(96, 26)
	tooltip_tag_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tooltip_card.add_child(tooltip_tag_panel)

	tooltip_tag_lbl = _make_label("", 14, Color("#ffffff"))
	tooltip_tag_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tooltip_tag_panel.add_child(tooltip_tag_lbl)

	tooltip_desc = _make_label("", 16, Color("#dcd0c0"), HORIZONTAL_ALIGNMENT_LEFT)
	tooltip_desc.position = Vector2(18, 48)
	tooltip_desc.size = Vector2(324, 48)
	tooltip_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tooltip_desc.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	tooltip_card.add_child(tooltip_desc)

	tooltip_price = _make_label("", 15, Color("#7ef0ff"), HORIZONTAL_ALIGNMENT_RIGHT)
	tooltip_price.position = Vector2(210, 96)
	tooltip_price.size = Vector2(132, 22)
	tooltip_card.add_child(tooltip_price)


func _build_sale_banner() -> void:
	# 出售态上方滑入的轻量提示条（示意买卖切换动效）
	sale_banner = Panel.new()
	sale_banner.position = Vector2(360.0, -90.0)
	sale_banner.size = Vector2(560.0, 56.0)
	sale_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.11, 0.24, 0.19, 0.94)
	st.border_color = Color("#58c498")
	st.set_border_width_all(2)
	st.set_corner_radius_all(10)
	sale_banner.add_theme_stylebox_override(&"panel", st)
	var lbl := _make_label("出售模式 · 点右侧绿色按钮切回购买（按 R 重置粉尘与货架）", 17, Color("#e9fff5"))
	lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sale_banner.add_child(lbl)
	ui_stage.add_child(sale_banner)


func _on_slot_hover(slot: int, entered: bool) -> void:
	slot_rune_hovered[slot] = entered
	if entered:
		if sold_slots.has(slot) or sell_mode:
			return
		active_hover_slot = slot
		var item := offers[slot]
		tooltip_name.text = String(item.name)
		tooltip_tag_lbl.text = String(item.rarity)
		var tag_style := StyleBoxFlat.new()
		tag_style.bg_color = item.rarity_color
		tag_style.set_corner_radius_all(5)
		tooltip_tag_panel.add_theme_stylebox_override(&"panel", tag_style)
		tooltip_desc.text = String(item.desc)
		tooltip_price.text = "售价  %d g" % _price_of(item)
		tooltip_card.position = Vector2(clampf(SLOT_CENTERS_X[slot] - 180.0, 22.0, 898.0), 266.0)
		tooltip_visible_target = true
		tooltip_scale = 0.86
	else:
		if active_hover_slot == slot:
			active_hover_slot = -1
			tooltip_visible_target = false


func _on_buy_slot(slot: int) -> void:
	if sold_slots.has(slot) or sell_mode:
		return
	var item := offers[slot]
	var cost := _price_of(item)
	if balance_g < cost:
		slot_price_btns[slot].trigger_shake()
		_spawn_float_text("粉尘不足 (差 %d g)" % (cost - balance_g), Vector2(SLOT_CENTERS_X[slot] - 70, ACTION_BAR_Y - 18), Color("#ff8a7a"))
		return

	_change_balance(-cost, Vector2(SLOT_CENTERS_X[slot] - 26, ACTION_BAR_Y - 12))
	sold_slots[slot] = true
	locked_slots.erase(slot)
	if active_hover_slot == slot:
		active_hover_slot = -1
		tooltip_visible_target = false

	# 购买后商品向上弹出并淡出
	var host := slot_goods_hosts[slot]
	var tw := create_tween().set_parallel(true)
	tw.tween_property(host, "position:y", host.position.y - 34.0, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(host, "scale", Vector2.ONE * 1.18, 0.14)
	tw.tween_property(host, "modulate:a", 0.0, 0.24)
	tw.chain().tween_callback(func() -> void:
		host.position.y = GOODS_CENTER_Y - 58.0
		host.scale = Vector2.ONE
		host.modulate.a = 1.0
		_populate_slot_visual(slot, false)
	)
	_sync_all_buttons()


func _on_lock_toggled(is_locked: bool, slot: int) -> void:
	if is_locked:
		locked_slots[slot] = true
		_spawn_float_text("已锁定", Vector2(SLOT_CENTERS_X[slot] + 18, ACTION_BAR_Y - 14), Color("#f5d178"))
	else:
		locked_slots.erase(slot)
	# 上方商品轻点头反馈
	var host := slot_goods_hosts[slot]
	var tw := create_tween()
	tw.tween_property(host, "scale", Vector2.ONE * 1.08, 0.08).set_trans(Tween.TRANS_SINE)
	tw.tween_property(host, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_sync_all_buttons()


func _on_refresh_pressed() -> void:
	if sell_mode or balance_g < REFRESH_COST_G:
		refresh_btn.trigger_shake()
		return
	var changed_any := false
	for slot in 2:
		if locked_slots.has(slot):
			slot_lock_btns[slot].trigger_shake()
			continue
		changed_any = true
		var next_rune: Dictionary = RUNE_POOL[rune_cursor % RUNE_POOL.size()].duplicate(true)
		rune_cursor += 1
		if next_rune.id == offers[1 - slot].id:
			next_rune = RUNE_POOL[rune_cursor % RUNE_POOL.size()].duplicate(true)
			rune_cursor += 1
		offers[slot] = next_rune
		sold_slots.erase(slot)
		var delay := slot * 0.09
		get_tree().create_timer(delay).timeout.connect(func() -> void:
			_populate_slot_visual(slot, true)
			_sync_slot_buttons(slot)
		)
	if changed_any:
		_change_balance(-REFRESH_COST_G, Vector2(1152, 508))
		_sync_all_buttons()


func _toggle_sell_mode() -> void:
	sell_mode = not sell_mode
	tooltip_visible_target = false
	active_hover_slot = -1
	_sync_mode_button()
	_sync_all_buttons()


func _change_balance(delta_g: int, spawn_pos: Vector2) -> void:
	balance_g += delta_g
	balance_pop = 1.0
	balance_flash = Color("#ffab8a") if delta_g < 0 else Color("#88ffc6")
	var txt := "%d g" % delta_g if delta_g < 0 else "+%d g" % delta_g
	_spawn_float_text(txt, spawn_pos, balance_flash)
	_spawn_float_text(txt, Vector2(1070.0, 62.0), balance_flash)


func _spawn_float_text(text: String, pos: Vector2, color: Color) -> void:
	var pill := PanelContainer.new()
	pill.position = pos
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.09, 0.06, 0.08, 0.84)
	st.border_color = color * Color(1.0, 1.0, 1.0, 0.65)
	st.set_border_width_all(1)
	st.set_corner_radius_all(7)
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 3
	st.content_margin_bottom = 3
	pill.add_theme_stylebox_override(&"panel", st)
	var lbl := _make_label(text, 20, color, HORIZONTAL_ALIGNMENT_CENTER)
	pill.add_child(lbl)
	fx_layer.add_child(pill)
	floating_texts.append({
		"node": pill,
		"vel": Vector2(randf_range(-14.0, 14.0), -64.0),
		"age": 0.0,
		"life": 0.90,
	})


func _reset_demo() -> void:
	balance_g = 24
	displayed_balance = 24.0
	sell_mode = false
	tooltip_visible_target = false
	active_hover_slot = -1
	_init_offers()
	_sync_mode_button()
	for i in 4:
		_populate_slot_visual(i, true)
	_sync_all_buttons()
	_spawn_float_text("已重置试玩", Vector2(560, 100), Color("#f6dea8"))


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_R:
		_reset_demo()


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)

	# 1. Balatro 风格余额滚动跳动 + 变色弹回
	if absf(displayed_balance - float(balance_g)) > 0.05:
		var speed := maxf(18.0, absf(float(balance_g) - displayed_balance) * 9.0)
		displayed_balance = move_toward(displayed_balance, float(balance_g), speed * dt)
		balance_label.text = "%d g" % int(round(displayed_balance))
	else:
		displayed_balance = float(balance_g)
		balance_label.text = "%d g" % balance_g

	if balance_pop > 0.001:
		balance_pop = maxf(0.0, balance_pop - dt * 3.8)
		var pulse := 1.0 + sin(balance_pop * PI) * 0.16
		balance_card.scale = Vector2.ONE * pulse
		balance_label.add_theme_color_override(&"font_color", Color("#7ef0ff").lerp(balance_flash, balance_pop))
	else:
		balance_card.scale = Vector2.ONE
		balance_label.add_theme_color_override(&"font_color", Color("#7ef0ff"))

	# 2. 3D 晶石符文悬停浮起、加速自转与发光强化
	for i in 2:
		var rune := slot_rune_nodes[i]
		if rune == null:
			continue
		var target := 1.0 if (slot_rune_hovered[i] and not sell_mode and not sold_slots.has(i)) else 0.0
		slot_rune_lift[i] = lerpf(slot_rune_lift[i], target, 1.0 - exp(-18.0 * dt))
		var host := slot_goods_hosts[i]
		host.position.y = (GOODS_CENTER_Y - 58.0) - slot_rune_lift[i] * 8.0
		if not sold_slots.has(i):
			host.scale = Vector2.ONE * (1.0 + slot_rune_lift[i] * 0.10)
		var sh := slot_rune_shadows[i]
		if sh != null:
			sh.scale = Vector2.ONE * lerpf(1.0, 0.78, slot_rune_lift[i])
			sh.position.y = lerpf(92.0, 99.0, slot_rune_lift[i])
			sh.color.a = lerpf(0.42, 0.24, slot_rune_lift[i])
		rune.glyph_energy = lerpf(0.75, 1.55, slot_rune_lift[i])
		rune.edge_energy = lerpf(0.42, 0.72, slot_rune_lift[i])
		if slot_rune_lift[i] > 0.05:
			rune.stone.rotation.y += dt * 1.45 * slot_rune_lift[i]

	# 3. 悬停详情卡弹性显隐
	var target_a := 1.0 if tooltip_visible_target else 0.0
	tooltip_card.modulate.a = lerpf(tooltip_card.modulate.a, target_a, 1.0 - exp(-22.0 * dt))
	var target_s := 1.0 if tooltip_visible_target else 0.90
	tooltip_scale = lerpf(tooltip_scale, target_s, 1.0 - exp(-20.0 * dt))
	tooltip_card.scale = Vector2.ONE * tooltip_scale

	# 4. 出售提示条滑入滑出
	var target_banner_y := 14.0 if sell_mode else -90.0
	sale_banner_y = lerpf(sale_banner_y, target_banner_y, 1.0 - exp(-14.0 * dt))
	sale_banner.position.y = sale_banner_y

	# 5. 飘字物理弧线更新
	for idx in range(floating_texts.size() - 1, -1, -1):
		var fx := floating_texts[idx]
		fx.age = float(fx.age) + dt
		var node: Control = fx.node
		if fx.age >= float(fx.life):
			node.queue_free()
			floating_texts.remove_at(idx)
			continue
		var vel: Vector2 = fx.vel
		vel.y += 120.0 * dt
		fx.vel = vel
		node.position += vel * dt
		node.pivot_offset = node.size * 0.5
		var t: float = float(fx.age) / float(fx.life)
		node.scale = Vector2.ONE * (1.0 + sin(minf(t * 4.0, 1.0) * PI) * 0.18)
		node.modulate.a = 1.0 - smoothstep(0.55, 1.0, t)
