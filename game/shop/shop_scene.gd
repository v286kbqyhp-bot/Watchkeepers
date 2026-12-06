extends Control
## 正式商店界面场景（仅依赖 game/ 内已确认资源与经济配表）。
## 两排柜台陈列符文和纹章，出售与赎回共用上滑的物品栏。

signal item_purchased(slot: int, item: Dictionary, cost_g: int)
signal return_to_camp_requested
signal sell_mode_changed(is_selling: bool)

const Types = preload("res://art/ui/ui_type.gd")
const Field = preload("res://battle/presentation/field_skin.gd")
const BookPopup := preload("res://art/ui/book_popup.gd")
const DisplaySettings = preload("res://battle/presentation/field_display_settings.gd")
const ShopBackpack = preload("res://shop/shop_backpack.gd")
const BG_SCENE := preload("res://shop/background_review.tscn")
const CrestArt := preload("res://art/crests/crest_art.gd")
const CREST_HOVER := preload("res://art/crests/crest_hover_view.gd")
const CREST_COMMON_MAT := preload("res://art/crests/crest_common_glint.tres")
const RUNE_ALPHA_GLOW := preload("res://shop/rune_alpha_glow.gdshader")
const ECONOMY := preload("res://economy/prototype.tres")
const RewardItem := preload("res://art/ui/reward_item.gd")
const ItemTooltip := preload("res://art/ui/item_tooltip.gd")
const ShopStock := preload("res://shop/shop_stock.gd")

const DESIGN_SIZE := Vector2(1280.0, 720.0)
# 盒体中心来自 background_review 的两排四列。
const SLOT_CENTERS_X := [176.0, 418.0, 662.0, 904.0]
const GOODS_CENTER_Y := 486.0
const COUNTER_ROW_GAP := 134.0
const SLOT_COUNT := 8
const ACTION_BAR_Y := 548.0
const ACTION_SIZE := Vector2(104, 32)

class GoodsHover extends Control:
	var rear_offer: Control

	func _has_point(point: Vector2) -> bool:
		if is_instance_valid(rear_offer) and rear_offer.is_visible_in_tree():
			if rear_offer.get_global_rect().has_point(get_global_transform() * point): return false
		return Rect2(Vector2.ZERO, size).has_point(point)
enum Mode { BUY, SELL, REDEEM }

## 当前营地阶段（1 起算，用于按 prototype.tres 计算阶段售价）。
@export var shop_stage: int = 1
## 初始水晶粉尘余额（g，试算默认值，接入营地存档时由外部写入）。
@export var initial_balance_g: int = 24
## 3D 符文像素视口边长（像素，越小像素颗粒感越强）。
@export var rune_pixel_resolution: int = 52
## 3D 符文正交镜头视野尺寸（米，越小符文视觉体量越大）。
@export var rune_camera_size: float = 2.72
## 是否对背景货架与前景红绒盒施加亮度分级。
@export var enable_visual_hierarchy: bool = true
## 由营地库存宿主启用；独立商店无赎回库存时不显示空操作。
@export var show_redemption_entry: bool = false

const WaveFloatEffect := preload("res://art/ui/float_text_effect.gd")
const CurrencyAmount := preload("res://art/currency/currency_amount.gd")
const DescriptionTitle := preload("res://art/ui/description_title.gd")


var bg_review: Node2D
var ui_stage: Control
var balance_g := 24
var displayed_balance := 24.0
var balance_amount: CurrencyAmount
var balance_card: PanelContainer
var balance_pop := 0.0
var balance_flash := Color.TRANSPARENT
var _mode := Mode.BUY
var sell_mode: bool:
	get: return _mode == Mode.SELL
var redeem_mode: bool:
	get: return _mode == Mode.REDEEM

var offers: Array[Dictionary] = []
var stock_snapshot: Dictionary = {}
var sold_slots := {}
var slot_roots: Array[Control] = []
var slot_goods_hosts: Array[Control] = []
var slot_rune_nodes: Array[Node3D] = []
var slot_rune_viewports: Array[SubViewport] = []
var slot_rune_shadows: Array[Polygon2D] = []
var slot_rune_hovered: Array[bool] = []
var slot_rune_lift: Array[float] = []
var slot_price_btns: Array[ShopJuiceButton] = []
var slot_prices: Array[CurrencyAmount] = []

