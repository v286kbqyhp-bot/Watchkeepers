extends Control
## 营地入口。森林、地面、队伍与篝火按场景中的位置显示。
## MeadowGrass 的种植点使用地面原画坐标。DayCycle 同步营地光线和风。
## 营地镜头位于 z14，暗坡与背影从 z15 起绘制，导航位于 z30。

signal expedition_started(party_snapshot: Array)
signal returned_from_shop(balance_g: int)
signal returned_from_forge(balance_g: int, coins: int)

const Types = preload("res://art/ui/ui_type.gd")
const JuiceButton = preload("res://camp/camp_nav_button.gd")
const DayCycle := preload("res://camp/camp_day_cycle.gd")
const EXPEDITION_SCRIPT := preload("res://camp/expedition.gd")
const FORGE_STATE_SCRIPT := preload("res://forge/forge_state.gd")
const ECONOMY := preload("res://economy/prototype.tres")
const CREST_COMMON_TEX := preload("res://art/crests/crest_common_color.png")
const CREST_COMMON_MAT := preload("res://art/crests/crest_common_glint.tres")
const CREST_EMPTY_TEX := preload("res://art/crests/template_disc_color.png")
const SHOP_SCENE_PATH := "res://shop/shop_scene.tscn"
const FORGE_SCENE_PATH := "res://forge/forge_scene.tscn"
const BATTLE_SCENE_PATH := "res://battle/battle_scene.tscn"
const LevelData = preload("res://levels/level_data.gd")
const IslandCampaign = preload("res://camp/island_campaign.gd")
const Rewards = preload("res://levels/mission_rewards.gd")

const DESIGN_SIZE := Vector2(1280.0, 720.0)
const BASE_WORLD_SIZE := Vector2(640.0, 360.0)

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
const COL_SHOP_BASE := Color("#193e52")
const COL_SHOP_BORDER := Color("#82c3e0")
const COL_WARN_FACE := PALETTE.WARN_FACE
const COL_WARN_BORDER := PALETTE.WARN_BORDER
const COL_READY_FACE := Color("#31593a")
const COL_READY_BORDER := Color("#84c992")

## 当前营地阶段（1 起算，用于按 EconomyConfig 计算税额与商店报价）
@export var camp_stage: int = 1
## 指定文件可单独审阅一关；留空时按首岛五次出征的顺序进入。
@export var expedition_level: LevelData
var campaign := IslandCampaign.new()
var _departure_balance := 0
var _battle_receipt := {}
var unpaid_tax_g := 0
## 当前水晶粉尘余额（单位：g，试算初值）
@export var dust_balance_g: int = 24
## 当前升级硬币数量（单位：枚，用于铁匠铺强化试算）
@export var upgrade_coins: int = 2
## 运行时鼠标水平移动带动的柔和层间视差强度（默认 0 完全静止不动）
@export_range(0.0, 18.0, 0.5) var parallax_strength_px: float = 0.0


const WaveFloatEffect := preload("res://art/ui/float_text_effect.gd")
const CurrencyAmount := preload("res://art/currency/currency_amount.gd")
const DescriptionTitle := preload("res://art/ui/description_title.gd")


const UnitCatalog = preload("res://battle/units/unit_catalog.gd")
const CHARACTER_META := {
	"ranger_1": {"name": UnitCatalog.EIRVANNA_NAME, "short": UnitCatalog.EIRVANNA_NAME, "role": "法杖 · 远程", "template":"eirvanna"},
	"ranger_2": {"name": "凯尔", "short": "凯尔", "role": "长弓 · 远程", "template":"elf"},
	"ranger_3": {"name": "布兰", "short": "布兰", "role": "近战 · 先锋", "template":"druid"},
}

const WEAPON_NAMES := {
	"weapon_staff": "根晶法杖",
	"weapon_bow": "长弓",
	"weapon_hammer": "战锤",
	"weapon_sword": "长剑",
}

var crest_names: Dictionary = {
	"crest_common_1": "普通纹章 #1",
	"crest_sky_1": "天空纹章",
	"crest_common_2": "普通纹章 #2",
}

var expedition: RefCounted
var forge_state: RefCounted
var character_ids: Array[String] = ["ranger_1", "ranger_2", "ranger_3"]
var recruited_character_ids: Array[String] = ["ranger_1"]
var owned_weapons: Array[String] = ["weapon_sword", "weapon_bow", "weapon_staff"]
var unlocked_blueprints: Array[String] = ["weapon_hammer"]
var owned_crests: Array[String] = ["crest_common_1", "crest_sky_1"]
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
		"desc": "上场战斗遗失的纹章，可按商店价 1.1 倍赎回并立刻装配。",
	},
]
var selected_for_depart: Dictionary = {
	"ranger_1": true,
	"ranger_2": false,
	"ranger_3": false,
}

var camp_world: Node2D
var hero_sprites: Dictionary = {}
var parallax_groups: Array[Dictionary] = []
var parallax_cur := 0.0
var parallax_target := 0.0
var camp_anim_time := 0.0
@onready var day_cycle: DayCycle = $DayCycle

var nav_buttons: Array[Control] = []
var nav_backdrop: Panel
var header: Control
var wallet: Control
var last_nav_focus: Control
var ui_stage: Control
var font_bold: Font
var font_regular: Font

var stage_label: Label
var dust_amount: CurrencyAmount
var coin_amount: CurrencyAmount
var tax_label: Label
var toast_label: Label
var toast_panel: PanelContainer
var toast_timer := 0.0

var bay_hosts: BoxContainer
var bay_widgets: Dictionary = {}
var scavenger_btn: Control
var scavenger_lbl: Label
var blacksmith_lbl: Label
var deploy_btn: Control
var deploy_big_rtl: RichTextLabel
var deploy_sub_lbl: Label

var modal_backdrop: ColorRect
var modal_host: CenterContainer
var current_modal_id := ""

