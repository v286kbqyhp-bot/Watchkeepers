extends Control
## 营地锻造炉。武器、图纸和符文与操作区共用 ForgeState。

signal return_to_camp_requested
signal back_requested
signal state_changed
signal option_upgraded(weapon_id: String, option_key: String, coin_cost: int)
signal coin_purchased(cost_g: int)
signal weapon_crafted(weapon_id: String, cost_g: int)
signal rune_installed(weapon_id: String, slot_idx: int, rune_id: String, cost_g: int)
signal rune_removed(weapon_id: String, slot_idx: int, rune_id: String, cost_g: int, refunded_coins: int)
signal rune_cleared(weapon_id: String, slot_idx: int, rune_id: String)

const Types = preload("res://art/ui/ui_type.gd")
const CATALOG := preload("res://forge/forge_catalog.gd")
const ITEM_VIEW := preload("res://forge/forge_item.gd")
const RUNE_DRAWER := preload("res://forge/forge_rune_drawer.gd")
const FORGE_BG := preload("res://forge/forge_background.gd")
const NAV_BUTTON := preload("res://forge/forge_press_button.gd")
const BOOK := preload("res://forge/forge_book_skin.gd")
const BookPopup := preload("res://art/ui/book_popup.gd")
const InterfaceSettings := preload("res://battle/presentation/field_display_settings.gd")
const CurrencyAmount := preload("res://art/currency/currency_amount.gd")
const DescriptionTitle := preload("res://art/ui/description_title.gd")
const FONT := preload("res://camp/art/fonts/ark-pixel-12px-proportional-zh_hans.ttf")
const CAMP_PALETTE := preload("res://camp/camp_palette.gd")
const INK := CAMP_PALETTE.CANVAS
const BODY := Color("#493e30")
const MUTED := Color("#594c38")
const AMBER := Color("#735222")
const AQUA := Color("#315c50")
const RED := CAMP_PALETTE.WARN_FACE

var state := ForgeState.create_default()
var return_label := "返回营地"
var current_view := "upgrade"
var selected_weapon_id := "weapon_sword"
var selected_option_key := ""
var selected_blueprint_id := "weapon_hammer"
var selected_rune_slot := 0
var selected_inventory_uid := ""
var rune_detail_open := false
var active_modal := ""
var _pending_low_reserve_action := Callable()
var _pending_low_reserve_cost_g := 0
var _pending_low_reserve_desc := ""

var ui_stage := Control.new()
var main := Control.new()
var header := Control.new()
var title_plaque := Panel.new()
var wallet_plaque := Panel.new()
var workshop := Control.new()
var forge_bg := FORGE_BG.new()
var furnace := Control.new()
var loose_papers := Control.new()
var recipe_cover := Control.new()
var slips_frame := BOOK.paper_frame(Rect2i(0,0,224,190), BOOK.PAPER_BACK)
var front_paper := BOOK.paper_frame(Rect2i(0,0,224,190), BOOK.PAPER_FRONT)
var cover_frame := BOOK.paper_frame(BOOK.RECIPE)
var recipe_rule := NinePatchRect.new()
var display_area := Panel.new()
var item_layer := Control.new()
var diagram_title: Label
var diagram_rule := NinePatchRect.new()
var empty_diagram: Label
var drawer := RUNE_DRAWER.new()
var item_hint := Panel.new()
var hint_title: DescriptionTitle
var hint_body: Label
var _inspected: ITEM_VIEW
var _hint_delay := 0.0
var socket_items: Array[ITEM_VIEW] = []
var _waiting_for_impact := false
var _impact_item := ""
var rail := Panel.new()
var page_column := VBoxContainer.new()
var side_scroll := ScrollContainer.new()
var detail_heading := PanelContainer.new()
var heading_content := VBoxContainer.new()
var detail_body := PanelContainer.new()
var side := VBoxContainer.new()
var page_actions := VBoxContainer.new()
var top_back_btn: ShopJuiceButton
var top_back_lbl: Label
var settings_button: Button
var settings_overlay := InterfaceSettings.new("ForgeSettings")
var preferences_path := InterfaceSettings.DisplayOptions.DEFAULT_PATH
var title_label: Label
var context_label: Label
var weapon_tabs := Control.new()
var portrait := TextureRect.new()
var note_switch := VBoxContainer.new()
var upgrade_tab: Button
var craft_tab: Button
var _portrait_key := ""
var _portrait_tween: Tween
var wallet_card := HBoxContainer.new()
var dust_amount: CurrencyAmount
var coin_amount: CurrencyAmount
var toast := Panel.new()
var toast_lbl: Label
var toast_timer := 0.0

var modal_backdrop := BookPopup.new()
var modal_card := PanelContainer.new()
var modal_body := VBoxContainer.new()
var _compact := false
var _modal_return_focus := ""
var _built_modal := ""
var _last_view := ""
var _reading_subject: Array = []
var _display_dust := 0.0
var _display_coins := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ensure_valid_selections()
	_display_dust = float(state.dust_g)
	_display_coins = float(state.coins)
	ui_stage.name = "UIStage"
	add_child(ui_stage)
	main.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_stage.add_child(main)
	_build_layout()
	_build_modal()
	settings_overlay.mount(self)
	settings_overlay.closed.connect(_restore_settings_focus)
	resized.connect(_fit_ui)
	_fit_ui()
	refresh_ui()

func _build_layout() -> void:
	workshop.name = "Workshop"
	workshop.clip_contents = false
	main.add_child(workshop)
	furnace.name = "Furnace"
	furnace.clip_contents = false
	furnace.mouse_filter = Control.MOUSE_FILTER_IGNORE
	workshop.add_child(furnace)
	furnace.add_child(forge_bg)
	forge_bg.first_impact.connect(_on_hammer_impact)
	loose_papers.name = "LooseRunePapers"
	recipe_cover.name = "RecipeWorkbook"
	loose_papers.add_child(slips_frame)
	recipe_cover.add_child(cover_frame)
	BOOK.set_rule(recipe_rule)
	recipe_cover.add_child(recipe_rule)
	loose_papers.mouse_filter = Control.MOUSE_FILTER_IGNORE
	recipe_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	workshop.add_child(loose_papers)
	workshop.add_child(weapon_tabs)
	workshop.add_child(note_switch)
	workshop.add_child(front_paper)
	workshop.add_child(recipe_cover)
	display_area.name = "RuneNotes"
	display_area.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	workshop.add_child(display_area)
	portrait.name = "WeaponDrawing"
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	display_area.add_child(portrait)
	item_layer.name = "EquipmentItems"
	item_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	item_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	display_area.add_child(item_layer)
	diagram_title = _label("", Types.EMPHASIS, CAMP_PALETTE.WALNUT_FACE)
	display_area.add_child(diagram_title)
	BOOK.set_rule(diagram_rule)
	display_area.add_child(diagram_rule)
	empty_diagram = _label("", Types.BODY, MUTED)
	display_area.add_child(empty_diagram)
	display_area.add_child(drawer)
	# 手持符石位于背包遮罩外，离开方格后也持续绘制在指针下。
	ui_stage.add_child(drawer.drag_ghost)
	drawer.close_requested.connect(close_rune_assembly)
	drawer.rune_selected.connect(select_inventory_rune)
	drawer.reveal_changed.connect(_layout_diagram)

	rail.name = "ForgeDetails"
	rail.add_theme_stylebox_override("panel", _box(Color.TRANSPARENT))
	main.add_child(rail)
	page_column.add_theme_constant_override("separation", 0)
	rail.add_child(page_column)
	detail_heading.name = "ItemSummary"
	detail_heading.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	rail.add_child(detail_heading)
	heading_content.alignment = BoxContainer.ALIGNMENT_CENTER
	heading_content.add_theme_constant_override("separation", 2)
	detail_heading.add_child(heading_content)
	side_scroll.name = "DetailsScroll"
	side_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side_scroll.follow_focus = true
	var bar := side_scroll.get_v_scroll_bar()
	bar.add_theme_stylebox_override("scroll", _box(Color.TRANSPARENT, 3))
	for key in ["grabber", "grabber_highlight", "grabber_pressed"]:
		bar.add_theme_stylebox_override(key, _box(CAMP_PALETTE.BRASS_BORDER, 3))
	page_column.add_child(side_scroll)
	side.add_theme_constant_override("separation", 0)
	detail_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side_scroll.add_child(detail_body)
	detail_body.add_child(side)
	page_actions.name = "PageActions"
	page_actions.add_theme_constant_override("separation", 4)
	page_column.add_child(page_actions)

	weapon_tabs.name = "WeaponIndex"
	weapon_tabs.mouse_filter = Control.MOUSE_FILTER_IGNORE

	note_switch.name = "ForgeModeIndex"
	note_switch.add_theme_constant_override("separation", 4)
	upgrade_tab = _tab_button("UpgradeModeTab", "升级", switch_mode.bind("upgrade"))
	craft_tab = _tab_button("CraftModeTab", "制作", switch_mode.bind("craft"))
	craft_tab.hide()
	for button in [upgrade_tab, craft_tab]:
		button.add_theme_font_size_override("font_size", Types.BODY)
		note_switch.add_child(button)

	header.name = "WorkshopHeader"
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.add_child(header)
	title_plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_plaque.add_theme_stylebox_override("panel", BOOK.style(&"banner"))
	header.add_child(title_plaque)
	wallet_plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wallet_plaque.add_theme_stylebox_override("panel", BOOK.style(&"banner"))
	header.add_child(wallet_plaque)
	top_back_btn = _action_button("TopBackButton", "返回营地", _on_top_back_pressed, "back")
	top_back_lbl = top_back_btn.get_content_root().get_node("BackContent/Caption")
	header.add_child(top_back_btn)
	settings_button = BookPopup.settings_entry("ForgeSettingsButton", _open_settings)
	header.add_child(settings_button)
	title_label = _label("锻造炉", Types.HEADING, CAMP_PALETTE.TEXT_PRIMARY)
	context_label = _label("", Types.CAPTION, CAMP_PALETTE.TEXT_SECONDARY)
	for label in [title_label, context_label]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		header.add_child(label)

	wallet_card.name = "Wallet"
	wallet_card.alignment = BoxContainer.ALIGNMENT_CENTER
	wallet_card.add_theme_constant_override("separation", 12)
	wallet_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(wallet_card)
	dust_amount = CurrencyAmount.new(&"dust", 32, 24, CAMP_PALETTE.DUST_TEXT, 3)
	wallet_card.add_child(dust_amount)
	var divider := ColorRect.new()
	divider.color = Color("#728068")
	divider.custom_minimum_size = Vector2(1, 26)
	divider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wallet_card.add_child(divider)
	coin_amount = CurrencyAmount.new(&"coin", 32, 24, CAMP_PALETTE.COIN_TEXT, 2)
	wallet_card.add_child(coin_amount)
	wallet_card.minimum_size_changed.connect(_fit_wallet)

	toast.name = "TransactionFeedback"
	toast.add_theme_stylebox_override("panel", BOOK.style(&"receipt", &"normal", 14, 6))
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_lbl = _label("", Types.BODY, INK)
	toast.add_child(toast_lbl)
	toast_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	toast_lbl.offset_left = 15
	toast_lbl.offset_right = -17
	toast_lbl.offset_top = 6
	toast_lbl.offset_bottom = -6
	toast.hide()
	main.add_child(toast)
	item_hint.name = "EquipmentHint"
	item_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item_hint.z_index = 12
	item_hint.add_theme_stylebox_override("panel", BOOK.style(&"receipt", &"normal", 14, 9))
	hint_title = DescriptionTitle.new("", 18, INK, FONT)
	hint_body = _label("", Types.BODY, BODY)
	hint_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	item_hint.add_child(hint_title)
	item_hint.add_child(hint_body)
	item_hint.hide()
	main.add_child(item_hint)
	get_window().focus_exited.connect(_clear_hint)
	get_window().mouse_exited.connect(_clear_hint)