var mode_btn: ShopJuiceButton
var mode_big_rtl: RichTextLabel
var mode_small_lbl: Label
var redeem_btn := ShopJuiceButton.new()
var _redeem_label: Label
var settings_btn: Button
var preferences_path := DisplaySettings.DisplayOptions.DEFAULT_PATH
var settings := DisplaySettings.new("ShopSettings")
var tooltip_price := CurrencyAmount.new(&"dust", 16, 16, Color("#7ef0ff"))
var tooltip_card := ItemTooltip.new(tooltip_price)
var tooltip_name: DescriptionTitle:
	get: return tooltip_card.heading
var tooltip_desc: Label:
	get: return tooltip_card.body
var tooltip_visible_target: bool:
	get: return tooltip_card.showing
	set(value): tooltip_card.showing = value
var active_hover_slot := -1
var backpack := ShopBackpack.new()
var _selected_item: Dictionary = {}
var _sale_items := Callable()
var _submit_sale := Callable()
var _redemption_items := Callable()
var _submit_redemption := Callable()
var fx_layer: Control
var floating_texts: Array[Dictionary] = []


func _ready() -> void:
	balance_g = initial_balance_g
	displayed_balance = float(balance_g)

	ui_stage = Control.new()
	ui_stage.name = "UIStage"
	ui_stage.size = DESIGN_SIZE
	ui_stage.clip_contents = true
	ui_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_stage.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(ui_stage)

	bg_review = BG_SCENE.instantiate()
	ui_stage.add_child(bg_review)
	bg_review.set_process_unhandled_key_input(false)
	if enable_visual_hierarchy:
		_apply_shop_visual_hierarchy()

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
	backpack.size = DESIGN_SIZE
	ui_stage.add_child(backpack)
	backpack.item_selected.connect(_select_trade_item)
	backpack.sale_button.pressed.connect(_ask_trade_confirmation)
	backpack.trade_confirmed.connect(_confirm_trade)
	backpack.impact.connect(_shake_counter)
	settings.mount(self)

	resized.connect(_fit_ui)
	_fit_ui()


func _fit_ui() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var factor := minf(size.x / DESIGN_SIZE.x, size.y / DESIGN_SIZE.y)
	ui_stage.scale = Vector2.ONE * factor
	ui_stage.position = ((size - DESIGN_SIZE * factor) * 0.5).round()


func _apply_shop_visual_hierarchy() -> void:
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
			if key.begins_with("Box_"):
				if lower.contains("lid_pad") or lower.contains("floor_pad"):
					mat.set_shader_parameter("exposure", cur_exp * 0.68)
					mat.set_shader_parameter("albedo_tint", Vector3(0.76, 0.50, 0.58))
				elif lower.contains("hinge") or lower.contains("clasp") or lower.contains("trim"):
					mat.set_shader_parameter("exposure", cur_exp * 0.80)
			elif key.begins_with("Counter_"):
				mat.set_shader_parameter("exposure", cur_exp * 0.92)


func _init_offers() -> void:
	# 独立素材预览仍可展示全目录；正式营地传入持久化的本次货架。
	if stock_snapshot.is_empty(): stock_snapshot = ShopStock.create(ShopStock.all_ids(), RandomNumberGenerator.new().state)
	offers.clear()
	for id: String in stock_snapshot.offers:
		offers.append(RewardItem.details(id) if not id.is_empty() else {})
	sold_slots = stock_snapshot.sold.duplicate()



func bind_inventory(sale_items: Callable, sell: Callable, redemption_items: Callable, redeem: Callable) -> void:
	_sale_items = sale_items
	_submit_sale = sell
	_redemption_items = redemption_items
	_submit_redemption = redeem


func set_balance_g(new_balance: int) -> void:
	balance_g = maxi(0, new_balance)
	displayed_balance = float(balance_g)
	if balance_amount != null:
		balance_amount.set_amount(balance_g)
	_sync_all_buttons()
	if _mode != Mode.BUY:
		_clear_trade_selection()
		_refresh_backpack()


func _price_of(item: Dictionary) -> int:
	return ECONOMY.price_g(String(item.price_key), shop_stage)


