extends Control
## 正式武器锻造界面（res://forge/forge_scene.tscn）。
## 视觉风格与商店（shop_scene.tscn）、营地（camp_scene.tscn）完全统一：
## 采用方舟像素字体、暗木锻铁与旧黄铜切角框、实时像素化 3D 火炉/铁砧锤击火花舞台、
## 四把真实 3D 武器陈列台、悬浮发光 3D 晶石符文槽，以及弹簧按压、滚动数字与飘字反馈。

signal state_changed
signal return_to_camp_requested
signal weapon_crafted(weapon_id: String, cost_g: int)
signal option_upgraded(weapon_id: String, option_key: String, coin_cost: int)
signal coin_purchased(cost_g: int)
signal rune_installed(weapon_id: String, slot_idx: int, rune_id: String, cost_g: int)
signal rune_removed(weapon_id: String, slot_idx: int, rune_id: String, cost_g: int, refunded_coins: int)
signal rune_cleared(weapon_id: String, slot_idx: int, rune_id: String)

const CATALOG := preload("res://forge/forge_catalog.gd")
const STATE_SCRIPT := preload("res://forge/forge_state.gd")
const WORKSHOP_STAGE := preload("res://forge/forge_workshop_stage.gd")
const WEAPON_PEDESTAL := preload("res://forge/forge_weapon_pedestal.gd")
const JUICE_BTN := preload("res://shop/juice_button.gd")
const RUNE_ALPHA_GLOW := preload("res://shop/rune_alpha_glow.gdshader")
const PIXEL_FONT := preload("res://camp/art/fonts/ark-pixel-12px-proportional-zh_hans.ttf")
const ECONOMY := preload("res://economy/prototype.tres")

const DESIGN_SIZE := Vector2(1280.0, 720.0)
const OWNED_TAB_KEY := "__owned_weapons__"

# 与商店（shop_scene.gd）和营地（camp_scene.gd）统一像素切角色板
const COL_BG_DARK := Color("#120c0b")
const COL_CABINET_BG := Color("#1f1512")
const COL_CABINET_INNER := Color("#291c17")
const COL_VELVET_NICHE := Color("#231115")
const COL_VELVET_CARD := Color("#281519")
const COL_ROW_BG := Color("#2b1e19")
const COL_ROW_DONE := Color("#231b16")
const COL_BRASS_BORDER := Color("#9f7b46")
const COL_BRASS_SUBTLE := Color("#634a34")
const COL_GOLD_BRIGHT := Color("#f2c96b")
const COL_TEXT_CREAM := Color("#fff4e2")
const COL_TEXT_WARM := Color("#dfd0bc")
const COL_TEXT_DIM := Color("#a59380")
const COL_CRYSTAL_BLUE := Color("#8ceeff")
const COL_CRIMSON_FACE := Color("#8c2f2d")
const COL_CRIMSON_BASE := Color("#4f1716")
const COL_CRIMSON_BORDER := Color("#d48b66")
const COL_STEEL_FACE := Color("#245773")
const COL_STEEL_BASE := Color("#133142")
const COL_STEEL_BORDER := Color("#68a7c4")
const COL_WALNUT_FACE := Color("#36251d")
const COL_WALNUT_BASE := Color("#1d130f")
const COL_CAMP_BACK_FACE := Color("#2f3a2c")
const COL_CAMP_BACK_BASE := Color("#161e15")
const COL_CAMP_BACK_BORDER := Color("#8a9271")
const COL_DANGER_TEXT := Color("#ff8a78")


class WaveFloatEffect extends RichTextEffect:
	var bbcode := "juice_wave"

	func _process_custom_fx(char_fx: CharFXTransform) -> bool:
		char_fx.offset.y += sin(char_fx.elapsed_time * 3.8 + char_fx.relative_index * 0.9) * 2.0
		return true


class SocketRingGraphic extends Control:
	var ring_color := Color("#8c6b43")
	var pulse := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		pulse += delta * 2.6
		queue_redraw()

	func _draw() -> void:
		var c := (size * 0.5).round()
		var r := minf(size.x, size.y) * 0.34
		var alpha_mul := 0.78 + 0.22 * sin(pulse)
		var col := Color(ring_color.r, ring_color.g, ring_color.b, ring_color.a * alpha_mul)
		var pts := PackedVector2Array()
		for i in 9:
			var a := TAU * float(i) / 8.0 + PI * 0.125
			pts.append((c + Vector2(cos(a), sin(a)) * r).round())
		draw_polyline(pts, col, 2.0, false)
		var inner_pts := PackedVector2Array()
		for i in 5:
			var a2 := TAU * float(i) / 4.0
			inner_pts.append((c + Vector2(cos(a2), sin(a2)) * (r * 0.42)).round())
		draw_polyline(inner_pts, col.lightened(0.15), 1.5, false)


@export var initial_stage: int = 1
@export var initial_dust_g: int = 24
@export var initial_coins: int = 2
@export var rune_pixel_resolution: int = 58
@export var rune_camera_size: float = 2.62

var state: ForgeState

## 当前主视图："upgrade" | "craft" | "rune"
var current_view: String = "upgrade"
var selected_weapon_id: String = "weapon_sword"
var selected_option_key: String = ""
var selected_blueprint_id: String = "weapon_hammer"
var just_crafted_weapon_id: String = ""

## 符文装配页状态
var selected_rune_slot: int = 0
var selected_inventory_uid: String = ""
var rune_detail_open: bool = false

## 确认浮层状态："" | "buy_coin" | "clear_rune" | "low_reserve"
var active_modal: String = ""
var _pending_low_reserve_desc: String = ""
var _pending_low_reserve_cost: int = 0
var _pending_low_reserve_action: Callable = Callable()
var _action_busy: bool = false

## 滚动余额与动效状态
var _displayed_dust: float = 24.0
var _displayed_coins: float = 2.0
var _floating_texts: Array[Dictionary] = []
var _hover_lifts: Array[Dictionary] = []

## 核心节点引用（保留测试与外部宿主访问兼容）
var bg_rect: ColorRect
var ui_stage: Control
var fx_layer: Control
var rune_vp_pool: Node

var top_back_btn: ShopJuiceButton
var top_back_lbl: Label
var top_title_lbl: Label
var top_sub_lbl: Label
var wallet_card: Panel
var dust_value_lbl: Label
var coin_value_lbl: Label

var forge_main_root: Control
var workshop_panel: Panel
var workshop_stage: ForgeWorkshopStage
var workshop_caption_lbl: Label
var mode_upgrade_btn: ShopJuiceButton
var mode_craft_btn: ShopJuiceButton
var right_main_panel: Panel

var upgrade_view_root: Control
var upgrade_weapon_pedestal: ForgeWeaponPedestal
var craft_view_root: Control
var craft_weapon_pedestal: ForgeWeaponPedestal

var rune_view_root: Control
var rune_left_panel: Panel
var rune_weapon_pedestal: ForgeWeaponPedestal
var rune_detail_panel: Panel

var modal_backdrop: ColorRect
var modal_card: Panel
var toast_lbl: Label
var toast_timer: float = 0.0

var _rune_viewports: Dictionary = {}
var _rune_nodes: Dictionary = {}


func _ready() -> void:
	RenderingServer.set_default_clear_color(COL_BG_DARK)
	clip_contents = true

	if state == null:
		state = STATE_SCRIPT.create_default(ECONOMY)
		state.stage = initial_stage
		state.dust_g = initial_dust_g
		state.coins = initial_coins
	_displayed_dust = float(state.dust_g)
	_displayed_coins = float(state.coins)
	_ensure_valid_selections(true)

	_build_scaffold()
	resized.connect(_fit_ui)
	if get_viewport() != null and not get_viewport().size_changed.is_connected(_fit_ui):
		get_viewport().size_changed.connect(_fit_ui)
	_fit_ui()
	refresh_ui(false)


func bind_state(new_state: ForgeState) -> void:
	state = new_state
	if state != null:
		_displayed_dust = float(state.dust_g)
		_displayed_coins = float(state.coins)
	_ensure_valid_selections(true)
	if is_node_ready():
		refresh_ui(false)


func set_balance_and_coins(new_dust_g: int, new_coins: int) -> void:
	if state == null:
		return
	state.dust_g = maxi(0, new_dust_g)
	state.coins = maxi(0, new_coins)
	if is_node_ready():
		refresh_ui(false)


func _fit_ui() -> void:
	var avail := size
	if avail.x <= 1.0 or avail.y <= 1.0:
		if get_viewport() != null:
			avail = get_viewport().get_visible_rect().size
	if avail.x <= 1.0 or avail.y <= 1.0:
		return
	if ui_stage != null:
		var factor := minf(avail.x / DESIGN_SIZE.x, avail.y / DESIGN_SIZE.y)
		ui_stage.scale = Vector2.ONE * factor
		ui_stage.position = ((avail - DESIGN_SIZE * factor) * 0.5).floor()


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)

	# 1. 钱包数值平滑滚动跳字
	if state != null:
		if absf(_displayed_dust - float(state.dust_g)) > 0.05:
			_displayed_dust = move_toward(_displayed_dust, float(state.dust_g), maxf(24.0, absf(float(state.dust_g) - _displayed_dust) * 12.0) * dt)
			if dust_value_lbl != null:
				dust_value_lbl.text = "%d g" % roundi(_displayed_dust)
		elif dust_value_lbl != null:
			dust_value_lbl.text = "%d g" % state.dust_g

		if absf(_displayed_coins - float(state.coins)) > 0.05:
			_displayed_coins = move_toward(_displayed_coins, float(state.coins), 14.0 * dt)
			if coin_value_lbl != null:
				coin_value_lbl.text = "%d 枚" % roundi(_displayed_coins)
		elif coin_value_lbl != null:
			coin_value_lbl.text = "%d 枚" % state.coins

	# 2. 卡片与符文槽悬停弹簧上抬
	for i in range(_hover_lifts.size() - 1, -1, -1):
		var item: Dictionary = _hover_lifts[i]
		var ctrl: Control = item.node
		if not is_instance_valid(ctrl):
			_hover_lifts.remove_at(i)
			continue
		var target_y := float(item.base_y) + (float(item.lift_y) if bool(item.hovered) or bool(item.selected) else 0.0)
		ctrl.position.y = lerpf(ctrl.position.y, target_y, 1.0 - exp(-18.0 * dt))

	# 3. 飘字生命周期
	for i in range(_floating_texts.size() - 1, -1, -1):
		var ft: Dictionary = _floating_texts[i]
		var lbl: Label = ft.label
		if not is_instance_valid(lbl):
			_floating_texts.remove_at(i)
			continue
		ft.time = float(ft.time) + dt
		var t_ratio := float(ft.time) / float(ft.duration)
		if t_ratio >= 1.0:
			lbl.queue_free()
			_floating_texts.remove_at(i)
		else:
			lbl.position.y -= 28.0 * dt
			lbl.modulate.a = 1.0 - pow(t_ratio, 1.8)

	if toast_timer > 0.0:
		toast_timer = maxf(0.0, toast_timer - dt)
		if toast_lbl != null and toast_timer <= 0.0:
			toast_lbl.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _action_busy:
		return
	if event.is_action_pressed("ui_cancel"):
		if handle_escape_step():
			get_viewport().set_input_as_handled()


func handle_escape_step() -> bool:
	if active_modal != "":
		close_modal()
		return true
	if current_view == "rune":
		if rune_detail_open:
			close_rune_detail()
			return true
		return_to_upgrade_from_rune()
		return true
	return_to_camp_requested.emit()
	return true


func _ensure_valid_selections(auto_pick_upgrade: bool = false) -> void:
	if state == null:
		return
	if not state.owned_weapons.is_empty() and not state.owned_weapons.has(selected_weapon_id):
		selected_weapon_id = state.owned_weapons[0]
	if selected_weapon_id != "" and state.owned_weapons.has(selected_weapon_id):
		var opts := state.list_upgrade_options(selected_weapon_id)
		var found := false
		for opt in opts:
			if String(opt.key) == selected_option_key and not bool(opt.upgraded):
				found = true
				break
		if not found:
			selected_option_key = ""
			if auto_pick_upgrade:
				for opt in opts:
					if not bool(opt.upgraded):
						selected_option_key = String(opt.key)
						break

	if selected_blueprint_id != OWNED_TAB_KEY:
		if state.unlocked_blueprints.is_empty():
			selected_blueprint_id = ""
		elif not state.unlocked_blueprints.has(selected_blueprint_id):
			selected_blueprint_id = state.unlocked_blueprints[0]


# ==============================================================================
# 界面整体搭建（暗木黄铜像素铁匠铺风格）
# ==============================================================================

func _build_scaffold() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	bg_rect = ColorRect.new()
	bg_rect.name = "CanvasBackdrop"
	bg_rect.color = COL_BG_DARK
	bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg_rect)

	rune_vp_pool = Node.new()
	rune_vp_pool.name = "RuneViewportPool"
	add_child(rune_vp_pool)

	ui_stage = Control.new()
	ui_stage.name = "UIStage"
	ui_stage.size = DESIGN_SIZE
	ui_stage.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(ui_stage)

	_build_ambient_hearth_backdrop()
	_build_top_bar()
	_build_forge_main_shell()
	_build_rune_view_shell()
	_build_modal_layer()

	fx_layer = Control.new()
	fx_layer.name = "FXLayer"
	fx_layer.size = DESIGN_SIZE
	fx_layer.z_index = 80
	fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_stage.add_child(fx_layer)