func _fit_wallet() -> void:
	var width := ceilf(wallet_card.get_combined_minimum_size().x) + 20
	wallet_plaque.size = Vector2(width, 46 if _compact else 50)
	wallet_plaque.position = Vector2(settings_button.position.x - 10 - width, roundf((header.size.y - wallet_plaque.size.y) * 0.5))
	wallet_card.position = wallet_plaque.position + Vector2(10, 3)
	wallet_card.size = wallet_plaque.size - Vector2(20, 6)

func _fit_ui() -> void:
	var avail := size.max(Vector2.ONE)
	# 嵌入的小面板仍需要容纳书页的最小尺寸。
	var fit := minf(1.0, minf(avail.x / 800.0, avail.y / 540.0))
	ui_stage.scale = Vector2.ONE * fit
	ui_stage.size = avail / fit
	var extent := ui_stage.size
	var compact := extent.x < 1050
	var layout_changed := _compact != compact
	_compact = compact
	var margin := 14.0 if compact else 30.0
	var head_h := 60.0 if compact else 74.0
	header.size = Vector2(extent.x, head_h)
	_fit_top_back()
	settings_button.size = settings_button.custom_minimum_size
	settings_button.position = Vector2(extent.x - margin - settings_button.size.x, roundf((head_h - settings_button.size.y) * 0.5))
	title_plaque.size = Vector2(178 if compact else 224, 48 if compact else 56)
	title_plaque.position = Vector2(roundf((extent.x-title_plaque.size.x)*0.5), roundf((head_h-title_plaque.size.y)*0.5))
	title_label.add_theme_font_size_override("font_size", Types.HEADING)
	context_label.add_theme_font_size_override("font_size", Types.CAPTION)
	title_label.size = Vector2(title_plaque.size.x, 29)
	title_label.position = title_plaque.position + Vector2(0, 0 if compact else 2)
	_update_context_label()
	context_label.size = Vector2(title_plaque.size.x, 18)
	context_label.position = title_plaque.position + Vector2(0, 25 if compact else 32)
	_fit_wallet()

	workshop.position = Vector2.ZERO
	workshop.size = extent
	var sheet_width := roundf(extent.x * (0.447 if compact else 0.383))
	var sheet_top := head_h + (10.0 if compact else 12.0)
	recipe_cover.position = Vector2(extent.x - margin - sheet_width, sheet_top)
	recipe_cover.size = Vector2(sheet_width, extent.y - sheet_top - (12 if compact else 18))
	var slips_w := roundf(extent.x * (0.363 if compact else 0.355))
	var slips_h := roundf(recipe_cover.size.y * (0.83 if compact else 0.84))
	var gap := 8 if compact else 19
	var slips_y := sheet_top + roundf(recipe_cover.size.y * 0.108)
	loose_papers.position = Vector2(recipe_cover.position.x - gap - slips_w, slips_y)
	loose_papers.size = Vector2(slips_w, slips_h)
	var density := 2.0
	slips_frame.scale = Vector2.ONE * density
	cover_frame.scale = slips_frame.scale
	slips_frame.size = (loose_papers.size / density).round()
	front_paper.scale = slips_frame.scale
	front_paper.position = loose_papers.position
	front_paper.size = slips_frame.size
	cover_frame.size = (recipe_cover.size / density).round()
	recipe_rule.position = (recipe_cover.size * Vector2(0.087,0.316)).round()
	recipe_rule.size = Vector2(roundf(recipe_cover.size.x*0.81),5)
	furnace.size = Vector2(loose_papers.position.x + 7, extent.y)
	forge_bg.fit_to_area(furnace.size, extent.x)
	display_area.position = loose_papers.position
	display_area.size = loose_papers.size
	note_switch.position = (loose_papers.position + Vector2(22 - (72 if compact else 80), slips_h * 0.135)).round()
	for button in [upgrade_tab, craft_tab]:
		button.custom_minimum_size.x = 72 if compact else 80
		button.custom_minimum_size.y = 32 if compact else 38
	var tab_h := 43.0 if compact else 51.0
	weapon_tabs.position = (loose_papers.position + Vector2(slips_w * 0.062, 16.0 - tab_h)).round()
	weapon_tabs.size = Vector2(roundf(slips_w * 0.876), tab_h)

	rail.position = recipe_cover.position
	rail.size = recipe_cover.size
	detail_heading.position = (rail.size * Vector2(0.092, 0.047)).round()
	detail_heading.size = (rail.size * Vector2(0.805, 0.249)).round()
	drawer.fit(display_area.size, compact)
	page_column.position = (rail.size * Vector2(0.084, 0.347)).round()
	page_column.size = (rail.size * Vector2(0.814, 0.569)).round()
	var body_margin := StyleBoxEmpty.new()
	body_margin.content_margin_left = 3
	body_margin.content_margin_right = 3
	body_margin.content_margin_bottom = 6
	detail_body.add_theme_stylebox_override("panel", body_margin)
	_fit_toast()
	_layout_items()
	if layout_changed and _last_view != "":
		refresh_ui()
	if item_hint.visible and is_instance_valid(_inspected):
		_show_hint()

func _update_context_label() -> void:
	var format := "阶段 %d · 税额 %d g" if ui_stage.size.x < 1050 else "第 %d 阶段  ·  下次税额 %d g"
	context_label.text = format % [state.stage, state.next_tax_g()]