func _make_label(text: String, font_size: int, color: Color, align := HORIZONTAL_ALIGNMENT_CENTER, shadow := true) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override(&"font", Field.FONT)
	l.add_theme_font_size_override(&"font_size", font_size)
	l.add_theme_color_override(&"font_color", color)
	if shadow:
		l.add_theme_color_override(&"font_shadow_color", Color(0.06, 0.03, 0.04, 0.65))
		l.add_theme_constant_override(&"shadow_offset_x", 0)
		l.add_theme_constant_override(&"shadow_offset_y", 2)
		l.add_theme_constant_override(&"shadow_outline_size", 0)
	return l


func _build_top_bar() -> void:
	var back := Button.new()
	back.name = "ReturnToCampButton"
	BookPopup.style_back(back, "返回营地")
	back.add_theme_font_size_override(&"font_size", Types.HEADING)
	back.position = Vector2(20, 14)
	back.size = BookPopup.BACK_SIZE
	back.pressed.connect(_leave_shop)
	ui_stage.add_child(back)
	back.visible = show_redemption_entry

	settings_btn = BookPopup.settings_entry("ShopSettingsButton", _open_settings)
	settings_btn.position = Vector2(1280 - 20 - settings_btn.custom_minimum_size.x, 14)
	settings_btn.size = settings_btn.custom_minimum_size
	ui_stage.add_child(settings_btn)

	balance_card = PanelContainer.new()
	balance_card.name = "CrystalWallet"
	balance_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	balance_card.add_theme_stylebox_override("panel", Field.paper(12, 5))
	ui_stage.add_child(balance_card)
	balance_amount = CurrencyAmount.new(&"dust", Field.CRYSTAL_ICON_SIZE, Types.EMPHASIS, Field.WHITE, 2)
	balance_amount.set_amount(balance_g)
	balance_card.add_child(balance_amount)
	balance_amount.minimum_size_changed.connect(_fit_balance_card)
	_fit_balance_card()


func _fit_balance_card() -> void:
	var width := maxf(82, balance_amount.get_combined_minimum_size().x + 24)
	balance_card.size = Vector2(width, settings_btn.size.y)
	balance_card.position = Vector2(settings_btn.position.x - width - 12, settings_btn.position.y)


func _build_right_controls() -> void:
	var shop_font := SystemFont.new()
	shop_font.font_names = PackedStringArray(["PingFang SC", "Hiragino Sans GB", "Microsoft YaHei", "Noto Sans CJK SC", "sans-serif"])
	shop_font.font_weight = 700
	shop_font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY

	mode_btn = ShopJuiceButton.new()
	mode_btn.name = "ShopMode"
	mode_btn.keyboard_focus = true
	mode_btn.position = Vector2(1106, 528 if show_redemption_entry else 584)
	mode_btn.size = Vector2(148, 102)
	mode_btn.depth_px = 5.0
	mode_btn.hover_tilt_deg = 1.8
	mode_btn.pressed.connect(_toggle_sell_mode)
	ui_stage.add_child(mode_btn)

	mode_big_rtl = RichTextLabel.new()
	mode_big_rtl.bbcode_enabled = true
	mode_big_rtl.scroll_active = false
	mode_big_rtl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mode_big_rtl.position = Vector2(10, 14)
	mode_big_rtl.size = Vector2(128, 48)
	mode_big_rtl.add_theme_font_override(&"normal_font", shop_font)
	mode_big_rtl.add_theme_font_size_override(&"normal_font_size", Types.HEADING)
	mode_big_rtl.add_theme_color_override(&"default_color", Color("#fff4e2"))
	mode_big_rtl.add_theme_color_override(&"font_shadow_color", Color(0.12, 0.03, 0.04, 0.72))
	mode_big_rtl.add_theme_constant_override(&"shadow_offset_y", 2)
	mode_big_rtl.install_effect(WaveFloatEffect.new())
	mode_btn.get_content_root().add_child(mode_big_rtl)

	mode_small_lbl = _make_label("", Types.BODY, Color(0.98, 0.89, 0.78, 0.72))
	mode_small_lbl.add_theme_font_override(&"font", shop_font)
	mode_small_lbl.position = Vector2(12, 66)
	mode_small_lbl.size = Vector2(124, 22)
	mode_btn.get_content_root().add_child(mode_small_lbl)

	redeem_btn.name = "RedemptionButton"
	redeem_btn.keyboard_focus = true
	redeem_btn.visible = show_redemption_entry
	redeem_btn.position = Vector2(1106, 644)
	redeem_btn.size = Vector2(148, 48)
	redeem_btn.set_colors(Color("#362620"), Color("#1e1411"), Color("#e8d9c0"), Color("#85633c"))
	redeem_btn.pressed.connect(_toggle_redemption_mode)
	ui_stage.add_child(redeem_btn)
	_redeem_label = _make_label("", Types.HEADING, Color("#e8d9c0"))
	_redeem_label.add_theme_font_override(&"font", shop_font)
	redeem_btn.get_content_root().add_child(_redeem_label)
	_redeem_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sync_mode_button()