func _build_ambient_hearth_backdrop() -> void:
	# 铁匠铺木梁暗墙层次与左侧炉火暖光晕染（与商店烛光暗木调性一致）
	var glow_grad := Gradient.new()
	glow_grad.offsets = PackedFloat32Array([0.0, 0.48, 1.0])
	glow_grad.colors = PackedColorArray([
		Color(0.36, 0.14, 0.06, 0.52),
		Color(0.18, 0.08, 0.05, 0.24),
		Color(0.07, 0.05, 0.05, 0.0),
	])
	var glow_tex := GradientTexture2D.new()
	glow_tex.width = 320
	glow_tex.height = 320
	glow_tex.fill = GradientTexture2D.FILL_RADIAL
	glow_tex.fill_from = Vector2(0.5, 0.5)
	glow_tex.fill_to = Vector2(1.0, 0.5)
	glow_tex.gradient = glow_grad

	var hearth_glow := TextureRect.new()
	hearth_glow.name = "HearthAmbientGlow"
	hearth_glow.texture = glow_tex
	hearth_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hearth_glow.position = Vector2(-120.0, 60.0)
	hearth_glow.size = Vector2(680.0, 620.0)
	hearth_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_stage.add_child(hearth_glow)

	# 顶栏暗木横梁底衬
	var top_beam := Panel.new()
	top_beam.position = Vector2(0, 0)
	top_beam.size = Vector2(1280, 76)
	top_beam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_beam.add_theme_stylebox_override("panel", _make_pixel_box(Color(0.08, 0.05, 0.05, 0.90), Color("#473323"), 1, 0))
	ui_stage.add_child(top_beam)


func _build_top_bar() -> void:
	top_back_btn = _make_juice_button(
		"TopBackButton",
		Vector2(24.0, 16.0),
		Vector2(142.0, 44.0),
		COL_CAMP_BACK_FACE,
		COL_CAMP_BACK_BASE,
		COL_TEXT_CREAM,
		COL_CAMP_BACK_BORDER
	)
	top_back_lbl = _make_label("< 返回营地", 18, COL_TEXT_CREAM)
	top_back_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	top_back_btn.get_content_root().add_child(top_back_lbl)
	top_back_btn.pressed.connect(_on_top_back_pressed)
	ui_stage.add_child(top_back_btn)

	top_title_lbl = _make_label("铁匠锻造炉", 26, COL_TEXT_CREAM, HORIZONTAL_ALIGNMENT_LEFT)
	top_title_lbl.name = "PageTitleLabel"
	top_title_lbl.position = Vector2(184.0, 12.0)
	top_title_lbl.size = Vector2(460.0, 32.0)
	ui_stage.add_child(top_title_lbl)

	top_sub_lbl = _make_label("强化武器与符文 · 打造已解锁图纸", 14, COL_TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, false)
	top_sub_lbl.position = Vector2(186.0, 44.0)
	top_sub_lbl.size = Vector2(520.0, 22.0)
	ui_stage.add_child(top_sub_lbl)

	# 右上角钱包卡片（与 shop_scene.tscn / camp_scene.tscn 同款水晶＋硬币像素图标）
	wallet_card = Panel.new()
	wallet_card.name = "WalletCard"
	wallet_card.position = Vector2(886.0, 14.0)
	wallet_card.size = Vector2(368.0, 46.0)
	wallet_card.pivot_offset = wallet_card.size * 0.5
	wallet_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wallet_card.add_theme_stylebox_override("panel", _make_pixel_box(Color(0.11, 0.08, 0.09, 0.95), COL_BRASS_BORDER, 2, 4, true))
	ui_stage.add_child(wallet_card)

	var w_row := HBoxContainer.new()
	w_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	w_row.alignment = BoxContainer.ALIGNMENT_CENTER
	w_row.add_theme_constant_override("separation", 8)
	w_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wallet_card.add_child(w_row)

	w_row.add_child(_make_crystal_icon(18.0))
	w_row.add_child(_make_label("粉尘", 16, COL_TEXT_WARM, HORIZONTAL_ALIGNMENT_LEFT))
	dust_value_lbl = _make_label("24 g", 20, COL_CRYSTAL_BLUE, HORIZONTAL_ALIGNMENT_RIGHT)
	dust_value_lbl.custom_minimum_size = Vector2(64, 32)
	w_row.add_child(dust_value_lbl)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(2, 22)
	sep.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sep.color = Color(0.62, 0.48, 0.28, 0.45)
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w_row.add_child(sep)

	w_row.add_child(_make_coin_icon(18.0))
	w_row.add_child(_make_label("硬币", 16, COL_TEXT_WARM, HORIZONTAL_ALIGNMENT_LEFT))
	coin_value_lbl = _make_label("2 枚", 20, COL_GOLD_BRIGHT, HORIZONTAL_ALIGNMENT_RIGHT)
	coin_value_lbl.custom_minimum_size = Vector2(56, 32)
	w_row.add_child(coin_value_lbl)

	toast_lbl = _make_label("", 15, COL_GOLD_BRIGHT, HORIZONTAL_ALIGNMENT_RIGHT)
	toast_lbl.name = "StatusToastLabel"
	toast_lbl.position = Vector2(680.0, 78.0)
	toast_lbl.size = Vector2(574.0, 24.0)
	toast_lbl.visible = false
	ui_stage.add_child(toast_lbl)


func _build_forge_main_shell() -> void:
	forge_main_root = Control.new()
	forge_main_root.name = "ForgeMainView"
	forge_main_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	forge_main_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_stage.add_child(forge_main_root)

	# 左侧实时像素 3D 铁匠炉＋铁砧舞台（原模型像素版 + 锤击飞溅火星）
	workshop_panel = Panel.new()
	workshop_panel.name = "WorkshopStageFrame"
	workshop_panel.position = Vector2(24.0, 108.0)
	workshop_panel.size = Vector2(292.0, 566.0)
	workshop_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	workshop_panel.add_theme_stylebox_override("panel", _make_pixel_box(Color(0.11, 0.07, 0.06, 0.92), COL_BRASS_SUBTLE, 2, 4, true))
	forge_main_root.add_child(workshop_panel)

	var ws_hdr := _make_label("锻炉 · 铁砧工坊", 16, COL_TEXT_WARM)
	ws_hdr.position = Vector2(0.0, 12.0)
	ws_hdr.size = Vector2(292.0, 24.0)
	workshop_panel.add_child(ws_hdr)

	workshop_stage = WORKSHOP_STAGE.new()
	workshop_stage.name = "WorkshopStage3D"
	workshop_stage.position = Vector2(8.0, 38.0)
	workshop_stage.size = Vector2(276.0, 476.0)
	workshop_panel.add_child(workshop_stage)

	workshop_caption_lbl = _make_label("炉火常燃 · 确认锻造时锤击赤刃", 13, COL_TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, false)
	workshop_caption_lbl.position = Vector2(10.0, 524.0)
	workshop_caption_lbl.size = Vector2(272.0, 28.0)
	workshop_panel.add_child(workshop_caption_lbl)

	# 竖排切换标签：升级 / 制作
	mode_upgrade_btn = _make_juice_button(
		"ModeUpgradeTab",
		Vector2(330.0, 126.0),
		Vector2(94.0, 62.0),
		COL_CRIMSON_FACE,
		COL_CRIMSON_BASE,
		COL_TEXT_CREAM,
		COL_CRIMSON_BORDER
	)
	var u_lbl := _make_label("升 级", 20, COL_TEXT_CREAM)
	u_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mode_upgrade_btn.get_content_root().add_child(u_lbl)
	mode_upgrade_btn.pressed.connect(func(): switch_mode("upgrade"))
	forge_main_root.add_child(mode_upgrade_btn)

	mode_craft_btn = _make_juice_button(
		"ModeCraftTab",
		Vector2(330.0, 202.0),
		Vector2(94.0, 62.0),
		COL_WALNUT_FACE,
		COL_WALNUT_BASE,
		COL_TEXT_WARM,
		COL_BRASS_SUBTLE
	)
	var c_lbl := _make_label("制 作", 20, COL_TEXT_CREAM)
	c_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mode_craft_btn.get_content_root().add_child(c_lbl)
	mode_craft_btn.pressed.connect(func(): switch_mode("craft"))
	forge_main_root.add_child(mode_craft_btn)

	# 右侧暗木黄铜主锻造柜
	right_main_panel = Panel.new()
	right_main_panel.name = "RightMainPanel"
	right_main_panel.position = Vector2(438.0, 108.0)
	right_main_panel.size = Vector2(818.0, 566.0)
	right_main_panel.pivot_offset = right_main_panel.size * 0.5
	right_main_panel.add_theme_stylebox_override("panel", _make_pixel_box(COL_CABINET_BG, COL_BRASS_BORDER, 2, 4, true))
	forge_main_root.add_child(right_main_panel)

	upgrade_view_root = Control.new()
	upgrade_view_root.name = "UpgradePanelContent"
	upgrade_view_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	upgrade_view_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_main_panel.add_child(upgrade_view_root)

	craft_view_root = Control.new()
	craft_view_root.name = "CraftPanelContent"
	craft_view_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	craft_view_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_main_panel.add_child(craft_view_root)


func _build_rune_view_shell() -> void:
	rune_view_root = Control.new()
	rune_view_root.name = "RuneAssemblyView"
	rune_view_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rune_view_root.mouse_filter = Control.MOUSE_FILTER_PASS
	rune_view_root.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
			if rune_detail_open:
				close_rune_detail()
				accept_event()
	)
	ui_stage.add_child(rune_view_root)

	rune_left_panel = Panel.new()
	rune_left_panel.name = "RuneMainPanel"
	rune_left_panel.position = Vector2(24.0, 108.0)
	rune_left_panel.size = Vector2(890.0, 566.0)
	rune_left_panel.pivot_offset = rune_left_panel.size * 0.5
	rune_left_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	rune_left_panel.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
			if rune_detail_open:
				close_rune_detail()
				accept_event()
	)
	rune_left_panel.add_theme_stylebox_override("panel", _make_pixel_box(COL_CABINET_BG, COL_BRASS_BORDER, 2, 4, true))
	rune_view_root.add_child(rune_left_panel)

	rune_detail_panel = Panel.new()
	rune_detail_panel.name = "RuneDetailSidebar"
	rune_detail_panel.position = Vector2(932.0, 126.0)
	rune_detail_panel.size = Vector2(324.0, 520.0)
	rune_detail_panel.pivot_offset = rune_detail_panel.size * 0.5
	rune_detail_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	rune_detail_panel.add_theme_stylebox_override("panel", _make_pixel_box(COL_CABINET_BG, COL_GOLD_BRIGHT, 2, 4, true))
	rune_view_root.add_child(rune_detail_panel)


func _build_modal_layer() -> void:
	modal_backdrop = ColorRect.new()
	modal_backdrop.name = "ModalBackdrop"
	modal_backdrop.color = Color(0.04, 0.02, 0.03, 0.74)
	modal_backdrop.position = Vector2.ZERO
	modal_backdrop.size = DESIGN_SIZE
	modal_backdrop.z_index = 60
	modal_backdrop.visible = false
	modal_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	modal_backdrop.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
			close_modal()
			accept_event()
	)
	ui_stage.add_child(modal_backdrop)

	modal_card = Panel.new()
	modal_card.name = "ModalCard"
	modal_card.size = Vector2(520.0, 320.0)
	modal_card.position = (DESIGN_SIZE - modal_card.size) * 0.5
	modal_card.pivot_offset = modal_card.size * 0.5
	modal_card.mouse_filter = Control.MOUSE_FILTER_STOP
	modal_card.add_theme_stylebox_override("panel", _make_pixel_box(COL_CABINET_BG, COL_GOLD_BRIGHT, 2, 4, true))
	modal_backdrop.add_child(modal_card)


# ==============================================================================
# 交互与业务动作（含打铁火花、回弹与飘字反馈）
# ==============================================================================

func _on_top_back_pressed() -> void:
	if _action_busy:
		return
	if active_modal != "":
		close_modal()
		return
	if current_view == "rune":
		return_to_upgrade_from_rune()
	else:
		return_to_camp_requested.emit()


func switch_mode(next_mode: String) -> void:
	if _action_busy or next_mode not in ["upgrade", "craft"]:
		return
	var changed := current_view != next_mode
	_clear_toast()
	_clear_floating_texts()
	close_modal()
	current_view = next_mode
	if next_mode == "upgrade":
		_ensure_valid_selections(selected_option_key == "")
	else:
		_ensure_valid_selections(false)
	refresh_ui(changed)


func select_weapon(weapon_id: String) -> void:
	if _action_busy or not state.owned_weapons.has(weapon_id):
		return
	var changed := selected_weapon_id != weapon_id
	selected_weapon_id = weapon_id
	selected_option_key = ""
	_ensure_valid_selections(true)
	refresh_ui(changed)


func select_upgrade_option(option_key: String) -> void:
	if _action_busy:
		return
	selected_option_key = option_key
	refresh_ui(false)


func select_blueprint(blueprint_id: String) -> void:
	if _action_busy:
		return
	selected_blueprint_id = blueprint_id
	just_crafted_weapon_id = ""
	refresh_ui(true)


func open_rune_assembly(slot_idx: int = 0) -> void:
	if _action_busy or selected_weapon_id == "":
		return
	_clear_toast()
	_clear_floating_texts()
	close_modal()
	current_view = "rune"
	var slot_count := CATALOG.get_weapon_slot_count(selected_weapon_id)
	if slot_count <= 0:
		selected_rune_slot = -1
		selected_inventory_uid = ""
		rune_detail_open = false
	else:
		selected_rune_slot = clampi(slot_idx, 0, slot_count - 1)
		selected_inventory_uid = ""
		rune_detail_open = state.get_slot_entry(selected_weapon_id, selected_rune_slot) != null
	refresh_ui(true)


func return_to_upgrade_from_rune() -> void:
	_clear_floating_texts()
	close_modal()
	current_view = "upgrade"
	rune_detail_open = false
	selected_inventory_uid = ""
	_ensure_valid_selections(selected_option_key == "")
	refresh_ui(true)


