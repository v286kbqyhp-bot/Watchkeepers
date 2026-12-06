extends Control
## 营地入口。森林、地面、队伍与篝火按场景中的位置显示。
## MeadowGrass 的种植点使用地面原画坐标。DayCycle 同步营地光线和风。
## 营地镜头位于 z14，暗坡与背影从 z15 起绘制，导航位于 z30。

signal expedition_started(party_snapshot: Array)
signal returned_from_shop(balance_g: int)
signal returned_from_forge(balance_g: int, coins: int)

const Types = preload("res://art/ui/ui_type.gd")
const JuiceButton = preload("res://camp/camp_nav_button.gd")
const BattlePrepPanel = preload("res://camp/battle_prep_panel.gd")
const MenuSkin := preload("res://camp/camp_menu_skin.gd")
const BookPopup := preload("res://art/ui/book_popup.gd")
const ScreenFade := preload("res://art/ui/screen_fade.gd")
const InterfaceSettings := preload("res://battle/presentation/field_display_settings.gd")
const DayCycle := preload("res://camp/camp_day_cycle.gd")
const EXPEDITION_SCRIPT := preload("res://camp/expedition.gd")
const FORGE_STATE_SCRIPT := preload("res://forge/forge_state.gd")
const ECONOMY := preload("res://economy/prototype.tres")
const CrestArt := preload("res://art/crests/crest_art.gd")
const HoverDescriptions := preload("res://battle/presentation/hover_descriptions.gd")
const TAX_CROWN := preload("res://battle/art/settlement/tax-crown.png")
const SHOP_SCENE_PATH := "res://shop/shop_scene.tscn"
const FORGE_SCENE_PATH := "res://forge/forge_scene.tscn"
const BATTLE_SCENE_PATH := "res://battle/battle_scene.tscn"
const LevelData = preload("res://levels/level_data.gd")
const IslandCampaign = preload("res://camp/island_campaign.gd")
const Rewards = preload("res://levels/mission_rewards.gd")
const ShopStock := preload("res://shop/shop_stock.gd")

const DESIGN_SIZE := Vector2(1280.0, 720.0)
const BASE_WORLD_SIZE := Vector2(640.0, 360.0)
const DEPART_SIZE := Vector2(168, 64)
const DEPART_BOTTOM := 24.0
const DEPART_INK := Color("#2a2114")
const FACILITIES := [
	["BlacksmithButton", "锻造", "blacksmith"],
	["ShopButton", "商店", "shop"],
	["EquipmentButton", "战备", "squad"],
]

const PALETTE := preload("res://camp/camp_palette.gd")
const COL_CANVAS := PALETTE.CANVAS
const COL_SURFACE_COUNTER := Color(0.095, 0.125, 0.09, 0.97)
const COL_SURFACE_BAY := PALETTE.SURFACE_BAY
const COL_WALNUT_FACE := PALETTE.WALNUT_FACE
const COL_WALNUT_BASE := PALETTE.WALNUT_BASE
const COL_BRASS_BORDER := PALETTE.BRASS_BORDER
const COL_BRASS_SUBTLE := PALETTE.BRASS_SUBTLE
const COL_TEXT_PRIMARY := PALETTE.TEXT_PRIMARY
const COL_TEXT_SECONDARY := PALETTE.TEXT_SECONDARY
const COL_HERO_FACE := PALETTE.HERO_FACE
const COL_HERO_BASE := PALETTE.HERO_BASE
const COL_HERO_BORDER := PALETTE.HERO_BORDER
const COL_SHOP_FACE := Color("#2d698a")
const COL_SHOP_BORDER := Color("#82c3e0")
const COL_WARN_FACE := PALETTE.WARN_FACE
const COL_WARN_BORDER := PALETTE.WARN_BORDER

## 当前营地阶段（1 起算，用于按 EconomyConfig 计算税额与商店报价）
@export var camp_stage: int = 1
## 指定文件可单独审阅一关；留空时按首岛五次出征的顺序进入。
@export var expedition_level: LevelData
## 标题场景用普通纹章开始新战役，独立营地保留原有的试装配置。
@export var starting_elf_crest := "crest_sky_1"
var campaign := IslandCampaign.new()
var _departure_balance := 0
var _battle_receipt := {}
## 第二关战中加入的援军独立于营地已入队名单；正式结算后才入营。
var _reinforcement_party: Array = []
var unpaid_tax_g := 0
## 当前水晶粉尘余额（单位：g，试算初值）
@export var dust_balance_g: int = 24
## 当前升级硬币数量（单位：枚，用于铁匠铺强化试算）
@export var upgrade_coins: int = 2
## 运行时鼠标水平移动带动的柔和层间视差强度（默认 0 完全静止不动）
@export_range(0.0, 18.0, 0.5) var parallax_strength_px: float = 0.0


const WaveFloatEffect := preload("res://art/ui/float_text_effect.gd")
const CurrencyAmount := preload("res://art/currency/currency_amount.gd")


const UnitCatalog = preload("res://battle/units/unit_catalog.gd")
const CHARACTER_META := {
	"ranger_1": {"name": UnitCatalog.EIRVANNA_NAME, "short": UnitCatalog.EIRVANNA_NAME, "role": "法杖 · 远程", "template":"eirvanna"},
	"ranger_2": {"name": UnitCatalog.ELF_NAME, "short": UnitCatalog.ELF_NAME, "role": "近战 · 先锋", "template":"elf"},
	"ranger_3": {"name": UnitCatalog.DRUID_NAME, "short": UnitCatalog.DRUID_NAME, "role": "长弓 · 远程", "template":"druid"},
}

const WEAPON_NAMES := {
	"weapon_staff": "法杖",
	"weapon_bow": "长弓",
	"weapon_hammer": "战锤",
	"weapon_sword": "长剑",
}

var crest_names: Dictionary = {
	"crest_common_1": "普通纹章 #1",
	"crest_common_2": "普通纹章 #2",
}
## 纹章实例 ID 对应的累计经验与已获得的升级词条，赎回保留同一份记录。
var crest_progress: Dictionary = {}

var expedition: RefCounted
var forge_state: RefCounted
var character_ids: Array[String] = ["ranger_1", "ranger_2", "ranger_3"]
var recruited_character_ids: Array[String] = ["ranger_1"]
var owned_weapons: Array[String] = ["weapon_sword", "weapon_bow", "weapon_staff"]
var unlocked_blueprints: Array[String] = ["weapon_hammer"]
var owned_crests: Array[String] = ["crest_common_1"]
var weapon_levels: Dictionary = {
	"weapon_staff": 1,
	"weapon_bow": 1,
	"weapon_hammer": 1,
	"weapon_sword": 1,
}
var redeemable_crests: Array[Dictionary] = [
	{
		"id": "crest_common_2",
		"name": "普通纹章 #2（战损遗失）",
		"price_key": "common_crest",
	},
]
## 按实例保存已出售物品的原价和装备数据。
var redeemable_sales: Dictionary = {}
var shop_progress: Dictionary = {}
var camp_world: Node2D
var hero_sprites: Dictionary = {}
var parallax_groups: Array[Dictionary] = []
var parallax_cur := 0.0
var parallax_target := 0.0
var camp_anim_time := 0.0
@onready var day_cycle: DayCycle = $DayCycle

var nav_buttons: Array[JuiceButton] = []
var facility_backplate: TextureRect
var facility_illustration: TextureRect
var _previous_illustration: TextureRect
var _facility_hover := -1
var _facility_tween: Tween
var _illustration_tween: Tween
var _featured_facility := 0
var wallet: Control
var last_nav_focus: Control
var ui_stage: Control
var preferences_path := InterfaceSettings.DisplayOptions.DEFAULT_PATH
var camp_settings: InterfaceSettings
var camp_settings_button: Button
var font_bold: Font
var font_regular: Font

var dust_amount: CurrencyAmount
var coin_amount: CurrencyAmount
var tax_chip: HBoxContainer
var tax_icon: TextureRect
var tax_value: Label
var toast_label: Label
var toast_panel: Panel
var toast_timer := 0.0
var _toast_by_start := false