var subscene_host: Control
var active_subscene: Node
var active_subscene_kind := ""
var hovered_hero_id := ""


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


func _init_fonts() -> void:
	font_bold = preload("res://camp/art/fonts/ark-pixel-12px-proportional-zh_hans.ttf")
	font_regular = font_bold


func _init_expedition_state() -> void:
	expedition = EXPEDITION_SCRIPT.create(character_ids, owned_weapons, owned_crests)
	expedition.equip("ranger_1", "weapon", "weapon_staff")
	expedition.equip("ranger_1", "crest", "crest_common_1")
	expedition.equip("ranger_2", "weapon", "weapon_bow")
	expedition.equip("ranger_2", "crest", "crest_sky_1")
	forge_state = FORGE_STATE_SCRIPT.create_default(ECONOMY)
	forge_state.stage = camp_stage
	forge_state.dust_g = dust_balance_g
	forge_state.coins = upgrade_coins
	forge_state.setup_inventory(owned_weapons, unlocked_blueprints, ["rune_value", "rune_flame"])
	forge_state._set_slot_direct("weapon_sword", 0, "rune_sharp", false, 0)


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
		var extent := ui_stage.size
		header.position = Vector2(28, 20)
		_place_wallet()
		nav_backdrop.position = Vector2(0, extent.y - 94)
		nav_backdrop.size = Vector2(extent.x, 94)
		var secondary_width := minf(164, (extent.x - 64 - 164 - 32 - 36) / 4.0)
		for i in 4:
			nav_buttons[i].position = Vector2(32 + i * (secondary_width + 12), extent.y - 76)
			nav_buttons[i].size = Vector2(secondary_width, 56)
		deploy_btn.position = Vector2(extent.x - 196, extent.y - 80)
		deploy_btn.size = Vector2(164, 64)
		toast_panel.position = Vector2(28, 88)
		toast_panel.size = Vector2(extent.x - 56, 0)
	if is_instance_valid(modal_host) and modal_host.visible:
		_layout_modal()


func _layout_modal() -> void:
	var panel := modal_host.get_node_or_null("Content") as PanelContainer
	if panel == null: return
	var wide := size.x >= 1040
	panel.custom_minimum_size.x = minf(960 if current_modal_id == "squad" and wide else 640, size.x - 48)
	var scroll := panel.get_node_or_null("Rows/Body") as ScrollContainer
	if scroll != null:
		var preferred_height := 360.0
		if current_modal_id == "squad": preferred_height = 160.0 if wide else 360.0
		elif current_modal_id == "scavenger": preferred_height = 160.0
		elif current_modal_id == "blacksmith": preferred_height = 280.0
		scroll.custom_minimum_size.y = minf(preferred_height, size.y - 180)
	if is_instance_valid(bay_hosts):
		bay_hosts.vertical = not wide


func _place_wallet() -> void:
	wallet.reset_size()
	wallet.position = Vector2(ui_stage.size.x - wallet.size.x - 28, 20)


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

	header = Control.new()
	header.name = "CampHeader"
	header.size = Vector2(360, 52)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_stage.add_child(header)
	var title := _make_label("守望营地", Types.HEADING, COL_TEXT_PRIMARY, true)
	title.position = Vector2(0, 0)
	header.add_child(title)
	stage_label = _make_label("", Types.EMPHASIS, COL_TEXT_SECONDARY)
	stage_label.position = Vector2(124, 4)
	header.add_child(stage_label)
	tax_label = _make_label("", Types.CAPTION, COL_TEXT_SECONDARY)
	tax_label.position = Vector2(0, 34)
	header.add_child(tax_label)

	wallet = PanelContainer.new()
	wallet.name = "BalancePlaque"
	wallet.custom_minimum_size.y = 52
	wallet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wallet.add_theme_stylebox_override("panel", _make_surface_box(Color(0.08, 0.11, 0.08, 0.90), COL_BRASS_SUBTLE, 1, 0, 16, 8, false))
	ui_stage.add_child(wallet)
	var money_row := HBoxContainer.new()
	money_row.add_theme_constant_override("separation", 10)
	money_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wallet.add_child(money_row)
	dust_amount = CurrencyAmount.new(&"dust", 32, 24, PALETTE.DUST_TEXT, 3)
	coin_amount = CurrencyAmount.new(&"coin", 32, 24, PALETTE.COIN_TEXT, 2)
	money_row.add_child(dust_amount)
	money_row.add_child(_make_vsep())
	money_row.add_child(coin_amount)
	wallet.minimum_size_changed.connect(_place_wallet)

	toast_panel = PanelContainer.new()
	toast_panel.visible = false
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_panel.add_theme_stylebox_override("panel", _make_surface_box(COL_SURFACE_COUNTER, COL_BRASS_SUBTLE, 1, 0, 16, 10, false))
	ui_stage.add_child(toast_panel)
	toast_label = _make_label("", Types.EMPHASIS, COL_TEXT_PRIMARY)
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_panel.add_child(toast_label)

	nav_backdrop = Panel.new()
	nav_backdrop.name = "CampNavigation"
	nav_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nav_backdrop.add_theme_stylebox_override("panel", _make_surface_box(Color(0.055, 0.075, 0.05, 0.90), Color.TRANSPARENT, 0, 0, 0, 0, false))
	ui_stage.add_child(nav_backdrop)
	nav_buttons.clear()
	for spec in [["EquipmentButton", "装备", "squad"], ["ShopButton", "商店", "shop"], ["BlacksmithButton", "锻造炉", "blacksmith"], ["CatalogButton", "图鉴", "catalog"]]:
		var btn := JuiceButton.new()
		btn.name = spec[0]
		btn.depth_px = 3
		btn.corner_px = 2
		btn.set_colors(COL_WALNUT_FACE, COL_WALNUT_BASE, COL_TEXT_PRIMARY, COL_BRASS_SUBTLE)
		var caption := _make_label(spec[1], Types.HEADING, COL_TEXT_PRIMARY, true)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		btn.get_content_root().add_child(caption)
		var destination: String = spec[2]
		btn.pressed.connect(func():
			last_nav_focus = btn
			if destination == "shop": open_shop()
			elif destination == "blacksmith": open_forge()
			else: open_modal(destination)
		)
		ui_stage.add_child(btn)
		nav_buttons.append(btn)

	deploy_btn = JuiceButton.new()
	deploy_btn.name = "DeployButton"
	deploy_btn.depth_px = 4
	deploy_btn.corner_px = 2
	deploy_btn.set_colors(COL_HERO_FACE, COL_HERO_BASE, COL_TEXT_PRIMARY, COL_HERO_BORDER)
	deploy_btn.pressed.connect(attempt_depart)
	ui_stage.add_child(deploy_btn)
	deploy_big_rtl = RichTextLabel.new()
	deploy_big_rtl.bbcode_enabled = true
	deploy_big_rtl.scroll_active = false
	deploy_big_rtl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	deploy_big_rtl.position = Vector2(0, 6)
	deploy_big_rtl.size = Vector2(164, 32)
	deploy_big_rtl.add_theme_font_override("normal_font", font_bold)
	deploy_big_rtl.add_theme_font_size_override("normal_font_size", Types.HEADING)
	deploy_big_rtl.add_theme_color_override("default_color", COL_TEXT_PRIMARY)
	deploy_big_rtl.install_effect(WaveFloatEffect.new(2.2))
	deploy_btn.get_content_root().add_child(deploy_big_rtl)
	deploy_sub_lbl = _make_label("", Types.CAPTION, COL_TEXT_PRIMARY)
	deploy_sub_lbl.position = Vector2(0, 37)
	deploy_sub_lbl.size = Vector2(164, 18)
	deploy_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	deploy_btn.get_content_root().add_child(deploy_sub_lbl)
	nav_buttons.append(deploy_btn)

	modal_backdrop = get_node_or_null("ModalBackdrop") as ColorRect
	if modal_backdrop == null:
		modal_backdrop = ColorRect.new()
		modal_backdrop.name = "ModalBackdrop"
		add_child(modal_backdrop)
	modal_backdrop.z_index = 80
	modal_backdrop.color = Color(0.05, 0.03, 0.04, 0.72)
	modal_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_backdrop.visible = false

	modal_host = get_node_or_null("ModalHost") as CenterContainer
	if modal_host == null:
		modal_host = CenterContainer.new()
		modal_host.name = "ModalHost"
		add_child(modal_host)
	modal_host.z_index = 81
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


