extends Control
## 营地锻造炉。工作台的 2D 陈列与操作区共用 ForgeState 的武器、槽位、库存和价格。

signal return_to_camp_requested
signal back_requested
signal state_changed
signal option_upgraded(weapon_id: String, option_key: String, coin_cost: int)
signal coin_purchased(cost_g: int)
signal weapon_crafted(weapon_id: String, cost_g: int)
signal rune_installed(weapon_id: String, slot_idx: int, rune_id: String, cost_g: int)
signal rune_removed(weapon_id: String, slot_idx: int, rune_id: String, cost_g: int, refunded_coins: int)
signal rune_cleared(weapon_id: String, slot_idx: int, rune_id: String)

const CATALOG := preload("res://forge/forge_catalog.gd")
const FORGE_BG := preload("res://forge/forge_background.gd")
const NAV_BUTTON := preload("res://camp/camp_nav_button.gd")
const FONT := preload("res://camp/art/fonts/ark-pixel-12px-proportional-zh_hans.ttf")
const DESIGN_SIZE := Vector2(1280, 720)
const OWNED_TAB_KEY := "__owned_list__"
const INK := Color("#fff5dd")
const BODY := Color("#e1d5c7")
const MUTED := Color("#c0b3a6")
const AMBER := Color("#efd092")
const AQUA := Color("#a9dcd5")
const RED := Color("#ffb0a3")
const SLATE := Color("#393b39")
const HEADER := Color("#29312b")
const FOOTER := Color("#332e2c")
const LINE := Color("#5b5952")
const CLAY := Color("#924840")
const HOVER := Color("#504e46")
const SELECTED := Color("#684a40")

var state := ForgeState.create_default()
var current_view := "upgrade"
var selected_weapon_id := "weapon_sword"
var selected_option_key := ""
var selected_blueprint_id := "weapon_hammer"
var just_crafted_weapon_id := ""
var selected_rune_slot := 0
var selected_inventory_uid := ""
var rune_detail_open := false
var active_modal := ""
var _pending_low_reserve_action := Callable()
var _pending_low_reserve_cost_g := 0
var _pending_low_reserve_desc := ""
var inventory_page := 0

var ui_stage := Control.new()
var main := Control.new()
var header := Panel.new()
var workshop := Control.new()
var forge_bg := FORGE_BG.new()
var shelf_hits := Control.new()
var rail := Panel.new()
var side_scroll := ScrollContainer.new()
var side := VBoxContainer.new()
var footer := Panel.new()
var tab_scroll := ScrollContainer.new()
var tabs := HBoxContainer.new()
var top_back_btn: ShopJuiceButton
var top_back_lbl: Label
var title_label: Label
var context_label: Label
var mode_switch_holder := HBoxContainer.new()
var mode_upgrade_btn: Button
var mode_craft_btn: Button
var wallet_card := HBoxContainer.new()
var dust_value_lbl: Label
var coin_value_lbl: Label
var toast := PanelContainer.new()
var toast_lbl: Label
var toast_timer := 0.0

var modal_backdrop := ColorRect.new()
var modal_card := PanelContainer.new()
var modal_body := VBoxContainer.new()
var _compact := false
var _modal_return_focus := ""
var _built_modal := ""
var _last_view := ""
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
	resized.connect(_fit_ui)
	_fit_ui()
	refresh_ui()

func _build_layout() -> void:
	workshop.name = "Workshop"
	workshop.clip_contents = true
	main.add_child(workshop)
	workshop.add_child(forge_bg)
	shelf_hits.name = "RuneSlots"
	shelf_hits.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shelf_hits.mouse_filter = Control.MOUSE_FILTER_IGNORE
	workshop.add_child(shelf_hits)

	rail.name = "ForgeDetails"
	rail.add_theme_stylebox_override("panel", _box(SLATE))
	main.add_child(rail)
	side_scroll.name = "DetailsScroll"
	side_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side_scroll.follow_focus = true
	var bar := side_scroll.get_v_scroll_bar()
	bar.add_theme_stylebox_override("scroll", _box(Color.TRANSPARENT, 3))
	for key in ["grabber", "grabber_highlight", "grabber_pressed"]:
		bar.add_theme_stylebox_override(key, _box(LINE, 3))
	rail.add_child(side_scroll)
	side.add_theme_constant_override("separation", 0)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side_scroll.add_child(side)

	footer.add_theme_stylebox_override("panel", _box(FOOTER))
	main.add_child(footer)
	tabs.name = "WorkbenchTabs"
	tabs.add_theme_constant_override("separation", 6)
	tab_scroll.name = "TabScroll"
	tab_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tab_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	tab_scroll.follow_focus = true
	footer.add_child(tab_scroll)
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tab_scroll.add_child(tabs)

	header.add_theme_stylebox_override("panel", _box(HEADER))
	main.add_child(header)
	top_back_btn = _action_button("TopBackButton", "返回营地", _on_top_back_pressed, "back")
	top_back_lbl = top_back_btn.get_content_root().get_child(0)
	header.add_child(top_back_btn)
	title_label = _label("锻造炉", 26, INK)
	context_label = _label("", 14, MUTED)
	header.add_child(title_label)
	header.add_child(context_label)

	mode_switch_holder.name = "ModeSwitchBar"
	mode_switch_holder.add_theme_constant_override("separation", 4)
	header.add_child(mode_switch_holder)
	mode_upgrade_btn = _tab_button("ModeUpgradeTab", "武器强化", switch_mode.bind("upgrade"))
	mode_craft_btn = _tab_button("ModeCraftTab", "图纸制作", switch_mode.bind("craft"))
	mode_switch_holder.add_child(mode_upgrade_btn)
	mode_switch_holder.add_child(mode_craft_btn)

	wallet_card.name = "Wallet"
	wallet_card.alignment = BoxContainer.ALIGNMENT_END
	wallet_card.add_theme_constant_override("separation", 8)
	header.add_child(wallet_card)
	wallet_card.add_child(_make_crystal_icon(16))
	wallet_card.add_child(_label("粉尘", 14, BODY))
	dust_value_lbl = _label("", 24, AQUA)
	wallet_card.add_child(dust_value_lbl)
	_space(wallet_card, 6)
	wallet_card.add_child(_make_coin_icon(16))
	wallet_card.add_child(_label("硬币", 14, BODY))
	coin_value_lbl = _label("", 24, AMBER)
	wallet_card.add_child(coin_value_lbl)

	toast.name = "TransactionFeedback"
	toast.add_theme_stylebox_override("panel", _box(HEADER, 12, 6))
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_lbl = _label("", 16, INK)
	toast_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast.add_child(toast_lbl)
	toast.hide()
	main.add_child(toast)