var battle_prep: BattlePrepPanel
var blacksmith_lbl: Label
var deploy_btn: Control
var deploy_big_rtl: RichTextLabel
var deploy_sub_lbl: Label

var modal_backdrop: BookPopup
var modal_host: CenterContainer
var current_modal_id := ""

var subscene_host: Control
var active_subscene: Node
var active_subscene_kind := ""
var hovered_hero_id := ""
signal tutorial_progress_changed
var tutorial_enabled := false
var tutorial_seen: Dictionary = {}
var tutorial_director: Node


func _ready() -> void:
	RenderingServer.set_default_clear_color(COL_CANVAS)
	clip_contents = true

	_init_fonts()
	_init_expedition_state()
	_bind_editable_world_nodes()
	_build_or_bind_ui_layer()
	if not resized.is_connected(_fit_viewport):
		resized.connect(_fit_viewport)
	_fit_viewport()
	_refresh_all()
	tutorial_director = preload("res://camp/tutorial_director.gd").new()
	tutorial_director.name = "TutorialDirector"
	tutorial_director.camp = self
	add_child(tutorial_director)


func _init_fonts() -> void:
	font_bold = preload("res://camp/art/fonts/ark-pixel-12px-proportional-zh_hans.ttf")
	font_regular = font_bold


func _init_expedition_state() -> void:
	if starting_elf_crest not in owned_crests:
		owned_crests.append(starting_elf_crest)
	crest_names[starting_elf_crest] = CrestArt.definition_for(starting_elf_crest).name
	expedition = EXPEDITION_SCRIPT.create(character_ids, owned_weapons, owned_crests)
	expedition.equip("ranger_1", "weapon", "weapon_staff")
	expedition.equip("ranger_1", "crest", "crest_common_1")
	expedition.equip("ranger_2", "crest", starting_elf_crest)
	forge_state = FORGE_STATE_SCRIPT.create_default(ECONOMY)
	forge_state.stage = camp_stage
	forge_state.dust_g = dust_balance_g
	forge_state.coins = upgrade_coins
	forge_state.setup_inventory(owned_weapons, unlocked_blueprints, ["rune_value", "rune_flame"])
	forge_state._set_slot_direct("weapon_sword", 0, "rune_sharp", false, 0)
	shop_progress = ShopStock.create(ShopStock.known_items(
		{"owned_crests":owned_crests, "redeemable_crests":redeemable_crests, "redeemable_sales":redeemable_sales},
		{"rune_inventory":forge_state.rune_inventory, "weapon_rune_slots":forge_state.weapon_rune_slots}), campaign.rng.state)


func _rebuild_expedition_preserving_loadouts() -> void:
	var prev := {}
	for cid in character_ids:
		prev[cid] = expedition.loadout(cid)
	expedition = EXPEDITION_SCRIPT.create(character_ids, owned_weapons, owned_crests)
	for cid in character_ids:
		var gear: Dictionary = prev.get(cid, {})
		if gear.get("weapon", null) != null:
			expedition.equip(cid, "weapon", gear.weapon)
		if gear.get("crest", null) != null:
			expedition.equip(cid, "crest", gear.crest)


func _bind_editable_world_nodes() -> void:
	# 只绑定 camp_scene.tscn 中已有的显式节点并记录作者在编辑器里摆放好的初始 X 基准，绝不覆盖作者修改！
	camp_world = get_node_or_null("CampWorld") as Node2D
	if camp_world == null:
		return

	parallax_groups.clear()
	for entry in [
		{"path": "00_FarHorizonBackdrop", "factor": 0.16},
		{"path": "00_BattleGroundBase", "factor": 0.72},
		{"path": "01_FarForestLayers", "factor": 0.34},
		{"path": "02_MidForestLayers", "factor": 0.56},
		{"path": "03_CampStage", "factor": 0.78},
		{"path": "03b_NearForestAndLight", "factor": 1.08},
		{"path": "04_ForegroundCliffBlur", "factor": 1.38},
	]:
		var n := camp_world.get_node_or_null(String(entry.path)) as Node2D
		if n != null:
			parallax_groups.append({
				"node": n,
				"base_x": n.position.x,
				"factor": float(entry.factor),
			})

	hero_sprites.clear()
	var stage_node := camp_world.get_node_or_null("03_CampStage")
	if stage_node != null:
		for cid in character_ids:
			var hn := stage_node.get_node_or_null("Hero_%s" % cid) as Node2D
			if hn != null:
				hero_sprites[cid] = hn


func _fit_viewport() -> void:
	var avail := size.max(Vector2.ONE)
	var grade := get_node_or_null("03c_CampLens/Grade") as ColorRect
	if is_instance_valid(camp_world):
		var cover_scale := maxf(avail.x / BASE_WORLD_SIZE.x, avail.y / BASE_WORLD_SIZE.y)
		camp_world.scale = Vector2.ONE * cover_scale
		camp_world.position = ((avail - BASE_WORLD_SIZE * cover_scale) * 0.5).floor()
		if grade != null:
			grade.size = avail
			var optics := grade.material as ShaderMaterial
			if optics != null:
				optics.set_shader_parameter("world_pixel_scale", camp_world.get_global_transform_with_canvas().get_scale().x)
				var world_height := BASE_WORLD_SIZE.y * cover_scale
				var top_y := -camp_world.position.y
				optics.set_shader_parameter("visible_world_y", Vector2(top_y, top_y + avail.y) / world_height)
				day_cycle.sync_light_projection()

	if is_instance_valid(ui_stage):
		ui_stage.size = avail
		ui_stage.position = Vector2.ZERO
		camp_settings_button.position = Vector2(avail.x - camp_settings_button.size.x - 24, 20)
		var extent := ui_stage.size
		var width_factor := minf(1.0, extent.x * 0.44 / MenuSkin.FRAME_SIZE.x)
		var menu_top := clampf(roundf((extent.y - MenuSkin.FRAME_SIZE.y) * 0.46), 76, maxf(76, extent.y - MenuSkin.FRAME_SIZE.y - 12))
		facility_backplate.position = Vector2(0, menu_top)
		facility_backplate.size = Vector2(roundf(MenuSkin.FRAME_SIZE.x * width_factor), MenuSkin.FRAME_SIZE.y)
		var illustration_size := Vector2(roundf(MenuSkin.VIEW_SIZE.x * width_factor), MenuSkin.VIEW_SIZE.y)
		facility_illustration.size = illustration_size
		_previous_illustration.size = illustration_size
		for i in FACILITIES.size():
			var tab_left := roundf(MenuSkin.TAB_ORIGIN.x * width_factor)
			var tab_top := menu_top + MenuSkin.TAB_ORIGIN.y + i * MenuSkin.TAB_STEP
			nav_buttons[i].position = Vector2(tab_left, tab_top)
			nav_buttons[i].size = Vector2(roundf(MenuSkin.TAB_SIZE.x * width_factor), MenuSkin.TAB_SIZE.y)
		deploy_btn.position = extent - DEPART_SIZE - Vector2(0, DEPART_BOTTOM)
		deploy_btn.size = DEPART_SIZE
		_layout_toast()
	if is_instance_valid(modal_host) and modal_host.visible:
		_layout_modal()


func _hover_facility(index: int, entered: bool) -> void:
	if not entered and index != _facility_hover:
		return
	_facility_hover = index if entered else -1
	_refresh_facility_selection()
	if _facility_tween:
		_facility_tween.kill()
	_facility_tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for i in FACILITIES.size():
		var button := nav_buttons[i]
		var art: Control = button.facility_art
		var chosen := i == _facility_hover
		var stretch := Vector2(1.19, 1.10) if chosen else Vector2.ONE
		var offset := Vector2.ZERO
		if chosen:
			# 内端靠住实景的铜边，文字和外端一起向右展开。
			offset = Vector2(2, -roundf(button.size.y * (stretch.y - 1.0) * 0.5))
		elif _facility_hover >= 0:
			offset.y = -9.0 if i < _facility_hover else 9.0
		_facility_tween.tween_property(art, "position", offset, 0.16)
		_facility_tween.tween_property(art, "scale", stretch, 0.16)
		_facility_tween.tween_property(button.facility_caption, "scale", Vector2.ONE / stretch, 0.16)