func select_rune_slot(slot_idx: int) -> void:
	if _action_busy:
		return
	var slot_count := CATALOG.get_weapon_slot_count(selected_weapon_id)
	if slot_idx < 0 or slot_idx >= slot_count:
		return
	selected_rune_slot = slot_idx
	var entry: Variant = state.get_slot_entry(selected_weapon_id, slot_idx)
	if entry != null:
		selected_inventory_uid = ""
		rune_detail_open = true
	else:
		rune_detail_open = selected_inventory_uid != ""
	refresh_ui(false)


func select_inventory_rune(rune_uid: String) -> void:
	if _action_busy:
		return
	selected_inventory_uid = rune_uid
	rune_detail_open = true
	refresh_ui(false)


func close_rune_detail() -> void:
	rune_detail_open = false
	selected_inventory_uid = ""
	refresh_ui(false)


func trigger_selected_upgrade() -> bool:
	if _action_busy or selected_weapon_id == "" or selected_option_key == "":
		return false
	var opts := state.list_upgrade_options(selected_weapon_id)
	var target: Dictionary = {}
	for o in opts:
		if String(o.key) == selected_option_key:
			target = o
			break
	if target.is_empty() or bool(target.upgraded):
		return false
	var cost := int(target.coin_cost)
	var err := state.upgrade_option(selected_weapon_id, selected_option_key)
	if err != OK:
		var cta := upgrade_view_root.find_child("ConfirmUpgradeButton", true, false) as ShopJuiceButton
		if cta != null:
			cta.trigger_shake()
		_spawn_float_text("强化硬币不足！", Vector2(960.0, 440.0), COL_DANGER_TEXT)
		_show_toast("强化硬币不足，可点击下方按钮购买硬币。")
		return false

	if workshop_stage != null:
		workshop_stage.play_forge_strike()
	if workshop_caption_lbl != null:
		workshop_caption_lbl.text = "千锤百炼 · 已完成「%s」" % String(target.title)
		workshop_caption_lbl.add_theme_color_override("font_color", COL_GOLD_BRIGHT)
	_pop_control(wallet_card)
	_spawn_float_text("-%d 枚硬币" % cost, Vector2(785.0, 26.0), COL_GOLD_BRIGHT)
	_spawn_float_text("★ %s" % String(target.title), Vector2(572.0, 326.0), COL_GOLD_BRIGHT)
	_show_toast("锻造完成：%s" % String(target.title))

	_ensure_valid_selections(true)
	state_changed.emit()
	option_upgraded.emit(selected_weapon_id, String(target.key), cost)
	refresh_ui(false)
	if upgrade_weapon_pedestal != null:
		upgrade_weapon_pedestal.trigger_forged_pop(0.28)
	return true


func open_buy_coin_modal() -> void:
	if _action_busy:
		return
	_clear_toast()
	_clear_floating_texts()
	active_modal = "buy_coin"
	refresh_ui(false)
	_animate_modal_open()


func confirm_buy_coin() -> bool:
	if _action_busy:
		return false
	var cost := state.coin_price_g()
	var err := state.buy_upgrade_coin(true)
	if err != OK:
		_spawn_float_text("粉尘不足 (需 %d g)" % cost, Vector2(640.0, 340.0), COL_DANGER_TEXT)
		_show_toast("粉尘不足，无法购买强化硬币。")
		return false
	active_modal = ""
	_pop_control(wallet_card)
	_spawn_float_text("-%d g 粉尘  +1 枚硬币" % cost, Vector2(775.0, 26.0), COL_GOLD_BRIGHT)
	_show_toast("购入 1 枚强化硬币（不会自动消耗于当前武器）。")
	state_changed.emit()
	coin_purchased.emit(cost)
	refresh_ui(false)
	return true


func trigger_craft_or_go_upgrade() -> bool:
	if _action_busy or selected_blueprint_id == "" or selected_blueprint_id == OWNED_TAB_KEY:
		return false
	if state.owned_weapons.has(selected_blueprint_id):
		selected_weapon_id = selected_blueprint_id
		selected_option_key = ""
		just_crafted_weapon_id = ""
		current_view = "upgrade"
		_ensure_valid_selections(true)
		refresh_ui(true)
		return true

	var bp_id := selected_blueprint_id
	var cost := state.craft_price_g(bp_id)
	if state.dust_g < cost:
		var cbtn := craft_view_root.find_child("CraftPrimaryButton", true, false) as ShopJuiceButton
		if cbtn != null:
			cbtn.trigger_shake()
		_spawn_float_text("粉尘不足 (差 %d g)" % (cost - state.dust_g), Vector2(920.0, 420.0), COL_DANGER_TEXT)
		_show_toast("粉尘不足，制作需要 %d g。" % cost)
		return false
	if state.would_trigger_low_reserve_warning(cost):
		_open_low_reserve_modal("制作%s" % CATALOG.get_weapon_name(bp_id), cost, func():
			_execute_craft(bp_id, true)
		)
		return false
	return _execute_craft(bp_id, false)


func _execute_craft(bp_id: String, ack_warning: bool) -> bool:
	var cost := state.craft_price_g(bp_id)
	var err := state.craft_weapon(bp_id, ack_warning)
	if err != OK:
		return false
	var w_name := CATALOG.get_weapon_name(bp_id)
	just_crafted_weapon_id = bp_id
	if workshop_stage != null:
		workshop_stage.play_forge_strike()
	if workshop_caption_lbl != null:
		workshop_caption_lbl.text = "新兵出炉 · 已铸成「%s」" % w_name
		workshop_caption_lbl.add_theme_color_override("font_color", COL_GOLD_BRIGHT)
	_pop_control(wallet_card)
	_spawn_float_text("-%d g 粉尘" % cost, Vector2(785.0, 26.0), COL_CRYSTAL_BLUE)
	_spawn_float_text("铸成 · %s！" % w_name, Vector2(560.0, 316.0), COL_GOLD_BRIGHT)
	_show_toast("%s 打造完成！点击「前往升级」可强化或镶嵌符文。" % w_name)
	state_changed.emit()
	weapon_crafted.emit(bp_id, cost)
	refresh_ui(false)
	if craft_weapon_pedestal != null:
		craft_weapon_pedestal.trigger_forged_pop(0.34)
	return true


func trigger_install_rune() -> bool:
	if _action_busy or selected_weapon_id == "" or selected_rune_slot < 0 or selected_inventory_uid == "":
		return false
	if state.get_slot_entry(selected_weapon_id, selected_rune_slot) != null:
		_spawn_float_text("该槽位已有符文，请先拆卸", Vector2(980.0, 420.0), COL_DANGER_TEXT)
		_show_toast("请先拆卸已有符文，或改选空槽。")
		return false
	var cost := state.rune_install_cost_g()
	if state.dust_g < cost:
		_spawn_float_text("粉尘不足 (需 %d g)" % cost, Vector2(980.0, 420.0), COL_DANGER_TEXT)
		_show_toast("粉尘不足，镶嵌需要 %d g。" % cost)
		return false
	var target_w := selected_weapon_id
	var target_slot := selected_rune_slot
	var target_uid := selected_inventory_uid
	if state.would_trigger_low_reserve_warning(cost):
		_open_low_reserve_modal("装配符文", cost, func():
			_execute_install_rune(target_w, target_slot, target_uid, true)
		)
		return false
	return _execute_install_rune(target_w, target_slot, target_uid, false)


func _execute_install_rune(weapon_id: String, slot_idx: int, rune_uid: String, ack_warning: bool) -> bool:
	var cost := state.rune_install_cost_g()
	var err := state.install_rune(weapon_id, slot_idx, rune_uid, ack_warning)
	if err != OK:
		return false
	var installed: Dictionary = state.get_slot_entry(weapon_id, slot_idx)
	var rid := String(installed.rune_id)
	var r_name := String(CATALOG.get_rune(rid).name)
	selected_inventory_uid = ""
	rune_detail_open = true
	_pop_control(wallet_card)
	_spawn_float_text("-%d g 粉尘" % cost, Vector2(785.0, 26.0), COL_CRYSTAL_BLUE)
	_spawn_float_text("镶嵌「%s」" % r_name, Vector2(460.0, 180.0), COL_GOLD_BRIGHT)
	_show_toast("已将「%s」镶嵌至槽位 %d。" % [r_name, slot_idx + 1])
	state_changed.emit()
	rune_installed.emit(weapon_id, slot_idx, rid, cost)
	refresh_ui(false)
	return true


func trigger_remove_rune_paid() -> bool:
	if _action_busy or selected_weapon_id == "" or selected_rune_slot < 0:
		return false
	var slot_entry: Variant = state.get_slot_entry(selected_weapon_id, selected_rune_slot)
	if slot_entry == null:
		return false
	var cost := state.rune_remove_cost_g()
	if state.dust_g < cost:
		_spawn_float_text("粉尘不足 (需 %d g)" % cost, Vector2(980.0, 420.0), COL_DANGER_TEXT)
		_show_toast("粉尘不足，完整拆卸需要 %d g。" % cost)
		return false
	var target_w := selected_weapon_id
	var target_slot := selected_rune_slot
	if state.would_trigger_low_reserve_warning(cost):
		_open_low_reserve_modal("拆卸符文", cost, func():
			_execute_remove_rune_paid(target_w, target_slot, true)
		)
		return false
	return _execute_remove_rune_paid(target_w, target_slot, false)


func _execute_remove_rune_paid(weapon_id: String, slot_idx: int, ack_warning: bool) -> bool:
	var res := state.remove_rune_paid(weapon_id, slot_idx, ack_warning)
	if int(res.get("error", ERR_BUG)) != OK:
		return false
	var rid := String(res.rune_id)
	var r_name := String(CATALOG.get_rune(rid).name)
	var refunded := int(res.refunded_coins)
	var cost := int(res.cost_g)
	rune_detail_open = false
	selected_inventory_uid = ""
	_pop_control(wallet_card)
	if refunded > 0:
		_spawn_float_text("-%d g 粉尘  +%d 枚硬币" % [cost, refunded], Vector2(775.0, 26.0), COL_GOLD_BRIGHT)
		_show_toast("已取下「%s」回库存，退还 %d 枚强化硬币。" % [r_name, refunded])
	else:
		_spawn_float_text("-%d g 粉尘" % cost, Vector2(785.0, 26.0), COL_CRYSTAL_BLUE)
		_show_toast("已取下「%s」回未装配库存。" % r_name)
	state_changed.emit()
	rune_removed.emit(weapon_id, slot_idx, rid, cost, refunded)
	refresh_ui(false)
	return true


func open_clear_rune_modal() -> void:
	if _action_busy or selected_weapon_id == "" or selected_rune_slot < 0:
		return
	if state.get_slot_entry(selected_weapon_id, selected_rune_slot) == null:
		return
	_clear_floating_texts()
	active_modal = "clear_rune"
	refresh_ui(false)
	_animate_modal_open()


func confirm_clear_rune_permanently() -> bool:
	if _action_busy:
		return false
	var slot_entry: Variant = state.get_slot_entry(selected_weapon_id, selected_rune_slot)
	if slot_entry == null:
		close_modal()
		return false
	var rid := String(slot_entry.rune_id)
	var r_name := String(CATALOG.get_rune(rid).name)
	var err := state.clear_rune_permanently(selected_weapon_id, selected_rune_slot)
	if err != OK:
		return false
	active_modal = ""
	rune_detail_open = false
	selected_inventory_uid = ""
	_spawn_float_text("已销毁「%s」" % r_name, Vector2(460.0, 180.0), COL_DANGER_TEXT)
	_show_toast("已永久清除符文「%s」。" % r_name)
	state_changed.emit()
	rune_cleared.emit(selected_weapon_id, selected_rune_slot, rid)
	refresh_ui(false)
	return true


func _open_low_reserve_modal(action_desc: String, cost_g: int, on_confirm: Callable) -> void:
	_clear_floating_texts()
	_pending_low_reserve_desc = action_desc
	_pending_low_reserve_cost = cost_g
	_pending_low_reserve_action = on_confirm
	active_modal = "low_reserve"
	refresh_ui(false)
	_animate_modal_open()


func confirm_low_reserve_proceed() -> void:
	var cb := _pending_low_reserve_action
	active_modal = ""
	_pending_low_reserve_action = Callable()
	if cb.is_valid():
		cb.call()
	else:
		refresh_ui(false)


func close_modal() -> void:
	active_modal = ""
	_pending_low_reserve_action = Callable()
	refresh_ui(false)


# ==============================================================================
# 界面重绘与三大视图构建
# ==============================================================================

func refresh_ui(animate_panel: bool = false) -> void:
	if state == null or ui_stage == null:
		return
	_hover_lifts.clear()

	if current_view == "rune":
		var w_name := CATALOG.get_weapon_name(selected_weapon_id)
		var prof := state.compute_weapon_combat_profile(selected_weapon_id)
		top_back_lbl.text = "< 返回升级"
		top_title_lbl.text = "符文镶嵌 · %s" % w_name
		top_sub_lbl.text = "当前武器属性：攻击 %d  ·  最大生命 %d  ·  移动力 %d" % [
			int(prof.get("attack_power", 1)),
			int(prof.get("hero_max_health", 3)),
			int(prof.get("hero_movement_power", 3)),
		]
		forge_main_root.visible = false
		rune_view_root.visible = true
		_rebuild_rune_view()
		if animate_panel:
			_animate_panel_switch(rune_left_panel)
	else:
		top_back_lbl.text = "< 返回营地"
		top_title_lbl.text = "武器锻造炉"
		var next_tax := state.next_tax_g()
		top_sub_lbl.text = "第 %d 阶段  ·  下次税额 %d g  ·  硬币与符文效果即时计入出征战力" % [state.stage, next_tax]
		forge_main_root.visible = true
		rune_view_root.visible = false

		var is_up := current_view == "upgrade"
		mode_upgrade_btn.set_colors(
			COL_CRIMSON_FACE if is_up else COL_WALNUT_FACE,
			COL_CRIMSON_BASE if is_up else COL_WALNUT_BASE,
			COL_TEXT_CREAM if is_up else COL_TEXT_WARM,
			COL_GOLD_BRIGHT if is_up else COL_BRASS_SUBTLE
		)
		mode_craft_btn.set_colors(
			COL_CRIMSON_FACE if not is_up else COL_WALNUT_FACE,
			COL_CRIMSON_BASE if not is_up else COL_WALNUT_BASE,
			COL_TEXT_CREAM if not is_up else COL_TEXT_WARM,
			COL_GOLD_BRIGHT if not is_up else COL_BRASS_SUBTLE
		)
		upgrade_view_root.visible = is_up
		craft_view_root.visible = not is_up
		if is_up:
			_rebuild_upgrade_view()
		else:
			_rebuild_craft_view()
		if animate_panel:
			_animate_panel_switch(right_main_panel)

	_rebuild_modal_view()