func _fit_ui() -> void:
	var avail := size.max(Vector2.ONE)
	var ui_zoom := maxf(1, minf(avail.x / DESIGN_SIZE.x, avail.y / DESIGN_SIZE.y))
	ui_zoom = minf(ui_zoom, minf(avail.x / 800.0, avail.y / 540.0))
	ui_stage.scale = Vector2.ONE * ui_zoom
	ui_stage.size = avail / ui_zoom
	var extent := ui_stage.size
	var compact := extent.x < 1050
	var layout_changed := _compact != compact
	_compact = compact
	var margin := 16.0 if compact else 28.0
	var head_h := 66.0 if compact else 76.0
	var foot_h := 60.0 if compact else 70.0
	var rail_w := clampf(roundf(extent.x * 0.36), 320, 458)
	var room_w := extent.x - rail_w

	header.size = Vector2(extent.x, head_h)
	top_back_btn.position = Vector2(margin, (head_h - 40.0) * 0.5)
	top_back_btn.size = Vector2(88 if compact else 108, 40)
	var tx := top_back_btn.position.x + top_back_btn.size.x + (12.0 if compact else 20.0)
	title_label.position = Vector2(tx, 5 if compact else 10)
	context_label.position = Vector2(tx, 37 if compact else 43)
	_update_context_label()
	var tab_w := 91 if compact else 122
	for button in [mode_upgrade_btn, mode_craft_btn]:
		button.custom_minimum_size = Vector2(tab_w, 40)
	mode_switch_holder.position = Vector2(roundf((extent.x - 2 * tab_w - 4) * 0.5), (head_h - 40.0) * 0.5)
	wallet_card.position = Vector2(extent.x - margin - 226, (head_h - 34.0) * 0.5)
	wallet_card.size = Vector2(226, 34)
	workshop.position = Vector2(0, head_h)
	workshop.size = Vector2(room_w, extent.y - head_h - foot_h)
	forge_bg.fit_to_area(workshop.size)

	rail.position = Vector2(room_w, head_h)
	rail.size = Vector2(rail_w, extent.y - head_h)
	side_scroll.position = Vector2(margin, _side_margin())
	side_scroll.size = rail.size - Vector2(margin * 2, _side_margin() * 2)
	footer.position = Vector2(0, extent.y - foot_h)
	footer.size = Vector2(room_w, foot_h)
	tab_scroll.position = Vector2(margin, (foot_h - 42) * 0.5)
	tab_scroll.size = Vector2(room_w - 2 * margin, 42)
	toast.position = Vector2(12, head_h + 12)
	toast.size.x = minf(room_w - 24, 410)
	_layout_shelf_hits()
	if layout_changed and _last_view != "":
		refresh_ui()

func _update_context_label() -> void:
	var format := "阶段 %d · 税额 %d g" if ui_stage.size.x < 1050 else "第 %d 阶段  ·  下次税额 %d g"
	context_label.text = format % [state.stage, state.next_tax_g()]

func _side_margin() -> float:
	return 16.0 if ui_stage.size.x < 1050 else 28.0

func _process(delta: float) -> void:
	var blend := 1.0 - exp(-15.0 * delta)
	_display_dust = lerpf(_display_dust, state.dust_g, blend)
	_display_coins = lerpf(_display_coins, state.coins, blend)
	dust_value_lbl.text = "%d g" % roundi(_display_dust)
	coin_value_lbl.text = str(roundi(_display_coins))
	if toast_timer > 0:
		toast_timer = maxf(0, toast_timer - delta)
		toast.modulate.a = minf(1, toast_timer * 4.0)
		toast.visible = toast_timer > 0

func _unhandled_key_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		handle_escape_step()
		get_viewport().set_input_as_handled()

func handle_escape_step() -> bool:
	if active_modal != "":
		close_modal()
	elif current_view == "rune" and rune_detail_open:
		close_rune_detail()
	elif current_view == "rune":
		close_rune_assembly()
	else:
		return_to_camp_requested.emit()
		back_requested.emit()
	return true

func bind_state(new_state: ForgeState) -> void:
	if new_state == null:
		return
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
		return_to_camp_requested.emit()
		back_requested.emit()