func _refresh_facility_selection() -> void:
	var index := _facility_hover
	if index < 0:
		var focused := get_viewport().gui_get_focus_owner() as JuiceButton
		index = maxi(0, focused.facility_index) if focused in nav_buttons else 0
	for i in FACILITIES.size():
		nav_buttons[i].select_facility(i == index)
	if index == _featured_facility:
		return
	_featured_facility = index
	if _illustration_tween:
		_illustration_tween.kill()
	if facility_illustration.modulate.a >= 0.5:
		_previous_illustration.texture = facility_illustration.texture
	facility_illustration.texture = MenuSkin.facility(index)
	facility_illustration.modulate.a = 0.0
	_illustration_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_illustration_tween.tween_property(facility_illustration, "modulate:a", 1.0, 0.14)


func _layout_modal() -> void:
	var panel := modal_host.get_node_or_null("Content") as Control
	if panel == null: return
	modal_host.offset_left = 0.0
	modal_host.offset_right = 0.0
	if current_modal_id == "squad":
		var book_size := Vector2(minf(900, size.x - 40), minf(400, size.y - 48))
		panel.custom_minimum_size = book_size
		battle_prep.fit(book_size)
		return
	panel.custom_minimum_size.x = minf(640, size.x - 48)
	var scroll := panel.get_node_or_null("Rows/Body") as ScrollContainer
	if scroll != null:
		var preferred_height := 360.0
		if current_modal_id == "blacksmith": preferred_height = 280.0
		scroll.custom_minimum_size.y = minf(preferred_height, size.y - 180)


func _build_or_bind_ui_layer() -> void:
	ui_stage = get_node_or_null("07_UILayer") as Control
	if ui_stage == null:
		ui_stage = Control.new()
		ui_stage.name = "07_UILayer"
		add_child(ui_stage)
	ui_stage.size = DESIGN_SIZE
	ui_stage.z_index = 30
	ui_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for old_c in ui_stage.get_children():
		old_c.queue_free()

	wallet = PanelContainer.new()
	wallet.name = "BalancePlaque"
	wallet.position = Vector2(24, 20)
	wallet.custom_minimum_size.y = 44
	wallet.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	wallet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wallet.add_theme_stylebox_override("panel", MenuSkin.plaque(12, 5))
	ui_stage.add_child(wallet)
	var money_row := HBoxContainer.new()
	money_row.add_theme_constant_override("separation", 10)
	money_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wallet.add_child(money_row)
	dust_amount = CurrencyAmount.new(&"dust", 28, 22, PALETTE.DUST_TEXT, 3)
	coin_amount = CurrencyAmount.new(&"coin", 28, 22, PALETTE.COIN_TEXT, 2)
	money_row.add_child(dust_amount)
	money_row.add_child(_make_vsep())
	money_row.add_child(coin_amount)
	money_row.add_child(_make_vsep())
	tax_chip = HBoxContainer.new()
	tax_chip.name = "NextTax"
	tax_chip.mouse_filter = Control.MOUSE_FILTER_PASS
	tax_chip.add_theme_constant_override("separation", 6)
	var tooltip_skin := Theme.new()
	tooltip_skin.set_stylebox("panel", "TooltipPanel", _make_surface_box(COL_SURFACE_BAY, COL_BRASS_SUBTLE, 1, 0, 12, 8, false))
	tooltip_skin.set_font("font", "TooltipLabel", font_regular)
	tooltip_skin.set_font_size("font_size", "TooltipLabel", Types.BODY)
	tooltip_skin.set_color("font_color", "TooltipLabel", COL_TEXT_PRIMARY)
	tax_chip.theme = tooltip_skin
	money_row.add_child(tax_chip)
	tax_icon = TextureRect.new()
	tax_icon.name = "TaxCrown"
	tax_icon.texture = TAX_CROWN
	tax_icon.custom_minimum_size = Vector2(28, 28)
	tax_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tax_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tax_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tax_chip.add_child(tax_icon)
	tax_value = _make_label("", Types.EMPHASIS, PALETTE.COIN_TEXT, true)
	tax_chip.add_child(tax_value)

	toast_panel = Panel.new()
	toast_panel.visible = false
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_panel.add_theme_stylebox_override("panel", _make_surface_box(COL_SURFACE_COUNTER, COL_BRASS_SUBTLE, 1, 0, 16, 10, false))
	ui_stage.add_child(toast_panel)
	toast_label = _make_label("", Types.EMPHASIS, COL_TEXT_PRIMARY)
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_panel.add_child(toast_label)
	toast_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	toast_label.offset_left = 16
	toast_label.offset_right = -16
	toast_label.offset_top = 10
	toast_label.offset_bottom = -10

	facility_backplate = TextureRect.new()
	facility_backplate.name = "FacilityFrame"
	facility_backplate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	facility_backplate.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	facility_backplate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	facility_backplate.texture = MenuSkin.frame()
	ui_stage.add_child(facility_backplate)
	_previous_illustration = _add_illustration("PreviousIllustration")
	facility_illustration = _add_illustration("FacilityIllustration")
	nav_buttons.clear()
	for index in FACILITIES.size():
		var spec: Array = FACILITIES[index]
		var btn := JuiceButton.new()
		btn.name = spec[0]
		btn.accessibility_name = spec[1]
		btn.facility_index = index
		btn.depth_px = 2
		btn.text_color = COL_TEXT_PRIMARY
		var caption := _make_label(spec[1], Types.HEADING, COL_TEXT_PRIMARY, true)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
		caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		caption.resized.connect(func(): caption.pivot_offset = caption.size * 0.5)
		btn.facility_caption = caption
		btn.get_content_root().add_child(caption)
		var destination: String = spec[2]
		btn.pressed.connect(func():
			last_nav_focus = btn
			if destination == "shop": open_shop()
			elif destination == "blacksmith": open_forge()
			else: open_modal(destination)
		)
		btn.mouse_entered.connect(_hover_facility.bind(index, true))
		btn.mouse_exited.connect(_hover_facility.bind(index, false))
		btn.focus_entered.connect(_refresh_facility_selection, CONNECT_DEFERRED)
		btn.focus_exited.connect(_refresh_facility_selection, CONNECT_DEFERRED)
		ui_stage.add_child(btn)
		nav_buttons.append(btn)

	deploy_btn = JuiceButton.new()
	deploy_btn.name = "DeployButton"
	deploy_btn.accessibility_name = "开始"
	deploy_btn.use_depart_skin = true
	deploy_btn.depth_px = 2
	deploy_btn.pressed.connect(attempt_depart)
	ui_stage.add_child(deploy_btn)
	deploy_big_rtl = RichTextLabel.new()
	deploy_big_rtl.bbcode_enabled = true
	deploy_big_rtl.scroll_active = false
	deploy_big_rtl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	deploy_big_rtl.position = Vector2(12, 8)
	deploy_big_rtl.size = Vector2(DEPART_SIZE.x - 12, 30)
	deploy_big_rtl.add_theme_font_override("normal_font", font_bold)
	deploy_big_rtl.add_theme_font_size_override("normal_font_size", Types.HEADING)
	deploy_big_rtl.add_theme_color_override("default_color", DEPART_INK)
	deploy_big_rtl.install_effect(WaveFloatEffect.new(2.2))
	deploy_btn.get_content_root().add_child(deploy_big_rtl)
	deploy_sub_lbl = _make_label("", Types.CAPTION, DEPART_INK)
	deploy_sub_lbl.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	deploy_sub_lbl.position = Vector2(12, 36)
	deploy_sub_lbl.size = Vector2(DEPART_SIZE.x - 12, 18)
	deploy_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	deploy_btn.get_content_root().add_child(deploy_sub_lbl)
	deploy_btn.focus_entered.connect(_refresh_facility_selection, CONNECT_DEFERRED)
	nav_buttons.append(deploy_btn)
	_refresh_facility_selection()

	modal_backdrop = get_node_or_null("ModalBackdrop") as BookPopup
	if modal_backdrop == null:
		modal_backdrop = BookPopup.new()
		modal_backdrop.name = "ModalBackdrop"
		add_child(modal_backdrop)
	modal_backdrop.z_index = 80
	modal_backdrop.dismiss_requested.connect(func():
		if current_modal_id != "squad": _close_modal()
	)
	modal_backdrop.visible = false

	modal_host = get_node_or_null("ModalHost") as CenterContainer
	if modal_host == null:
		modal_host = CenterContainer.new()
		modal_host.name = "ModalHost"
		add_child(modal_host)
	modal_host.z_index = 81
	modal_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_host.visible = false

	subscene_host = get_node_or_null("SubsceneHost") as Control
	if subscene_host == null:
		subscene_host = Control.new()
		subscene_host.name = "SubsceneHost"
		add_child(subscene_host)
	subscene_host.z_index = 60
	subscene_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	subscene_host.visible = false
	camp_settings_button = BookPopup.settings_entry("CampSettingsButton", _open_camp_settings)
	camp_settings_button.size = camp_settings_button.custom_minimum_size
	camp_settings_button.z_index = 84
	add_child(camp_settings_button)
	camp_settings = InterfaceSettings.new("CampSettings")
	camp_settings.navigation_provider = _settings_navigation
	camp_settings.mount(self)
	ui_stage.visibility_changed.connect(_sync_settings_entry)
	modal_host.visibility_changed.connect(_sync_settings_entry)
	_sync_settings_entry()