func _slot_center(slot: int) -> Vector2:
	return Vector2(SLOT_CENTERS_X[slot % 4], GOODS_CENTER_Y + (slot >> 2) * COUNTER_ROW_GAP)


func _build_slots() -> void:
	slot_roots.resize(SLOT_COUNT)
	slot_goods_hosts.resize(SLOT_COUNT)
	slot_rune_nodes.resize(SLOT_COUNT)
	slot_rune_viewports.resize(SLOT_COUNT)
	slot_rune_shadows.resize(SLOT_COUNT)
	slot_rune_hovered.resize(SLOT_COUNT)
	slot_rune_lift.resize(SLOT_COUNT)
	slot_price_btns.resize(SLOT_COUNT)
	slot_prices.resize(SLOT_COUNT)

	for i in SLOT_COUNT:
		var center := _slot_center(i)
		var root_node := Control.new()
		root_node.name = "ShopSlot_%d" % i
		root_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ui_stage.add_child(root_node)
		slot_roots[i] = root_node

		var host := GoodsHover.new()
		host.name = "GoodsHost"
		host.position = center - Vector2(58, 58)
		host.size = Vector2(116, 116)
		host.pivot_offset = host.size * 0.5
		host.mouse_filter = Control.MOUSE_FILTER_PASS
		if i >= SLOT_CENTERS_X.size():
			host.rear_offer = slot_price_btns[i - SLOT_CENTERS_X.size()]
		host.mouse_entered.connect(_on_slot_hover.bind(i, true))
		host.mouse_exited.connect(_on_slot_hover.bind(i, false))
		root_node.add_child(host)
		slot_goods_hosts[i] = host

		var price_btn := ShopJuiceButton.new()
		price_btn.name = "BuyOffer"
		price_btn.position = center + Vector2(-ACTION_SIZE.x * 0.5, ACTION_BAR_Y - GOODS_CENTER_Y)
		price_btn.size = ACTION_SIZE
		price_btn.depth_px = 3.0
		price_btn.corner_px = 3
		price_btn.pressed.connect(buy_slot.bind(i))
		price_btn.fixed_bounds = true
		root_node.add_child(price_btn)
		slot_price_btns[i] = price_btn

		var price := CurrencyAmount.new(&"dust", 16, 17, Field.WHITE)
		price_btn.get_content_root().add_child(price)
		price.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		slot_prices[i] = price
		var sold := _make_label("已购", Types.BODY, Field.MUTED)
		sold.name = "Sold"
		price_btn.get_content_root().add_child(sold)
		sold.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

		_populate_slot_visual(i)
		_sync_slot_buttons(i)


func _populate_slot_visual(slot: int) -> void:
	var host := slot_goods_hosts[slot]
	for child in host.get_children():
		child.queue_free()
	slot_rune_nodes[slot] = null
	slot_rune_viewports[slot] = null
	slot_rune_shadows[slot] = null

	var item := offers[slot]
	if sold_slots.has(slot) or item.is_empty():
		return
	if item.has("scene"):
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

		var vp := SubViewport.new()
		vp.size = Vector2i(rune_pixel_resolution, rune_pixel_resolution)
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
		cam.size = rune_camera_size
		world.add_child(cam)
		cam.position = Vector3(0.0, 4.2, 3.0)
		cam.look_at(Vector3.ZERO)

		var rune: Node3D = (load(String(item.scene)) as PackedScene).instantiate()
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
		glow.shader = RUNE_ALPHA_GLOW
		rect.material = glow
		host.add_child(rect)
	else:
		var crest := CREST_HOVER.new()
		crest.position = Vector2(16, 14)
		crest.size = Vector2(84, 84)
		crest.idle_phase = slot * 1.4
		crest.crest_texture = CrestArt.texture_for(item.id)
		crest.crest_material = CREST_COMMON_MAT.duplicate()
		if crest.crest_texture != CrestArt.COMMON:
			crest.crest_material.set_shader_parameter("highlight_strength", 0.0)
		crest.mouse_entered.connect(_on_slot_hover.bind(slot, true))
		crest.mouse_exited.connect(_on_slot_hover.bind(slot, false))
		host.add_child(crest)