func switch_mode(mode: String) -> void:
	if active_modal != "" or mode not in ["upgrade", "craft"]:
		return
	active_modal = ""
	just_crafted_weapon_id = ""
	_clear_toast()
	current_view = mode
	inventory_page = 0
	_ensure_valid_selections()
	refresh_ui(true)


func select_weapon(weapon_id: String) -> void:
	if active_modal != "" or not state.owned_weapons.has(weapon_id):
		return
	selected_weapon_id = weapon_id
	selected_option_key = ""
	_ensure_valid_selections(true)
	refresh_ui(false)
	if forge_bg != null:
		forge_bg.trigger_weapon_pop(0.14)


func select_upgrade_option(opt_key: String) -> void:
	if active_modal != "":
		return
	selected_option_key = opt_key
	refresh_ui(false)


func select_blueprint(blueprint_id: String) -> void:
	if active_modal != "":
		return
	if blueprint_id != OWNED_TAB_KEY and not state.unlocked_blueprints.has(blueprint_id):
		return
	selected_blueprint_id = blueprint_id
	refresh_ui(false)


func open_rune_assembly(focus_slot: int = 0) -> void:
	if active_modal != "" or selected_weapon_id == "":
		return
	var slots := state.get_slots(selected_weapon_id)
	if slots.is_empty():
		return
	active_modal = ""
	_clear_toast()
	current_view = "rune"
	inventory_page = 0
	selected_rune_slot = clampi(focus_slot, 0, slots.size() - 1)
	selected_inventory_uid = ""
	rune_detail_open = (slots[selected_rune_slot] != null)
	refresh_ui(true)


func close_rune_assembly() -> void:
	active_modal = ""
	rune_detail_open = false
	selected_inventory_uid = ""
	current_view = "upgrade"
	_ensure_valid_selections()
	refresh_ui(true)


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
	refresh_ui(false)


func select_inventory_rune(rune_uid: String) -> void:
	if active_modal != "" or state.find_inventory_index(rune_uid) < 0:
		return
	selected_inventory_uid = rune_uid
	inventory_page = floori(state.find_inventory_index(rune_uid) / 2.0)
	rune_detail_open = true
	refresh_ui(false)


func close_rune_detail() -> void:
	rune_detail_open = false
	selected_inventory_uid = ""
	refresh_ui(false)


func trigger_selected_upgrade() -> bool:
	if active_modal != "" or selected_weapon_id == "" or selected_option_key == "":
		return false
	var opts := state.list_upgrade_options(selected_weapon_id)
	var target: Dictionary = {}
	for opt in opts:
		if String(opt.key) == selected_option_key:
			target = opt
			break
	if target.is_empty() or bool(target.upgraded):
		return false

	var cost := int(target.coin_cost)
	if state.coins < cost:
		var ubtn := side.find_child("ConfirmUpgradeButton", true, false) as ShopJuiceButton
		if ubtn != null:
			ubtn.trigger_shake()
		_show_toast("强化硬币不足，可先购买硬币。")
		return false

	var err := state.upgrade_option(selected_weapon_id, selected_option_key)
	if err != OK:
		return false

	if forge_bg != null:
		forge_bg.play_forge_strike()
		forge_bg.trigger_weapon_pop(0.26)
	_show_toast("已强化 · %s" % String(target.title))

	_ensure_valid_selections(true)
	state_changed.emit()
	option_upgraded.emit(selected_weapon_id, String(target.key), cost)
	refresh_ui(false)
	return true


func open_buy_coin_modal() -> void:
	if active_modal != "":
		return
	_clear_toast()
	active_modal = "buy_coin"
	refresh_ui(false)


func confirm_buy_coin() -> bool:
	if active_modal != "buy_coin":
		return false
	var cost := state.coin_price_g()
	var err := state.buy_upgrade_coin(true)
	if err != OK:
		_show_toast("粉尘不足，无法铸造强化硬币。")
		return false
	active_modal = ""
	if forge_bg != null:
		forge_bg.play_forge_strike()
	_show_toast("已购入 1 枚强化硬币")
	state_changed.emit()
	coin_purchased.emit(cost)
	refresh_ui(false)
	return true


func trigger_craft_or_go_upgrade() -> bool:
	if active_modal != "" or selected_blueprint_id == "" or selected_blueprint_id == OWNED_TAB_KEY:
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
	just_crafted_weapon_id = bp_id
	if forge_bg != null:
		forge_bg.play_forge_strike()
		forge_bg.trigger_weapon_pop(0.30)
	_show_toast("%s 已制作，已收入武器库。" % w_name)
	state_changed.emit()
	weapon_crafted.emit(bp_id, cost)
	refresh_ui(false)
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
	if forge_bg != null:
		forge_bg.trigger_weapon_pop(0.18)
	_show_toast("已将「%s」镶嵌至槽位 %d。" % [r_name, slot_idx + 1])
	state_changed.emit()
	rune_installed.emit(weapon_id, slot_idx, rid, cost)
	refresh_ui(false)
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
		_show_toast("已取下「%s」回符文匣，全额返还 %d 枚强化硬币。" % [r_name, refunded])
	else:
		_show_toast("已取下「%s」回符文匣。" % r_name)
	state_changed.emit()
	rune_removed.emit(weapon_id, slot_idx, rid, cost, refunded)
	refresh_ui(false)
	return true