func _rebuild_upgrade_view() -> void:
	_clear_children(upgrade_view_root)
	if state.owned_weapons.is_empty():
		var empty_lbl := _make_label("当前没有已持有的武器，请切至「制作」打造新武器。", 18, COL_TEXT_WARM)
		empty_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		upgrade_view_root.add_child(empty_lbl)
		return

	var w_id := selected_weapon_id
	var w_name := CATALOG.get_weapon_name(w_id)
	var slots := state.get_slots(w_id)
	var prof := state.compute_weapon_combat_profile(w_id)

	# 左列：丝绒黄铜武器＋悬浮 3D 符文展示龛
	var niche := Panel.new()
	niche.name = "WeaponShowcaseCard"
	niche.position = Vector2(22.0, 20.0)
	niche.size = Vector2(226.0, 456.0)
	niche.add_theme_stylebox_override("panel", _make_pixel_box(COL_VELVET_NICHE, COL_BRASS_BORDER, 2, 4))
	upgrade_view_root.add_child(niche)

	var w_title := _make_label(w_name, 24, COL_GOLD_BRIGHT)
	w_title.position = Vector2(8.0, 10.0)
	w_title.size = Vector2(210.0, 30.0)
	niche.add_child(w_title)

	var stat_strip := _make_label(
		"攻 %d   命 %d   移 %d" % [
			int(prof.get("attack_power", 1)),
			int(prof.get("hero_max_health", 3)),
			int(prof.get("hero_movement_power", 3)),
		],
		14,
		COL_TEXT_WARM
	)
	stat_strip.position = Vector2(8.0, 40.0)
	stat_strip.size = Vector2(210.0, 20.0)
	niche.add_child(stat_strip)

	# 中央像素 3D 武器陈列台
	upgrade_weapon_pedestal = WEAPON_PEDESTAL.new()
	upgrade_weapon_pedestal.name = "UpgradeWeaponPedestal"
	upgrade_weapon_pedestal.position = Vector2(26.0, 122.0 if slots.size() >= 2 else 74.0)
	upgrade_weapon_pedestal.size = Vector2(174.0, 186.0 if slots.size() >= 2 else 218.0)
	niche.add_child(upgrade_weapon_pedestal)
	upgrade_weapon_pedestal.set_weapon(w_id, false, false)

	# 悬浮符文槽按钮（直接展示真实 3D 发光晶石符文样式）
	if slots.size() >= 2:
		niche.add_child(_make_weapon_niche_rune_btn(0, slots[0], Vector2(14.0, 66.0), Vector2(198.0, 56.0)))
		niche.add_child(_make_weapon_niche_rune_btn(1, slots[1], Vector2(14.0, 314.0), Vector2(198.0, 56.0)))
	elif slots.size() == 1:
		niche.add_child(_make_weapon_niche_rune_btn(0, slots[0], Vector2(14.0, 304.0), Vector2(198.0, 64.0)))

	var foot_hint := _make_label("点击符文槽镶嵌 / 拆卸晶石", 13, COL_TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, false)
	foot_hint.position = Vector2(8.0, 418.0)
	foot_hint.size = Vector2(210.0, 24.0)
	niche.add_child(foot_hint)

	# 右列：强化能力选择与动作按钮
	var rx := 268.0
	var rw := 526.0

	var sec_hdr := _make_label("选择强化能力", 22, COL_TEXT_CREAM, HORIZONTAL_ALIGNMENT_LEFT)
	sec_hdr.position = Vector2(rx, 18.0)
	sec_hdr.size = Vector2(260.0, 30.0)
	upgrade_view_root.add_child(sec_hdr)

	var sec_sub := _make_label("每项能力限强化 1 次 · 立即强化出征战力", 13, COL_TEXT_DIM, HORIZONTAL_ALIGNMENT_RIGHT, false)
	sec_sub.position = Vector2(rx + 220.0, 22.0)
	sec_sub.size = Vector2(306.0, 24.0)
	upgrade_view_root.add_child(sec_sub)

	var scroll := ScrollContainer.new()
	scroll.name = "UpgradeOptionsScroll"
	scroll.position = Vector2(rx, 58.0)
	scroll.size = Vector2(rw, 246.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	upgrade_view_root.add_child(scroll)

	var opt_vbox := VBoxContainer.new()
	opt_vbox.name = "UpgradeOptionsList"
	opt_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opt_vbox.add_theme_constant_override("separation", 10)
	scroll.add_child(opt_vbox)

	var options := state.list_upgrade_options(w_id)
	var selected_opt: Dictionary = {}
	for opt in options:
		if String(opt.key) == selected_option_key and not bool(opt.upgraded):
			selected_opt = opt
		opt_vbox.add_child(_make_upgrade_option_row(opt))

	var all_done := state.are_all_options_upgraded(w_id)
	var rule_text := "★ 当前武器与已镶嵌符文已全部强化完毕！" if all_done else "拆卸已强化符文时，将全额退还投入该符文的强化硬币。"
	var rule_lbl := _make_label(rule_text, 14, COL_GOLD_BRIGHT if all_done else COL_TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, false)
	rule_lbl.position = Vector2(rx, 312.0)
	rule_lbl.size = Vector2(rw, 24.0)
	upgrade_view_root.add_child(rule_lbl)

	# 红色主按钮：强化所选能力
	var cta_text := "请选择要强化的能力"
	var cta_enabled := false
	if all_done:
		cta_text = "当前武器已全部强化"
	elif not selected_opt.is_empty():
		var need_coins := int(selected_opt.coin_cost)
		if state.coins >= need_coins:
			cta_text = "强化所选能力 · %d 枚硬币" % need_coins
			cta_enabled = true
		else:
			cta_text = "缺 %d 枚硬币 · 点击下方购币" % (need_coins - state.coins)

	var upgrade_cta := _make_juice_button(
		"ConfirmUpgradeButton",
		Vector2(rx, 346.0),
		Vector2(rw, 54.0),
		COL_CRIMSON_FACE,
		COL_CRIMSON_BASE,
		COL_TEXT_CREAM,
		COL_GOLD_BRIGHT if cta_enabled else COL_BRASS_SUBTLE
	)
	upgrade_cta.depth_px = 5.0
	upgrade_cta.set_disabled_state(not cta_enabled)
	if cta_enabled:
		upgrade_cta.get_content_root().add_child(_make_wave_rtl(cta_text, 20, COL_TEXT_CREAM))
	else:
		var dl := _make_label(cta_text, 18, COL_TEXT_DIM)
		dl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		upgrade_cta.get_content_root().add_child(dl)
	upgrade_cta.pressed.connect(trigger_selected_upgrade)
	upgrade_view_root.add_child(upgrade_cta)

	# 蓝色副按钮：购买强化硬币
	var coin_price := state.coin_price_g()
	var buy_coin_btn := _make_juice_button(
		"OpenBuyCoinButton",
		Vector2(rx, 412.0),
		Vector2(rw, 48.0),
		COL_STEEL_FACE,
		COL_STEEL_BASE,
		COL_TEXT_CREAM,
		COL_STEEL_BORDER
	)
	var buy_row := HBoxContainer.new()
	buy_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	buy_row.alignment = BoxContainer.ALIGNMENT_CENTER
	buy_row.add_theme_constant_override("separation", 8)
	buy_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	buy_row.add_child(_make_coin_icon(16.0))
	buy_row.add_child(_make_label("购买强化硬币", 18, COL_TEXT_CREAM))
	buy_row.add_child(_make_crystal_icon(14.0))
	buy_row.add_child(_make_label("%d g / 枚" % coin_price, 17, COL_CRYSTAL_BLUE))
	buy_coin_btn.get_content_root().add_child(buy_row)
	buy_coin_btn.pressed.connect(open_buy_coin_modal)
	upgrade_view_root.add_child(buy_coin_btn)

	# 底栏：已持有武器切换标签
	var tab_bar := HBoxContainer.new()
	tab_bar.name = "OwnedWeaponTabs"
	tab_bar.position = Vector2(22.0, 494.0)
	tab_bar.size = Vector2(772.0, 52.0)
	tab_bar.add_theme_constant_override("separation", 12)
	upgrade_view_root.add_child(tab_bar)

	for wid in state.owned_weapons:
		var active := wid == w_id
		var up_cnt := state.total_upgraded_count(wid)
		var badge := (" +%d" % up_cnt) if up_cnt > 0 else ""
		var tab_txt := ("%s%s · 当前" % [CATALOG.get_weapon_name(wid), badge]) if active else ("%s%s" % [CATALOG.get_weapon_name(wid), badge])
		var tab_btn := _make_juice_button(
			"WeaponTab_%s" % wid,
			Vector2.ZERO,
			Vector2(140.0, 50.0),
			COL_CRIMSON_FACE if active else COL_WALNUT_FACE,
			COL_CRIMSON_BASE if active else COL_WALNUT_BASE,
			COL_TEXT_CREAM if active else COL_TEXT_WARM,
			COL_GOLD_BRIGHT if active else COL_BRASS_SUBTLE
		)
		tab_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var tl := _make_label(tab_txt, 17, COL_TEXT_CREAM if active else COL_TEXT_WARM)
		tl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tab_btn.get_content_root().add_child(tl)
		tab_btn.pressed.connect(func(): select_weapon(wid))
		tab_bar.add_child(tab_btn)


func _make_weapon_niche_rune_btn(slot_idx: int, slot_data: Variant, pos: Vector2, sz: Vector2) -> Control:
	var btn := Button.new()
	btn.name = "WeaponRuneSlotBtn_%d" % slot_idx
	btn.position = pos
	btn.size = sz
	btn.flat = true
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.pressed.connect(func(): open_rune_assembly(slot_idx))

	var bg := Panel.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var occupied := slot_data != null
	bg.add_theme_stylebox_override(
		"panel",
		_make_pixel_box(
			Color("#2d171c") if occupied else Color("#191012"),
			COL_GOLD_BRIGHT if (occupied and bool(slot_data.upgraded)) else COL_BRASS_SUBTLE,
			2 if occupied else 1,
			4
		)
	)
	btn.add_child(bg)

	btn.mouse_entered.connect(func():
		bg.add_theme_stylebox_override("panel", _make_pixel_box(Color("#381d23"), COL_GOLD_BRIGHT, 2, 4))
	)
	btn.mouse_exited.connect(func():
		bg.add_theme_stylebox_override(
			"panel",
			_make_pixel_box(
				Color("#2d171c") if occupied else Color("#191012"),
				COL_GOLD_BRIGHT if (occupied and bool(slot_data.upgraded)) else COL_BRASS_SUBTLE,
				2 if occupied else 1,
				4
			)
		)
	)

	if occupied:
		var rid := String(slot_data.rune_id)
		var r_def := CATALOG.get_rune(rid)
		# 直接在武器卡槽内悬浮渲染真实 3D 发光晶石符文（无黑框）
		bg.add_child(_make_rune_icon_rect(rid, Vector2(6.0, (sz.y - 48.0) * 0.5), Vector2(48.0, 48.0)))
		var title_txt := "槽 %d · %s" % [slot_idx + 1, String(r_def.name)]
		var nl := _make_label(title_txt, 15, COL_TEXT_CREAM, HORIZONTAL_ALIGNMENT_LEFT)
		nl.position = Vector2(58.0, 6.0)
		nl.size = Vector2(sz.x - 66.0, 22.0)
		bg.add_child(nl)

		var st_txt := "★ 已强化 · 点击管理" if bool(slot_data.upgraded) else "已镶嵌 · 点击管理"
		var sl := _make_label(st_txt, 12, COL_GOLD_BRIGHT if bool(slot_data.upgraded) else COL_TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, false)
		sl.position = Vector2(58.0, 28.0)
		sl.size = Vector2(sz.x - 66.0, 20.0)
		bg.add_child(sl)
	else:
		var ring := SocketRingGraphic.new()
		ring.position = Vector2(8.0, (sz.y - 42.0) * 0.5)
		ring.size = Vector2(42.0, 42.0)
		bg.add_child(ring)

		var nl := _make_label("符文槽 %d · 空槽" % (slot_idx + 1), 15, COL_TEXT_WARM, HORIZONTAL_ALIGNMENT_LEFT)
		nl.position = Vector2(58.0, 7.0)
		nl.size = Vector2(sz.x - 66.0, 22.0)
		bg.add_child(nl)

		var sl := _make_label("点击选配晶石符文", 12, COL_TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, false)
		sl.position = Vector2(58.0, 29.0)
		sl.size = Vector2(sz.x - 66.0, 20.0)
		bg.add_child(sl)

	return btn


func _make_upgrade_option_row(opt: Dictionary) -> Control:
	var key := String(opt.key)
	var is_done := bool(opt.upgraded)
	var is_sel := (not is_done) and (selected_option_key == key)

	var btn := Button.new()
	btn.name = "OptionRow_%s" % key.replace(":", "_")
	btn.custom_minimum_size = Vector2(0.0, 72.0)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.flat = true
	btn.mouse_default_cursor_shape = Control.CURSOR_ARROW if is_done else Control.CURSOR_POINTING_HAND
	if not is_done:
		btn.pressed.connect(func(): select_upgrade_option(key))

	var bg := Panel.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var base_fill := COL_ROW_DONE if is_done else (Color("#37251d") if is_sel else COL_ROW_BG)
	var border_col := COL_GOLD_BRIGHT if is_sel else (Color(0.88, 0.72, 0.34, 0.55) if is_done else COL_BRASS_SUBTLE)
	var border_w := 2 if (is_sel or is_done) else 1
	bg.add_theme_stylebox_override("panel", _make_pixel_box(base_fill, border_col, border_w, 4))
	btn.add_child(bg)

	if not is_done:
		btn.mouse_entered.connect(func():
			bg.add_theme_stylebox_override("panel", _make_pixel_box(Color("#3e2a21"), COL_GOLD_BRIGHT, 2, 4))
		)
		btn.mouse_exited.connect(func():
			bg.add_theme_stylebox_override("panel", _make_pixel_box(base_fill, border_col, border_w, 4))
		)

	var left_pad := 16.0
	if String(opt.kind) == "rune":
		bg.add_child(_make_rune_icon_rect(String(opt.upgrade_id), Vector2(10.0, 12.0), Vector2(48.0, 48.0)))
		left_pad = 64.0

	var title_lbl := _make_label(String(opt.title), 17, COL_GOLD_BRIGHT if is_done else COL_TEXT_CREAM, HORIZONTAL_ALIGNMENT_LEFT)
	title_lbl.position = Vector2(left_pad, 11.0)
	title_lbl.size = Vector2(410.0 - left_pad, 24.0)
	bg.add_child(title_lbl)

	var sub_rtl := RichTextLabel.new()
	sub_rtl.bbcode_enabled = true
	sub_rtl.scroll_active = false
	sub_rtl.fit_content = false
	sub_rtl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_rtl.position = Vector2(left_pad, 39.0)
	sub_rtl.size = Vector2(420.0 - left_pad, 24.0)
	sub_rtl.add_theme_font_override("normal_font", PIXEL_FONT)
	sub_rtl.add_theme_font_size_override("normal_font_size", 14)
	sub_rtl.add_theme_color_override("default_color", COL_TEXT_WARM)
	if is_done:
		sub_rtl.text = "[color=#f2c96b]★ 已强化 · %s[/color]" % String(opt.upgraded_desc)
	else:
		var b_txt := String(opt.selected_before if is_sel else opt.preview_before)
		var a_txt := String(opt.selected_after if is_sel else opt.preview_after)
		sub_rtl.text = ("%s[color=#f2c96b]%s[/color]" % [b_txt, a_txt]) if a_txt != "" else b_txt
	bg.add_child(sub_rtl)

	if is_done:
		var done_lbl := _make_label("已强化", 16, COL_GOLD_BRIGHT, HORIZONTAL_ALIGNMENT_RIGHT)
		done_lbl.position = Vector2(416.0, 0.0)
		done_lbl.size = Vector2(94.0, 72.0)
		bg.add_child(done_lbl)
	else:
		var c_row := HBoxContainer.new()
		c_row.position = Vector2(420.0, 0.0)
		c_row.size = Vector2(92.0, 72.0)
		c_row.alignment = BoxContainer.ALIGNMENT_END
		c_row.add_theme_constant_override("separation", 5)
		c_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c_row.add_child(_make_coin_icon(15.0))
		c_row.add_child(_make_label("%d 枚" % int(opt.coin_cost), 17, COL_GOLD_BRIGHT))
		bg.add_child(c_row)

	return btn


func _rebuild_craft_view() -> void:
	_clear_children(craft_view_root)

	if state.unlocked_blueprints.is_empty():
		var empty_hdr := _make_label("尚未获得新武器图纸", 22, COL_TEXT_CREAM)
		empty_hdr.position = Vector2(0.0, 200.0)
		empty_hdr.size = Vector2(818.0, 34.0)
		craft_view_root.add_child(empty_hdr)
		var empty_sub := _make_label("关卡结算宝箱可解锁新武器图纸；当前可切回「升级」强化已有武器。", 15, COL_TEXT_DIM)
		empty_sub.position = Vector2(80.0, 248.0)
		empty_sub.size = Vector2(658.0, 30.0)
		craft_view_root.add_child(empty_sub)
		return

	var viewing_owned_summary := selected_blueprint_id == OWNED_TAB_KEY
	var bp_id := state.unlocked_blueprints[0] if viewing_owned_summary else selected_blueprint_id
	var w_def := CATALOG.get_weapon(bp_id)
	var w_name := String(w_def.get("name", bp_id))
	var already_owned := state.owned_weapons.has(bp_id)
	var cost_g := state.craft_price_g(bp_id)

	# 左列：3D 武器蓝图虚影 / 实体成品展示龛
	var bp_niche := Panel.new()
	bp_niche.name = "BlueprintShowcaseCard"
	bp_niche.position = Vector2(22.0, 20.0)
	bp_niche.size = Vector2(226.0, 456.0)
	bp_niche.add_theme_stylebox_override("panel", _make_pixel_box(COL_VELVET_NICHE, COL_STEEL_BORDER if not already_owned else COL_GOLD_BRIGHT, 2, 4))
	craft_view_root.add_child(bp_niche)

	var top_tag := "已持有武器库" if viewing_owned_summary else ("已铸造成品" if already_owned else "图纸已解锁 · 蓝图预览")
	var t1 := _make_label(top_tag, 14, COL_GOLD_BRIGHT if already_owned else COL_CRYSTAL_BLUE)
	t1.position = Vector2(8.0, 14.0)
	t1.size = Vector2(210.0, 24.0)
	bp_niche.add_child(t1)

	var show_wid := state.owned_weapons[0] if viewing_owned_summary else bp_id
	craft_weapon_pedestal = WEAPON_PEDESTAL.new()
	craft_weapon_pedestal.name = "CraftWeaponPedestal"
	craft_weapon_pedestal.position = Vector2(18.0, 62.0)
	craft_weapon_pedestal.size = Vector2(190.0, 268.0)
	bp_niche.add_child(craft_weapon_pedestal)
	craft_weapon_pedestal.set_weapon(show_wid, (not already_owned) and (not viewing_owned_summary), false)

	var mid_title := "初始与已造武器" if viewing_owned_summary else w_name
	var t2 := _make_label(mid_title, 24, COL_TEXT_CREAM)
	t2.position = Vector2(8.0, 348.0)
	t2.size = Vector2(210.0, 32.0)
	bp_niche.add_child(t2)

	var sub_state := "同类武器限持一把" if viewing_owned_summary else ("符文槽 %d 个 · 已入库" % int(w_def.get("rune_slots", 1)) if already_owned else "符文槽 %d 个 · 待锻造" % int(w_def.get("rune_slots", 1)))
	var t3 := _make_label(sub_state, 13, COL_TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, false)
	t3.position = Vector2(8.0, 392.0)
	t3.size = Vector2(210.0, 24.0)
	bp_niche.add_child(t3)

	# 右列：图纸属性、粉尘消耗与打造按钮
	var rx := 268.0
	var rw := 526.0

	var hdr_txt := "已持有武器说明" if viewing_owned_summary else ("铸造完成 · %s" % w_name if already_owned else "锻造新武器 · %s" % w_name)
	var hdr := _make_label(hdr_txt, 22, COL_GOLD_BRIGHT if already_owned else COL_TEXT_CREAM, HORIZONTAL_ALIGNMENT_LEFT)
	hdr.position = Vector2(rx, 20.0)
	hdr.size = Vector2(rw, 32.0)
	craft_view_root.add_child(hdr)

	var effect_bar := Panel.new()
	effect_bar.position = Vector2(rx, 66.0)
	effect_bar.size = Vector2(rw, 52.0)
	effect_bar.add_theme_stylebox_override("panel", _make_pixel_box(COL_ROW_BG, COL_BRASS_SUBTLE, 1, 4))
	craft_view_root.add_child(effect_bar)

	var ef_l := _make_label("武器定位", 16, COL_GOLD_BRIGHT, HORIZONTAL_ALIGNMENT_LEFT)
	ef_l.position = Vector2(14.0, 0.0)
	ef_l.size = Vector2(96.0, 52.0)
	effect_bar.add_child(ef_l)

	var ef_summary := "已持有：%s" % " / ".join(_owned_weapon_names()) if viewing_owned_summary else String(w_def.get("effect_summary", ""))
	var ef_r := _make_label(ef_summary, 15, COL_TEXT_CREAM, HORIZONTAL_ALIGNMENT_RIGHT)
	ef_r.position = Vector2(110.0, 0.0)
	ef_r.size = Vector2(rw - 124.0, 52.0)
	effect_bar.add_child(ef_r)

	var desc_txt := "同一种武器不可重复获取。\n已持有的武器无法重复打造，可切回「升级」页强化能力或镶嵌符文。" if viewing_owned_summary else ("%s\n制作后直接获得成品武器；同一种武器不可重复获取。" % String(w_def.get("craft_desc", "")))
	var desc_lbl := _make_label(desc_txt, 15, COL_TEXT_WARM, HORIZONTAL_ALIGNMENT_LEFT, false)
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	desc_lbl.position = Vector2(rx, 134.0)
	desc_lbl.size = Vector2(rw, 78.0)
	craft_view_root.add_child(desc_lbl)

	var cost_bar := Panel.new()
	cost_bar.position = Vector2(rx, 224.0)
	cost_bar.size = Vector2(rw, 52.0)
	cost_bar.add_theme_stylebox_override("panel", _make_pixel_box(COL_ROW_BG, COL_BRASS_SUBTLE, 1, 4))
	craft_view_root.add_child(cost_bar)

	var cl := _make_label("锻造消耗粉尘", 16, COL_TEXT_WARM, HORIZONTAL_ALIGNMENT_LEFT)
	cl.position = Vector2(14.0, 0.0)
	cl.size = Vector2(160.0, 52.0)
	cost_bar.add_child(cl)

	var c_rtl := RichTextLabel.new()
	c_rtl.bbcode_enabled = true
	c_rtl.scroll_active = false
	c_rtl.fit_content = false
	c_rtl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c_rtl.position = Vector2(220.0, 14.0)
	c_rtl.size = Vector2(rw - 236.0, 28.0)
	c_rtl.add_theme_font_override("normal_font", PIXEL_FONT)
	c_rtl.add_theme_font_size_override("normal_font_size", 18)
	if viewing_owned_summary or already_owned:
		c_rtl.text = "[right][color=#f2c96b]已入库 · 不可重复打造[/color][/right]"
	else:
		var bal_hex := "#8ceeff" if state.dust_g >= cost_g else "#ff8a78"
		c_rtl.text = "[right]库存 [color=%s]%d g[/color]  /  需 %d g[/right]" % [bal_hex, state.dust_g, cost_g]
	cost_bar.add_child(c_rtl)

	var mat_note := _make_label("配方说明：当前按经济配表结算粉尘（试算）；打造完成后不自动顶替角色当前装备。", 13, COL_TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, false)
	mat_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mat_note.position = Vector2(rx, 288.0)
	mat_note.size = Vector2(rw, 40.0)
	craft_view_root.add_child(mat_note)

	var btn_text := ""
	var btn_enabled := true
	var btn_face := COL_CRIMSON_FACE
	var btn_base := COL_CRIMSON_BASE
	var btn_border := COL_GOLD_BRIGHT
	if viewing_owned_summary:
		btn_text = "已持有武器 · 不可重复打造"
		btn_enabled = false
		btn_border = COL_BRASS_SUBTLE
	elif already_owned:
		btn_text = "前往升级 · %s" % w_name
		btn_face = COL_STEEL_FACE
		btn_base = COL_STEEL_BASE
		btn_border = COL_STEEL_BORDER
	elif state.dust_g >= cost_g:
		btn_text = "开炉锻造 %s · %d g 粉尘" % [w_name, cost_g]
	else:
		btn_text = "粉尘不足（差 %d g）" % (cost_g - state.dust_g)
		btn_enabled = false
		btn_border = COL_BRASS_SUBTLE

	var craft_cta := _make_juice_button("CraftPrimaryButton", Vector2(rx, 346.0), Vector2(rw, 56.0), btn_face, btn_base, COL_TEXT_CREAM, btn_border)
	craft_cta.depth_px = 5.0
	craft_cta.set_disabled_state(not btn_enabled)
	if btn_enabled:
		craft_cta.get_content_root().add_child(_make_wave_rtl(btn_text, 20, COL_TEXT_CREAM))
	else:
		var dl := _make_label(btn_text, 18, COL_TEXT_DIM)
		dl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		craft_cta.get_content_root().add_child(dl)
	craft_cta.pressed.connect(trigger_craft_or_go_upgrade)
	craft_view_root.add_child(craft_cta)

	var foot_txt := "★ %s 已收入营地武器库，点击上方按钮可直接强化！" % w_name if (already_owned and just_crafted_weapon_id == bp_id) else "打造完成后停留在当前页，可随时点击「前往升级」。"
	var foot_lbl := _make_label(foot_txt, 14, COL_GOLD_BRIGHT if just_crafted_weapon_id == bp_id else COL_TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, false)
	foot_lbl.position = Vector2(rx, 416.0)
	foot_lbl.size = Vector2(rw, 26.0)
	craft_view_root.add_child(foot_lbl)

	# 底栏：图纸切换标签
	var bp_tabs := HBoxContainer.new()
	bp_tabs.name = "BlueprintTabs"
	bp_tabs.position = Vector2(22.0, 494.0)
	bp_tabs.size = Vector2(772.0, 52.0)
	bp_tabs.add_theme_constant_override("separation", 14)
	craft_view_root.add_child(bp_tabs)

	for bpid in state.unlocked_blueprints:
		var is_act := (not viewing_owned_summary) and (bpid == bp_id)
		var is_ow := state.owned_weapons.has(bpid)
		var b_txt := "%s图纸 · %s" % [CATALOG.get_weapon_name(bpid), ("已持有" if is_ow else "可锻造")]
		var b_btn := _make_juice_button(
			"BlueprintTab_%s" % bpid,
			Vector2.ZERO,
			Vector2(220.0, 50.0),
			COL_CRIMSON_FACE if is_act else COL_WALNUT_FACE,
			COL_CRIMSON_BASE if is_act else COL_WALNUT_BASE,
			COL_TEXT_CREAM,
			COL_GOLD_BRIGHT if is_act else COL_BRASS_SUBTLE
		)
		b_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bl := _make_label(b_txt, 17, COL_TEXT_CREAM if is_act else COL_TEXT_WARM)
		bl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		b_btn.get_content_root().add_child(bl)
		b_btn.pressed.connect(func(): select_blueprint(bpid))
		bp_tabs.add_child(b_btn)

	var owned_tab_btn := _make_juice_button(
		"BlueprintTab_OwnedSummary",
		Vector2.ZERO,
		Vector2(240.0, 50.0),
		COL_CRIMSON_FACE if viewing_owned_summary else COL_WALNUT_FACE,
		COL_CRIMSON_BASE if viewing_owned_summary else COL_WALNUT_BASE,
		COL_TEXT_CREAM,
		COL_GOLD_BRIGHT if viewing_owned_summary else COL_BRASS_SUBTLE
	)
	owned_tab_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ol := _make_label("已持有武器 (%d) · 不可重制" % state.owned_weapons.size(), 16, COL_TEXT_CREAM if viewing_owned_summary else COL_TEXT_DIM)
	ol.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	owned_tab_btn.get_content_root().add_child(ol)
	owned_tab_btn.pressed.connect(func(): select_blueprint(OWNED_TAB_KEY))
	bp_tabs.add_child(owned_tab_btn)


func _rebuild_rune_view() -> void:
	_clear_children(rune_left_panel)
	_clear_children(rune_detail_panel)

	var w_id := selected_weapon_id
	var w_name := CATALOG.get_weapon_name(w_id)
	var slots := state.get_slots(w_id)

	var hdr_l := _make_label("当前武器与符文镶嵌台", 22, COL_TEXT_CREAM, HORIZONTAL_ALIGNMENT_LEFT)
	hdr_l.position = Vector2(26.0, 18.0)
	hdr_l.size = Vector2(380.0, 32.0)
	rune_left_panel.add_child(hdr_l)

	var hdr_r := _make_label("先点选空槽，再点下方晶石符文镶嵌", 14, COL_GOLD_BRIGHT, HORIZONTAL_ALIGNMENT_RIGHT, false)
	hdr_r.position = Vector2(490.0, 22.0)
	hdr_r.size = Vector2(374.0, 26.0)
	rune_left_panel.add_child(hdr_r)

	# 上半部：暗红丝绒符文底座 + 中央像素 3D 武器陈列台
	var stage_bg := Panel.new()
	stage_bg.position = Vector2(24.0, 60.0)
	stage_bg.size = Vector2(842.0, 236.0)
	stage_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage_bg.add_theme_stylebox_override("panel", _make_pixel_box(COL_CABINET_INNER, COL_BRASS_SUBTLE, 1, 4))
	rune_left_panel.add_child(stage_bg)

	var top_row := HBoxContainer.new()
	top_row.name = "WeaponAndSlotsRow"
	top_row.position = Vector2(36.0, 70.0)
	top_row.size = Vector2(818.0, 216.0)
	top_row.alignment = BoxContainer.ALIGNMENT_CENTER
	top_row.add_theme_constant_override("separation", 28)
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rune_left_panel.add_child(top_row)

	if slots.size() >= 2:
		top_row.add_child(_make_rune_slot_pedestal(0, slots[0]))
		top_row.add_child(_make_center_weapon_pedestal_card(w_id, w_name, slots.size()))
		for s_idx in range(1, slots.size()):
			top_row.add_child(_make_rune_slot_pedestal(s_idx, slots[s_idx]))
	elif slots.size() == 1:
		top_row.add_child(_make_center_weapon_pedestal_card(w_id, w_name, 1))
		top_row.add_child(_make_rune_slot_pedestal(0, slots[0]))
	else:
		top_row.add_child(_make_center_weapon_pedestal_card(w_id, w_name, 0))

	# 下半部：丝绒陈列盒风格的未装配 3D 符文库存
	var inv_hdr := _make_label("我的符文匣  ·  未镶嵌晶石库存", 19, COL_TEXT_CREAM, HORIZONTAL_ALIGNMENT_LEFT)
	inv_hdr.position = Vector2(26.0, 312.0)
	inv_hdr.size = Vector2(460.0, 28.0)
	rune_left_panel.add_child(inv_hdr)

	var fee_note := _make_label("镶嵌 %d g  ｜  完整拆卸 %d g（退还已强化硬币）" % [state.rune_install_cost_g(), state.rune_remove_cost_g()], 13, COL_TEXT_DIM, HORIZONTAL_ALIGNMENT_RIGHT, false)
	fee_note.position = Vector2(460.0, 316.0)
	fee_note.size = Vector2(404.0, 24.0)
	rune_left_panel.add_child(fee_note)

	if state.rune_inventory.is_empty():
		var empty_inv := _make_label("符文匣暂无库存晶石（可前往营地商店购入，或拆卸上方已镶嵌符文）", 15, COL_TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, false)
		empty_inv.position = Vector2(28.0, 382.0)
		empty_inv.size = Vector2(780.0, 32.0)
		rune_left_panel.add_child(empty_inv)
	else:
		var inv_scroll := ScrollContainer.new()
		inv_scroll.name = "RuneInventoryScroll"
		inv_scroll.position = Vector2(24.0, 348.0)
		inv_scroll.size = Vector2(842.0, 198.0)
		inv_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		inv_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		rune_left_panel.add_child(inv_scroll)

		var flow := HFlowContainer.new()
		flow.name = "RuneInventoryFlow"
		flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		flow.add_theme_constant_override("h_separation", 18)
		flow.add_theme_constant_override("v_separation", 14)
		inv_scroll.add_child(flow)

		for item in state.rune_inventory:
			flow.add_child(_make_inventory_rune_card(item))

	rune_detail_panel.visible = rune_detail_open
	if rune_detail_open:
		_populate_rune_detail_sidebar(w_name, slots)


func _make_center_weapon_pedestal_card(w_id: String, w_name: String, slot_count: int) -> Control:
	var card := Panel.new()
	card.name = "RuneCenterWeaponCard"
	card.custom_minimum_size = Vector2(216.0, 208.0)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.add_theme_stylebox_override("panel", _make_pixel_box(COL_VELVET_NICHE, COL_BRASS_BORDER, 2, 4))

	rune_weapon_pedestal = WEAPON_PEDESTAL.new()
	rune_weapon_pedestal.position = Vector2(26.0, 8.0)
	rune_weapon_pedestal.size = Vector2(164.0, 152.0)
	card.add_child(rune_weapon_pedestal)
	rune_weapon_pedestal.set_weapon(w_id, false, false)

	var mid_l := _make_label("%s · %d 槽" % [w_name, slot_count], 17, COL_GOLD_BRIGHT)
	mid_l.position = Vector2(8.0, 166.0)
	mid_l.size = Vector2(200.0, 26.0)
	card.add_child(mid_l)
	return card


func _make_rune_slot_pedestal(slot_idx: int, slot_data: Variant) -> Control:
	var is_sel := selected_rune_slot == slot_idx
	var holder := Control.new()
	holder.name = "RuneSlotCardHolder_%d" % slot_idx
	holder.custom_minimum_size = Vector2(174.0, 208.0)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var btn := Button.new()
	btn.name = "RuneSlotCard_%d" % slot_idx
	btn.position = Vector2(0.0, 2.0 if is_sel else 10.0)
	btn.size = Vector2(174.0, 194.0)
	btn.flat = true
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.pressed.connect(func(): select_rune_slot(slot_idx))
	holder.add_child(btn)

	var card := Panel.new()
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override(
		"panel",
		_make_pixel_box(
			COL_VELVET_CARD if slot_data != null else Color("#1b1214"),
			COL_GOLD_BRIGHT if is_sel else COL_BRASS_SUBTLE,
			2 if is_sel else 1,
			4
		)
	)
	btn.add_child(card)

	var lift_entry := {"node": btn, "base_y": 10.0, "lift_y": -8.0, "hovered": false, "selected": is_sel}
	_hover_lifts.append(lift_entry)
	btn.mouse_entered.connect(func(): lift_entry.hovered = true)
	btn.mouse_exited.connect(func(): lift_entry.hovered = false)

	if slot_data != null:
		var rid := String(slot_data.rune_id)
		var r_def := CATALOG.get_rune(rid)
		# 丝绒底座椭圆阴影 + 大尺寸悬浮 3D 晶石符文（与商店陈列台同款）
		card.add_child(_make_rune_shadow_oval(Vector2(87.0, 112.0), Vector2(30.0, 9.0)))
		card.add_child(_make_rune_icon_rect(rid, Vector2(33.0, 10.0), Vector2(108.0, 108.0)))

		var name_l := _make_label("槽位 %d · %s" % [slot_idx + 1, String(r_def.name)], 16, COL_TEXT_CREAM)
		name_l.position = Vector2(6.0, 128.0)
		name_l.size = Vector2(162.0, 24.0)
		card.add_child(name_l)

		var status_txt := "★ 已强化" if bool(slot_data.upgraded) else "已镶嵌"
		var st_l := _make_label(status_txt, 14, COL_GOLD_BRIGHT if bool(slot_data.upgraded) else COL_TEXT_WARM)
		st_l.position = Vector2(6.0, 156.0)
		st_l.size = Vector2(162.0, 22.0)
		card.add_child(st_l)
	else:
		var ring := SocketRingGraphic.new()
		ring.ring_color = COL_GOLD_BRIGHT if is_sel else COL_BRASS_BORDER
		ring.position = Vector2(39.0, 22.0)
		ring.size = Vector2(96.0, 96.0)
		card.add_child(ring)

		var slot_l := _make_label("槽位 %d · 空槽" % (slot_idx + 1), 16, COL_GOLD_BRIGHT if is_sel else COL_TEXT_WARM)
		slot_l.position = Vector2(6.0, 128.0)
		slot_l.size = Vector2(162.0, 24.0)
		card.add_child(slot_l)

		var sub_l := _make_label("已定位 · 请选符文" if is_sel else "点击选定此槽", 13, COL_TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, false)
		sub_l.position = Vector2(6.0, 156.0)
		sub_l.size = Vector2(162.0, 22.0)
		card.add_child(sub_l)

	return holder


func _make_inventory_rune_card(item: Dictionary) -> Control:
	var uid := String(item.uid)
	var rid := String(item.rune_id)
	var r_def := CATALOG.get_rune(rid)
	var is_sel := selected_inventory_uid == uid

	var holder := Control.new()
	holder.name = "InvRuneHolder_%s" % uid
	holder.custom_minimum_size = Vector2(156.0, 178.0)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var btn := Button.new()
	btn.name = "InvRuneCard_%s" % uid
	btn.position = Vector2(0.0, 2.0 if is_sel else 10.0)
	btn.size = Vector2(156.0, 164.0)
	btn.flat = true
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.pressed.connect(func(): select_inventory_rune(uid))
	holder.add_child(btn)

	var card := Panel.new()
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override(
		"panel",
		_make_pixel_box(
			COL_VELVET_CARD,
			COL_GOLD_BRIGHT if is_sel else COL_BRASS_BORDER,
			2 if is_sel else 1,
			4
		)
	)
	btn.add_child(card)

	var lift_entry := {"node": btn, "base_y": 10.0, "lift_y": -7.0, "hovered": false, "selected": is_sel}
	_hover_lifts.append(lift_entry)
	btn.mouse_entered.connect(func(): lift_entry.hovered = true)
	btn.mouse_exited.connect(func(): lift_entry.hovered = false)

	card.add_child(_make_rune_shadow_oval(Vector2(78.0, 102.0), Vector2(26.0, 8.0)))
	card.add_child(_make_rune_icon_rect(rid, Vector2(29.0, 8.0), Vector2(98.0, 98.0)))

	var name_l := _make_label("%s符文" % String(r_def.name), 16, COL_GOLD_BRIGHT if is_sel else COL_TEXT_CREAM)
	name_l.position = Vector2(6.0, 114.0)
	name_l.size = Vector2(144.0, 24.0)
	card.add_child(name_l)

	var tag_l := _make_label("未装配", 12, COL_TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, false)
	tag_l.position = Vector2(6.0, 138.0)
	tag_l.size = Vector2(144.0, 18.0)
	card.add_child(tag_l)

	return holder


func _populate_rune_detail_sidebar(w_name: String, slots: Array) -> void:
	var close_btn := _make_juice_button("CloseRuneDetailButton", Vector2(246.0, 14.0), Vector2(62.0, 32.0), COL_WALNUT_FACE, COL_WALNUT_BASE, COL_TEXT_WARM, COL_BRASS_SUBTLE)
	close_btn.depth_px = 2.0
	var clbl := _make_label("关闭", 14, COL_TEXT_WARM)
	clbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	close_btn.get_content_root().add_child(clbl)
	close_btn.pressed.connect(close_rune_detail)
	rune_detail_panel.add_child(close_btn)

	# 情况 A：选中了库存中的未装配符文
	if selected_inventory_uid != "":
		var inv_entry: Dictionary = {}
		for it in state.rune_inventory:
			if String(it.uid) == selected_inventory_uid:
				inv_entry = it
				break
		if inv_entry.is_empty():
			return
		var rid := String(inv_entry.rune_id)
		var r_def := CATALOG.get_rune(rid)
		var slot_valid := selected_rune_slot >= 0 and selected_rune_slot < slots.size()
		var slot_occupied := slot_valid and slots[selected_rune_slot] != null

		rune_detail_panel.add_child(_make_rune_icon_rect(rid, Vector2(16.0, 14.0), Vector2(68.0, 68.0)))

		var title_l := _make_label("%s符文" % String(r_def.name), 22, COL_GOLD_BRIGHT, HORIZONTAL_ALIGNMENT_LEFT)
		title_l.position = Vector2(92.0, 18.0)
		title_l.size = Vector2(150.0, 28.0)
		rune_detail_panel.add_child(title_l)

		var sub_txt := "库存晶石 · 请先点选空槽"
		if slot_valid and not slot_occupied:
			sub_txt = "准备镶嵌 → 槽位 %d" % (selected_rune_slot + 1)
		elif slot_occupied:
			sub_txt = "槽位 %d 已占 · 请先拆卸" % (selected_rune_slot + 1)

		var sub_l := _make_label(sub_txt, 13, COL_DANGER_TEXT if slot_occupied else COL_CRYSTAL_BLUE, HORIZONTAL_ALIGNMENT_LEFT, false)
		sub_l.position = Vector2(92.0, 50.0)
		sub_l.size = Vector2(214.0, 22.0)
		rune_detail_panel.add_child(sub_l)

		_add_sidebar_divider(92.0)

		var eff_l := _make_label("基础效果：%s\n强化潜力：%s" % [String(r_def.base_desc), String(r_def.upgraded_desc)], 14, COL_TEXT_CREAM, HORIZONTAL_ALIGNMENT_LEFT, false)
		eff_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		eff_l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		eff_l.position = Vector2(20.0, 106.0)
		eff_l.size = Vector2(284.0, 108.0)
		rune_detail_panel.add_child(eff_l)

		_add_sidebar_divider(224.0)

		var install_cost := state.rune_install_cost_g()
		rune_detail_panel.add_child(_make_sidebar_kv_row("镶嵌手续费", "%d g" % install_cost, COL_CRYSTAL_BLUE, 238.0))

		var note_txt := "当前选中的槽位已有符文，不可直接覆盖；请先拆卸旧符文或点选空槽。" if slot_occupied else "确认镶嵌前可随时改选；确认后才扣除粉尘。"
		var note_l := _make_label(note_txt, 13, COL_TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, false)
		note_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note_l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		note_l.position = Vector2(20.0, 300.0)
		note_l.size = Vector2(284.0, 58.0)
		rune_detail_panel.add_child(note_l)

		var can_install := slot_valid and (not slot_occupied) and state.dust_g >= install_cost
		var install_btn_txt := "请先选择空槽"
		if slot_occupied:
			install_btn_txt = "请先拆卸已有符文"
		elif slot_valid:
			install_btn_txt = ("镶嵌到槽位 %d · %d g" % [selected_rune_slot + 1, install_cost]) if state.dust_g >= install_cost else ("粉尘不足 · 需 %d g" % install_cost)

		var install_btn := _make_juice_button(
			"ConfirmInstallRuneButton",
			Vector2(20.0, 376.0),
			Vector2(284.0, 52.0),
			COL_STEEL_FACE,
			COL_STEEL_BASE,
			COL_TEXT_CREAM,
			COL_GOLD_BRIGHT if can_install else COL_BRASS_SUBTLE
		)
		install_btn.set_disabled_state(not can_install)
		var ib_lbl := _make_label(install_btn_txt, 17, COL_TEXT_CREAM if can_install else COL_TEXT_DIM)
		ib_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		install_btn.get_content_root().add_child(ib_lbl)
		install_btn.pressed.connect(trigger_install_rune)
		rune_detail_panel.add_child(install_btn)
		return

	# 情况 B：查看已镶嵌在武器槽位中的符文
	if selected_rune_slot >= 0 and selected_rune_slot < slots.size() and slots[selected_rune_slot] != null:
		var slot_entry: Dictionary = slots[selected_rune_slot]
		var rid := String(slot_entry.rune_id)
		var r_def := CATALOG.get_rune(rid)
		var is_up := bool(slot_entry.upgraded)
		var refund_coins := int(slot_entry.get("invested_coins", 0))
		var remove_cost := state.rune_remove_cost_g()

		rune_detail_panel.add_child(_make_rune_icon_rect(rid, Vector2(16.0, 14.0), Vector2(68.0, 68.0)))

		var title_l := _make_label("%s符文" % String(r_def.name), 22, COL_GOLD_BRIGHT, HORIZONTAL_ALIGNMENT_LEFT)
		title_l.position = Vector2(92.0, 18.0)
		title_l.size = Vector2(150.0, 28.0)
		rune_detail_panel.add_child(title_l)

		var sub_l := _make_label("已镶嵌 · %s / 槽位 %d" % [w_name, selected_rune_slot + 1], 13, COL_TEXT_WARM, HORIZONTAL_ALIGNMENT_LEFT, false)
		sub_l.position = Vector2(92.0, 50.0)
		sub_l.size = Vector2(214.0, 22.0)
		rune_detail_panel.add_child(sub_l)

		_add_sidebar_divider(92.0)

		var eff_txt := ("★ 强化已生效：\n%s" % String(r_def.upgraded_desc)) if is_up else ("基础已生效：\n%s" % String(r_def.base_desc))
		var eff_l := _make_label(eff_txt, 14, COL_GOLD_BRIGHT if is_up else COL_TEXT_CREAM, HORIZONTAL_ALIGNMENT_LEFT, false)
		eff_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		eff_l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		eff_l.position = Vector2(20.0, 106.0)
		eff_l.size = Vector2(284.0, 96.0)
		rune_detail_panel.add_child(eff_l)

		_add_sidebar_divider(210.0)

		rune_detail_panel.add_child(_make_sidebar_kv_row("完整拆卸费", "%d g" % remove_cost, COL_CRYSTAL_BLUE, 222.0))
		rune_detail_panel.add_child(_make_sidebar_kv_row("退还强化硬币", "%d 枚" % refund_coins, COL_GOLD_BRIGHT, 274.0))

		var note_l := _make_label("完整拆卸将晶石收回符文匣，并全额退还已投入硬币。", 13, COL_TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, false)
		note_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note_l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		note_l.position = Vector2(20.0, 330.0)
		note_l.size = Vector2(284.0, 44.0)
		rune_detail_panel.add_child(note_l)

		var can_remove := state.dust_g >= remove_cost
		var rm_txt := ("完整拆卸 · %d g 粉尘" % remove_cost) if can_remove else ("粉尘不足 · 需 %d g" % remove_cost)
		var rm_btn := _make_juice_button(
			"ConfirmRemoveRuneButton",
			Vector2(20.0, 384.0),
			Vector2(284.0, 50.0),
			COL_STEEL_FACE,
			COL_STEEL_BASE,
			COL_TEXT_CREAM,
			COL_STEEL_BORDER if can_remove else COL_BRASS_SUBTLE
		)
		rm_btn.set_disabled_state(not can_remove)
		var rml := _make_label(rm_txt, 17, COL_TEXT_CREAM if can_remove else COL_TEXT_DIM)
		rml.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		rm_btn.get_content_root().add_child(rml)
		rm_btn.pressed.connect(trigger_remove_rune_paid)
		rune_detail_panel.add_child(rm_btn)

		var clear_btn := LinkButton.new()
		clear_btn.name = "FreeClearRuneLink"
		clear_btn.text = "免费清除... 永久销毁该符文"
		clear_btn.underline = LinkButton.UNDERLINE_MODE_ALWAYS
		clear_btn.position = Vector2(22.0, 456.0)
		clear_btn.size = Vector2(280.0, 28.0)
		clear_btn.add_theme_font_override("font", PIXEL_FONT)
		clear_btn.add_theme_font_size_override("font_size", 14)
		clear_btn.add_theme_color_override("font_color", COL_DANGER_TEXT)
		clear_btn.add_theme_color_override("font_hover_color", Color("#ffb4a6"))
		clear_btn.pressed.connect(open_clear_rune_modal)
		rune_detail_panel.add_child(clear_btn)


func _add_sidebar_divider(y_pos: float) -> void:
	var div := ColorRect.new()
	div.color = Color(0.62, 0.48, 0.28, 0.36)
	div.position = Vector2(20.0, y_pos)
	div.size = Vector2(284.0, 1.0)
	div.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rune_detail_panel.add_child(div)


func _make_sidebar_kv_row(k_txt: String, v_txt: String, v_col: Color, y_pos: float) -> Panel:
	var row := Panel.new()
	row.position = Vector2(20.0, y_pos)
	row.size = Vector2(284.0, 44.0)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_stylebox_override("panel", _make_pixel_box(COL_ROW_BG, COL_BRASS_SUBTLE, 1, 4))

	var kl := _make_label(k_txt, 15, COL_TEXT_WARM, HORIZONTAL_ALIGNMENT_LEFT)
	kl.position = Vector2(14.0, 0.0)
	kl.size = Vector2(160.0, 44.0)
	row.add_child(kl)

	var vl := _make_label(v_txt, 16, v_col, HORIZONTAL_ALIGNMENT_RIGHT)
	vl.position = Vector2(170.0, 0.0)
	vl.size = Vector2(100.0, 44.0)
	row.add_child(vl)
	return row


# ==============================================================================
# 三类确认浮层（暗木黄铜像素弹窗 + 弹出动画）
# ==============================================================================

func _rebuild_modal_view() -> void:
	_clear_children(modal_card)
	if active_modal == "":
		modal_backdrop.visible = false
		return

	modal_backdrop.visible = true
	if active_modal == "buy_coin":
		var cost := state.coin_price_g()
		var can_pay := state.dust_g >= cost
		var after_g := state.dust_g - cost
		var low_warn := can_pay and state.would_trigger_low_reserve_warning(cost)
		modal_card.size = Vector2(520.0, 356.0 if low_warn else 312.0)
		modal_card.position = (DESIGN_SIZE - modal_card.size) * 0.5
		modal_card.pivot_offset = modal_card.size * 0.5

		var hdr_row := HBoxContainer.new()
		hdr_row.position = Vector2(26.0, 22.0)
		hdr_row.size = Vector2(468.0, 32.0)
		hdr_row.add_theme_constant_override("separation", 10)
		hdr_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hdr_row.add_child(_make_coin_icon(22.0))
		hdr_row.add_child(_make_label("购买强化硬币", 22, COL_GOLD_BRIGHT, HORIZONTAL_ALIGNMENT_LEFT))
		modal_card.add_child(hdr_row)

		var sub_lbl := _make_label("锻造炉出售：每次购买 1 枚强化硬币", 15, COL_TEXT_CREAM, HORIZONTAL_ALIGNMENT_LEFT)
		sub_lbl.position = Vector2(26.0, 68.0)
		sub_lbl.size = Vector2(468.0, 26.0)
		modal_card.add_child(sub_lbl)

		var bar := Panel.new()
		bar.position = Vector2(26.0, 106.0)
		bar.size = Vector2(468.0, 50.0)
		bar.add_theme_stylebox_override("panel", _make_pixel_box(COL_ROW_BG, COL_BRASS_SUBTLE, 1, 4))
		modal_card.add_child(bar)

		var bl := _make_label("水晶粉尘结算", 16, COL_TEXT_WARM, HORIZONTAL_ALIGNMENT_LEFT)
		bl.position = Vector2(16.0, 0.0)
		bl.size = Vector2(160.0, 50.0)
		bar.add_child(bl)

		var delta_txt := "%d g  →  %d g" % [state.dust_g, after_g] if can_pay else "%d g（不足 %d g）" % [state.dust_g, cost]
		var br := _make_label(delta_txt, 17, COL_CRYSTAL_BLUE if can_pay else COL_DANGER_TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
		br.position = Vector2(176.0, 0.0)
		br.size = Vector2(276.0, 50.0)
		bar.add_child(br)

		var note_txt := "当前阶段单价：%d g / 枚（试算值）。\n购买后仅增加硬币库存，不会自动消耗于当前所选能力。" % cost
		if low_warn:
			note_txt += "\n⚠ 军需官提醒：成交后剩 %d g，低于下次税额（%d g）的 %d%%！" % [after_g, state.next_tax_g(), int(state.economy.warning_percent)]
		var note := _make_label(note_txt, 14, COL_GOLD_BRIGHT if low_warn else COL_TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, false)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		note.position = Vector2(26.0, 168.0)
		note.size = Vector2(468.0, 86.0 if low_warn else 56.0)
		modal_card.add_child(note)

		var btn_y := modal_card.size.y - 72.0
		var cancel_btn := _make_juice_button("ModalCancelButton", Vector2(26.0, btn_y), Vector2(222.0, 48.0), COL_WALNUT_FACE, COL_WALNUT_BASE, COL_TEXT_WARM, COL_BRASS_SUBTLE)
		var cl := _make_label("取消", 17, COL_TEXT_WARM)
		cl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cancel_btn.get_content_root().add_child(cl)
		cancel_btn.pressed.connect(close_modal)
		modal_card.add_child(cancel_btn)

		var pay_btn := _make_juice_button("ModalConfirmPayCoinButton", Vector2(272.0, btn_y), Vector2(222.0, 48.0), COL_STEEL_FACE, COL_STEEL_BASE, COL_TEXT_CREAM, COL_GOLD_BRIGHT if can_pay else COL_BRASS_SUBTLE)
		pay_btn.set_disabled_state(not can_pay)
		var pl := _make_label("支付 %d g 购入" % cost if can_pay else "粉尘不足", 17, COL_TEXT_CREAM if can_pay else COL_TEXT_DIM)
		pl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pay_btn.get_content_root().add_child(pl)
		pay_btn.pressed.connect(confirm_buy_coin)
		modal_card.add_child(pay_btn)

	elif active_modal == "clear_rune":
		var entry: Variant = state.get_slot_entry(selected_weapon_id, selected_rune_slot)
		if entry == null:
			modal_backdrop.visible = false
			return
		var r_def := CATALOG.get_rune(String(entry.rune_id))
		var invested := int(entry.get("invested_coins", 0))
		modal_card.size = Vector2(536.0, 320.0)
		modal_card.position = (DESIGN_SIZE - modal_card.size) * 0.5
		modal_card.pivot_offset = modal_card.size * 0.5

		var title := _make_label("免费清除 · 永久销毁符文", 22, COL_DANGER_TEXT, HORIZONTAL_ALIGNMENT_LEFT)
		title.position = Vector2(26.0, 22.0)
		title.size = Vector2(484.0, 32.0)
		modal_card.add_child(title)

		var warn_txt := "确定要击碎「%s · 槽位 %d」上的「%s符文」吗？\n\n• 费用为 0 g，但该晶石将永久消失（不回到符文匣）。" % [
			CATALOG.get_weapon_name(selected_weapon_id),
			selected_rune_slot + 1,
			String(r_def.name),
		]
		if invested > 0:
			warn_txt += "\n• 注意：该符文已投入 %d 枚强化硬币，免费清除不退还硬币（选择付费完整拆卸可全额退回）。" % invested
		var body := _make_label(warn_txt, 14, COL_TEXT_WARM, HORIZONTAL_ALIGNMENT_LEFT, false)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		body.position = Vector2(26.0, 70.0)
		body.size = Vector2(484.0, 156.0)
		modal_card.add_child(body)

		var cancel_btn := _make_juice_button("ModalCancelButton", Vector2(26.0, 246.0), Vector2(230.0, 48.0), COL_WALNUT_FACE, COL_WALNUT_BASE, COL_TEXT_WARM, COL_BRASS_SUBTLE)
		var cl := _make_label("取消保留", 17, COL_TEXT_WARM)
		cl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cancel_btn.get_content_root().add_child(cl)
		cancel_btn.pressed.connect(close_modal)
		modal_card.add_child(cancel_btn)

		var ok_btn := _make_juice_button("ModalConfirmClearRuneButton", Vector2(280.0, 246.0), Vector2(230.0, 48.0), COL_CRIMSON_FACE, COL_CRIMSON_BASE, COL_TEXT_CREAM, COL_CRIMSON_BORDER)
		var ol := _make_label("确认永久销毁", 17, COL_TEXT_CREAM)
		ol.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ok_btn.get_content_root().add_child(ol)
		ok_btn.pressed.connect(confirm_clear_rune_permanently)
		modal_card.add_child(ok_btn)

	elif active_modal == "low_reserve":
		var cost := _pending_low_reserve_cost
		var after_g := state.dust_g - cost
		var tax := state.next_tax_g()
		modal_card.size = Vector2(536.0, 326.0)
		modal_card.position = (DESIGN_SIZE - modal_card.size) * 0.5
		modal_card.pivot_offset = modal_card.size * 0.5

		var title := _make_label("⚠ 军需官 · 税收储备提醒", 22, COL_GOLD_BRIGHT, HORIZONTAL_ALIGNMENT_LEFT)
		title.position = Vector2(26.0, 22.0)
		title.size = Vector2(484.0, 32.0)
		modal_card.add_child(title)

		var bar := Panel.new()
		bar.position = Vector2(26.0, 68.0)
		bar.size = Vector2(484.0, 88.0)
		bar.add_theme_stylebox_override("panel", _make_pixel_box(COL_ROW_BG, COL_BRASS_BORDER, 1, 4))
		modal_card.add_child(bar)

		var info := _make_label(
			"当前支出：%s（花费 %d g）\n成交后余额：%d g → %d g   ｜   下次王国税额：%d g" % [_pending_low_reserve_desc, cost, state.dust_g, after_g, tax],
			15,
			COL_TEXT_CREAM,
			HORIZONTAL_ALIGNMENT_LEFT,
			false
		)
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.position = Vector2(16.0, 12.0)
		info.size = Vector2(452.0, 64.0)
		bar.add_child(info)

		var note := _make_label("成交后粉尘低于下次税额的 %d%%，下趟回营缴税可能吃紧。\n取消不消耗任何资源；每次回营最多打断提醒一次。" % int(state.economy.warning_percent), 14, COL_TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, false)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.position = Vector2(26.0, 172.0)
		note.size = Vector2(484.0, 56.0)
		modal_card.add_child(note)

		var cancel_btn := _make_juice_button("ModalCancelButton", Vector2(26.0, 252.0), Vector2(230.0, 48.0), COL_WALNUT_FACE, COL_WALNUT_BASE, COL_TEXT_WARM, COL_BRASS_SUBTLE)
		var cl := _make_label("暂缓支出", 17, COL_TEXT_WARM)
		cl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cancel_btn.get_content_root().add_child(cl)
		cancel_btn.pressed.connect(close_modal)
		modal_card.add_child(cancel_btn)

		var go_btn := _make_juice_button("ModalContinuePayButton", Vector2(280.0, 252.0), Vector2(230.0, 48.0), COL_STEEL_FACE, COL_STEEL_BASE, COL_TEXT_CREAM, COL_GOLD_BRIGHT)
		var gl := _make_label("继续支付 %d g" % cost, 17, COL_TEXT_CREAM)
		gl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		go_btn.get_content_root().add_child(gl)
		go_btn.pressed.connect(confirm_low_reserve_proceed)
		modal_card.add_child(go_btn)


# ==============================================================================
# 3D 晶石符文共享视口与像素 UI 辅助工厂
# ==============================================================================

func _get_or_create_rune_texture(rune_id: String) -> ViewportTexture:
	var clean_id := CATALOG.normalize_rune_id(rune_id)
	if _rune_viewports.has(clean_id):
		return (_rune_viewports[clean_id] as SubViewport).get_texture()
	var r_def := CATALOG.get_rune(clean_id)
	if r_def.is_empty():
		return null

	var vp := SubViewport.new()
	vp.name = "RuneVP_%s" % clean_id
	vp.size = Vector2i(rune_pixel_resolution, rune_pixel_resolution)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	rune_vp_pool.add_child(vp)

	var world := Node3D.new()
	vp.add_child(world)

	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.62, 0.50, 0.56)
	env.environment.ambient_light_energy = 0.58
	world.add_child(env)

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-48.0, -22.0, 0.0)
	key.light_color = Color(1.0, 0.84, 0.64)
	key.light_energy = 1.38
	world.add_child(key)

	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(32.0, 115.0, 0.0)
	rim.light_color = Color(0.88, 0.78, 0.96)
	rim.light_energy = 0.74
	world.add_child(rim)

	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = rune_camera_size
	world.add_child(cam)
	cam.position = Vector3(0.0, 4.2, 3.0)
	cam.look_at(Vector3.ZERO)

	var packed := load(String(r_def.scene)) as PackedScene
	if packed != null:
		var rune_inst: Node3D = packed.instantiate()
		rune_inst.motion_phase = float(_rune_viewports.size()) * 1.15
		world.add_child(rune_inst)
		_rune_nodes[clean_id] = rune_inst

	_rune_viewports[clean_id] = vp
	return vp.get_texture()