func _sync_settings_entry() -> void:
	camp_settings_button.visible = ui_stage.visible or modal_host.visible


func _open_camp_settings() -> void:
	camp_settings.open(preferences_path)


func _settings_navigation() -> Dictionary:
	return {"main_menu": _return_to_main_menu, "quit": _quit_game,
		"camp": _return_to_camp if not current_modal_id.is_empty() or is_instance_valid(active_subscene) else Callable()}


func _return_to_camp() -> void:
	if is_instance_valid(active_subscene): close_subscene()
	else: _close_modal()


func _quit_game() -> void:
	get_tree().quit()


func _return_to_main_menu() -> void:
	ScreenFade.change_scene(self, "res://title/title_screen.tscn")


func _add_illustration(node_name: String) -> TextureRect:
	var view := TextureRect.new()
	view.name = node_name
	view.texture = MenuSkin.facility(0)
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	facility_backplate.add_child(view)
	return view


func _make_vsep() -> ColorRect:
	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(1, 20)
	sep.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sep.color = Color(0.75, 0.58, 0.34, 0.45)
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return sep


func _is_overlay_open() -> bool:
	return camp_settings.visible or (is_instance_valid(modal_host) and modal_host.visible) or (is_instance_valid(subscene_host) and subscene_host.visible)


func _hero_at_screen(screen_pos: Vector2) -> String:
	if not is_instance_valid(camp_world):
		return ""
	for button in nav_buttons:
		if button._has_point(screen_pos - button.position):
			return ""
	for cid in hero_sprites.keys():
		var h: Node2D = hero_sprites[cid]
		if is_instance_valid(h) and h.is_visible_in_tree():
			var local_pt := h.to_local(screen_pos)
			if Rect2(Vector2(-18, -56), Vector2(36, 60)).has_point(local_pt):
				return String(cid)
	return ""


func _gui_input(event: InputEvent) -> void:
	if camp_world == null or _is_overlay_open():
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var cid := _hero_at_screen(event.position)
		if not cid.is_empty():
			open_modal("squad", cid)
			accept_event()


func _refresh_all() -> void:
	if tax_value == null:
		return
	dust_amount.set_amount(dust_balance_g)
	coin_amount.set_amount(upgrade_coins)
	var tax_name := "待补税款" if unpaid_tax_g > 0 else "下次税收"
	var destination: LevelData = _destination()
	var tax_due := unpaid_tax_g
	if tax_due == 0 and destination != null:
		tax_due = destination.tax_g()
	tax_value.text = "%d g" % tax_due if unpaid_tax_g > 0 or destination != null else "—"
	tax_chip.accessibility_name = "%s %s" % [tax_name, tax_value.text]
	tax_chip.tooltip_text = "%s\n预计利息 +%d g" % [tax_chip.accessibility_name, ECONOMY.interest_g(dust_balance_g)]

	if blacksmith_lbl != null:
		blacksmith_lbl.text = "铁匠锻造 (%d 枚)" % upgrade_coins

	_sync_hero_modulates()
	if is_instance_valid(battle_prep):
		battle_prep.refresh()
	_refresh_deploy_button()


func _sync_hero_modulates() -> void:
	for cid in hero_sprites.keys():
		var h: Node2D = hero_sprites[cid]
		if not is_instance_valid(h):
			continue
		h.visible = cid in recruited_character_ids
		if cid == hovered_hero_id:
			h.modulate = Color(1.14, 1.12, 1.04, 1.0)
		else:
			h.modulate = Color.WHITE


func recruited_party() -> Array[String]:
	var ids: Array[String] = []
	for cid in character_ids:
		if cid in recruited_character_ids:
			ids.append(cid)
	return ids

func recruit_character(template: String) -> bool:
	# 相遇事件调用；不按关卡数自动解锁，不虚构相遇剧情。
	for cid in character_ids:
		if CHARACTER_META[cid].template != template: continue
		if cid in recruited_character_ids: return false
		if expedition.loadout(cid).weapon == null:
			expedition.equip(cid, "weapon", _arrival_weapon(cid))
		recruited_character_ids.append(cid)
		_refresh_all()
		return true
	return false


func _refresh_deploy_button() -> void:
	if deploy_big_rtl == null or deploy_sub_lbl == null:
		return
	var destination: Resource = _destination()
	deploy_btn.set_disabled_state(destination == null and unpaid_tax_g == 0)
	deploy_btn.accessibility_name = "开始"
	deploy_btn.tooltip_text = ""
	if unpaid_tax_g > 0:
		deploy_btn.accessibility_name = "补缴税款"
		deploy_big_rtl.text = "[center]补缴税款[/center]"
		deploy_sub_lbl.text = "尚缺 %d g" % unpaid_tax_g
		return
	if destination == null:
		deploy_btn.accessibility_name = "出征结束"
		deploy_big_rtl.text = "[center]出征结束[/center]"
		deploy_sub_lbl.text = "首岛共 5 关"
		return
	var stage := LevelData.numbered_title(destination.level_number)
	deploy_btn.tooltip_text = stage + ("\n" + destination.mission.briefing() if destination.mission else "")
	var warning := _crest_warning(recruited_party())
	if warning.is_empty():
		deploy_big_rtl.text = "[center][juice_wave]开始[/juice_wave][/center]"
		deploy_sub_lbl.text = stage
		if _toast_by_start:
			toast_timer = 0.0
			toast_panel.hide()
			_toast_by_start = false
	else:
		deploy_big_rtl.text = "[center]开始[/center]"
		deploy_sub_lbl.text = "缺少纹章"
		deploy_btn.tooltip_text = warning
		if _toast_by_start and toast_panel.visible:
			deploy_btn.tooltip_text = ""
			toast_label.text = warning
			_layout_toast()


func _crest_warning(party: Array[String]) -> String:
	var missing := PackedStringArray()
	for cid in party:
		if expedition.loadout(cid).get("crest") == null:
			missing.append(CHARACTER_META[cid].name)
	if missing.is_empty():
		return ""
	return "%s缺少纹章，请去商店购买后装备。" % "、".join(missing)