func open_clear_rune_modal() -> void:
	if active_modal != "" or selected_weapon_id == "" or selected_rune_slot < 0:
		return
	if state.get_slot_entry(selected_weapon_id, selected_rune_slot) == null:
		return
	active_modal = "clear_rune"
	refresh_ui(false)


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
	refresh_ui(false)
	return true


func _open_low_reserve_modal(action_desc: String, cost_g: int, on_confirm: Callable) -> void:
	_pending_low_reserve_desc = action_desc
	_pending_low_reserve_cost_g = cost_g
	_pending_low_reserve_action = on_confirm
	active_modal = "low_reserve"
	refresh_ui(false)


func confirm_low_reserve_proceed() -> void:
	if active_modal != "low_reserve":
		return
	var cb := _pending_low_reserve_action
	active_modal = ""
	_pending_low_reserve_action = Callable()
	if cb.is_valid():
		cb.call()
	refresh_ui(false)


func close_modal() -> void:
	active_modal = ""
	_pending_low_reserve_action = Callable()
	refresh_ui(false)


# ==============================================================================
# 实景无框化视图构建
# ==============================================================================

func _ensure_valid_selections(prefer_unupgraded: bool = false) -> void:
	if state.owned_weapons.is_empty():
		selected_weapon_id = ""
	elif not state.owned_weapons.has(selected_weapon_id):
		selected_weapon_id = state.owned_weapons[0]

	if selected_weapon_id != "":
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

	var uncrafted := state.uncrafted_blueprints()
	if selected_blueprint_id == OWNED_TAB_KEY:
		return
	if just_crafted_weapon_id != "" and selected_blueprint_id == just_crafted_weapon_id:
		return
	if not uncrafted.has(selected_blueprint_id):
		selected_blueprint_id = uncrafted[0] if not uncrafted.is_empty() else OWNED_TAB_KEY


func refresh_ui(animate_switch := false) -> void:
	if not shelf_hits.is_inside_tree():
		return
	var focus_owner := get_viewport().gui_get_focus_owner()
	var previous_focus := String(focus_owner.name) if focus_owner != null and is_ancestor_of(focus_owner) else ""
	var previous_scroll := side_scroll.scroll_vertical if current_view == _last_view else 0
	_last_view = current_view
	_clear_children(side)
	_clear_children(shelf_hits)
	_clear_children(tabs)
	var is_rune := current_view == "rune"
	title_label.text = "符文镶嵌" if is_rune else "锻造炉"
	_update_context_label()
	top_back_lbl.text = "返回强化" if is_rune else "返回营地"
	mode_switch_holder.visible = not is_rune
	_style_tab(mode_upgrade_btn, current_view == "upgrade")
	_style_tab(mode_craft_btn, current_view == "craft")

	match current_view:
		"upgrade":
			_build_upgrade(animate_switch)
		"craft":
			_build_craft(animate_switch)
		"rune":
			_build_runes()
	_layout_shelf_hits()
	side_scroll.scroll_vertical = previous_scroll
	_sync_modal(previous_focus)
	if active_modal == "" and previous_focus != "" and not get_viewport().gui_get_focus_owner():
		_focus_named(previous_focus)

func _build_upgrade(animate: bool) -> void:
	var slot_count := CATALOG.get_weapon_slot_count(selected_weapon_id)
	forge_bg.set_hero_weapon(selected_weapon_id, false, animate)
	forge_bg.set_workbench_box_layout("upgrade", slot_count, 0)
	_footer_label("持有武器")
	for id in state.owned_weapons:
		var button := _tab_button("WeaponTab_" + id, CATALOG.get_weapon_name(id), select_weapon.bind(id))
		_style_tab(button, id == selected_weapon_id)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.add_child(button)
	if selected_weapon_id.is_empty():
		_heading("武器强化")
		_paragraph("尚未持有武器。解锁图纸后可制作。")
		return

	_weapon_heading()
	_section("强化能力", "每项限 1 次")
	var options := state.list_upgrade_options(selected_weapon_id)
	var selected: Dictionary = {}
	for opt in options:
		if opt.key == selected_option_key and not opt.upgraded:
			selected = opt
		_upgrade_row(opt)

	var can_pay := not selected.is_empty() and state.coins >= int(selected.coin_cost)
	var caption := "强化所选能力"
	if state.are_all_options_upgraded(selected_weapon_id):
		caption = "已全部强化"
	elif not selected.is_empty():
		caption = "强化所选能力  ·  %d 枚" % int(selected.coin_cost) if can_pay else "硬币不足  ·  需 %d 枚" % int(selected.coin_cost)
	_space(side, 18)
	var primary := _action_button("ConfirmUpgradeButton", caption, trigger_selected_upgrade)
	primary.set_disabled_state(not can_pay)
	side.add_child(primary)
	_space(side, 8)
	side.add_child(_action_button("OpenBuyCoinButton", "购买强化硬币  ·  %d g / 枚" % state.coin_price_g(), open_buy_coin_modal, "secondary"))
	_space(side, 12)
	_paragraph("完整拆卸符文会返还投入的强化硬币。", MUTED, 15)
	for i in slot_count:
		_weapon_slot(i, false)

func _weapon_heading() -> void:
	_heading(CATALOG.get_weapon_name(selected_weapon_id))
	var profile := state.compute_weapon_combat_profile(selected_weapon_id)
	_stats([
		["攻击", profile.attack_power], ["生命", profile.hero_max_health], ["移动", profile.hero_movement_power]
	])