func _make_rune_icon_rect(rune_id: String, pos: Vector2, sz: Vector2) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = _get_or_create_rune_texture(rune_id)
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.position = pos
	tr.size = sz
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glow := ShaderMaterial.new()
	glow.shader = RUNE_ALPHA_GLOW
	var r_def := CATALOG.get_rune(rune_id)
	var acc: Color = r_def.get("accent_color", Color(1.0, 0.86, 0.62))
	glow.set_shader_parameter("glow_color", Color(acc.r, acc.g, acc.b, 0.62))
	tr.material = glow
	return tr


func _make_rune_shadow_oval(center_pos: Vector2, radii: Vector2) -> Polygon2D:
	var sh := Polygon2D.new()
	var pts := PackedVector2Array()
	for k in 18:
		var a := TAU * float(k) / 18.0
		pts.append(Vector2(cos(a) * radii.x, sin(a) * radii.y))
	sh.polygon = pts
	sh.position = center_pos
	sh.color = Color(0.04, 0.01, 0.02, 0.56)
	return sh


func _make_crystal_icon(sz: float, col := Color("#5fe4f7")) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(sz, sz)
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var c := sz * 0.5
	var r := sz * 0.44
	var poly := Polygon2D.new()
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
		Vector2(c, c - r * 0.90),
		Vector2(c + r * 0.30, c - r * 0.10),
		Vector2(c, c + r * 0.45),
		Vector2(c - r * 0.35, c - r * 0.12),
	])
	facet.color = Color(0.88, 0.99, 1.0, 0.85)
	holder.add_child(facet)
	return holder