func _sync_slot_buttons(slot: int) -> void:
	var item := offers[slot]
	var button := slot_price_btns[slot]
	button.visible = not item.is_empty()
	if item.is_empty(): return
	var price := _price_of(item)
	var is_sold := sold_slots.has(slot)
	var quote := slot_prices[slot]
	quote.visible = not is_sold
	quote.set_amount(price)
	button.accessibility_name = "购买%s" % item.name
	button.get_content_root().get_node("Sold").visible = is_sold
	button.set_disabled_state(is_sold)
	var affordable := balance_g >= price
	button.set_colors(
		Color("#36251d") if affordable else Color("#3c2320"),
		Color("#1d130f") if affordable else Color("#221210"),
		Color("#f5e6c8") if affordable else Color("#e88c7e"),
		Color("#9e7949") if affordable else Color("#7d453d")
	)
	quote.set_ink(Color("#f5e6c8") if affordable else Color("#f0988a"))


func _sync_all_buttons() -> void:
	for i in SLOT_COUNT:
		_sync_slot_buttons(i)


func _sync_mode_button() -> void:
	var mode := "购买" if _mode == Mode.BUY else "出售"
	mode_big_rtl.text = "[center][juice_wave]%s[/juice_wave][/center]" % mode
	mode_big_rtl.position.y = 29 if redeem_mode else 14
	mode_small_lbl.visible = not redeem_mode
	mode_small_lbl.text = "切回购买" if sell_mode else "切至出售"
	mode_btn.accessibility_name = mode if redeem_mode else mode_small_lbl.text
	_redeem_label.text = BookPopup.BACK_SIGN if redeem_mode else "赎回"
	_redeem_label.add_theme_font_size_override("font_size", BookPopup.BACK_FONT_SIZE if redeem_mode else Types.HEADING)
	redeem_btn.accessibility_name = "返回购买" if redeem_mode else "赎回"
	redeem_btn.tooltip_text = "返回购买" if redeem_mode else ""
	if _mode == Mode.BUY:
		mode_btn.set_colors(Color("#8c2f2d"), Color("#4f1716"), Color("#fff4e3"), Color("#c98863"))
	else:
		mode_btn.set_colors(Color("#236b50"), Color("#133d2e"), Color("#f0fff7"), Color("#68c29c"))


func _build_tooltip() -> void:
	tooltip_price.alignment = BoxContainer.ALIGNMENT_END
	tooltip_card.position = Vector2(24, 266)
	ui_stage.add_child(tooltip_card)


func _on_slot_hover(slot: int, entered: bool) -> void:
	slot_rune_hovered[slot] = entered
	if _mode != Mode.BUY: return
	if entered:
		if sold_slots.has(slot) or offers[slot].is_empty(): return
		active_hover_slot = slot
		var center := _slot_center(slot)
		_show_tooltip(offers[slot], _price_of(offers[slot]), center - Vector2(0, 220))
	elif active_hover_slot == slot:
		active_hover_slot = -1
		tooltip_visible_target = false


func _show_tooltip(item: Dictionary, price: int, anchor: Vector2) -> void:
	tooltip_price.set_amount(price)
	tooltip_card.display_item(item)
	tooltip_card.position = Vector2(clampf(anchor.x - 180, 22, 898), anchor.y)