func _make_vsep() -> ColorRect:
	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(1, 20)
	sep.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sep.color = Color(0.75, 0.58, 0.34, 0.45)
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return sep


func _build_guardian_bays_once() -> void:
	bay_widgets.clear()
	for cid in character_ids:
		var meta: Dictionary = CHARACTER_META[cid]
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 6)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bay_hosts.add_child(col)

		var upper := HBoxContainer.new()
		upper.alignment = BoxContainer.ALIGNMENT_CENTER
		upper.add_theme_constant_override("separation", 10)
		upper.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(upper)

		var medal_holder := Control.new()
		medal_holder.custom_minimum_size = Vector2(52.0, 52.0)
		medal_holder.mouse_filter = Control.MOUSE_FILTER_STOP
		medal_holder.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		medal_holder.tooltip_text = "点击轮换空闲纹章"
		medal_holder.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
				_cycle_slot(cid, "crest")
				medal_holder.accept_event()
		)
		upper.add_child(medal_holder)

		var sh := Polygon2D.new()
		var sh_pts := PackedVector2Array()
		for k in range(16):
			var a := TAU * float(k) / 16.0
			sh_pts.append(Vector2(26.0 + cos(a) * 19.0, 47.0 + sin(a) * 5.0))
		sh.polygon = sh_pts
		sh.color = Color(0.04, 0.08, 0.04, 0.48)
		medal_holder.add_child(sh)

		var crest_tr := TextureRect.new()
		crest_tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		crest_tr.offset_bottom = -4
		crest_tr.texture = CREST_EMPTY_TEX
		crest_tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		crest_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		crest_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		crest_tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		medal_holder.add_child(crest_tr)

		var info_col := VBoxContainer.new()
		info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_col.alignment = BoxContainer.ALIGNMENT_CENTER
		info_col.add_theme_constant_override("separation", 3)
		info_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		upper.add_child(info_col)

		var name_row := HBoxContainer.new()
		name_row.add_theme_constant_override("separation", 8)
		name_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info_col.add_child(name_row)

		var name_lbl := _make_label(String(meta.name), Types.BODY, COL_TEXT_PRIMARY, true)
		name_row.add_child(name_lbl)

		var sel_btn := JuiceButton.new()
		sel_btn.custom_minimum_size = Vector2(68.0, 24.0)
		sel_btn.size = Vector2(68.0, 24.0)
		sel_btn.depth_px = 2.0
		sel_btn.corner_px = 3
		var sel_lbl := _make_label("就绪", Types.CAPTION, COL_TEXT_PRIMARY, false)
		sel_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sel_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		sel_btn.get_content_root().add_child(sel_lbl)
		sel_btn.pressed.connect(func():
			selected_for_depart[cid] = not bool(selected_for_depart.get(cid, true))
			_refresh_all()
		)
		name_row.add_child(sel_btn)

		info_col.add_child(_make_label(String(meta.role), Types.CAPTION, COL_TEXT_SECONDARY, false))

		var bar := HBoxContainer.new()
		bar.add_theme_constant_override("separation", 6)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(bar)

		var w_btn := JuiceButton.new()
		w_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		w_btn.custom_minimum_size = Vector2(126.0, 32.0)
		w_btn.size = Vector2(126.0, 32.0)
		w_btn.depth_px = 3.0
		w_btn.corner_px = 3
		var w_lbl := _make_label("", Types.CAPTION, COL_TEXT_PRIMARY, false)
		w_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		w_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		w_btn.get_content_root().add_child(w_lbl)
		w_btn.pressed.connect(func(): _cycle_slot(cid, "weapon"))
		bar.add_child(w_btn)

		var c_btn := JuiceButton.new()
		c_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c_btn.custom_minimum_size = Vector2(126.0, 32.0)
		c_btn.size = Vector2(126.0, 32.0)
		c_btn.depth_px = 3.0
		c_btn.corner_px = 3
		var c_lbl := _make_label("", Types.CAPTION, COL_TEXT_PRIMARY, false)
		c_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		c_btn.get_content_root().add_child(c_lbl)
		c_btn.pressed.connect(func(): _cycle_slot(cid, "crest"))
		bar.add_child(c_btn)

		bay_widgets[cid] = {
			"container": col,
			"crest_tr": crest_tr,
			"name_lbl": name_lbl,
			"sel_btn": sel_btn,
			"sel_lbl": sel_lbl,
			"w_btn": w_btn,
			"w_lbl": w_lbl,
			"c_btn": c_btn,
			"c_lbl": c_lbl,
		}