func _make_coin_icon(sz: float) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(sz, sz)
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var c := sz * 0.5
	var r := sz * 0.44
	var outer := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 12:
		var a := TAU * float(i) / 12.0
		pts.append(Vector2(c + cos(a) * r, c + sin(a) * r))
	outer.polygon = pts
	outer.color = Color("#e8b23c")
	holder.add_child(outer)
	var inner := Polygon2D.new()
	var ipts := PackedVector2Array()
	for i in 4:
		var a2 := TAU * float(i) / 4.0
		ipts.append(Vector2(c + cos(a2) * (r * 0.48), c + sin(a2) * (r * 0.48)))
	inner.polygon = ipts
	inner.color = Color("#fff0a8")
	holder.add_child(inner)
	return holder


func _make_wave_rtl(text: String, font_size: int, col: Color) -> RichTextLabel:
	var rtl := RichTextLabel.new()
	rtl.bbcode_enabled = true
	rtl.scroll_active = false
	rtl.fit_content = false
	rtl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rtl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rtl.offset_top = 11.0
	rtl.add_theme_font_override("normal_font", PIXEL_FONT)
	rtl.add_theme_font_size_override("normal_font_size", font_size)
	rtl.add_theme_color_override("default_color", col)
	rtl.add_theme_color_override("font_shadow_color", Color(0.08, 0.02, 0.02, 0.72))
	rtl.add_theme_constant_override("shadow_offset_y", 2)
	rtl.install_effect(WaveFloatEffect.new())
	rtl.text = "[center][juice_wave]%s[/juice_wave][/center]" % text
	return rtl