func _fit_top_back() -> void:
	var returning_to_upgrades := current_view == "rune"
	var destination := "返回升级" if returning_to_upgrades else return_label
	top_back_lbl.text = BookPopup.BACK_SIGN if returning_to_upgrades else destination
	top_back_lbl.add_theme_font_size_override("font_size", BookPopup.BACK_FONT_SIZE if returning_to_upgrades else Types.BODY)
	top_back_btn.get_content_root().get_node("BackContent/BackArrow").visible = not returning_to_upgrades
	top_back_btn.accessibility_name = destination
	top_back_btn.tooltip_text = destination if returning_to_upgrades else ""
	var camp_back_size := Vector2(114, 40) if _compact else Vector2(132, 42)
	top_back_btn.size = BookPopup.BACK_SIZE if returning_to_upgrades else camp_back_size
	top_back_btn.position = Vector2(14 if _compact else 30, roundf((header.size.y - top_back_btn.size.y) * 0.5))


func _open_settings() -> void:
	_clear_hint()
	settings_overlay.open(preferences_path)


func _restore_settings_focus() -> void:
	settings_button.grab_focus()


func _process(delta: float) -> void:
	var blend := 1.0 - exp(-15.0 * delta)
	if not _waiting_for_impact:
		_display_dust = lerpf(_display_dust, state.dust_g, blend)
		_display_coins = lerpf(_display_coins, state.coins, blend)
	dust_amount.set_amount(roundi(_display_dust))
	coin_amount.set_amount(roundi(_display_coins))
	if is_instance_valid(_inspected) and _hint_delay > 0:
		_hint_delay = maxf(0, _hint_delay - delta)
		if is_zero_approx(_hint_delay):
			_show_hint()
	if toast_timer > 0:
		toast_timer = maxf(0, toast_timer - delta)
		toast.modulate.a = minf(1, toast_timer * 4.0)
		toast.visible = toast_timer > 0

func _inspect_item(item: ITEM_VIEW) -> void:
	if item.disabled or item.is_index_tab() or active_modal != "" or drawer.opened:
		return
	_inspected = item
	_hint_delay = 0.22
	item_hint.hide()

func _end_inspection(item: ITEM_VIEW) -> void:
	if item == _inspected:
		_clear_hint()

func _clear_hint() -> void:
	_inspected = null
	_hint_delay = 0
	item_hint.hide()