func _rebuild_guardian_bays() -> void:
	for cid in character_ids:
		if not bay_widgets.has(cid) or not is_instance_valid(bay_widgets[cid].crest_tr):
			continue
		var w: Dictionary = bay_widgets[cid]
		w.container.visible = cid in recruited_character_ids
		var gear: Dictionary = expedition.loadout(cid)
		var cur_w: Variant = gear.get("weapon", null)
		var cur_c: Variant = gear.get("crest", null)
		var selected := bool(selected_for_depart.get(cid, true))
		var ready := (cur_w != null) and (cur_c != null)
		var c_missing := (cur_c == null and selected)

		var crest_tr: TextureRect = w.crest_tr
		crest_tr.texture = CREST_COMMON_TEX if cur_c != null else CREST_EMPTY_TEX
		if cur_c != null:
			crest_tr.material = CREST_COMMON_MAT
			crest_tr.modulate = Color(0.84, 0.94, 1.08, 1.0) if String(cur_c) == "crest_sky_1" else Color.WHITE
		else:
			crest_tr.material = null
			crest_tr.modulate = Color(0.76, 0.48, 0.42, 0.62) if selected else Color(0.45, 0.42, 0.38, 0.40)

		var name_lbl: Label = w.name_lbl
		name_lbl.add_theme_color_override("font_color", COL_TEXT_PRIMARY if selected else Color(0.76, 0.72, 0.64, 0.72))

		var sel_btn: ShopJuiceButton = w.sel_btn
		var sel_lbl: Label = w.sel_lbl
		if selected:
			sel_btn.set_colors(COL_READY_FACE if ready else COL_WARN_FACE, Color("#141b15"), COL_TEXT_PRIMARY, COL_READY_BORDER if ready else COL_WARN_BORDER)
			sel_lbl.text = "就绪" if ready else "缺章"
			sel_lbl.add_theme_color_override("font_color", COL_TEXT_PRIMARY)
		else:
			sel_btn.set_colors(Color("#2b231d"), Color("#17120e"), COL_TEXT_SECONDARY, Color("#6b5946"))
			sel_lbl.text = "休整"
			sel_lbl.add_theme_color_override("font_color", COL_TEXT_SECONDARY)

		var w_btn: ShopJuiceButton = w.w_btn
		var w_lbl: Label = w.w_lbl
		if cur_w != null:
			if forge_state != null:
				var w_prof: Dictionary = forge_state.compute_weapon_combat_profile(String(cur_w))
				var badges: Array = w_prof.get("rune_badges", [])
				var b_str := (" [" + "/".join(PackedStringArray(badges)) + "]") if not badges.is_empty() else ""
				w_lbl.text = "%s · 攻%d 命%d%s" % [
					WEAPON_NAMES.get(cur_w, cur_w),
					int(w_prof.get("attack_power", 1)),
					int(w_prof.get("hero_max_health", 3)),
					b_str,
				]
			else:
				w_lbl.text = "%s Lv.%d" % [WEAPON_NAMES.get(cur_w, cur_w), int(weapon_levels.get(cur_w, 1))]
		else:
			w_lbl.text = "选配武器"
		w_btn.set_colors(COL_WALNUT_FACE if cur_w != null else COL_WARN_FACE, COL_WALNUT_BASE, COL_TEXT_PRIMARY, COL_BRASS_BORDER if cur_w != null else COL_WARN_BORDER)

		var c_btn: ShopJuiceButton = w.c_btn
		var c_lbl: Label = w.c_lbl
		c_lbl.text = String(crest_names.get(cur_c, cur_c)) if cur_c != null else "嵌入纹章"
		c_lbl.add_theme_color_override("font_color", Color("#ffd6cc") if c_missing else COL_TEXT_PRIMARY)
		c_btn.set_colors(COL_WARN_FACE if c_missing else COL_WALNUT_FACE, COL_WALNUT_BASE, COL_TEXT_PRIMARY, COL_WARN_BORDER if c_missing else COL_BRASS_BORDER)


func _is_overlay_open() -> bool:
	return (is_instance_valid(modal_host) and modal_host.visible) or (is_instance_valid(subscene_host) and subscene_host.visible)


func _hero_at_screen(screen_pos: Vector2) -> String:
	if not is_instance_valid(camp_world):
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
		if event.position.y < 565.0 * (ui_stage.scale.y if is_instance_valid(ui_stage) else 1.0):
			var cid := _hero_at_screen(event.position)
			if not cid.is_empty():
				open_modal("squad")
				accept_event()