func buy_slot(slot: int) -> bool:
	if slot < 0 or slot >= offers.size() or sold_slots.has(slot) or _mode != Mode.BUY or settings.visible:
		return false
	var item := offers[slot]
	if item.is_empty(): return false
	var cost := _price_of(item)
	var center := _slot_center(slot)
	if balance_g < cost:
		slot_price_btns[slot].trigger_shake()
		_spawn_float_text("粉尘不足 (差 %d g)" % (cost - balance_g), center + Vector2(-72, 40), Color("#ff8a7a"))
		return false

	_change_balance(-cost, center + Vector2(-28, 44))
	sold_slots[slot] = true
	if active_hover_slot == slot:
		active_hover_slot = -1
		tooltip_visible_target = false

	var host := slot_goods_hosts[slot]
	var tw := create_tween().set_parallel(true)
	tw.tween_property(host, "position:y", host.position.y - 34.0, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(host, "scale", Vector2.ONE * 1.18, 0.14)
	tw.tween_property(host, "modulate:a", 0.0, 0.24)
	tw.chain().tween_callback(func() -> void:
		host.position.y = center.y - 58.0
		host.scale = Vector2.ONE
		host.modulate.a = 1.0
		_populate_slot_visual(slot)
	)
	_sync_all_buttons()
	item_purchased.emit(slot, item.duplicate(true), cost)
	preload("res://art/audio/game_sfx.gd").play(self, &"purchase")
	return true


func _toggle_sell_mode() -> void:
	_switch_mode(Mode.BUY if sell_mode else Mode.SELL)


func _toggle_redemption_mode() -> void:
	_switch_mode(Mode.BUY if redeem_mode else Mode.REDEEM)


func _switch_mode(next_mode: Mode) -> void:
	var was_selling := sell_mode
	_mode = next_mode
	_clear_trade_selection()
	active_hover_slot = -1
	tooltip_card.modulate.a = 0
	slot_rune_hovered.fill(false)
	var buying := _mode == Mode.BUY
	for slot in SLOT_COUNT:
		slot_roots[slot].visible = buying
		var viewport := slot_rune_viewports[slot]
		if viewport != null:
			viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if buying else SubViewport.UPDATE_DISABLED
	_sync_mode_button()
	if not buying:
		_refresh_backpack()
	backpack.set_open(not buying)
	if sell_mode != was_selling: sell_mode_changed.emit(sell_mode)


func _shake_counter(offset: Vector2) -> void:
	bg_review.content.position = (offset / bg_review.preview.scale).round()


func _refresh_backpack() -> void:
	var entries: Array[Dictionary] = []
	var source := _redemption_items if redeem_mode else _sale_items
	if source.is_valid():
		entries = source.call()
	backpack.show_items(entries, redeem_mode)


func _clear_trade_selection() -> void:
	_selected_item = {}
	tooltip_visible_target = false
	if backpack.confirmation.visible: backpack.close_confirmation()
	backpack.show_action(false)


func _select_trade_item(item: Dictionary, cell: Button) -> void:
	if _mode == Mode.BUY or backpack.confirmation.visible: return
	_selected_item = item
	var center := ui_stage.get_global_transform().affine_inverse() * cell.get_global_rect().get_center()
	_show_tooltip(item, item.value_g, Vector2(center.x, 238))
	backpack.show_action(true)
	cell.focus_next = cell.get_path_to(backpack.sale_button)


func _ask_trade_confirmation() -> void:
	if _mode != Mode.BUY and not _selected_item.is_empty():
		var shortfall := maxi(0, _selected_item.value_g - balance_g) if redeem_mode else 0
		backpack.ask_confirmation(_selected_item, redeem_mode, shortfall)


func _confirm_trade() -> void:
	if _mode == Mode.BUY or not backpack.confirmation.visible or backpack.confirm_button.disabled or _selected_item.is_empty(): return
	var origin := ui_stage.get_global_transform().affine_inverse() * backpack.sale_button.get_global_rect().get_center()
	var delta := 0
	var success := false
	if redeem_mode and _submit_redemption.is_valid():
		success = bool(_submit_redemption.call(_selected_item))
		delta = -int(_selected_item.value_g)
	elif sell_mode and _submit_sale.is_valid():
		delta = int(_submit_sale.call(_selected_item))
		success = delta >= 0
	_clear_trade_selection()
	_refresh_backpack()
	if not success:
		_spawn_float_text("物品已变更", origin, Field.BLUSH)
	elif delta != 0:
		_change_balance(delta, origin)
		_sync_all_buttons()
	if backpack.grid.get_child_count() > 0:
		backpack.grid.get_child(0).grab_focus()
	else:
		mode_btn.grab_focus()


func _change_balance(delta_g: int, spawn_pos: Vector2) -> void:
	balance_g += delta_g
	balance_pop = 1.0
	balance_flash = Color("#ffab8a") if delta_g < 0 else Color("#88ffc6")
	var txt := "%+d" % delta_g
	_spawn_float_text(txt, spawn_pos, balance_flash)
	_spawn_float_text(txt, balance_card.position + Vector2(balance_card.size.x * 0.5, balance_card.size.y + 4), balance_flash)


func _spawn_float_text(text: String, pos: Vector2, color: Color) -> void:
	var pill := PanelContainer.new()
	pill.position = pos
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.09, 0.06, 0.08, 0.88)
	st.border_color = color * Color(1.0, 1.0, 1.0, 0.65)
	st.set_border_width_all(1)
	st.set_corner_radius_all(3)
	st.corner_detail = 1
	st.anti_aliasing = false
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 3
	st.content_margin_bottom = 3
	pill.add_theme_stylebox_override(&"panel", st)
	var lbl := _make_label(text, Types.EMPHASIS, color, HORIZONTAL_ALIGNMENT_CENTER)
	pill.add_child(lbl)
	fx_layer.add_child(pill)
	floating_texts.append({
		"node": pill,
		"vel": Vector2(randf_range(-14.0, 14.0), -64.0),
		"age": 0.0,
		"life": 0.90,
	})