func _show_hint() -> void:
	if not is_instance_valid(_inspected) or _inspected.preview_text.is_empty():
		return
	hint_title.set_title(_inspected.item_title)
	hint_body.text = _inspected.preview_text
	var to_page := main.get_global_transform().affine_inverse()
	var leaf: Rect2 = to_page * loose_papers.get_global_rect()
	var paper := leaf.grow_individual(-roundf(leaf.size.x * 0.075), -roundf(leaf.size.y * 0.09), -roundf(leaf.size.x * 0.08), -roundf(leaf.size.y * 0.10))
	var natural := FONT.get_multiline_string_size(hint_body.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	natural = maxf(natural, FONT.get_string_size(hint_title.caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x)
	var width := minf(ceilf(natural) + 2, minf(250, paper.size.x - 24))
	var title_height := hint_title.get_combined_minimum_size().y
	var body_height := ceilf(FONT.get_multiline_string_size(hint_body.text, HORIZONTAL_ALIGNMENT_LEFT, width, 16).y)
	hint_title.position = Vector2(12, 8)
	hint_title.size = Vector2(width, title_height)
	hint_body.position = Vector2(12, title_height + 12)
	hint_body.size = Vector2(width, body_height)
	item_hint.size = Vector2(width + 24, title_height + body_height + 22)
	item_hint.show()
	var item_rect := to_page * _inspected.get_global_rect()
	var x := clampf(item_rect.get_center().x - item_hint.size.x / 2, paper.position.x, paper.end.x - item_hint.size.x)
	var above := item_rect.position.y - item_hint.size.y - 8
	var below := item_rect.end.y + 8
	var y := above
	if above < paper.position.y and paper.end.y - below > item_rect.position.y - paper.position.y:
		y = below
	item_hint.position = Vector2(x, clampf(y, paper.position.y, paper.end.y - item_hint.size.y)).round()

func _start_hammer_feedback(item_id: String) -> void:
	if not is_node_ready():
		return
	_waiting_for_impact = true
	_impact_item = item_id
	forge_bg.play_forge_strike()

func _on_hammer_impact() -> void:
	if not _waiting_for_impact:
		return
	_waiting_for_impact = false
	if roundi(_display_dust) != state.dust_g:
		dust_amount.pulse_digits()
	if roundi(_display_coins) != state.coins:
		coin_amount.pulse_digits()
	_display_dust = state.dust_g
	_display_coins = state.coins
	var item := weapon_tabs.get_node_or_null(NodePath(_impact_item)) as ITEM_VIEW if not _impact_item.is_empty() else null
	if item:
		item.pop()
	_impact_item = ""

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and drawer.drag_ghost.visible:
		drawer.move_carried_rune(event.position)
	if drawer.opened and is_visible_in_tree() and event.is_action_pressed("ui_cancel") and get_viewport().gui_is_dragging():
		var payload: Variant = get_viewport().gui_get_drag_data()
		if payload is Dictionary and payload.get("backpack") == drawer.get_instance_id():
			get_viewport().gui_cancel_drag()
			get_viewport().set_input_as_handled()

func _unhandled_key_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		handle_escape_step()

func handle_escape_step() -> bool:
	if active_modal != "":
		close_modal()
	elif current_view == "rune" and rune_detail_open:
		close_rune_detail()
	elif current_view == "rune":
		close_rune_assembly()
	elif current_view == "record":
		_open_owned_upgrade(selected_weapon_id)
	else:
		_leave_forge()
	return true

## 入炉时取营地镜头的当前时刻，锻造炉使用自身的火光投影。
func bind_camp_lighting(camp_grade: ShaderMaterial) -> void:
	forge_bg.use_camp_lighting(camp_grade)

func bind_state(new_state: ForgeState) -> void:
	if new_state == null:
		return
	if state != new_state:
		active_modal = ""
		_reading_subject.clear()
		_pending_low_reserve_action = Callable()
		_waiting_for_impact = false
		_impact_item = ""
		selected_inventory_uid = ""
		rune_detail_open = false
		current_view = "upgrade"
		_clear_toast()
	state = new_state
	_ensure_valid_selections()
	_display_dust = float(state.dust_g)
	_display_coins = float(state.coins)
	if is_node_ready():
		refresh_ui()

func set_forge_state(new_state: ForgeState) -> void:
	bind_state(new_state)

func set_balance_and_coins(new_dust_g: int, new_coins: int) -> void:
	state.dust_g = maxi(0, new_dust_g)
	state.coins = maxi(0, new_coins)
	if is_node_ready():
		refresh_ui()

func return_to_upgrade_from_rune() -> void:
	close_rune_assembly()

func _on_top_back_pressed() -> void:
	if current_view == "rune":
		close_rune_assembly()
	else:
		_leave_forge()


func _leave_forge() -> void:
	return_to_camp_requested.emit()
	back_requested.emit()
	if get_tree().current_scene == self:
		preload("res://art/ui/screen_fade.gd").change_scene(self, "res://title/title_screen.tscn")

func switch_mode(mode: String) -> void:
	if active_modal != "" or mode not in ["upgrade", "craft"]:
		return
	_clear_toast()
	_clear_hint()
	selected_inventory_uid = ""
	rune_detail_open = false
	current_view = mode
	_ensure_valid_selections()
	refresh_ui()


func select_weapon(weapon_id: String) -> void:
	if active_modal != "" or not state.owned_weapons.has(weapon_id):
		return
	selected_weapon_id = weapon_id
	selected_option_key = ""
	_ensure_valid_selections(true)
	refresh_ui()


func select_upgrade_option(opt_key: String) -> void:
	if active_modal != "":
		return
	selected_option_key = opt_key
	refresh_ui()


func select_blueprint(blueprint_id: String) -> void:
	if active_modal != "":
		return
	if not state.unlocked_blueprints.has(blueprint_id):
		return
	selected_blueprint_id = blueprint_id
	refresh_ui()


func open_rune_assembly(focus_slot: int = 0) -> void:
	if active_modal != "" or selected_weapon_id == "":
		return
	var slots := state.get_slots(selected_weapon_id)
	if slots.is_empty():
		return
	active_modal = ""
	_clear_toast()
	current_view = "rune"
	selected_rune_slot = clampi(focus_slot, 0, slots.size() - 1)
	selected_inventory_uid = ""
	rune_detail_open = (slots[selected_rune_slot] != null)
	refresh_ui()


func close_rune_assembly() -> void:
	if current_view != "rune" or not active_modal.is_empty():
		return
	rune_detail_open = false
	selected_inventory_uid = ""
	current_view = "upgrade"
	_ensure_valid_selections()
	refresh_ui()
	_focus_named("WeaponRuneSlotBtn_%d" % selected_rune_slot)


func select_rune_slot(slot_idx: int) -> void:
	if active_modal != "":
		return
	var slots := state.get_slots(selected_weapon_id)
	if slot_idx < 0 or slot_idx >= slots.size():
		return
	selected_rune_slot = slot_idx
	if slots[slot_idx] != null:
		selected_inventory_uid = ""
		rune_detail_open = true
	else:
		rune_detail_open = (selected_inventory_uid != "")
	refresh_ui()


func select_inventory_rune(rune_uid: String) -> void:
	if current_view != "rune" or active_modal != "" or state.find_inventory_index(rune_uid) < 0:
		return
	selected_inventory_uid = rune_uid
	rune_detail_open = true
	refresh_ui()


func close_rune_detail() -> void:
	rune_detail_open = false
	selected_inventory_uid = ""
	refresh_ui()


func trigger_selected_upgrade() -> bool:
	return _change_upgrade(selected_weapon_id, selected_option_key, false)


func _change_upgrade(weapon_id: String, option_key: String, reverting: bool) -> bool:
	if active_modal != "" or current_view != "upgrade" or weapon_id != selected_weapon_id:
		return false
	var target := state.get_upgrade_option(weapon_id, option_key)
	if target.is_empty():
		return false

	var err := state.revert_upgrade(weapon_id, option_key) if reverting else state.upgrade_option(weapon_id, option_key)
	if err == ERR_CANT_ACQUIRE_RESOURCE:
		_show_toast("强化硬币不足，可先购买硬币。")
	if err != OK:
		return false

	if reverting:
		_display_coins = float(state.coins)
		coin_amount.set_amount(state.coins)
		coin_amount.pulse_digits()
		_show_toast("已撤回强化")
	else:
		_start_hammer_feedback("WeaponTab_" + weapon_id)
		_show_toast("已强化 · %s" % String(target.title))

	state_changed.emit()
	if not reverting:
		option_upgraded.emit(weapon_id, option_key, int(target.coin_cost))
	refresh_ui()
	return true


func open_buy_coin_modal() -> void:
	if active_modal != "":
		return
	_clear_toast()
	active_modal = "buy_coin"
	refresh_ui()


func confirm_buy_coin() -> bool:
	if active_modal != "buy_coin":
		return false
	var cost := state.coin_price_g()
	var err := state.buy_upgrade_coin(true)
	if err != OK:
		_show_toast("粉尘不足，无法铸造强化硬币。")
		return false
	active_modal = ""
	_start_hammer_feedback("")
	_show_toast("已购入 1 枚强化硬币")
	state_changed.emit()
	coin_purchased.emit(cost)
	refresh_ui()
	return true


func trigger_craft_or_go_upgrade() -> bool:
	if active_modal != "" or selected_blueprint_id == "":
		return false
	if state.owned_weapons.has(selected_blueprint_id):
		selected_weapon_id = selected_blueprint_id
		selected_option_key = ""
		current_view = "upgrade"
		_ensure_valid_selections(true)
		refresh_ui()
		return true

	var bp_id := selected_blueprint_id
	var cost := state.craft_price_g(bp_id)
	if state.dust_g < cost:
		var cbtn := side.find_child("CraftPrimaryButton", true, false) as ShopJuiceButton
		if cbtn != null:
			cbtn.trigger_shake()
		_show_toast("粉尘不足，开炉锻造需要 %d g。" % cost)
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
	_start_hammer_feedback("WeaponTab_" + bp_id)
	_show_toast("%s 已制作，已收入武器库。" % w_name)
	state_changed.emit()
	weapon_crafted.emit(bp_id, cost)
	refresh_ui()
	return true


func trigger_install_rune() -> bool:
	if active_modal != "" or selected_weapon_id == "" or selected_rune_slot < 0 or selected_inventory_uid == "":
		return false
	if state.get_slot_entry(selected_weapon_id, selected_rune_slot) != null:
		_show_toast("槽位已占用，请选空槽或先拆卸符文。")
		return false
	var cost := state.rune_install_cost_g()
	if state.dust_g < cost:
		_show_toast("粉尘不足，镶嵌需要 %d g。" % cost)
		return false
	var target_w := selected_weapon_id
	var target_slot := selected_rune_slot
	var target_uid := selected_inventory_uid
	if state.would_trigger_low_reserve_warning(cost):
		_open_low_reserve_modal("镶嵌符文", cost, func():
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
	_show_toast("已将「%s」镶嵌至槽位 %d。" % [r_name, slot_idx + 1])
	state_changed.emit()
	rune_installed.emit(weapon_id, slot_idx, rid, cost)
	refresh_ui()
	if current_view == "rune" and selected_weapon_id == weapon_id and slot_idx < socket_items.size():
		socket_items[slot_idx].play_equip_effect()
	return true


func trigger_remove_rune_paid() -> bool:
	if active_modal != "" or selected_weapon_id == "" or selected_rune_slot < 0:
		return false
	if state.get_slot_entry(selected_weapon_id, selected_rune_slot) == null:
		return false
	var cost := state.rune_remove_cost_g()
	if state.dust_g < cost:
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
	if refunded > 0:
		_show_toast("「%s」已放回背包，返还 %d 枚强化硬币。" % [r_name, refunded])
	else:
		_show_toast("「%s」已放回背包。" % r_name)
	state_changed.emit()
	rune_removed.emit(weapon_id, slot_idx, rid, cost, refunded)
	refresh_ui()
	return true


func open_clear_rune_modal() -> void:
	if active_modal != "" or selected_weapon_id == "" or selected_rune_slot < 0:
		return
	if state.get_slot_entry(selected_weapon_id, selected_rune_slot) == null:
		return
	active_modal = "clear_rune"
	refresh_ui()


func confirm_clear_rune_permanently() -> bool:
	if active_modal != "clear_rune":
		return false
	var entry: Variant = state.get_slot_entry(selected_weapon_id, selected_rune_slot)
	if entry == null:
		close_modal()
		return false
	var rid := String(entry.rune_id)
	if state.clear_rune_permanently(selected_weapon_id, selected_rune_slot) != OK:
		return false
	var r_name := String(CATALOG.get_rune(rid).name)
	active_modal = ""
	rune_detail_open = false
	selected_inventory_uid = ""
	_show_toast("已永久销毁槽位 %d 的「%s」晶石。" % [selected_rune_slot + 1, r_name])
	state_changed.emit()
	rune_cleared.emit(selected_weapon_id, selected_rune_slot, rid)
	refresh_ui()
	return true


func _open_low_reserve_modal(action_desc: String, cost_g: int, on_confirm: Callable) -> void:
	_pending_low_reserve_desc = action_desc
	_pending_low_reserve_cost_g = cost_g
	_pending_low_reserve_action = on_confirm
	active_modal = "low_reserve"
	refresh_ui()


func confirm_low_reserve_proceed() -> void:
	if active_modal != "low_reserve":
		return
	var cb := _pending_low_reserve_action
	active_modal = ""
	_pending_low_reserve_action = Callable()
	if cb.is_valid():
		cb.call()
	refresh_ui()


func close_modal() -> void:
	active_modal = ""
	_pending_low_reserve_action = Callable()
	refresh_ui()


# ==============================================================================
# 视图与装备展示
# ==============================================================================

func _ensure_valid_selections(prefer_unupgraded: bool = false) -> void:
	if state.owned_weapons.is_empty():
		selected_weapon_id = ""
		selected_option_key = ""
		if current_view == "rune":
			current_view = "upgrade"
	elif not state.owned_weapons.has(selected_weapon_id):
		selected_weapon_id = state.owned_weapons[0]

	if selected_weapon_id != "":
		if current_view == "rune":
			selected_rune_slot = clampi(selected_rune_slot, 0, state.get_slots(selected_weapon_id).size() - 1)
		var opts := state.list_upgrade_options(selected_weapon_id)
		var valid := false
		for opt in opts:
			if String(opt.key) == selected_option_key and (not prefer_unupgraded or not bool(opt.upgraded)):
				valid = true
				break
		if not valid:
			selected_option_key = ""
			for opt in opts:
				if not bool(opt.upgraded):
					selected_option_key = String(opt.key)
					break

	if not state.unlocked_blueprints.has(selected_blueprint_id):
		var available := state.uncrafted_blueprints()
		if available.is_empty():
			available = state.unlocked_blueprints
		selected_blueprint_id = available[0] if not available.is_empty() else ""


func refresh_ui(_animate_switch := false) -> void:
	if not item_layer.is_inside_tree():
		return
	var focus_owner := get_viewport().gui_get_focus_owner()
	var previous_focus := String(focus_owner.name) if focus_owner != null and is_ancestor_of(focus_owner) else ""
	var subject := [current_view, selected_weapon_id]
	if current_view == "craft":
		subject.append(selected_blueprint_id)
	elif current_view == "rune":
		subject.append_array([rune_detail_open, selected_rune_slot, selected_inventory_uid])
	var previous_scroll := side_scroll.scroll_vertical if subject == _reading_subject else 0
	_reading_subject = subject
	if current_view != _last_view or active_modal != "":
		_clear_hint()
		if _waiting_for_impact:
			_waiting_for_impact = false
			_impact_item = ""
			_display_dust = state.dust_g
			_display_coins = state.coins
	_last_view = current_view
	_clear_children(heading_content)
	_clear_children(side)
	_clear_children(page_actions)
	var is_rune := current_view == "rune"
	title_label.text = "符文镶嵌" if is_rune else "锻造炉"
	_update_context_label()
	_fit_top_back()
	_fit_toast()
	_build_weapon_index()
	_build_rune_notes()
	drawer.set_open(is_rune)
	if is_rune:
		drawer.display_inventory(state, selected_weapon_id, selected_inventory_uid)

	match current_view:
		"upgrade":
			_build_upgrade()
		"craft":
			_build_craft()
		"record":
			_weapon_heading()
			_section("武器效果", "", CATALOG.get_weapon(selected_weapon_id).craft_desc)
		"rune":
			_build_runes()
	_update_portrait()
	BOOK.set_side_tab(upgrade_tab, current_view != "craft")
	BOOK.set_side_tab(craft_tab, current_view == "craft")
	page_actions.visible = page_actions.get_child_count() > 0
	_layout_items()
	side_scroll.scroll_vertical = previous_scroll
	_sync_modal(previous_focus)
	if active_modal == "" and previous_focus != "" and not get_viewport().gui_get_focus_owner():
		_focus_named(previous_focus)

func _build_upgrade() -> void:
	if selected_weapon_id.is_empty():
		_heading("武器强化", "尚未持有武器。")
		return

	_weapon_heading()
	_section("强化能力")
	for opt in state.list_upgrade_options(selected_weapon_id):
		_upgrade_row(opt)
	page_actions.add_child(_action_button("OpenBuyCoinButton", "购买强化硬币", open_buy_coin_modal, "secondary", int(state.coin_price_g()), &"dust"))

func _weapon_heading() -> void:
	var title := CATALOG.get_weapon_name(selected_weapon_id)
	if current_view != "rune":
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		heading_content.add_child(line)
		var text_size := 24 if _compact else 32
		var name_label := _item_title(title, text_size, INK, current_view == "record")
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(name_label)
		var forward := current_view == "upgrade"
		var record: Button
		if forward:
			record = _tab_button("OwnedWeaponsSummaryTab", "武器效果", _show_owned_record)
			record.icon = BOOK.navigation_arrow(true)
			record.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			record.add_theme_constant_override("h_separation", 6)
			record.add_theme_font_size_override("font_size", Types.BODY)
			record.custom_minimum_size = Vector2(100 if _compact else 110, 28 if _compact else 32)
		else:
			record = _tab_button("OwnedWeaponUpgrade", BookPopup.BACK_SIGN, _open_owned_upgrade.bind(selected_weapon_id))
			BookPopup.style_back(record, "返回升级")
		record.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(record)
	else:
		_heading(title)
	var profile := state.compute_weapon_combat_profile(selected_weapon_id)
	_stats([
		["生命值", profile.hero_max_health], ["攻击", CATALOG.attack_text(profile.attack_power, profile)], ["移动", profile.hero_movement_power]
	])

func _upgrade_row(opt: Dictionary) -> void:
	var selected: bool = opt.key == selected_option_key and not opt.upgraded
	var name_id := "OptRow_" + String(opt.key).replace(":", "_")
	var button := _tab_button(name_id, "", select_upgrade_option.bind(String(opt.key)))
	_style_tab(button, selected, true)
	button.disabled = bool(opt.upgraded)
	var before: String = opt.selected_before if selected else opt.preview_before
	var after: String = opt.selected_after if selected else opt.preview_after
	if opt.upgraded:
		before = opt.upgraded_desc
		after = ""
	var description := PackedStringArray([String(opt.title)])
	if not (before + after).is_empty():
		description.append(before + after)
	description.append("已强化" if opt.upgraded else "%d 枚硬币" % int(opt.coin_cost))
	button.accessibility_name = "，".join(description)
	var wrap := PanelContainer.new()
	wrap.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(button)
	var content := MarginContainer.new()
	content.add_theme_constant_override("margin_top", 4 if _compact else 6)
	content.add_theme_constant_override("margin_bottom", 4 if _compact else 6)
	content.add_theme_constant_override("margin_left", 12)
	content.add_theme_constant_override("margin_right", 12)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(content)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 2 if _compact else 4)
	content.add_child(col)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	col.add_child(row)
	var has_description := not before.is_empty() or not after.is_empty()
	var title := _item_title(String(opt.title), 16 if _compact else 18, BODY if opt.upgraded else INK, has_description)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if opt.kind == "rune":
		row.add_child(BOOK.rune_icon(String(opt.upgrade_id), 32))
	else:
		var glyph := &"attack"
		if String(opt.upgrade_id).ends_with("_hp"):
			glyph = &"life"
		elif String(opt.upgrade_id).ends_with("_move"):
			glyph = &"move"
		row.add_child(BOOK.icon(glyph, 20 if _compact else 24))
	row.add_child(title)
	row.add_child(_upgrade_action(opt))
	side.add_child(wrap)
	if not has_description:
		button.custom_minimum_size.y = 36 if _compact else 44
		return
	var sub := RichTextLabel.new()
	sub.name = "UpgradePreview"
	sub.fit_content = true
	sub.scroll_active = false
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_font_override("normal_font", FONT)
	sub.add_theme_font_size_override("normal_font_size", Types.BODY)
	sub.add_theme_color_override("default_color", MUTED)
	sub.add_theme_constant_override("line_separation", 0)
	sub.add_text(before)
	sub.push_color(AQUA)
	sub.add_text(after)
	sub.pop()
	col.add_child(sub)
	button.custom_minimum_size.y = 45 if _compact else 59


func _upgrade_action(option: Dictionary) -> ShopJuiceButton:
	var key := String(option.key)
	var upgraded := bool(option.upgraded)
	var cost := int(option.coin_cost)
	var button := _action_button("UpgradeAction_" + key.replace(":", "_"), "撤回" if upgraded else "", _change_upgrade.bind(selected_weapon_id, key, upgraded))
	button.custom_minimum_size = Vector2(54, 32 if _compact else 36)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var content := button.get_content_root()
	var caption := content.get_node("Caption") as Label
	caption.add_theme_font_size_override("font_size", Types.BODY)
	if upgraded:
		button.tooltip_text = "撤回强化，返还投入的硬币"
	else:
		var quote := CurrencyAmount.new(&"coin", 16, 15, INK)
		quote.name = "Price"
		quote.mouse_filter = Control.MOUSE_FILTER_IGNORE
		quote.set_amount(cost)
		content.add_child(quote)
		quote.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_set_action_disabled(button, state.coins < cost)
		button.tooltip_text = "强化硬币不足" if button.disabled else "消耗 %d 枚强化硬币" % cost
	button.accessibility_name = "%s，%s" % [option.title, button.tooltip_text]
	return button


func _build_craft() -> void:
	var def := CATALOG.get_weapon(selected_blueprint_id)
	if def.is_empty():
		_heading("武器制作", "尚未解锁武器图纸。")
		return
	var crafted := state.owned_weapons.has(selected_blueprint_id)
	var count := int(def.rune_slots)
	heading_content.add_child(DescriptionTitle.new(("%s  ·  已制作" if crafted else "%s图纸") % def.name, 24 if _compact else 32, INK, FONT))
	var profile := state.compute_weapon_combat_profile(selected_blueprint_id)
	_stats([["生命值", profile.hero_max_health], ["攻击", CATALOG.attack_text(profile.attack_power, profile)], ["符文槽", count]])
	_section("武器效果", "", def.craft_desc)
	_section("制作费用")
	var cost := state.craft_price_g(selected_blueprint_id)
	_value_line("所需", cost, AQUA)
	_value_line("当前余额", state.dust_g, BODY)
	var caption := "前往武器强化" if crafted else "制作%s" % def.name
	var price := -1 if crafted else cost
	if not crafted and state.dust_g < cost:
		caption = "粉尘不足，还差"
		price = cost - state.dust_g
	var btn := _action_button("CraftPrimaryButton", caption, trigger_craft_or_go_upgrade, "primary", price, &"dust")
	_set_action_disabled(btn, not crafted and state.dust_g < cost)
	page_actions.add_child(btn)
	_space(side, 12)
	_paragraph("制作后收入武器库，可在营地装备。", MUTED, Types.BODY)

func _open_owned_upgrade(id: String) -> void:
	selected_weapon_id = id
	selected_option_key = ""
	switch_mode("upgrade")

func _build_runes() -> void:
	var inventory := state.rune_inventory
	if not rune_detail_open:
		_weapon_heading()
		var instructions := "把背包里的符文拖入上方空槽即可装备。也可以点选空槽和符文，再确认镶嵌。"
		if inventory.is_empty():
			instructions = "符文背包为空。可在营地商店购买符文。"
		elif not state.get_slots(selected_weapon_id).has(null):
			instructions = "槽位已满。点上方已装备的符文，可拆卸或清除。"
		_section("符文槽 %d" % (selected_rune_slot + 1), "", instructions)
		_space(side, 18)
		_value_line("镶嵌", state.rune_install_cost_g(), AQUA)
		_value_line("完整拆卸", state.rune_remove_cost_g(), AQUA)
		return
	var slot: Variant = state.get_slot_entry(selected_weapon_id, selected_rune_slot)
	var index := state.find_inventory_index(selected_inventory_uid)
	var installing := index >= 0
	var entry: Dictionary = inventory[index] if installing else (slot if slot != null else {})
	if entry.is_empty():
		return
	var def := CATALOG.get_rune(entry.rune_id)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	heading_content.add_child(head)
	var title := DescriptionTitle.new(def.name, 24 if _compact else 32, INK, FONT)
	var rune_stamp := BOOK.rune_icon(entry.rune_id, 32 if _compact else 48)
	head.add_child(rune_stamp)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var collapse := _tab_button("CloseRuneDetailBtn", "×", close_rune_detail)
	BookPopup.style_close(collapse)
	head.add_child(collapse)
	heading_content.add_child(_label("%s  ·  符文槽 %d" % [CATALOG.get_weapon_name(selected_weapon_id), selected_rune_slot + 1], Types.BODY, MUTED))
	var upgraded := bool(entry.get("upgraded", false))
	_section("已强化效果" if upgraded else "当前效果", "", def.upgraded_desc if upgraded else def.base_desc)
	if not upgraded:
		_section("强化后", "", def.upgraded_desc)
	if installing:
		var cost := state.rune_install_cost_g()
		var caption := "镶嵌到槽位 %d" % (selected_rune_slot + 1)
		if slot != null:
			caption = "请选择空槽"
		elif state.dust_g < cost:
			caption = "粉尘不足"
		var btn := _action_button("ConfirmInstallRuneBtn", caption, trigger_install_rune, "primary", cost, &"dust")
		_set_action_disabled(btn, slot != null or state.dust_g < cost)
		page_actions.add_child(btn)
	else:
		var cost := state.rune_remove_cost_g()
		var refund := int(entry.get("invested_coins", 0))
		if refund > 0:
			_value_line("返还", refund, AMBER, page_actions, &"coin")
		_space(side, 12)
		_paragraph("拆卸后，符文回到背包，投入的强化硬币全额返还。", MUTED, Types.BODY)
		var btn := _action_button("PaidRemoveRuneBtn", "完整拆卸" if state.dust_g >= cost else "粉尘不足", trigger_remove_rune_paid, "secondary", cost, &"dust")
		_set_action_disabled(btn, state.dust_g < cost)
		page_actions.add_child(btn)
		var clear_btn := _tab_button("FreeClearRuneLink", "免费清除（永久销毁符文）", open_clear_rune_modal)
		clear_btn.add_theme_color_override("font_color", RED)
		page_actions.add_child(clear_btn)

func _shown_weapon() -> String:
	if current_view == "craft":
		return selected_blueprint_id
	return selected_weapon_id

func _build_weapon_index() -> void:
	var crafting := current_view == "craft"
	var ids := state.unlocked_blueprints if crafting else state.owned_weapons
	for tab: ITEM_VIEW in weapon_tabs.get_children():
		if not ids.has(String(tab.name).trim_prefix("WeaponTab_")):
			_end_inspection(tab)
			weapon_tabs.remove_child(tab)
			tab.queue_free()
	var order := 0
	for id in CATALOG.WEAPON_ORDER:
		if not ids.has(id):
			continue
		var tab := weapon_tabs.get_node_or_null("WeaponTab_" + id) as ITEM_VIEW
		if tab == null:
			tab = ITEM_VIEW.new()
			tab.name = "WeaponTab_" + id
			tab.inspect_requested.connect(_inspect_item)
			tab.inspect_ended.connect(_end_inspection)
			weapon_tabs.add_child(tab)
		weapon_tabs.move_child(tab, order)
		order += 1
		var title := CATALOG.get_weapon_name(id)
		tab.show_item(ITEM_VIEW.Kind.BLUEPRINT if crafting else ITEM_VIEW.Kind.WEAPON, title, "图纸制作" if crafting else "武器升级", id, id == _shown_weapon(), _choose_index_weapon.bind(id))

func _choose_index_weapon(id: String) -> void:
	if not active_modal.is_empty():
		return
	_clear_hint()
	_clear_toast()
	rune_detail_open = false
	selected_inventory_uid = ""
	selected_rune_slot = 0
	if current_view == "craft":
		select_blueprint(id)
	else:
		current_view = "upgrade"
		select_weapon(id)

func _show_owned_record() -> void:
	current_view = "record"
	refresh_ui()

func _build_rune_notes() -> void:
	var weapon := _shown_weapon()
	var count := CATALOG.get_weapon_slot_count(weapon) if not weapon.is_empty() else 0
	var editable := current_view != "craft" and state.owned_weapons.has(weapon)
	var slots := state.get_slots(weapon) if editable else []
	diagram_title.text = CATALOG.get_weapon_name(weapon) if count > 0 else ("武器图纸" if current_view == "craft" else "武器")
	empty_diagram.text = "尚未解锁图纸" if current_view == "craft" else "尚未持有武器"
	empty_diagram.visible = count == 0
	while socket_items.size() > count:
		var old: ITEM_VIEW = socket_items.pop_back()
		_end_inspection(old)
		item_layer.remove_child(old)
		old.queue_free()
	for i in count:
		if i >= socket_items.size():
			var socket := ITEM_VIEW.new()
			socket.name = "WeaponRuneSlotBtn_%d" % i
			socket.inspect_requested.connect(_inspect_item)
			socket.inspect_ended.connect(_end_inspection)
			item_layer.add_child(socket)
			socket_items.append(socket)
		var slot := socket_items[i]
		var entry: Variant = slots[i] if i < slots.size() else null
		var id := String(entry.rune_id) if entry != null else ""
		var label := String(CATALOG.get_rune(id).name) if entry != null else "空槽"
		if entry != null and entry.get("upgraded", false):
			label += " ★"
		if current_view != "rune" or _portrait_key != weapon:
			slot.stop_equip_effect()
		slot.show_item(ITEM_VIEW.Kind.SOCKET, "槽位 %d" % (i+1), label, id, current_view == "rune" and selected_rune_slot == i, _choose_note_slot.bind(i) if editable else Callable())
		slot.set_drag_forwarding(Callable(), _can_equip_drop.bind(weapon, i), _equip_drop.bind(weapon, i))
		if entry == null:
			slot.preview_text = "打开符文背包，选择要装备的符文。"
		else:
			var rune := CATALOG.get_rune(id)
			slot.preview_text = str(rune.upgraded_desc if entry.get("upgraded", false) else rune.base_desc)

func _choose_note_slot(index: int) -> void:
	if current_view == "rune":
		select_rune_slot(index)
	else:
		open_rune_assembly(index)

func _can_equip_drop(_at: Vector2, data: Variant, weapon: String, index: int) -> bool:
	if current_view != "rune" or not active_modal.is_empty() or not data is Dictionary:
		return false
	if weapon != selected_weapon_id or not state.owned_weapons.has(weapon):
		return false
	if data.get("backpack") != drawer.get_instance_id() or data.get("state") != state.get_instance_id() or data.get("weapon") != weapon:
		return false
	var slots := state.get_slots(weapon)
	if index < 0 or index >= slots.size() or slots[index] != null:
		return false
	var uid: Variant = data.get("uid")
	return uid is String and state.find_inventory_index(uid) >= 0 and state.dust_g >= state.rune_install_cost_g()

func _equip_drop(at: Vector2, data: Variant, weapon: String, index: int) -> void:
	if not _can_equip_drop(at, data, weapon, index):
		return
	selected_rune_slot = index
	selected_inventory_uid = data.uid
	rune_detail_open = true
	trigger_install_rune()

func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN:
		_clear_hint()
		var data: Variant = get_viewport().gui_get_drag_data()
		for i in socket_items.size():
			socket_items[i].set_drop_hint(_can_equip_drop(Vector2.ZERO, data, selected_weapon_id, i))
	elif what == NOTIFICATION_DRAG_END:
		for slot in socket_items:
			slot.set_drop_hint(false)

func _update_portrait() -> void:
	var id := _shown_weapon()
	portrait.visible = not id.is_empty()
	if id == _portrait_key:
		return
	var previous := _portrait_key
	_portrait_key = id
	portrait.texture = BOOK.weapon_plate(id) if not id.is_empty() else null
	if _portrait_tween:
		_portrait_tween.kill()
	portrait.scale = Vector2.ONE
	if not previous.is_empty() and portrait.visible:
		portrait.scale = Vector2.ONE * 0.97
		_portrait_tween = create_tween()
		_portrait_tween.tween_property(portrait, "scale", Vector2.ONE, 0.19).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _layout_items() -> void:
	if not diagram_title or display_area.size.x < 1:
		return
	var tab_count := weapon_tabs.get_child_count()
	var tab_gap := 4.0
	var tab_w := minf(76, floorf((weapon_tabs.size.x - tab_gap * (tab_count-1)) / maxi(1,tab_count)))
	for i in tab_count:
		var tab: ITEM_VIEW = weapon_tabs.get_child(i)
		tab.place(Vector2(i * (tab_w+tab_gap), 0), Vector2(tab_w,weapon_tabs.size.y))
	var paper := display_area.size
	var inset := (paper * Vector2(0.108,0.09)).round()
	var heading_w := roundf(paper.x * 0.78)
	var head_h := 26.0 if _compact else 36.0
	diagram_title.add_theme_font_size_override("font_size", Types.HEADING)
	diagram_title.position = inset
	diagram_title.size = Vector2(heading_w,head_h)
	diagram_rule.position = inset + Vector2(0,head_h)
	diagram_rule.size = Vector2(heading_w,4)
	empty_diagram.position = inset + Vector2(0,head_h+12)
	empty_diagram.size = Vector2(heading_w,42)
	_layout_diagram()

func _layout_diagram() -> void:
	var paper := display_area.size
	diagram_title.position.y = roundf(paper.y * lerpf(0.09, 0.052, drawer.reveal))
	diagram_rule.position.y = diagram_title.position.y + diagram_title.size.y
	var top := roundf(paper.y * 0.052) + diagram_title.size.y + 8
	var room := maxf(1, drawer.position.y - 6 - top)
	var closed_scale := maxf(1,floorf(minf(paper.x*0.52/64.0,paper.y*0.72/128.0)))
	var open_scale := maxf(1, minf(closed_scale, floorf(room / 122.0)))
	portrait.size = (Vector2(64,128) * lerpf(closed_scale, open_scale, drawer.reveal)).round()
	portrait.pivot_offset = portrait.size * 0.5
	var center_y := lerpf(paper.y*0.506, top+room*0.5, drawer.reveal)
	portrait.position = (Vector2(paper.x*0.34, center_y) - portrait.pivot_offset).round()
	for i in socket_items.size():
		var slot := socket_items[i]
		var short := drawer.opened or drawer.reveal > 0.01
		var lane := room/socket_items.size()
		var closed_box := minf(paper.y*0.26, 140)
		var open_box := minf(lane-6, 85 if _compact else 104)
		var box := Vector2(minf(paper.x * 0.34, 132), lerpf(closed_box, open_box, drawer.reveal))
		slot.set_socket_condensed(short)
		slot.place(Vector2(paper.x*0.735-box.x*0.5,0),box)
		var closed_y := paper.y*0.48 if socket_items.size()==1 else paper.y*(0.33 if i==0 else 0.635)
		var open_y := top + lane*(i+0.5) - (11 if _compact else 13)
		var target_y := roundf(lerpf(closed_y,open_y,drawer.reveal))
		slot.position.y = roundf(target_y - slot.empty_slot.get_rect().get_center().y)

func _build_modal() -> void:
	modal_backdrop.name = "Confirmation"
	modal_backdrop.z_index = 40
	ui_stage.add_child(modal_backdrop)
	modal_backdrop.color = Color(0.07, 0.08, 0.05, 0.67)
	modal_backdrop.hide()
	modal_backdrop.dismiss_requested.connect(close_modal)
	modal_card.mouse_filter = Control.MOUSE_FILTER_STOP
	modal_card.add_theme_stylebox_override("panel", BOOK.style(&"receipt", &"normal", 26, 22))
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal_backdrop.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.add_child(modal_card)
	modal_body.add_theme_constant_override("separation", 14)
	modal_card.add_child(modal_body)

func _sync_modal(previous_focus: String) -> void:
	var newly_opened := active_modal != "" and _built_modal == ""
	var closed := active_modal == "" and _built_modal != ""
	if newly_opened:
		_modal_return_focus = previous_focus
	_built_modal = active_modal
	modal_backdrop.visible = active_modal != ""
	main.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_ENABLED if active_modal.is_empty() else Control.FOCUS_BEHAVIOR_DISABLED
	if active_modal == "":
		if closed:
			_focus_named(_modal_return_focus)
		return
	_clear_children(modal_body)
	var title := ""
	var message := ""
	var detail := ""
	var price := -1
	var accept := ""
	var cancel := "取消"
	var confirm_id := ""
	var enabled := true
	var confirm := Callable()
	match active_modal:
		"buy_coin":
			var cost := state.coin_price_g()
			title = "购买强化硬币"
			price = cost
			enabled = state.dust_g >= cost
			detail = "支付后余额  %d g → %d g" % [state.dust_g, state.dust_g - cost] if enabled else "余额 %d g，还差 %d g。" % [state.dust_g, cost - state.dust_g]
			if state.would_trigger_low_reserve_warning(cost):
				detail += "\n余额将低于下次税额 %d g 的 %d%%。" % [state.next_tax_g(), state.economy.warning_percent]
			accept = "支付"
			confirm_id = "ModalConfirmBuyCoinButton"
			confirm = confirm_buy_coin
		"clear_rune":
			var rune: Variant = state.get_slot_entry(selected_weapon_id, selected_rune_slot)
			if rune == null:
				close_modal()
				return
			title = "永久清除%s？" % CATALOG.get_rune(rune.rune_id).name
			message = "%s  ·  槽位 %d" % [CATALOG.get_weapon_name(selected_weapon_id), selected_rune_slot + 1]
			detail = "此符文会被销毁。"
			if int(rune.invested_coins) > 0:
				detail += "投入的 %d 枚强化硬币也会失去。" % int(rune.invested_coins)
			cancel = "保留符文"
			accept = "永久清除"
			confirm_id = "ModalConfirmClearButton"
			confirm = confirm_clear_rune_permanently
		"low_reserve":
			title = "税收储备提醒"
			message = _pending_low_reserve_desc
			price = _pending_low_reserve_cost_g
			detail = "余额 %d g → %d g，低于下次税额 %d g 的 %d%%。" % [
				state.dust_g, state.dust_g - _pending_low_reserve_cost_g, state.next_tax_g(), state.economy.warning_percent]
			accept = "继续支付"
			confirm_id = "ModalContinuePayButton"
			confirm = confirm_low_reserve_proceed
	var header := HBoxContainer.new()
	modal_body.add_child(header)
	var heading := DescriptionTitle.new(title, 28, RED if active_modal == "clear_rune" else INK, FONT)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	var close := Button.new()
	close.name = "ModalCloseButton"
	BookPopup.style_close(close)
	close.pressed.connect(close_modal)
	header.add_child(close)
	_rule(modal_body)
	if active_modal == "buy_coin":
		_value_line("获得", 1, INK, modal_body, &"coin")
	else:
		modal_body.add_child(_label(message, Types.EMPHASIS, BODY))
	var detail_text := _label(detail, Types.BODY, MUTED)
	detail_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	modal_body.add_child(detail_text)
	_space(modal_body, 2)
	var modal_buttons := HBoxContainer.new()
	modal_buttons.add_theme_constant_override("separation", 12)
	modal_body.add_child(modal_buttons)
	var cancel_btn := _action_button("ModalCancelButton", cancel, close_modal, "back")
	var confirm_btn := _action_button(confirm_id, accept, confirm, "danger" if active_modal == "clear_rune" else "primary", price)
	_set_action_disabled(confirm_btn, not enabled)
	for button in [cancel_btn, confirm_btn]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		modal_buttons.add_child(button)
	BookPopup.focus_loop([close, cancel_btn, confirm_btn] if enabled else [close, cancel_btn])
	modal_card.custom_minimum_size.x = minf(450, ui_stage.size.x - 32)
	if not settings_overlay.visible: cancel_btn.grab_focus()

func _focus_named(id: String) -> void:
	if id == "":
		return
	var target := main.find_child(id, true, false) as Control
	if target == null or not target.is_visible_in_tree() or target.get_focus_mode_with_override() == Control.FOCUS_NONE:
		return
	if (target is BaseButton or target is ShopJuiceButton) and target.disabled:
		return
	target.grab_focus()

func _section(title: String, trailing := "", description := "") -> void:
	if side.get_child_count() > 0:
		_space(side, 12 if _compact else 18)
		_rule(side)
		_space(side, 12)
	var row := HBoxContainer.new()
	side.add_child(row)
	var heading := _item_title(title, 22, INK, not description.is_empty())
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(heading)
	if trailing != "":
		row.add_child(_label(trailing, Types.CAPTION, MUTED))
	_space(side, 8)
	if not description.is_empty():
		_paragraph(description)

func _heading(title: String, description := "") -> void:
	heading_content.add_child(_item_title(title, Types.HEADING, INK, not description.is_empty()))
	if not description.is_empty():
		_paragraph(description)

func _item_title(title: String, font_size: int, ink: Color, has_description: bool) -> Control:
	if has_description:
		return DescriptionTitle.new(title, font_size, ink, FONT)
	return _label(title, font_size, ink)

func _stats(items: Array) -> void:
	var marks := {"生命值": &"life", "攻击": &"attack", "移动": &"move", "符文槽": &"rim"}
	for item in items:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 7 if _compact else 10)
		heading_content.add_child(row)
		row.add_child(BOOK.icon(marks[item[0]], 20 if _compact else 25))
		row.add_child(_label(item[0], Types.BODY, BODY))
		var rule := ColorRect.new()
		rule.color = Color("#cdbd9b")
		rule.custom_minimum_size.y = 1
		rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(rule)
		row.add_child(_label(str(item[1]), Types.EMPHASIS, INK))

func _value_line(title: String, value: int, color: Color, parent: VBoxContainer = null, currency := &"dust") -> void:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 34
	var label := _label(title, Types.BODY, BODY)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var amount := CurrencyAmount.new(currency, 16, 19, color)
	amount.set_amount(value)
	row.add_child(amount)
	(parent if parent != null else side).add_child(row)

func _paragraph(text: String, color := BODY, font_size := Types.BODY) -> void:
	var label := _label(text, font_size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_constant_override("line_spacing", 3)
	side.add_child(label)

func _space(parent: Container, pixels: float) -> void:
	var gap := Control.new()
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.custom_minimum_size = Vector2(pixels, 0) if parent is HBoxContainer else Vector2(0, pixels)
	parent.add_child(gap)

func _rule(parent: Container) -> void:
	var line := NinePatchRect.new()
	BOOK.set_rule(line)
	line.custom_minimum_size.y = 5
	parent.add_child(line)

func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

func _box(fill: Color, px := 0, py := 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.anti_aliasing = false
	style.content_margin_left = px
	style.content_margin_right = px
	style.content_margin_top = py
	style.content_margin_bottom = py
	return style

func _style_tab(button: Button, selected: bool, list_item := false) -> void:
	var family: StringName = &"entry" if list_item else &"annotation"
	for key in [&"font_color", &"font_focus_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color"]:
		button.add_theme_color_override(key, INK)
	button.add_theme_color_override("font_disabled_color", MUTED)
	for state_name: StringName in [&"normal", &"hover", &"pressed"]:
		button.add_theme_stylebox_override(state_name, BOOK.style(family, &"selected" if selected else state_name, 10, 4))
	button.add_theme_stylebox_override("hover_pressed", button.get_theme_stylebox("pressed"))
	button.add_theme_stylebox_override("disabled", BOOK.style(family, &"disabled", 10, 4))
	button.add_theme_stylebox_override("focus", BOOK.style(&"focus", &"normal", 10, 4))

func _tab_button(id: String, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.name = id
	button.text = text
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.custom_minimum_size.y = 36
	button.add_theme_font_override("font", FONT)
	button.add_theme_font_size_override("font_size", Types.EMPHASIS)
	button.add_theme_color_override("font_color", BODY)
	button.add_theme_color_override("font_hover_color", INK)
	button.add_theme_color_override("font_pressed_color", INK)
	button.add_theme_color_override("font_disabled_color", MUTED.darkened(0.22))
	_style_tab(button, false)
	button.pressed.connect(action)
	return button

func _action_button(id: String, caption: String, action: Callable, kind := "primary", price := -1, currency: StringName = &"dust") -> ShopJuiceButton:
	var button := NAV_BUTTON.new()
	button.name = id
	button.depth_px = 0
	button.hover_tilt_deg = 0
	button.custom_minimum_size.y = (44 if _compact else 48) if kind != "back" else 40
	match kind:
		"primary":
			button.skin_family = &"brass"
			button.set_colors(CAMP_PALETTE.HERO_BORDER, CAMP_PALETTE.HERO_BASE, INK, CAMP_PALETTE.HERO_FACE)
		"danger":
			button.skin_family = &"wax"
			button.set_colors(CAMP_PALETTE.WARN_FACE, INK, CAMP_PALETTE.TEXT_PRIMARY, CAMP_PALETTE.WARN_BORDER)
		"back":
			button.skin_family = &"clasp"
			button.set_colors(Color("#e8d8b8"), CAMP_PALETTE.WALNUT_BASE, INK, Color("#948163"))
		"secondary":
			button.skin_family = &"leather"
			button.set_colors(CAMP_PALETTE.WALNUT_FACE, CAMP_PALETTE.WALNUT_BASE, CAMP_PALETTE.TEXT_PRIMARY, CAMP_PALETTE.BRASS_SUBTLE)
	var font_size := Types.EMPHASIS if kind == "primary" else Types.BODY
	var label := _label(caption, font_size, button.text_color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.name = "Caption"
	button.accessibility_name = caption
	if kind == "back":
		var row := HBoxContainer.new()
		row.name = "BackContent"
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 4)
		button.get_content_root().add_child(row)
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var arrow := TextureRect.new()
		arrow.name = "BackArrow"
		arrow.texture = BOOK.navigation_arrow(false)
		arrow.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(arrow)
		row.add_child(label)
	else:
		button.get_content_root().add_child(label)
		label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if price >= 0:
		var inset := 18 if _compact else 24
		var amount := CurrencyAmount.new(currency, 16, font_size, button.text_color)
		amount.name = "Price"
		amount.set_amount(price)
		button.add_child(amount)
		amount.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
		amount.offset_right = -inset
		amount.offset_left = -inset - ceilf(amount.get_combined_minimum_size().x)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		label.offset_left = inset
		label.offset_right = amount.offset_left - 6
		button.accessibility_name = "%s，%s" % [caption, amount.accessibility_name]
	button.pressed.connect(action)
	return button

func _set_action_disabled(button: ShopJuiceButton, disabled: bool) -> void:
	button.set_disabled_state(disabled)
	var caption: Label = button.get_content_root().get_node("Caption")
	caption.add_theme_color_override("font_color", INK if disabled else button.text_color)
	var amount := button.get_node_or_null("Price") as CurrencyAmount
	if amount:
		amount.set_ink(INK if disabled else button.text_color)

func _show_toast(msg: String) -> void:
	toast_lbl.text = msg
	_fit_toast()
	toast_timer = 2.6
	toast.modulate.a = 1
	toast.show()

func _fit_toast() -> void:
	var left := top_back_btn.position.x + top_back_btn.size.x + 7
	var right := title_plaque.position.x - 5
	var font_size := Types.BODY
	toast_lbl.add_theme_font_size_override("font_size",font_size)
	var natural := FONT.get_string_size(toast_lbl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var width := clampf(ceilf(natural.x) + 2.0, 1, maxf(1, minf(400, right - left - 32)))
	var wraps := natural.x > width
	toast_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wraps else TextServer.AUTOWRAP_OFF
	var height := FONT.get_multiline_string_size(toast_lbl.text, HORIZONTAL_ALIGNMENT_LEFT, width, font_size).y if wraps else natural.y
	toast.size = Vector2(width + 32, ceilf(height) + 12)
	toast.position = Vector2(roundf((left + right - toast.size.x) * 0.5), roundf((header.size.y - toast.size.y) * 0.5))

func _clear_toast() -> void:
	toast_timer = 0
	toast.hide()

func _clear_children(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()