func _refresh_all() -> void:
	if stage_label == null:
		return
	var destination: Resource = _destination()
	stage_label.text = LevelData.numbered_title(destination.level_number) if destination else "首岛五关已结束"
	stage_label.tooltip_text = destination.mission.briefing() if destination and destination.mission else ""
	dust_amount.set_amount(dust_balance_g)
	coin_amount.set_amount(upgrade_coins)
	var tax_g: int = ECONOMY.tax_g(camp_stage)
	var interest_g: int = ECONOMY.interest_g(dust_balance_g)
	tax_label.text = "下次税额 %d g  ·  预计利息 +%d g" % [tax_g, interest_g]
	if unpaid_tax_g > 0: tax_label.text = "本次税款尚缺 %d g" % unpaid_tax_g

	if blacksmith_lbl != null:
		blacksmith_lbl.text = "铁匠锻造 (%d 枚)" % upgrade_coins
	if scavenger_lbl != null:
		scavenger_lbl.text = "拾荒赎回 (无)" if redeemable_crests.is_empty() else ("拾荒赎回 (%d 枚)" % redeemable_crests.size())

	_sync_hero_modulates()
	_rebuild_guardian_bays()
	_refresh_deploy_button()


func _sync_hero_modulates() -> void:
	for cid in hero_sprites.keys():
		var h: Node2D = hero_sprites[cid]
		if not is_instance_valid(h):
			continue
		h.visible = cid in recruited_character_ids
		var sel := bool(selected_for_depart.get(cid, true))
		if cid == hovered_hero_id:
			h.modulate = Color(1.14, 1.12, 1.04, 1.0)
		elif sel:
			h.modulate = Color.WHITE
		else:
			h.modulate = Color(0.68, 0.74, 0.68, 0.72)


func _selected_depart_ids() -> Array[String]:
	var ids: Array[String] = []
	for cid in character_ids:
		if cid in recruited_character_ids and bool(selected_for_depart.get(cid, false)):
			ids.append(cid)
	return ids

func recruit_character(template: String) -> bool:
	# 相遇事件调用；不按关卡数自动解锁，不虚构相遇剧情。
	for cid in character_ids:
		if CHARACTER_META[cid].template != template: continue
		if cid in recruited_character_ids: return false
		recruited_character_ids.append(cid)
		selected_for_depart[cid] = true
		_refresh_all()
		return true
	return false


func _refresh_deploy_button() -> void:
	if deploy_big_rtl == null or deploy_sub_lbl == null:
		return
	var destination: Resource = _destination()
	deploy_btn.set_disabled_state(destination == null and unpaid_tax_g == 0)
	if unpaid_tax_g > 0:
		deploy_big_rtl.text = "[center]补缴税款[/center]"
		deploy_sub_lbl.text = "尚缺 %d g" % unpaid_tax_g
		return
	if destination == null:
		deploy_big_rtl.text = "[center]出征结束[/center]"
		deploy_sub_lbl.text = "首岛共 5 关"
		return
	deploy_btn.tooltip_text = stage_label.tooltip_text
	var ids := _selected_depart_ids()
	if ids.is_empty():
		deploy_big_rtl.text = "[center]出 发[/center]"
		deploy_sub_lbl.text = "请至少启用 1 人"
		return
	var unready := 0
	for cid in ids:
		var g: Dictionary = expedition.loadout(cid)
		if g.get("weapon", null) == null or g.get("crest", null) == null:
			unready += 1
	if unready == 0:
		deploy_big_rtl.text = "[center][juice_wave]出 发[/juice_wave][/center]"
		deploy_sub_lbl.text = "%d 人整装待发" % ids.size()
	else:
		deploy_big_rtl.text = "[center]出 发[/center]"
		deploy_sub_lbl.text = "%d 人未就绪" % unready


func attempt_depart() -> Error:
	var destination: Resource = _destination()
	if not active_subscene_kind.is_empty(): return ERR_BUSY
	if unpaid_tax_g > 0:
		open_modal("settle_tax")
		return ERR_UNAVAILABLE
	if destination == null: return ERR_UNAVAILABLE
	var errors: PackedStringArray = destination.validation_errors()
	if not errors.is_empty():
		_show_toast("关卡无法出征：" + errors[0])
		return ERR_INVALID_DATA
	var ids := _selected_depart_ids()
	var err: Error = expedition.depart(ids)
	if err != OK:
		if deploy_btn != null and deploy_btn.has_method("trigger_shake"):
			deploy_btn.trigger_shake()
		if ids.is_empty():
			_show_toast("请至少选择 1 名出战队员。")
		else:
			_show_toast("出征未就绪：请在「装备」中补齐纹章或调整出战成员；遗失的纹章可到「商店」赎回。")
		return err
	var snap: Array = expedition.party_snapshot()
	_departure_balance = dust_balance_g
	_battle_receipt.clear()
	expedition_started.emit(snap)
	_open_subscene(BATTLE_SCENE_PATH, "battle")
	if is_instance_valid(active_subscene) and active_subscene.has_method("apply_party_loadout"):
		active_subscene.call("apply_party_loadout", build_party_combat_profiles(snap))
	return OK


func build_party_combat_profiles(snap: Array) -> Array[Dictionary]:
	var profiles: Array[Dictionary] = []
	for member in snap:
		var cid := String(member.get("id", ""))
		var wid := String(member.get("weapon", ""))
		var crest_id := String(member.get("crest", ""))
		var w_prof: Dictionary = forge_state.compute_weapon_combat_profile(wid) if forge_state != null else {}
		profiles.append({
			"id": cid,
			"template": CHARACTER_META[cid].template,
			"name": CHARACTER_META[cid].name,
			"weapon": wid,
			"crest": crest_id,
			"attack_power": int(w_prof.get("attack_power", 2 if wid == "weapon_sword" else 1)),
			"max_health": int(w_prof.get("hero_max_health", 3)),
			"movement_power": int(w_prof.get("hero_movement_power", 3)),
			"unit_type": "空中" if crest_id.begins_with("crest_sky") else "陆地",
			"forge_modifiers": w_prof,
		})
	return profiles