func _animate_panel_switch(panel: Control) -> void:
	if panel == null:
		return
	panel.pivot_offset = panel.size * 0.5
	panel.scale = Vector2.ONE * 0.965
	var tw := create_tween()
	tw.tween_property(panel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _animate_modal_open() -> void:
	if modal_card == null:
		return
	modal_card.pivot_offset = modal_card.size * 0.5
	modal_card.scale = Vector2.ONE * 0.86
	var tw := create_tween()
	tw.tween_property(modal_card, "scale", Vector2.ONE, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _pop_control(ctrl: Control) -> void:
	if ctrl == null:
		return
	ctrl.pivot_offset = ctrl.size * 0.5
	ctrl.scale = Vector2.ONE * 1.09
	var tw := create_tween()
	tw.tween_property(ctrl, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _spawn_float_text(text: String, pos: Vector2, col: Color) -> void:
	if fx_layer == null:
		return
	for ft in _floating_texts:
		var old_lbl: Label = ft.label
		if is_instance_valid(old_lbl) and old_lbl.position.distance_to(pos - Vector2(120.0, 0.0)) < 48.0:
			old_lbl.position.y -= 24.0
	var lbl := _make_label(text, 17, col, HORIZONTAL_ALIGNMENT_CENTER, true)
	lbl.position = pos - Vector2(120.0, 0.0)
	lbl.size = Vector2(240.0, 28.0)
	fx_layer.add_child(lbl)
	_floating_texts.append({"label": lbl, "time": 0.0, "duration": 1.05})


func _clear_floating_texts() -> void:
	for ft in _floating_texts:
		var lbl: Label = ft.label
		if is_instance_valid(lbl):
			lbl.queue_free()
	_floating_texts.clear()


func _show_toast(msg: String) -> void:
	if toast_lbl == null:
		return
	toast_lbl.text = msg
	toast_lbl.visible = true
	toast_timer = 3.0


func _clear_toast() -> void:
	toast_timer = 0.0
	if toast_lbl != null:
		toast_lbl.visible = false


func _owned_weapon_names() -> PackedStringArray:
	var arr := PackedStringArray()
	for wid in state.owned_weapons:
		arr.append(CATALOG.get_weapon_name(wid))
	return arr


func _make_juice_button(node_name: String, pos: Vector2, sz: Vector2, face: Color, base: Color, txt_col: Color, border := COL_BRASS_BORDER) -> ShopJuiceButton:
	var btn := JUICE_BTN.new()
	btn.name = node_name
	btn.position = pos
	btn.size = sz
	btn.depth_px = 4.0
	btn.corner_px = 4
	btn.hover_tilt_deg = 1.2
	btn.set_colors(face, base, txt_col, border)
	return btn


func _make_label(text: String, font_size: int, col: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER, shadow: bool = true) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", PIXEL_FONT)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	if shadow:
		l.add_theme_color_override("font_shadow_color", Color(0.05, 0.02, 0.03, 0.72))
		l.add_theme_constant_override("shadow_offset_x", 0)
		l.add_theme_constant_override("shadow_offset_y", 2)
	return l


func _make_pixel_box(bg: Color, border: Color, border_w: int, corner_px: int, with_shadow: bool = false) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(corner_px)
	s.corner_detail = 1
	s.anti_aliasing = false
	if border.a > 0.01 and border_w > 0:
		s.border_color = border
		s.set_border_width_all(border_w)
	if with_shadow:
		s.shadow_color = Color(0.02, 0.01, 0.02, 0.58)
		s.shadow_size = 5
		s.shadow_offset = Vector2(0, 4)
	return s


func _clear_children(parent: Node) -> void:
	for c in parent.get_children():
		parent.remove_child(c)
		c.queue_free()