func attempt_depart() -> Error:
	var destination: Resource = _destination()
	if not active_subscene_kind.is_empty(): return ERR_BUSY
	if unpaid_tax_g > 0:
		open_modal("settle_tax")
		return ERR_UNAVAILABLE
	if destination == null: return ERR_UNAVAILABLE
	var errors: PackedStringArray = destination.validation_errors(false)
	if not errors.is_empty():
		_show_toast("关卡无法出征：" + errors[0])
		return ERR_INVALID_DATA
	var party := recruited_party()
	var warning := _crest_warning(party)
	if not warning.is_empty():
		_show_toast(warning, true)
		return ERR_UNCONFIGURED
	var err: Error = expedition.depart(party)
	if err != OK:
		_show_toast("暂时无法开始。", true)
		return err
	var snap: Array = expedition.party_snapshot()
	_reinforcement_party = _unmet_reinforcements(destination)
	var profiles := build_party_combat_profiles(snap + _reinforcement_party)
	_departure_balance = dust_balance_g
	_battle_receipt.clear()
	expedition_started.emit(snap)
	_open_subscene(BATTLE_SCENE_PATH, "battle", profiles)
	return OK


func _unmet_reinforcements(destination: Resource) -> Array:
	var members := []
	var assigned := []
	for template in destination.party_reinforcements(2):
		var cid: String = "ranger_2" if template == "elf" else "ranger_3"
		if cid in recruited_character_ids: continue
		var gear: Dictionary = expedition.loadout(cid)
		var weapon: Variant = _arrival_weapon(cid, assigned)
		assigned.append(weapon)
		members.append({"id": cid, "weapon": weapon,
			"crest": gear.crest if gear.crest != null else "crest_common_druid"})
	return members


func _arrival_weapon(cid: String, assigned: Array = []) -> Variant:
	var equipped: Variant = expedition.loadout(cid).weapon
	if equipped != null: return equipped
	var preferred: String = UnitCatalog.defaults(CHARACTER_META[cid].template).weapon
	var available := owned_weapons.filter(func(weapon):
		return weapon not in assigned and character_ids.all(func(id): return expedition.loadout(id).weapon != weapon))
	if preferred in available: return preferred
	return available.front() if not available.is_empty() else null


func build_party_combat_profiles(snap: Array) -> Array[Dictionary]:
	var profiles: Array[Dictionary] = []
	for member in snap:
		var cid := String(member.get("id", ""))
		var weapon: Variant = member.get("weapon")
		var wid := String(weapon) if weapon != null else ""
		var crest_id := String(member.get("crest", ""))
		var w_prof: Dictionary = forge_state.compute_weapon_combat_profile(wid) if forge_state != null else {}
		var base_attack := 0 if wid.is_empty() else (2 if wid == "weapon_sword" else 1)
		profiles.append({
			"id": cid,
			"template": CHARACTER_META[cid].template,
			"name": CHARACTER_META[cid].name,
			"weapon": wid,
			"crest": crest_id,
			"starting_crest_experience": int(crest_progress.get(crest_id, {}).get("experience", 0)),
			"attack_power": int(w_prof.get("attack_power", base_attack)),
			"max_health": int(w_prof.get("hero_max_health", 3)),
			"movement_power": int(w_prof.get("hero_movement_power", 3)),
			"unit_type": "空中" if CrestArt.is_sky(crest_id) else "陆地",
			"forge_modifiers": w_prof,
		})
	return profiles


func open_shop() -> void:
	ScreenFade.begin(self)
	_close_modal()
	_open_subscene(SHOP_SCENE_PATH, "shop")


func open_forge(weapon_id := "") -> void:
	ScreenFade.begin(self)
	_close_modal()
	_open_subscene(FORGE_SCENE_PATH, "forge")
	if active_subscene_kind == "forge" and not weapon_id.is_empty():
		active_subscene.select_weapon(weapon_id)


func _sync_from_forge_state() -> void:
	if forge_state == null:
		return
	dust_balance_g = int(forge_state.dust_g)
	upgrade_coins = int(forge_state.coins)
	var weapons_changed := false
	for wid in forge_state.owned_weapons:
		if not owned_weapons.has(wid):
			owned_weapons.append(wid)
			weapons_changed = true
		weapon_levels[wid] = 1 + int(forge_state.total_upgraded_count(wid))
	if weapons_changed:
		_rebuild_expedition_preserving_loadouts()
	_refresh_all()


func _open_subscene(scene_path: String, kind: String, party_profiles: Array = []) -> void:
	ScreenFade.begin(self)
	close_subscene()
	var packed: PackedScene = load(scene_path)
	if packed == null:
		_show_toast("加载场景失败：%s" % scene_path)
		return
	var inst := packed.instantiate()
	if kind in ["shop", "forge"]:
		inst.set("preferences_path", preferences_path)
		var settings_menu: InterfaceSettings = inst.get("settings" if kind == "shop" else "settings_overlay")
		settings_menu.navigation_provider = _settings_navigation
	if kind == "battle":
		inst.set("level", _destination())
		inst.apply_party_loadout(party_profiles)
	elif kind == "shop":
		inst.set("shop_stage", camp_stage)
		inst.set("stock_snapshot", shop_progress.duplicate(true))
		inst.set("initial_balance_g", dust_balance_g)
		inst.set("show_redemption_entry", true)
		inst.bind_inventory(_inventory_sale_items, _sell_inventory_item, _inventory_redemption_items, _redeem_inventory_item)
	elif kind == "forge" and forge_state != null:
		forge_state.stage = camp_stage
		forge_state.next_level = _destination()
		forge_state.dust_g = dust_balance_g
		forge_state.coins = upgrade_coins
		for wid in owned_weapons:
			if not forge_state.owned_weapons.has(wid):
				forge_state.owned_weapons.append(wid)
				forge_state._ensure_weapon_initialized(wid)
		inst.call("bind_state", forge_state)
		var camp_grade := get_node("03c_CampLens/Grade") as ColorRect
		inst.call("bind_camp_lighting", camp_grade.material)
	subscene_host.add_child(inst)
	active_subscene = inst
	active_subscene_kind = kind
	subscene_host.visible = true
	ui_stage.visible = false
	get_node("CampWorld/04_ForegroundCliffBlur/MysteryShadowSlot").animation_paused = true
	if kind == "shop":
		inst.connect("item_purchased", _on_shop_item_purchased)
		inst.connect("return_to_camp_requested", close_subscene)
	elif kind == "forge":
		if inst.has_signal("state_changed"):
			inst.connect("state_changed", _sync_from_forge_state)
		if inst.has_signal("return_to_camp_requested"):
			inst.connect("return_to_camp_requested", close_subscene)
		return

	if kind == "battle":
		inst.battle_ui_created.connect(_bind_expedition_hud)
		_bind_expedition_hud(inst.get_node("AttackInteraction"))
		return

func _destination() -> Resource:
	return expedition_level if expedition_level != null else campaign.destination()

func _bind_expedition_hud(battle_ui: Control) -> void:
	battle_ui.expedition_receipt = _expedition_receipt.bind(battle_ui)
	battle_ui.before_result_guide = tutorial_director.before_battle_result.bind(battle_ui)
	battle_ui.turn_hud.preferences_path = preferences_path
	battle_ui.turn_hud.settings_overlay.navigation_provider = _settings_navigation
	battle_ui.add_return_button("ReturnToCampButton", "返回营地", close_subscene, true)

func _expedition_receipt(ui: Control) -> Dictionary:
	if _battle_receipt.is_empty():
		# 实例名册随存档保留，卖掉或战损的纹章也算曾经获得。
		_battle_receipt = campaign.receipt(ui, _departure_balance, crest_names.keys() + owned_crests)
		var names := PackedStringArray()
		for cid in _lost_party(ui):
			var crest: Variant = expedition.loadout(cid).get("crest")
			for member in _reinforcement_party:
				if member.id == cid: crest = member.crest
			if crest != null:
				names.append("%s的%s" % [CHARACTER_META[cid].short, crest_names.get(crest, crest)])
		_battle_receipt["lost_crests"] = names
	return _battle_receipt