func open_shop() -> void:
	_close_modal()
	_open_subscene(SHOP_SCENE_PATH, "shop")


func open_forge() -> void:
	_close_modal()
	_open_subscene(FORGE_SCENE_PATH, "forge")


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


func _open_subscene(scene_path: String, kind: String) -> void:
	close_subscene()
	var packed: PackedScene = load(scene_path)
	if packed == null:
		_show_toast("加载场景失败：%s" % scene_path)
		return
	var inst := packed.instantiate()
	if kind == "battle":
		inst.set("level", _destination())
	elif kind == "shop":
		inst.set("shop_stage", camp_stage)
		inst.set("initial_balance_g", dust_balance_g)
		inst.set("show_redemption_entry", true)
	elif kind == "forge" and forge_state != null:
		forge_state.stage = camp_stage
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
		if inst.has_signal("item_purchased"):
			inst.connect("item_purchased", _on_shop_item_purchased)
		if inst.has_signal("shop_refreshed"):
			inst.connect("shop_refreshed", _on_shop_refreshed)
		inst.connect("redemption_requested", func(): open_modal("scavenger"))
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

	var back_btn := JuiceButton.new()
	back_btn.name = "ReturnToCampButton"
	back_btn.position = Vector2(22.0, 14.0)
	back_btn.size = Vector2(138.0, 44.0)
	back_btn.depth_px = 4.0
	back_btn.corner_px = 4
	back_btn.set_colors(COL_WALNUT_FACE, COL_WALNUT_BASE, COL_TEXT_PRIMARY, COL_BRASS_BORDER)
	var b_lbl := _make_label("返回营地", Types.BODY, COL_TEXT_PRIMARY, true)
	b_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back_btn.get_content_root().add_child(b_lbl)
	back_btn.pressed.connect(close_subscene)
	inst.get_node("UIStage").add_child(back_btn)


func _destination() -> Resource:
	return expedition_level if expedition_level != null else campaign.destination()

func _bind_expedition_hud(battle_ui: Control) -> void:
	if battle_ui.host.level.mission != null:
		battle_ui.expedition_receipt = _expedition_receipt.bind(battle_ui)
	if "preferences_path" in self: battle_ui.turn_hud.preferences_path = get("preferences_path")
	battle_ui.add_return_button("ReturnToCampButton", "返回营地", close_subscene, true)

func _expedition_receipt(ui: Control) -> Dictionary:
	if _battle_receipt.is_empty():
		_battle_receipt = campaign.receipt(ui, _departure_balance, owned_weapons + unlocked_blueprints)
		var names := PackedStringArray()
		for cid in _lost_party(ui):
			var crest: Variant = expedition.loadout(cid).get("crest")
			if crest in owned_crests:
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
	var lost := _lost_party(battle.get_node("AttackInteraction"))
	expedition.return_to_camp()
	var losses := PackedStringArray()
	for cid in lost:
		var crest: Variant = expedition.loadout(cid).get("crest")
		if crest == null or crest not in owned_crests: continue
		var crest_name := String(crest_names.get(crest, crest))
		losses.append("%s的%s" % [CHARACTER_META[cid].short, crest_name])
		owned_crests.erase(crest)
		redeemable_crests.append({"id":crest, "name":crest_name, "owner":cid,
			"price_key":"legendary_crest" if String(crest).begins_with("crest_sky") else "common_crest"})
	if not losses.is_empty(): _rebuild_expedition_preserving_loadouts()
	var message := "已返回营地。"
	if not _battle_receipt.is_empty():
		var r := _battle_receipt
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
		for i in int(r.rewards.get(Rewards.CREST, 0)):
			_add_common_crest(Rewards.title(Rewards.CREST))
		if r.rewards.has(Rewards.CREST): _rebuild_expedition_preserving_loadouts()
		message = IslandCampaign.receipt_text(r)
		if unpaid_tax_g > 0: message += "\n税款尚缺 %d g，可出售物品补缴。" % unpaid_tax_g
		_battle_receipt = {}
		if expedition_level == null:
			campaign.index += 1
			if campaign.index == 1:
				_meet_companions()
				message += "\n精灵与德鲁伊已到营地，第二关可与两人同行。"
			if campaign.destination() != null: camp_stage = campaign.destination().level_number
			else: message += "\n首岛五关已结束。"
		forge_state.dust_g = dust_balance_g
		forge_state.coins = upgrade_coins
		forge_state.stage = camp_stage
	if not losses.is_empty(): message += "\n%s已交拾荒队，可在商店赎回。" % "、".join(losses)
	_show_toast(message)

func _meet_companions() -> void:
	recruit_character("elf")
	recruit_character("druid")
	var crest := "crest_common_druid"
	if crest_names.has(crest): return
	crest_names[crest] = "普通纹章（德鲁伊）"
	owned_crests.append(crest)
	_rebuild_expedition_preserving_loadouts()
	if expedition.loadout("ranger_3").crest == null: expedition.equip("ranger_3", "crest", crest)
	if expedition.loadout("ranger_3").weapon == null:
		for weapon in owned_weapons:
			if expedition.equip("ranger_3", "weapon", weapon) == OK: break

func close_subscene() -> void:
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


func _on_shop_item_purchased(_slot: int, item: Dictionary, cost_g: int) -> void:
	dust_balance_g = maxi(0, dust_balance_g - cost_g)
	var p_key := String(item.get("price_key", ""))
	if p_key == "common_crest":
		_add_common_crest(String(item.get("name", "普通纹章")))
		_rebuild_expedition_preserving_loadouts()
	elif p_key == "rune" and forge_state != null:
		forge_state.add_inventory_rune(String(item.get("id", "")))
	_refresh_all()