func _upgrade_row(opt: Dictionary) -> void:
	var selected: bool = opt.key == selected_option_key and not opt.upgraded
	var name_id := "OptRow_" + String(opt.key).replace(":", "_")
	var button := _tab_button(name_id, "", select_upgrade_option.bind(String(opt.key)))
	_style_tab(button, selected, true)
	button.disabled = bool(opt.upgraded)
	var text := str(opt.upgraded_desc) if opt.upgraded else str(opt.preview_before) + str(opt.preview_after)
	if selected:
		text = str(opt.selected_before) + str(opt.selected_after)
	var wrap := PanelContainer.new()
	wrap.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(button)
	var content := MarginContainer.new()
	content.add_theme_constant_override("margin_top", 6)
	content.add_theme_constant_override("margin_bottom", 6)
	content.add_theme_constant_override("margin_left", 10)
	content.add_theme_constant_override("margin_right", 10)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(content)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 4)
	content.add_child(col)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	col.add_child(row)
	var title := _label(String(opt.title), 18, BODY if opt.upgraded else INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	row.add_child(_label("已强化" if opt.upgraded else "%d 枚" % int(opt.coin_cost), 15, MUTED if opt.upgraded else AMBER))
	var sub := _label(text, 15, MUTED)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(sub)
	button.custom_minimum_size.y = 55 if _compact else 65
	side.add_child(wrap)
	_rule(side)

func _build_craft(animate: bool) -> void:
	var owned_tab := selected_blueprint_id == OWNED_TAB_KEY
	var available := state.uncrafted_blueprints()
	var visible_ids := available.duplicate()
	if just_crafted_weapon_id != "" and not visible_ids.has(just_crafted_weapon_id):
		visible_ids.append(just_crafted_weapon_id)
	_footer_label("图纸")
	for id in visible_ids:
		var tab := _tab_button("BlueprintTab_" + id, CATALOG.get_weapon_name(id), select_blueprint.bind(id))
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_style_tab(tab, selected_blueprint_id == id)
		tabs.add_child(tab)
	var owned_btn := _tab_button("OwnedWeaponsSummaryTab", "已持有 (%d)" % state.owned_weapons.size(), select_blueprint.bind(OWNED_TAB_KEY))
	_style_tab(owned_btn, owned_tab)
	owned_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_child(owned_btn)

	if owned_tab:
		var show_id := selected_weapon_id if state.owned_weapons.has(selected_weapon_id) else ""
		forge_bg.set_hero_weapon(show_id, false, animate)
		forge_bg.set_workbench_box_layout("craft", CATALOG.get_weapon_slot_count(show_id), 0)
		for i in CATALOG.get_weapon_slot_count(show_id):
			_display_slot(i, state.get_slot_entry(show_id, i))
		_heading("已持有武器")
		if state.owned_weapons.is_empty():
			_paragraph("尚未持有武器。")
		for id in state.owned_weapons:
			var owned_weapon := _tab_button("Owned_" + id, CATALOG.get_weapon_name(id), _open_owned_upgrade.bind(id))
			owned_weapon.alignment = HORIZONTAL_ALIGNMENT_LEFT
			owned_weapon.icon = load("res://forge/art/sprites/Weapon_%s.png" % id.trim_prefix("weapon_"))
			owned_weapon.expand_icon = true
			owned_weapon.add_theme_constant_override("icon_max_width", 60)
			owned_weapon.custom_minimum_size.y = 52
			side.add_child(owned_weapon)
			_rule(side)
		_space(side, 12)
		_paragraph("每种武器只能持有一把。", MUTED, 15)
		return

	var def := CATALOG.get_weapon(selected_blueprint_id)
	if def.is_empty():
		return
	var crafted := state.owned_weapons.has(selected_blueprint_id)
	var count := int(def.rune_slots)
	forge_bg.set_hero_weapon(selected_blueprint_id, not crafted, animate)
	forge_bg.set_workbench_box_layout("craft", count, 0)
	for i in count:
		_display_slot(i, state.get_slot_entry(selected_blueprint_id, i), not crafted)
	_heading(("%s  ·  已制作" if crafted else "%s图纸") % def.name)
	var profile := state.compute_weapon_combat_profile(selected_blueprint_id)
	_stats([["攻击", profile.attack_power], ["生命", profile.hero_max_health], ["符文槽", count]])
	_section("武器效果")
	_paragraph(def.craft_desc)
	_section("制作费用")
	var cost := state.craft_price_g(selected_blueprint_id)
	_value_line("水晶粉尘", "%d g" % cost, AQUA)
	_value_line("当前余额", "%d g" % state.dust_g, BODY)
	_space(side, 14)
	var caption := "前往武器强化" if crafted else "制作%s  ·  %d g" % [def.name, cost]
	if not crafted and state.dust_g < cost:
		caption = "粉尘不足  ·  还差 %d g" % (cost - state.dust_g)
	var btn := _action_button("CraftPrimaryButton", caption, trigger_craft_or_go_upgrade)
	btn.set_disabled_state(not crafted and state.dust_g < cost)
	side.add_child(btn)
	_space(side, 12)
	_paragraph("制作后收入武器库，可在营地装备。", MUTED, 15)

func _open_owned_upgrade(id: String) -> void:
	selected_weapon_id = id
	selected_option_key = ""
	switch_mode("upgrade")

func _build_runes() -> void:
	var slots := state.get_slots(selected_weapon_id)
	var inventory := state.rune_inventory
	var pages := maxi(1, ceili(inventory.size() / 2.0))
	inventory_page = clampi(inventory_page, 0, pages - 1)
	var first := inventory_page * 2
	var visible_count := mini(2, inventory.size() - first)
	forge_bg.set_hero_weapon(selected_weapon_id, false)
	forge_bg.set_workbench_box_layout("rune", slots.size(), visible_count)
	for i in slots.size():
		_weapon_slot(i, true)
	for i in visible_count:
		var entry := inventory[first + i]
		var rune := CATALOG.get_rune(entry.rune_id)
		_shelf_item(1, i, "InvRuneCard_" + String(entry.uid), rune.name, String(entry.rune_id),
				entry.uid == selected_inventory_uid, select_inventory_rune.bind(String(entry.uid)))

	_footer_label("符文匣  ·  %d 枚" % inventory.size())
	var prompt := _label("选择空槽后可镶嵌" if not inventory.is_empty() else "可在营地商店购买符文", 15, MUTED)
	prompt.visible = pages == 1
	prompt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_child(prompt)
	if pages > 1:
		var prev := _tab_button("PreviousRunes", "上一页", _change_page.bind(-1))
		prev.disabled = inventory_page == 0
		tabs.add_child(prev)
		tabs.add_child(_label("%d / %d" % [inventory_page + 1, pages], 16, BODY))
		var next := _tab_button("NextRunes", "下一页", _change_page.bind(1))
		next.disabled = inventory_page + 1 == pages
		tabs.add_child(next)

	if not rune_detail_open:
		_weapon_heading()
		_section("符文镶嵌")
		_paragraph("上排是武器槽位，下排是符文匣。选中空槽和库存符文即可镶嵌。")
		_space(side, 18)
		_value_line("镶嵌", "%d g" % state.rune_install_cost_g(), AQUA)
		_value_line("完整拆卸", "%d g" % state.rune_remove_cost_g(), AQUA)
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
	side.add_child(head)
	head.add_child(_rune_image(entry.rune_id, 54))
	var title := _label(def.name, 32, INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(_tab_button("CloseRuneDetailBtn", "收起", close_rune_detail))
	_paragraph("%s  ·  符文槽 %d" % [CATALOG.get_weapon_name(selected_weapon_id), selected_rune_slot + 1], MUTED, 16)
	var upgraded := bool(entry.get("upgraded", false))
	_section("已强化效果" if upgraded else "当前效果")
	_paragraph(def.upgraded_desc if upgraded else def.base_desc)
	if not upgraded:
		_section("强化后")
		_paragraph(def.upgraded_desc)
	_space(side, 18)
	_rule(side)
	_space(side, 10)
	if installing:
		var cost := state.rune_install_cost_g()
		_value_line("镶嵌费用", "%d g" % cost, AQUA)
		var caption := "镶嵌到槽位 %d" % (selected_rune_slot + 1)
		if slot != null:
			caption = "请选择空槽"
		elif state.dust_g < cost:
			caption = "粉尘不足  ·  需 %d g" % cost
		_space(side, 12)
		var btn := _action_button("ConfirmInstallRuneBtn", caption, trigger_install_rune)
		btn.set_disabled_state(slot != null or state.dust_g < cost)
		side.add_child(btn)
	else:
		var cost := state.rune_remove_cost_g()
		_value_line("拆卸费用", "%d g" % cost, AQUA)
		var refund := int(entry.get("invested_coins", 0))
		if refund > 0:
			_value_line("返还强化硬币", "%d 枚" % refund, AMBER)
		_space(side, 12)
		var btn := _action_button("PaidRemoveRuneBtn", "完整拆卸" if state.dust_g >= cost else "粉尘不足  ·  需 %d g" % cost, trigger_remove_rune_paid, "secondary")
		btn.set_disabled_state(state.dust_g < cost)
		side.add_child(btn)
		_space(side, 8)
		var clear_btn := _tab_button("FreeClearRuneLink", "免费清除（永久销毁符文）", open_clear_rune_modal)
		clear_btn.add_theme_color_override("font_color", RED)
		side.add_child(clear_btn)

func _change_page(step: int) -> void:
	inventory_page += step
	selected_inventory_uid = ""
	rune_detail_open = false
	refresh_ui()

func _weapon_slot(i: int, editing: bool) -> void:
	var slot: Variant = state.get_slot_entry(selected_weapon_id, i)
	var id := String(slot.rune_id) if slot != null else ""
	var text := "槽 %d  ·  %s" % [i + 1, CATALOG.get_rune(id).name if slot != null else "空槽"]
	if slot != null and slot.upgraded:
		text += " ★"
	_shelf_item(0, i, "WeaponRuneSlotBtn_%d" % i, text, id, editing and selected_rune_slot == i,
			select_rune_slot.bind(i) if editing else open_rune_assembly.bind(i))

func _display_slot(i: int, slot: Variant, is_plan := false) -> void:
	var id := String(slot.rune_id) if slot != null else ""
	var text := "预留符文槽 %d" % (i + 1) if is_plan else "槽 %d  ·  %s" % [i + 1, CATALOG.get_rune(id).name if slot != null else "空槽"]
	_shelf_item(0, i, "BlueprintSlot%d" % i, text, id, false, Callable())

func _shelf_item(row: int, col: int, id: String, caption: String, rune_id: String, selected: bool, action: Callable) -> void:
	var button := Button.new()
	button.name = id
	button.set_meta("row", row)
	button.set_meta("col", col)
	button.disabled = not action.is_valid()
	button.focus_mode = Control.FOCUS_NONE if button.disabled else Control.FOCUS_ALL
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE if button.disabled else Control.MOUSE_FILTER_STOP
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state_name in ["normal", "hover", "pressed", "disabled"]:
		button.add_theme_stylebox_override(state_name, StyleBoxEmpty.new())
	button.add_theme_stylebox_override("focus", _focus_style())
	if action.is_valid():
		button.pressed.connect(action)
	shelf_hits.add_child(button)
	if rune_id != "":
		var image := _rune_image(rune_id, 0)
		image.name = "Gem"
		button.add_child(image)
	var label := _label(caption, 17, AMBER if selected else INK)
	label.name = "Caption"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_shadow_color", Color("#3b211e"))
	label.add_theme_constant_override("shadow_offset_y", 2)
	button.add_child(label)
	if action.is_valid():
		button.mouse_entered.connect(func(): label.modulate = AMBER)
		button.mouse_exited.connect(func(): label.modulate = Color.WHITE)
	if selected:
		var mark := ColorRect.new()
		mark.name = "Selected"
		mark.color = AMBER
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(mark)

func _layout_shelf_hits() -> void:
	var zoom := forge_bg.display.scale.x
	for child in shelf_hits.get_children():
		var button := child as Button
		var center := forge_bg.get_box_center(button.get_meta("row"), button.get_meta("col"))
		button.size = Vector2(108, 65) * zoom
		button.position = (center - Vector2(54, 40) * zoom).round()
		var gem := button.get_node_or_null("Gem") as TextureRect
		if gem:
			gem.position = Vector2(29, 0) * zoom
			gem.size = Vector2(50, 50) * zoom
		var caption := button.get_node("Caption") as Label
		caption.add_theme_font_size_override("font_size", 14 if zoom < 1.65 else 17)
		caption.position = Vector2(0, 50) * zoom
		caption.size = Vector2(button.size.x, 15 * zoom)
		var mark := button.get_node_or_null("Selected") as ColorRect
		if mark:
			mark.position = Vector2(button.size.x * 0.34, button.size.y - 2)
			mark.size = Vector2(button.size.x * 0.32, 2)

func _build_modal() -> void:
	modal_backdrop.name = "Confirmation"
	modal_backdrop.color = Color("#19191b94")
	modal_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	ui_stage.add_child(modal_backdrop)
	modal_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_backdrop.hide()
	modal_backdrop.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			close_modal()
			get_viewport().set_input_as_handled()
	)
	modal_card.mouse_filter = Control.MOUSE_FILTER_STOP
	modal_card.add_theme_stylebox_override("panel", _box(SLATE, 24, 20))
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
	var accept := ""
	var cancel := "取消"
	var confirm_id := ""
	var enabled := true
	var confirm := Callable()
	match active_modal:
		"buy_coin":
			var cost := state.coin_price_g()
			title = "购买强化硬币"
			message = "1 枚强化硬币  ·  %d g 粉尘" % cost
			enabled = state.dust_g >= cost
			detail = "支付后余额  %d g → %d g" % [state.dust_g, state.dust_g - cost] if enabled else "余额 %d g，还差 %d g。" % [state.dust_g, cost - state.dust_g]
			if state.would_trigger_low_reserve_warning(cost):
				detail += "\n余额将低于下次税额 %d g 的 %d%%。" % [state.next_tax_g(), state.economy.warning_percent]
			accept = "支付 %d g" % cost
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
			message = "%s  ·  %d g 粉尘" % [_pending_low_reserve_desc, _pending_low_reserve_cost_g]
			detail = "余额 %d g → %d g，低于下次税额 %d g 的 %d%%。" % [
				state.dust_g, state.dust_g - _pending_low_reserve_cost_g, state.next_tax_g(), state.economy.warning_percent]
			accept = "继续支付"
			confirm_id = "ModalContinuePayButton"
			confirm = confirm_low_reserve_proceed
	modal_body.add_child(_label(title, 28, RED if active_modal == "clear_rune" else INK))
	_rule(modal_body)
	modal_body.add_child(_label(message, 20, BODY))
	var detail_text := _label(detail, 17, MUTED)
	detail_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	modal_body.add_child(detail_text)
	_space(modal_body, 2)
	var modal_buttons := HBoxContainer.new()
	modal_buttons.add_theme_constant_override("separation", 12)
	modal_body.add_child(modal_buttons)
	var cancel_btn := _action_button("ModalCancelButton", cancel, close_modal, "back")
	var confirm_btn := _action_button(confirm_id, accept, confirm, "primary" if active_modal == "clear_rune" else "secondary")
	confirm_btn.set_disabled_state(not enabled)
	for button in [cancel_btn, confirm_btn]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		modal_buttons.add_child(button)
	cancel_btn.focus_next = cancel_btn.get_path_to(confirm_btn) if enabled else NodePath(".")
	cancel_btn.focus_previous = cancel_btn.focus_next
	confirm_btn.focus_next = confirm_btn.get_path_to(cancel_btn)
	confirm_btn.focus_previous = confirm_btn.focus_next
	modal_card.custom_minimum_size.x = minf(450, ui_stage.size.x - 32)
	cancel_btn.grab_focus()

func _focus_named(id: String) -> void:
	if id == "":
		return
	var target := main.find_child(id, true, false) as Control
	if target != null and target.is_visible_in_tree() and target.focus_mode != Control.FOCUS_NONE:
		target.grab_focus()

func _section(title: String, trailing := "") -> void:
	_space(side, 12 if _compact else 18)
	_rule(side)
	_space(side, 12)
	var row := HBoxContainer.new()
	side.add_child(row)
	var heading := _label(title, 22, INK)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(heading)
	if trailing != "":
		row.add_child(_label(trailing, 14, MUTED))
	_space(side, 8)

func _heading(title: String) -> void:
	side.add_child(_label(title, 30 if _compact else 36, INK))
	_space(side, 6)

func _stats(items: Array) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	side.add_child(row)
	for item in items:
		row.add_child(_label(item[0], 16, MUTED))
		row.add_child(_label(str(item[1]), 22, INK))
		_space(row, 5)

func _value_line(title: String, value: String, color: Color) -> void:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 34
	var label := _label(title, 17, BODY)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	row.add_child(_label(value, 19, color))
	side.add_child(row)

func _paragraph(text: String, color := BODY, font_size := 18) -> void:
	var label := _label(text, font_size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_constant_override("line_spacing", 3)
	side.add_child(label)

func _footer_label(text: String) -> void:
	tabs.add_child(_label(text, 16, MUTED))
	_space(tabs, 4)

func _space(parent: Container, pixels: float) -> void:
	var gap := Control.new()
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.custom_minimum_size = Vector2(pixels, 0) if parent is HBoxContainer else Vector2(0, pixels)
	parent.add_child(gap)

func _rule(parent: Container) -> void:
	var line := ColorRect.new()
	line.color = LINE
	line.custom_minimum_size.y = 1
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(line)

func _rune_image(id: String, side_length: float) -> TextureRect:
	var image := TextureRect.new()
	image.texture = load("res://forge/art/runes/%s.png" % CATALOG.normalize_rune_id(id))
	image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.custom_minimum_size = Vector2.ONE * side_length
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return image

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

func _focus_style() -> StyleBoxFlat:
	var style := _box(Color.TRANSPARENT)
	style.draw_center = false
	style.border_color = BODY
	style.border_width_bottom = 2
	return style

func _style_tab(button: Button, selected: bool, list_item := false) -> void:
	var normal := _box(SELECTED if selected and list_item else Color.TRANSPARENT, 6, 4)
	button.add_theme_color_override("font_color", INK if selected else BODY)
	if selected and not list_item:
		normal.border_width_bottom = 2
		normal.border_color = Color("#d29e83")
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", _box(SELECTED.lightened(0.06) if selected else HOVER, 6, 4))
	button.add_theme_stylebox_override("pressed", _box(SELECTED, 6, 4))
	button.add_theme_stylebox_override("disabled", _box(Color.TRANSPARENT, 6, 4))
	button.add_theme_stylebox_override("focus", _focus_style())

func _tab_button(id: String, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.name = id
	button.text = text
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.custom_minimum_size.y = 36
	button.add_theme_font_override("font", FONT)
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", BODY)
	button.add_theme_color_override("font_hover_color", INK)
	button.add_theme_color_override("font_pressed_color", INK)
	button.add_theme_color_override("font_disabled_color", MUTED.darkened(0.22))
	_style_tab(button, false)
	button.pressed.connect(action)
	return button

func _action_button(id: String, caption: String, action: Callable, kind := "primary") -> ShopJuiceButton:
	var button := NAV_BUTTON.new()
	button.name = id
	button.depth_px = 3
	button.corner_px = 3
	button.hover_tilt_deg = 0.35
	button.custom_minimum_size.y = (44 if _compact else 48) if kind != "back" else 40
	match kind:
		"primary":
			button.set_colors(CLAY, Color("#663831"), INK, Color("#b96f60"))
		"secondary":
			button.set_colors(Color("#3b626b"), Color("#294951"), INK, Color("#64838a"))
		"back":
			button.set_colors(Color("#39453a"), Color("#283129"), INK, Color("#626d5e"))
	var label := _label(caption, 20 if kind == "primary" else 17, INK)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.get_content_root().add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.pressed.connect(action)
	return button

func _show_toast(msg: String) -> void:
	toast_lbl.text = msg
	toast_timer = 2.6
	toast.modulate.a = 1
	toast.show()

func _clear_toast() -> void:
	toast_timer = 0
	toast.hide()

func _clear_children(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func _make_crystal_icon(sz: float, col := Color("#5fe4f7")) -> Control:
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


func _make_coin_icon(sz: float) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(sz, sz)
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var outer := Polygon2D.new()
	var inner := Polygon2D.new()
	var pts_o := PackedVector2Array()
	var pts_i := PackedVector2Array()
	var c := sz * 0.5
	for i in range(8):
		var a := TAU * float(i) / 8.0 + PI / 8.0
		pts_o.append(Vector2(c + cos(a) * sz * 0.43, c + sin(a) * sz * 0.43))
		pts_i.append(Vector2(c + cos(a) * sz * 0.23, c + sin(a) * sz * 0.23))
	outer.polygon = pts_o
	outer.color = Color("#e0a943")
	inner.polygon = pts_i
	inner.color = Color("#fff0b3")
	holder.add_child(outer)
	holder.add_child(inner)
	return holder