func _lost_party(ui: Control) -> Array[String]:
	var lost: Array[String] = ui.combat.fallen_party.duplicate()
	if ui.goblin_phase.is_finished():
		for data: Dictionary in ui.roster.records.values():
			if data.kind == "player" and data.health <= 0 and data.has("party_id"): lost.append(data.party_id)
	return lost

func _return_expedition(battle: Control) -> void:
	var ui := battle.get_node("AttackInteraction")
	var lost := _lost_party(ui)
	var members: Array = expedition.party_snapshot() + _reinforcement_party
	expedition.return_to_camp()
	var met_companions := false
	if not _battle_receipt.is_empty() and expedition_level == null and campaign.index == 1:
		met_companions = not _reinforcement_party.is_empty()
		_meet_companions()
	if ui.goblin_phase.is_finished():
		_record_crest_experience(ui.combat, members)
	_reinforcement_party.clear()
	var losses := PackedStringArray()
	for cid in lost:
		var crest: Variant = expedition.loadout(cid).get("crest")
		if crest == null or crest not in owned_crests: continue
		var crest_name := String(crest_names.get(crest, crest))
		losses.append("%s的%s" % [CHARACTER_META[cid].short, crest_name])
		owned_crests.erase(crest)
		var price_key: String = CrestArt.definition_for(crest).price_key
		redeemable_crests.append({"id":crest, "name":crest_name, "owner":cid,
			"price_key":price_key, "price_g":ECONOMY.price_g(price_key, camp_stage)})
	if not losses.is_empty(): _rebuild_expedition_preserving_loadouts()
	var message := "已返回营地。"
	if not _battle_receipt.is_empty():
		var r := _battle_receipt
		ShopStock.finish_expedition(shop_progress, ShopStock.level_key(battle.level), r.rewards, r.outcome == &"victory")
		var balance: int = dust_balance_g + ECONOMY.net_crystals(r)
		unpaid_tax_g = maxi(0, -balance)
		dust_balance_g = maxi(0, balance)
		upgrade_coins += r.coins
		for id in r.runes: forge_state.add_inventory_rune(id)
		for id: String in r.rewards:
			var weapon := Rewards.blueprint_weapon(id)
			if not weapon.is_empty():
				forge_state.unlock_blueprint(weapon)
				if not unlocked_blueprints.has(weapon): unlocked_blueprints.append(weapon)
		var gained_crests := false
		for id: String in CrestArt.DEFINITIONS:
			for i in int(r.rewards.get(id, 0)):
				_add_crest("crest_bought" if id == Rewards.CREST else id, Rewards.title(id))
				gained_crests = true
		if gained_crests: _rebuild_expedition_preserving_loadouts()
		message = IslandCampaign.receipt_text(r)
		if unpaid_tax_g > 0: message += "\n税款尚缺 %d g，可出售物品补缴。" % unpaid_tax_g
		_battle_receipt = {}
		if met_companions:
			message += "\n精灵与德鲁伊已到营地。"
		if expedition_level == null and r.outcome == &"victory":
			campaign.index += 1
			if campaign.destination() != null: camp_stage = campaign.destination().level_number
			else: message += "\n首岛五关已结束。"
		forge_state.dust_g = dust_balance_g
		forge_state.coins = upgrade_coins
		forge_state.stage = camp_stage
	if not losses.is_empty(): message += "\n%s已交拾荒队，可在商店赎回。" % "、".join(losses)
	_show_toast(message)

func _record_crest_experience(combat: RefCounted, members: Array) -> void:
	for member: Dictionary in members:
		var gained: int = combat.crest_experience_earned(member.id, member.crest)
		if gained == 0:
			continue
		var progress: Dictionary = crest_progress.get(member.crest, {})
		progress["experience"] = int(progress.get("experience", 0)) + gained
		crest_progress[member.crest] = progress

func _meet_companions() -> void:
	recruit_character("elf")
	recruit_character("druid")
	var crest := "crest_common_druid"
	if crest_names.has(crest): return
	crest_names[crest] = "普通纹章"
	owned_crests.append(crest)
	_rebuild_expedition_preserving_loadouts()
	if expedition.loadout("ranger_3").crest == null: expedition.equip("ranger_3", "crest", crest)

func close_subscene() -> void:
	if is_instance_valid(active_subscene): ScreenFade.begin(self)
	var was_kind := active_subscene_kind
	var previous := active_subscene
	for c in subscene_host.get_children():
		c.queue_free()
	active_subscene = null
	active_subscene_kind = ""
	subscene_host.visible = false
	ui_stage.visible = true
	get_node("CampWorld/04_ForegroundCliffBlur/MysteryShadowSlot").animation_paused = false
	_close_modal()
	if was_kind == "battle" and not expedition.party_snapshot().is_empty():
		_return_expedition(previous)
	elif was_kind == "shop":
		returned_from_shop.emit(dust_balance_g)
	elif was_kind == "forge":
		_sync_from_forge_state()
		returned_from_forge.emit(dust_balance_g, upgrade_coins)
	_refresh_all()


func _on_shop_item_purchased(slot: int, item: Dictionary, cost_g: int) -> void:
	shop_progress.sold[slot] = true
	dust_balance_g = maxi(0, dust_balance_g - cost_g)
	var p_key := String(item.get("price_key", ""))
	if p_key in ["common_crest", "legendary_crest"]:
		_add_crest("crest_bought" if p_key == "common_crest" else item.id, item.name)
		_rebuild_expedition_preserving_loadouts()
	elif p_key == "rune" and forge_state != null:
		forge_state.add_inventory_rune(String(item.get("id", "")))
	forge_state.dust_g = dust_balance_g
	_refresh_all()


func _add_crest(id_prefix: String, item_name: String) -> void:
	var serial := owned_crests.size() + 1
	while crest_names.has("%s_%d" % [id_prefix, serial]): serial += 1
	var new_id := "%s_%d" % [id_prefix, serial]
	owned_crests.append(new_id)
	crest_names[new_id] = "%s #%d" % [item_name, serial]