func _add_common_crest(item_name: String) -> void:
	var serial := owned_crests.size() + 1
	while crest_names.has("crest_bought_%d" % serial): serial += 1
	var new_id := "crest_bought_%d" % serial
	owned_crests.append(new_id)
	crest_names[new_id] = "%s #%d" % [item_name, owned_crests.size()]


func _on_shop_refreshed(cost_g: int) -> void:
	dust_balance_g = maxi(0, dust_balance_g - cost_g)
	_refresh_all()


func _cycle_slot(cid: String, slot: String) -> void:
	if cid not in recruited_character_ids: return
	var pool: Array[String] = owned_weapons if slot == "weapon" else owned_crests
	var cur: Variant = expedition.loadout(cid).get(slot, null)
	var candidates: Array = []
	for item_id in pool:
		var used_by_other := false
		for other in character_ids:
			if other != cid and expedition.loadout(other).get(slot, null) == item_id:
				used_by_other = true
				break
		if not used_by_other:
			candidates.append(item_id)
	candidates.append(null)
	var idx := candidates.find(cur)
	var next_item: Variant = candidates[(idx + 1) % candidates.size()]
	if expedition.equip(cid, slot, next_item) == OK:
		_refresh_all()


func open_modal(kind: String) -> void:
	# Godot Control 输入按树顺序，不按 z_index；弹层必须在子场景之后接收命中。
	move_child(modal_backdrop, get_child_count() - 1)
	move_child(modal_host, get_child_count() - 1)
	if is_instance_valid(active_subscene):
		active_subscene.process_mode = Node.PROCESS_MODE_DISABLED
		var back := active_subscene.get_node_or_null("UIStage/ReturnToCampButton") as Control
		if back != null:
			back.focus_mode = Control.FOCUS_NONE
			back.set_process_input(false)
	current_modal_id = kind
	for c in modal_host.get_children():
		modal_host.remove_child(c)
		c.queue_free()

	var panel := PanelContainer.new()
	panel.name = "Content"
	panel.custom_minimum_size = Vector2(640, 0)
	panel.add_theme_stylebox_override("panel", _make_surface_box(COL_SURFACE_COUNTER, COL_BRASS_BORDER, 2, 4, 24, 20, true))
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

	var titles := {"squad": "装备 · 背包", "blacksmith": "锻造炉", "scavenger": "商店 · 赎回", "catalog": "图鉴", "settle_tax":"补缴出征税"}
	var hdr := HBoxContainer.new()
	outer.add_child(hdr)
	outer.add_child(scroll)
	var title_lbl := _make_label(String(titles.get(kind, "营地设施")), Types.HEADING, COL_TEXT_PRIMARY, true)
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title_lbl)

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
	elif kind == "scavenger":
		if redeemable_crests.is_empty():
			vbox.add_child(_make_label("当前没有战损遗失的纹章可供赎回。", Types.BODY, COL_TEXT_SECONDARY, false))
		else:
			vbox.add_child(_make_label("上场战斗遗失的纹章可按当前商店价 1.1 倍赎回：", Types.CAPTION, COL_TEXT_SECONDARY, false))
			for i in range(redeemable_crests.size()):
				var entry: Dictionary = redeemable_crests[i]
				var base_price: int = ECONOMY.price_g(String(entry.price_key), camp_stage)
				var redeem_price: int = ECONOMY.redeem_g(base_price)
				var row_panel := PanelContainer.new()
				row_panel.add_theme_stylebox_override("panel", _make_surface_box(COL_SURFACE_BAY, COL_BRASS_SUBTLE, 2, 4, 14, 10, false))
				vbox.add_child(row_panel)
				var row := HBoxContainer.new()
				row.add_theme_constant_override("separation", 12)
				row_panel.add_child(row)

				var icon_tr := TextureRect.new()
				icon_tr.texture = CREST_COMMON_TEX
				icon_tr.material = CREST_COMMON_MAT
				icon_tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				icon_tr.custom_minimum_size = Vector2(36, 36)
				icon_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				icon_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				row.add_child(icon_tr)

				var info_lbl := _make_label(entry.name, Types.BODY, COL_TEXT_PRIMARY, true)
				info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row.add_child(info_lbl)
				var price := CurrencyAmount.new(&"dust", 16, 16, PALETTE.DUST_TEXT)
				price.set_amount(redeem_price)
				row.add_child(price)

				var r_btn := Button.new()
				r_btn.text = "赎回纹章"
				r_btn.disabled = dust_balance_g < redeem_price
				_style_modal_button(r_btn, COL_SHOP_FACE, COL_SHOP_BORDER)
				r_btn.pressed.connect(func():
					if redeem_crest(String(entry.id)):
						open_modal("scavenger")
				)
				row.add_child(r_btn)

	elif kind == "squad":
		bay_hosts = BoxContainer.new()
		bay_hosts.name = "GuardianBays"
		bay_hosts.add_theme_constant_override("separation", 28)
		vbox.add_child(bay_hosts)
		_build_guardian_bays_once()
		_rebuild_guardian_bays()
	elif kind == "catalog":
		_build_catalog(vbox)

	var close_row := HBoxContainer.new()
	close_row.alignment = BoxContainer.ALIGNMENT_END
	outer.add_child(close_row)
	var close_btn := Button.new()
	close_btn.text = "返回商店" if active_subscene_kind == "shop" else "返回营地"
	close_btn.custom_minimum_size = Vector2(132, 38)
	_style_modal_button(close_btn, COL_WALNUT_FACE, COL_BRASS_BORDER)
	close_btn.pressed.connect(_close_modal)
	close_row.add_child(close_btn)

	modal_backdrop.visible = true
	modal_host.visible = true
	ui_stage.visible = false
	_layout_modal()
	close_btn.grab_focus()