func _open_settings() -> void:
	tooltip_card.modulate.a = 0
	settings.open(preferences_path)


func _leave_shop() -> void:
	return_to_camp_requested.emit()
	if get_tree().current_scene == self:
		preload("res://art/ui/screen_fade.gd").change_scene(self, "res://title/title_screen.tscn")


func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event.is_action_pressed(&"ui_cancel"): return
	get_viewport().set_input_as_handled()
	if backpack.confirmation.is_visible_in_tree():
		backpack.close_confirmation()
	elif _mode != Mode.BUY:
		_switch_mode(Mode.BUY)
	else:
		_leave_shop()


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)

	if absf(displayed_balance - float(balance_g)) > 0.05:
		var speed := maxf(18.0, absf(float(balance_g) - displayed_balance) * 9.0)
		displayed_balance = move_toward(displayed_balance, float(balance_g), speed * dt)
		balance_amount.set_amount(roundi(displayed_balance))
	else:
		displayed_balance = float(balance_g)
		balance_amount.set_amount(balance_g)

	if balance_pop > 0.0:
		balance_pop = maxf(0.0, balance_pop - dt * 3.8)
		var pulse := 1.0 + sin(balance_pop * PI) * 0.16
		if not DisplayServer.accessibility_should_reduce_animation():
			balance_amount.set_digit_scale(pulse)
		balance_amount.set_ink(Field.WHITE.lerp(balance_flash, balance_pop))


	for i in SLOT_COUNT:
		var rune := slot_rune_nodes[i]
		if rune == null or _mode != Mode.BUY or sold_slots.has(i):
			continue
		var target := 1.0 if slot_rune_hovered[i] else 0.0
		slot_rune_lift[i] = lerpf(slot_rune_lift[i], target, 1.0 - exp(-18.0 * dt))
		var host := slot_goods_hosts[i]
		host.position.y = _slot_center(i).y - 58.0 - slot_rune_lift[i] * 8.0
		host.scale = Vector2.ONE * (1.0 + slot_rune_lift[i] * 0.10)
		var sh := slot_rune_shadows[i]
		if sh != null:
			sh.scale = Vector2.ONE * lerpf(1.0, 0.78, slot_rune_lift[i])
			sh.position.y = lerpf(90.0, 97.0, slot_rune_lift[i])
			sh.color.a = lerpf(0.54, 0.28, slot_rune_lift[i])
		rune.glyph_energy = lerpf(0.75, 1.55, slot_rune_lift[i])
		rune.edge_energy = lerpf(0.42, 0.72, slot_rune_lift[i])
		if slot_rune_lift[i] > 0.05:
			rune.stone.rotation.y += dt * 1.45 * slot_rune_lift[i]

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