func open_modal(kind: String, character_id := "") -> void:
	var titles := {"squad": "战备", "blacksmith": "锻造炉", "settle_tax": "补缴出征税"}
	if not titles.has(kind):
		return
	if kind in ["squad", "blacksmith"] and current_modal_id != kind: ScreenFade.begin(self)
	# Godot Control 输入按树顺序，不按 z_index；弹层必须在子场景之后接收命中。
	move_child(modal_backdrop, get_child_count() - 1)
	move_child(modal_host, get_child_count() - 1)
	move_child(camp_settings_button, get_child_count() - 1)
	if is_instance_valid(active_subscene):
		active_subscene.process_mode = Node.PROCESS_MODE_DISABLED
		var back := active_subscene.get_node_or_null("UIStage/ReturnToCampButton") as Control
		if back != null:
			back.focus_mode = Control.FOCUS_NONE
			back.set_process_input(false)
	current_modal_id = kind
	battle_prep = null
	for c in modal_host.get_children():
		modal_host.remove_child(c)
		c.queue_free()

	if kind == "squad":
		battle_prep = BattlePrepPanel.new()
		battle_prep.name = "Content"
		modal_host.add_child(battle_prep)
		battle_prep.setup(self, character_id)
		battle_prep.close_requested.connect(_close_modal)
		_show_modal_overlay(Color.BLACK)
		battle_prep.focus_character()
		return

	var panel := PanelContainer.new()
	panel.name = "Content"
	panel.custom_minimum_size = Vector2(640, 0)
	panel.add_theme_stylebox_override("panel", _make_surface_box(COL_SURFACE_COUNTER, COL_BRASS_BORDER, 2, 4, 24, 20, true))
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	modal_host.add_child(panel)

	var outer := VBoxContainer.new()
	outer.name = "Rows"
	outer.add_theme_constant_override("separation", 18)
	panel.add_child(outer)
	var scroll := ScrollContainer.new()
	scroll.name = "Body"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 16)
	scroll.add_child(vbox)

	var hdr := HBoxContainer.new()
	outer.add_child(hdr)
	outer.add_child(scroll)
	var title_lbl := _make_label(titles[kind], Types.HEADING, COL_TEXT_PRIMARY, true)
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title_lbl)
	var close_btn := Button.new()
	close_btn.name = "CloseModal"
	BookPopup.style_close(close_btn)
	close_btn.pressed.connect(_close_modal)
	hdr.add_child(close_btn)

	if kind == "blacksmith":
		var available := CurrencyAmount.new(&"coin", 16, 18, PALETTE.COIN_TEXT)
		available.alignment = BoxContainer.ALIGNMENT_BEGIN
		available.set_amount(upgrade_coins)
		vbox.add_child(available)

		for wid in owned_weapons:
			var row_panel := PanelContainer.new()
			row_panel.add_theme_stylebox_override("panel", _make_surface_box(COL_SURFACE_BAY, COL_BRASS_SUBTLE, 2, 4, 14, 10, false))
			vbox.add_child(row_panel)
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 12)
			row_panel.add_child(row)
			var lv: int = int(weapon_levels.get(wid, 1))
			var w_lbl := _make_label("%s   Lv.%d" % [WEAPON_NAMES.get(wid, wid), lv], Types.BODY, COL_TEXT_PRIMARY, true)
			w_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(w_lbl)

			var price := CurrencyAmount.new(&"coin", 16, 16, PALETTE.COIN_TEXT)
			price.set_amount(1)
			row.add_child(price)
			var up_btn := Button.new()
			up_btn.text = "强化"
			up_btn.disabled = upgrade_coins < 1
			_style_modal_button(up_btn, COL_HERO_FACE, COL_HERO_BORDER)
			up_btn.pressed.connect(func():
				if upgrade_coins < 1:
					return
				upgrade_coins -= 1
				weapon_levels[wid] = int(weapon_levels.get(wid, 1)) + 1
				_show_toast("%s 已强化至 Lv.%d。" % [WEAPON_NAMES.get(wid, wid), int(weapon_levels[wid])])
				_refresh_all()
				open_modal("blacksmith")
			)
			row.add_child(up_btn)

	elif kind == "settle_tax":
		_build_tax_sale(vbox)

	_show_modal_overlay(Color(0.05, 0.03, 0.04, 0.72))
	close_btn.grab_focus()


func _show_modal_overlay(tint: Color) -> void:
	modal_backdrop.color = tint
	modal_backdrop.visible = true
	modal_host.visible = true
	ui_stage.visible = false
	_layout_modal()


func _build_tax_sale(list: VBoxContainer) -> void:
	list.add_child(_make_label("本次税款尚缺 %d g。选择要出售的物品，超出税差的粉尘归入余额。" % unpaid_tax_g, Types.BODY, COL_TEXT_PRIMARY))
	for item in _inventory_sale_items():
		_add_tax_sale(list, item)
	if list.get_child_count() == 1:
		list.add_child(_make_label("物品已售尽，本次出征结束。", Types.BODY, COL_TEXT_PRIMARY))

func _inventory_sale_items() -> Array[Dictionary]:
	var items: Array[Dictionary] = []
	var rune_price: int = ECONOMY.price_g("rune", camp_stage)
	var rune_resale: int = ECONOMY.resale_g(rune_price)
	for rune: Dictionary in forge_state.rune_inventory:
		var definition := IslandCampaign.Forge.get_rune(rune.rune_id)
		items.append({"kind": "rune", "uid": rune.uid, "id": rune.rune_id,
			"name": definition.name + "符文", "desc": definition.base_desc,
			"rarity": "符文", "rarity_color": definition.accent_color,
			"price_g": rune_price, "value_g": rune_resale + int(rune.rune_id == "rune_value")})
	for id in owned_crests:
		var item := _crest_trade_offer(id, crest_names.get(id, ""))
		item["price_g"] = item.value_g
		item.value_g = ECONOMY.resale_g(item.price_g)
		items.append(item)
	for id in owned_weapons:
		var profile: Dictionary = forge_state.compute_weapon_combat_profile(id)
		var description := HoverDescriptions.weapon(id, profile)
		var runes := 0
		for rune in forge_state.get_slots(id):
			if rune != null: runes += 1
		items.append({"kind": "weapon", "uid": id, "id": id, "name": WEAPON_NAMES[id],
			"desc": description.body, "rarity": "武器", "rarity_color": COL_WALNUT_FACE,
			"price_g": forge_state.craft_price_g(id), "value_g": forge_state.weapon_resale_value_g(id), "socketed_runes": runes})
	var equipped := {}
	for cid in character_ids:
		var gear: Dictionary = expedition.loadout(cid)
		for id in [gear.weapon, gear.crest]:
			if id != null: equipped[id] = CHARACTER_META[cid].short
	for item in items:
		item.equipped_by = equipped.get(item.uid, "")
		item.tax_g = mini(unpaid_tax_g, item.value_g)
	return items


func _sell_inventory_item(item: Dictionary) -> int:
	# 确认时重算报价并按实例成交，防止重复点击或已变化的库存被售出。
	if not expedition.party_snapshot().is_empty() or not _inventory_sale_items().has(item):
		return -1
	var id: String = item.uid
	var offer := item.duplicate()
	offer.value_g = offer.price_g
	offer.erase("tax_g")
	offer.erase("equipped_by")
	var record := {"offer": offer}
	match item.kind:
		"rune":
			forge_state.rune_inventory.remove_at(forge_state.find_inventory_index(id))
		"crest":
			owned_crests.erase(id)
			_rebuild_expedition_preserving_loadouts()
		"weapon":
			record["slots"] = forge_state.weapon_rune_slots[id]
			record["upgrades"] = forge_state.weapon_upgrades[id]
			record["level"] = weapon_levels.get(id, 1)
			owned_weapons.erase(id)
			forge_state.owned_weapons.erase(id)
			forge_state.weapon_upgrades.erase(id)
			forge_state.weapon_rune_slots.erase(id)
			weapon_levels.erase(id)
			_rebuild_expedition_preserving_loadouts()
	redeemable_sales[id] = record
	unpaid_tax_g -= item.tax_g
	var gain: int = item.value_g - item.tax_g
	dust_balance_g += gain
	forge_state.dust_g = dust_balance_g
	_refresh_all()
	return gain


func _add_tax_sale(list: VBoxContainer, item: Dictionary) -> void:
	var button := Button.new()
	button.text = "出售%s　+%d g" % [item.name, item.value_g]
	_style_modal_button(button, COL_SHOP_FACE, COL_SHOP_BORDER)
	list.add_child(button)
	button.pressed.connect(func():
		if unpaid_tax_g <= 0 or _sell_inventory_item(item) < 0: return
		_close_modal()
		if unpaid_tax_g > 0: open_modal("settle_tax")
		else: _show_toast("本次出征税已缴清。")
	)

func _crest_trade_offer(id: String, display_name: String, original_price := -1) -> Dictionary:
	var definition := CrestArt.definition_for(id)
	var legendary: bool = definition.price_key == "legendary_crest"
	var price: int = original_price if original_price >= 0 else ECONOMY.price_g(definition.price_key, camp_stage)
	return {"kind": "crest", "uid": id, "id": id,
		"name": definition.name if display_name.is_empty() else display_name, "desc": definition.desc,
		"rarity": "传奇纹章" if legendary else "普通纹章",
		"rarity_color": Color("#9c6934") if legendary else Color("#56626a"), "value_g": price}


func _inventory_redemption_items() -> Array[Dictionary]:
	var items: Array[Dictionary] = []
	for entry in redeemable_crests:
		if entry.id in owned_crests: continue
		var price: int = entry.price_g if entry.has("price_g") else ECONOMY.price_g(entry.price_key, camp_stage)
		var offer := _crest_trade_offer(entry.id, crest_names.get(entry.id, entry.name), price)
		offer["lost"] = true
		items.append(offer)
	for record: Dictionary in redeemable_sales.values():
		var offer: Dictionary = record.offer
		if offer.kind == "weapon" and offer.uid in owned_weapons: continue
		items.append(offer)
	return items