func _build_tax_sale(list: VBoxContainer) -> void:
	list.add_child(_make_label("本次税款尚缺 %d g。选择要出售的物品，超出税差的粉尘归入余额。" % unpaid_tax_g, Types.BODY, COL_TEXT_PRIMARY))
	for item: Dictionary in forge_state.rune_inventory:
		var definition: Dictionary = IslandCampaign.Forge.get_rune(item.rune_id)
		var price: int = ECONOMY.resale_g(ECONOMY.price_g("rune", camp_stage)) + int(item.rune_id == "rune_value")
		_add_tax_sale(list, "rune", item.uid, definition.name, price)
	for id in owned_crests:
		var category := "legendary_crest" if id.begins_with("crest_sky") else "common_crest"
		_add_tax_sale(list, "crest", id, crest_names.get(id, id), ECONOMY.resale_g(ECONOMY.price_g(category, camp_stage)))
	for id in owned_weapons:
		_add_tax_sale(list, "weapon", id, WEAPON_NAMES[id], forge_state.weapon_resale_value_g(id))
	if list.get_child_count() == 1:
		list.add_child(_make_label("物品已售尽，本次出征结束。", Types.BODY, COL_TEXT_PRIMARY))

func _add_tax_sale(list: VBoxContainer, slot: String, id: String, item_name: String, value: int) -> void:
	var button := Button.new()
	button.text = "出售%s　+%d g" % [item_name, value]
	_style_modal_button(button, COL_SHOP_FACE, COL_SHOP_BORDER)
	list.add_child(button)
	button.pressed.connect(func():
		if unpaid_tax_g <= 0: return
		match slot:
			"rune":
				var index: int = forge_state.find_inventory_index(id)
				if index < 0: return
				forge_state.rune_inventory.remove_at(index)
			"crest":
				if id not in owned_crests: return
				owned_crests.erase(id)
			"weapon":
				if id not in owned_weapons: return
				owned_weapons.erase(id)
				forge_state.owned_weapons.erase(id)
		_rebuild_expedition_preserving_loadouts()
		var paid := mini(unpaid_tax_g, value)
		unpaid_tax_g -= paid
		dust_balance_g += value - paid
		forge_state.dust_g = dust_balance_g
		_refresh_all()
		_close_modal()
		if unpaid_tax_g > 0: open_modal("settle_tax")
		else: _show_toast("本次出征税已缴清。")
	)

func redeem_crest(crest_id: String) -> bool:
	for i in redeemable_crests.size():
		var entry: Dictionary = redeemable_crests[i]
		if String(entry.id) != crest_id: continue
		var cost: int = ECONOMY.redeem_g(ECONOMY.price_g(String(entry.price_key), camp_stage))
		if dust_balance_g < cost: return false
		dust_balance_g -= cost
		redeemable_crests.remove_at(i)
		if not owned_crests.has(crest_id): owned_crests.append(crest_id)
		_rebuild_expedition_preserving_loadouts()
		var owner: String = entry.get("owner", "")
		var candidates: Array = [owner] if owner in character_ids else character_ids
		for cid in candidates:
			if expedition.loadout(cid).get("crest", null) == null:
				expedition.equip(cid, "crest", crest_id)
				break
		if is_instance_valid(active_subscene) and active_subscene_kind == "shop":
			active_subscene.set_balance_g(dust_balance_g)
		_refresh_all()
		_show_toast("已赎回 %s。" % entry.name)
		return true
	return false


func _build_catalog(parent: VBoxContainer) -> void:
	var tabs := TabContainer.new()
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.custom_minimum_size = Vector2(0, 360)
	tabs.add_theme_font_override("font", font_regular)
	tabs.add_theme_font_size_override("font_size", Types.EMPHASIS)
	parent.add_child(tabs)
	var shop_data := preload("res://shop/shop_scene.gd")
	var groups := {"武器": [], "纹章": shop_data.CREST_POOL, "符文": shop_data.RUNE_POOL}
	for wid in WEAPON_NAMES:
		groups["武器"].append({"name": WEAPON_NAMES[wid], "desc": ""})
	for category in groups:
		var list := VBoxContainer.new()
		list.name = category
		list.add_theme_constant_override("separation", 16)
		tabs.add_child(list)
		for entry in groups[category]:
			if String(entry.get("desc", "")).is_empty():
				list.add_child(_make_label(String(entry.name), Types.EMPHASIS, COL_TEXT_PRIMARY, true))
				continue
			var title := DescriptionTitle.new(String(entry.name), 18, COL_TEXT_PRIMARY, font_bold)
			title.add_theme_color_override("font_shadow_color", Color(0.06, 0.05, 0.04, 0.72))
			title.add_theme_constant_override("shadow_offset_x", 0)
			title.add_theme_constant_override("shadow_offset_y", 2)
			list.add_child(title)
			var description := _make_label(entry.desc, Types.CAPTION, COL_TEXT_SECONDARY)
			description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			list.add_child(description)


func _close_modal() -> void:
	if is_instance_valid(active_subscene):
		active_subscene.process_mode = Node.PROCESS_MODE_INHERIT
		var back := active_subscene.get_node_or_null("UIStage/ReturnToCampButton") as Control
		if back != null: back.focus_mode = Control.FOCUS_ALL
	bay_widgets.clear()
	bay_hosts = null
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
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if is_instance_valid(modal_host) and modal_host.visible:
			_close_modal()
		elif is_instance_valid(subscene_host) and subscene_host.visible:
			close_subscene()


func _process(delta: float) -> void:
	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0 and is_instance_valid(toast_panel):
			toast_panel.visible = false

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

	var hovered := ""
	if mp.y < 565.0 * (ui_stage.scale.y if is_instance_valid(ui_stage) else 1.0):
		hovered = _hero_at_screen(mp)
	if hovered != hovered_hero_id:
		hovered_hero_id = hovered
		_sync_hero_modulates()
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if not hovered.is_empty() else Control.CURSOR_ARROW


func _show_toast(msg: String) -> void:
	toast_label.text = msg
	toast_panel.visible = true
	toast_timer = 3.2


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