func _redeem_inventory_item(item: Dictionary) -> bool:
	if not expedition.party_snapshot().is_empty() or not _inventory_redemption_items().has(item):
		return false
	if dust_balance_g < item.value_g: return false
	var id: String = item.uid
	match item.kind:
		"rune":
			forge_state.rune_inventory.append({"uid": id, "rune_id": item.id})
		"weapon":
			var record: Dictionary = redeemable_sales[id]
			owned_weapons.append(id)
			forge_state.owned_weapons.append(id)
			forge_state.weapon_upgrades[id] = record.upgrades
			forge_state.weapon_rune_slots[id] = record.slots
			weapon_levels[id] = record.level
			_rebuild_expedition_preserving_loadouts()
		"crest":
			owned_crests.append(id)
			_rebuild_expedition_preserving_loadouts()
			if item.get("lost", false):
				var index := redeemable_crests.find_custom(func(entry): return entry.id == id)
				var owner: String = redeemable_crests[index].get("owner", "")
				redeemable_crests.remove_at(index)
				var candidates: Array = [owner] if owner in character_ids else character_ids
				for cid in candidates:
					if expedition.loadout(cid).crest == null:
						expedition.equip(cid, "crest", id)
						break
	redeemable_sales.erase(id)
	dust_balance_g -= item.value_g
	forge_state.dust_g = dust_balance_g
	_refresh_all()
	return true


func redeem_crest(crest_id: String) -> bool:
	for item in _inventory_redemption_items():
		if item.kind == "crest" and item.uid == crest_id and _redeem_inventory_item(item):
			if is_instance_valid(active_subscene) and active_subscene_kind == "shop":
				active_subscene.set_balance_g(dust_balance_g)
			return true
	return false


func _close_modal() -> void:
	if current_modal_id in ["squad", "blacksmith"]: ScreenFade.begin(self)
	if is_instance_valid(active_subscene):
		active_subscene.process_mode = Node.PROCESS_MODE_INHERIT
		var back := active_subscene.get_node_or_null("UIStage/ReturnToCampButton") as Control
		if back != null: back.focus_mode = Control.FOCUS_ALL
	battle_prep = null
	current_modal_id = ""
	modal_backdrop.visible = false
	modal_host.visible = false
	ui_stage.visible = active_subscene_kind.is_empty()
	if is_instance_valid(last_nav_focus) and ui_stage.visible:
		last_nav_focus.grab_focus()
	for c in modal_host.get_children():
		modal_host.remove_child(c)
		c.queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"ui_cancel"): return
	if modal_host.is_visible_in_tree():
		if not is_instance_valid(battle_prep) or not battle_prep.cancel_change():
			_close_modal()
	elif ui_stage.is_visible_in_tree():
		_open_camp_settings()
	else:
		return
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0 and is_instance_valid(toast_panel):
			toast_panel.visible = false
			if _toast_by_start:
				_toast_by_start = false
				_refresh_deploy_button()

	camp_anim_time += delta
	if active_subscene == null:
		day_cycle.advance(delta)
	var phase_idx := 0
	for cid in character_ids:
		var sp := hero_sprites.get(cid, null) as Sprite2D
		if sp != null:
			var total_frames := sp.hframes * sp.vframes
			if total_frames >= 8:
				sp.frame = int(camp_anim_time * 3.6 + float(phase_idx) * 3.1) % mini(total_frames, 10)
		phase_idx += 1

	if camp_world != null:
		var fire_sp := camp_world.get_node_or_null("03_CampStage/Campfire/CampfireSprite") as Sprite2D
		if fire_sp != null and fire_sp.hframes >= 4:
			fire_sp.frame = int(camp_anim_time * 7.2) % fire_sp.hframes

	if camp_world == null or _is_overlay_open():
		mouse_default_cursor_shape = Control.CURSOR_ARROW
		return

	var mp := get_local_mouse_position()
	if parallax_strength_px > 0.001:
		var norm_x := clampf((mp.x / maxf(1.0, size.x) - 0.5) * 2.0, -1.0, 1.0)
		parallax_target = -norm_x * parallax_strength_px
		parallax_cur = lerpf(parallax_cur, parallax_target, clampf(delta * 5.5, 0.0, 1.0))
		for pg in parallax_groups:
			var n: Node2D = pg.node
			if is_instance_valid(n):
				n.position.x = roundf(float(pg.base_x) + parallax_cur * float(pg.factor))
		day_cycle.sync_light_projection()

	var hovered := _hero_at_screen(mp)
	if hovered != hovered_hero_id:
		hovered_hero_id = hovered
		_sync_hero_modulates()
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if not hovered.is_empty() else Control.CURSOR_ARROW


func _show_toast(msg: String, by_start := false) -> void:
	_toast_by_start = by_start
	if by_start:
		deploy_btn.tooltip_text = ""
	toast_label.text = msg
	toast_label.add_theme_font_size_override("font_size", Types.BODY if by_start else Types.EMPHASIS)
	_layout_toast()
	toast_panel.visible = true
	toast_timer = 3.2


func _layout_toast() -> void:
	var width := maxf(64, minf(370, ui_stage.size.x - 48) if _toast_by_start else ui_stage.size.x - 56)
	var font_size := toast_label.get_theme_font_size("font_size")
	var measured := font_regular.get_multiline_string_size(toast_label.text, HORIZONTAL_ALIGNMENT_CENTER, width - 32, font_size)
	toast_panel.size = Vector2(width, ceilf(maxf(measured.y, font_regular.get_height(font_size))) + 20)
	if _toast_by_start:
		toast_panel.position = Vector2(ui_stage.size.x - toast_panel.size.x - 24, deploy_btn.position.y - toast_panel.size.y - 10)
	else:
		toast_panel.position = Vector2(28, 88)


func _make_label(txt: String, font_size: int, col: Color, bold := false) -> Label:
	var lbl := Label.new()
	lbl.text = txt
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_override("font", font_bold if bold else font_regular)
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0.11, 0.14, 0.08, 0.88))
	lbl.add_theme_constant_override("outline_size", 0)
	lbl.add_theme_color_override("font_shadow_color", Color(0.06, 0.05, 0.04, 0.72))
	lbl.add_theme_constant_override("shadow_offset_x", 0)
	lbl.add_theme_constant_override("shadow_offset_y", 2)
	return lbl


func _make_surface_box(bg: Color, border: Color, border_w: int, corner: int, pad_x: int, pad_y: int, with_shadow: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(corner)
	sb.corner_detail = 1
	sb.anti_aliasing = false
	if with_shadow:
		sb.shadow_color = Color(0.02, 0.01, 0.03, 0.58)
		sb.shadow_size = 4
		sb.shadow_offset = Vector2(0, 3)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


func _style_modal_button(btn: Button, face: Color, border: Color) -> void:
	btn.add_theme_font_override("font", font_bold)
	btn.add_theme_font_size_override("font_size", Types.BODY)
	btn.add_theme_color_override("font_color", COL_TEXT_PRIMARY)
	btn.add_theme_color_override("font_hover_color", Color("#ffffff"))
	btn.add_theme_color_override("font_disabled_color", Color(0.65, 0.59, 0.54, 0.6))
	btn.add_theme_stylebox_override("normal", _make_surface_box(face, border, 2, 4, 14, 7, false))
	btn.add_theme_stylebox_override("hover", _make_surface_box(face.lightened(0.12), border.lightened(0.18), 2, 4, 14, 7, false))
	btn.add_theme_stylebox_override("pressed", _make_surface_box(face.darkened(0.15), border, 2, 4, 14, 7, false))
	btn.add_theme_stylebox_override("disabled", _make_surface_box(Color("#2d221c"), Color("#5c4b3e"), 2, 4, 14, 7, false))
