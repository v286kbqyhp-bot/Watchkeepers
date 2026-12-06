extends HBoxContainer
## 打开的装备册。背包与装备槽使用营地的实际持有物和配装。

signal close_requested
signal character_changed(id: String)

const Book := preload("res://forge/forge_book_skin.gd")
const BookPopup := preload("res://art/ui/book_popup.gd")
const Catalog := preload("res://forge/forge_catalog.gd")
const CrestArt := preload("res://art/crests/crest_art.gd")
const ItemCard := preload("res://camp/battle_prep_item_card.gd")
const HoverDescriptions := preload("res://battle/presentation/hover_descriptions.gd")
const Types := preload("res://art/ui/ui_type.gd")
const FONT := preload("res://camp/art/fonts/ark-pixel-12px-proportional-zh_hans.ttf")
const INK := Color("#2a231e")
const MUTED := Color("#594c38")
const WEARER := Color("#514732")
const KINDS := {"weapon": "武器", "crest": "纹章"}
const PAGE_PADDING := 22
const TABS_WIDTH := 52
const CELL := Vector2(56, 58)
const CELL_GAP := 6

var character_id := ""
var character_tabs := VBoxContainer.new()
var inventory := GridContainer.new()
var weapon_slot: Button
var crest_slot: Button
var confirm_equipment: Button
var cancel_equipment: Button

var _camp: Control
var equipped_weapon_stats: Callable
var _figure_area := Control.new()
var _figure := TextureRect.new()
var _character_name: Label
var _experience_plate := PanelContainer.new()
var _character_experience: Label
var _gear_cards := {}
var _runes := HBoxContainer.new()
var _scroll := ScrollContainer.new()
var _detail_title: Label
var _detail_text: Label
var _close: Button
var _body_sprites := {}
var _display_rows := 3
var _pending := {}
var _last_item := ""
var _item_card := ItemCard.new()
var _hovered_item: Control
var _weapon_unequip_held := false


func setup(camp: Control, preferred_character: String, return_label := "返回营地") -> void:
	_camp = camp
	character_id = preferred_character
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_theme_constant_override("separation", 0)

	var tab_rail := MarginContainer.new()
	tab_rail.add_theme_constant_override("margin_top", 46)
	tab_rail.custom_minimum_size.x = TABS_WIDTH
	add_child(tab_rail)
	character_tabs.name = "CharacterTabs"
	character_tabs.add_theme_constant_override("separation", 5)
	tab_rail.add_child(character_tabs)

	var pages := HBoxContainer.new()
	pages.add_theme_constant_override("separation", 12)
	pages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(pages)
	_build_equipment(_page(pages, "EquipmentPage", true))
	_build_backpack(_page(pages, "BackpackPage", false))
	_build_item_card()
	_build_return(return_label)
	refresh()


func _build_return(return_label: String) -> void:
	_close = Button.new()
	_close.name = "ReturnToCampButton"
	BookPopup.style_back(_close, return_label)
	_close.set_as_top_level(true)
	_close.z_as_relative = false
	_close.z_index = _camp.modal_host.z_index + 1
	add_child(_close)
	_close.position = Vector2(16, 16)
	_close.size = _close.custom_minimum_size
	_close.pressed.connect(func(): close_requested.emit())


func _page(pages: HBoxContainer, page_name: String, front_sheet: bool) -> VBoxContainer:
	var page := MarginContainer.new()
	page.name = page_name
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.size_flags_stretch_ratio = 1.25 if front_sheet else 1.0
	pages.add_child(page)
	if front_sheet:
		var backing := Book.paper_frame(Rect2i(0, 0, 224, 190), Book.PAPER_BACK)
		backing.name = "PaperBacking"
		page.add_child(backing)
	var surface := PanelContainer.new()
	surface.add_theme_stylebox_override("panel", Book.workbook_style(PAGE_PADDING, 16, front_sheet))
	page.add_child(surface)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	surface.add_child(body)
	return body


func fit(book_size: Vector2) -> void:
	var rail_width := TABS_WIDTH if character_tabs.get_parent().visible else 0
	var usable_width := (book_size.x - rail_width - 12.0) / 2.25 - PAGE_PADDING * 2 - 14.0
	var columns := clampi(floori((usable_width + CELL_GAP) / (CELL.x + CELL_GAP)), 2, 6)
	var rows := clampi(floori((book_size.y - 206.0) / (CELL.y + CELL_GAP)), 2, 3)
	_scroll.custom_minimum_size.y = rows * (CELL.y + CELL_GAP) - CELL_GAP
	if inventory.columns != columns or _display_rows != rows:
		inventory.columns = columns
		_display_rows = rows
		_refresh_inventory()


func _build_equipment(page: VBoxContainer) -> void:
	var identity := HBoxContainer.new()
	identity.add_theme_constant_override("separation", 8)
	page.add_child(identity)
	_character_name = _label("", Types.HEADING)
	_character_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.add_child(_character_name)
	_experience_plate.name = "CrestExperience"
	_experience_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_experience_plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_experience_plate.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	identity.add_child(_experience_plate)
	var experience_row := HBoxContainer.new()
	experience_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	experience_row.add_theme_constant_override("separation", 6)
	_experience_plate.add_child(experience_row)
	experience_row.add_child(_label("纹章经验", Types.CAPTION, MUTED))
	_character_experience = _label("", Types.EMPHASIS)
	_character_experience.name = "Value"
	experience_row.add_child(_character_experience)
	var rule := NinePatchRect.new()
	Book.set_rule(rule)
	rule.custom_minimum_size.y = 5
	page.add_child(rule)
	var spread := HBoxContainer.new()
	spread.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spread.add_theme_constant_override("separation", 12)
	page.add_child(spread)
	_figure_area.name = "Character"
	_figure_area.custom_minimum_size = Vector2(92, 248)
	_figure_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_figure_area.size_flags_stretch_ratio = 1.2
	_figure_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_figure_area.resized.connect(_fit_figure)
	spread.add_child(_figure_area)
	_figure.name = "CharacterFigure"
	_figure.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_figure.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_figure.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_figure_area.add_child(_figure)

	var equipped := VBoxContainer.new()
	equipped.name = "Equipped"
	equipped.custom_minimum_size.x = 152
	equipped.size_flags_horizontal = Control.SIZE_SHRINK_END
	equipped.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	equipped.add_theme_constant_override("separation", 8)
	spread.add_child(equipped)
	weapon_slot = _add_slot(equipped, "weapon", "WeaponSlot")
	crest_slot = _add_slot(equipped, "crest", "CrestSlot")


func _add_slot(parent: VBoxContainer, kind: String, slot_name: String) -> Button:
	parent.add_child(_label(KINDS[kind], Types.BODY, MUTED))
	var slot := _button("", &"annotation")
	slot.name = slot_name
	slot.custom_minimum_size = Vector2(152, 146 if kind == "weapon" else 84)
	slot.set_drag_forwarding(Callable(), _can_drop_on.bind(kind), _drop_on.bind(kind))
	slot.pressed.connect(_press_slot.bind(kind))
	slot.mouse_entered.connect(_inspect_slot.bind(slot, kind))
	slot.mouse_exited.connect(_hide_item_info.bind(slot))
	if kind == "weapon":
		slot.gui_input.connect(_on_weapon_slot_input)
		slot.mouse_exited.connect(func(): _weapon_unequip_held = false)
	parent.add_child(slot)

	var content := HBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("separation", 8)
	slot.add_child(content)
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.offset_left = 8
	content.offset_right = -8
	content.offset_top = 8
	content.offset_bottom = -8
	var art := _image()
	art.name = "ItemArt"
	var art_area := CenterContainer.new()
	art_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(art_area)
	art.custom_minimum_size = Vector2(48, 96) if kind == "weapon" else Vector2(48, 48)
	art_area.add_child(art)
	var details := VBoxContainer.new()
	details.mouse_filter = Control.MOUSE_FILTER_IGNORE
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	details.add_theme_constant_override("separation", 8)
	content.add_child(details)
	var caption := _label("", Types.BODY)
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_child(caption)
	var stats := _label("", Types.CAPTION, MUTED)
	stats.name = "CurrentStats"
	stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_child(stats)
	if kind == "weapon":
		_runes.name = "EquippedRunes"
		_runes.mouse_filter = Control.MOUSE_FILTER_IGNORE
		details.add_child(_runes)
	_gear_cards[kind] = {"button": slot, "art": art, "caption": caption, "stats": stats}
	return slot


func _build_backpack(page: VBoxContainer) -> void:
	page.add_child(_label("背包", Types.HEADING))
	var rule := NinePatchRect.new()
	Book.set_rule(rule)
	rule.custom_minimum_size.y = 5
	page.add_child(rule)
	var pocket := PanelContainer.new()
	pocket.add_theme_stylebox_override("panel", Book.style(&"annotation", &"normal", 7, 7))
	page.add_child(pocket)
	_scroll.name = "BackpackScroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_scroll.custom_minimum_size.y = CELL.y * 2 + CELL_GAP
	pocket.add_child(_scroll)
	var bar := _scroll.get_v_scroll_bar()
	bar.custom_minimum_size.x = 6
	bar.add_theme_stylebox_override("scroll", StyleBoxEmpty.new())
	for state in [&"grabber", &"grabber_highlight", &"grabber_pressed"]:
		bar.add_theme_stylebox_override(state, Book.style(&"brass"))
	inventory.name = "Inventory"
	inventory.columns = 5
	inventory.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inventory.add_theme_constant_override("h_separation", CELL_GAP)
	inventory.add_theme_constant_override("v_separation", CELL_GAP)
	_scroll.add_child(inventory)

	_detail_title = _label("", Types.EMPHASIS)
	page.add_child(_detail_title)
	_detail_text = _label("", Types.BODY, MUTED)
	_detail_text.custom_minimum_size.y = 40
	_detail_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(_detail_text)
	var footer_space := Control.new()
	footer_space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer_space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(footer_space)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	actions.add_theme_constant_override("separation", 6)
	page.add_child(actions)
	cancel_equipment = _button("取消")
	cancel_equipment.name = "CancelEquip"
	cancel_equipment.pressed.connect(cancel_change)
	actions.add_child(cancel_equipment)
	confirm_equipment = _button("装备", &"brass")
	confirm_equipment.name = "ConfirmEquip"
	confirm_equipment.pressed.connect(_confirm_change)
	actions.add_child(confirm_equipment)


func _build_item_card() -> void:
	_item_card.name = "ItemCard"
	_item_card.set_as_top_level(true)
	_item_card.z_as_relative = false
	_item_card.z_index = _camp.modal_host.z_index + 1
	add_child(_item_card)
	_item_card.resized.connect(_place_item_card)
	resized.connect(_place_item_card)
	get_window().mouse_exited.connect(_hide_item_info)
	get_window().focus_exited.connect(_hide_item_info)
	_item_card.hide()


func refresh() -> void:
	_hide_item_info()
	var party: Array[String] = _camp.recruited_party()
	if character_id not in party:
		character_id = party.front() if not party.is_empty() else ""
		_pending.clear()
	_refresh_character_tabs(party)
	_figure.texture = _character_figure(character_id) if not character_id.is_empty() else null
	_fit_figure()
	_character_name.text = _camp.CHARACTER_META[character_id].name if not character_id.is_empty() else "暂无队员"
	_refresh_equipment()
	_refresh_inventory()
	_refresh_details()


func _refresh_character_tabs(party: Array[String]) -> void:
	character_tabs.get_parent().visible = party.size() > 1
	var shown: Array[String] = []
	for tab in character_tabs.get_children():
		shown.append(String(tab.name))
	if shown != party:
		_clear(character_tabs)
		for id in party:
			var metadata: Dictionary = _camp.CHARACTER_META[id]
			var tab := _button("")
			tab.name = id
			tab.icon = load("res://battle/art/units/portraits/%s.png" % metadata.template)
			tab.custom_minimum_size = Vector2(TABS_WIDTH, 48)
			tab.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			tab.add_theme_constant_override("icon_max_width", 32)
			tab.accessibility_name = metadata.name
			tab.tooltip_text = metadata.name
			tab.pressed.connect(_select_character.bind(id))
			character_tabs.add_child(tab)
	for tab in character_tabs.get_children():
		var selected := tab.name == character_id
		Book.set_side_tab(tab, selected)
		tab.add_theme_stylebox_override("focus", Book.style(&"focus"))


func _character_figure(id: String) -> Texture2D:
	if not _body_sprites.has(id):
		var template: String = _camp.CHARACTER_META[id].template
		var texture: Texture2D = load("res://camp/art/prep_figures/%s.png" % template)
		var used := texture.get_image().get_used_rect()
		var frame := AtlasTexture.new()
		frame.atlas = texture
		frame.region = Rect2(used)
		frame.filter_clip = true
		_body_sprites[id] = frame
	return _body_sprites[id]


func _fit_figure() -> void:
	if _figure.texture == null or _figure_area.size.x <= 0.0 or _figure_area.size.y <= 0.0:
		return
	var native_size := _figure.texture.get_size()
	var fit_scale := minf(_figure_area.size.x / native_size.x, _figure_area.size.y / native_size.y)
	var scale_factor := minf(2.0, fit_scale)
	_figure.size = native_size * scale_factor
	_figure.position = ((_figure_area.size - _figure.size) * Vector2(0.5, 0.25)).round()


func _select_character(id: String) -> void:
	if id == character_id:
		return
	character_id = id
	_pending.clear()
	refresh()
	character_changed.emit(id)


func focus_character() -> void:
	var tab := character_tabs.get_node_or_null(NodePath(character_id)) as Button
	if tab != null and tab.is_visible_in_tree():
		tab.grab_focus()
	else:
		_close.grab_focus()


func _refresh_equipment() -> void:
	var gear: Dictionary = _camp.expedition.loadout(character_id)
	var equipped_crest: Variant = gear.get("crest")
	var progress: Dictionary = _camp.crest_progress.get(equipped_crest, {})
	_character_experience.text = str(progress.get("experience", 0)) if equipped_crest != null else "—"
	for kind: String in KINDS:
		var card: Dictionary = _gear_cards[kind]
		var id: Variant = gear.get(kind)
		var title := _item_name(kind, id) if id != null else "空%s槽" % KINDS[kind]
		card.caption.text = title
		card.art.texture = _item_icon(kind, id, true) if id != null else Book.glyph(&"rim")
		card.art.custom_minimum_size = Vector2(32, 32) if id == null else (Vector2(48, 96) if kind == "weapon" else Vector2(48, 48))
		card.stats.text = ""
		if id != null and kind == "weapon":
			var profile := _weapon_stats(id, character_id)
			card.stats.text = "攻击力 %d\n生命 %d\n移动力 %d" % [profile.attack_power, profile.hero_max_health, profile.hero_movement_power]
			if profile.sharp_full_hp_bonus > 0:
				card.stats.text += "\n满血 +%d" % profile.sharp_full_hp_bonus
		elif id != null and kind == "crest":
			card.stats.text = "空中单位" if CrestArt.is_sky(id) else "陆地单位"
		card.stats.visible = not card.stats.text.is_empty()
		card.button.tooltip_text = title if id == null else ""
		card.button.accessibility_name = title if id == null else "%s，%s" % [title, _item_hint(kind, true)]
		var selected: bool = not _pending.is_empty() and _pending.kind == kind
		_style_button(card.button, &"brass" if selected else &"annotation")
	_clear(_runes)
	if gear.get("weapon") != null:
		for item in _camp.forge_state.get_slots(gear.weapon):
			if item == null:
				_runes.add_child(Book.icon(&"rim", 16))
			else:
				_runes.add_child(Book.rune_icon(item.rune_id, 24))


func _refresh_inventory() -> void:
	if is_instance_valid(_hovered_item) and _hovered_item.get_parent() == inventory:
		_hide_item_info()
	var focus := get_viewport().gui_get_focus_owner()
	var restore_focus: StringName = focus.name if focus != null and focus.get_parent() == inventory else &""
	_clear(inventory)
	for kind: String in KINDS:
		var items: Array[String] = _camp.owned_weapons if kind == "weapon" else _camp.owned_crests
		for id in items:
			_add_item(kind, id)
	var count := inventory.get_child_count()
	var capacity := inventory.columns * maxi(_display_rows, ceili(float(count) / inventory.columns))
	for i in range(count, capacity):
		var blank := Panel.new()
		blank.custom_minimum_size = CELL
		blank.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		blank.mouse_filter = Control.MOUSE_FILTER_IGNORE
		blank.add_theme_stylebox_override("panel", Book.style(&"annotation", &"normal"))
		inventory.add_child(blank)
	if restore_focus != &"":
		var restored := inventory.get_node_or_null(NodePath(restore_focus)) as Button
		if restored != null:
			restored.grab_focus()


func _add_item(kind: String, id: String) -> void:
	var owner := _owner(kind, id)
	var selected: bool = not _pending.is_empty() and _pending.item == id and _pending.kind == kind
	var cell := _button("", &"brass" if selected or (not owner.is_empty() and owner == character_id) else &"clasp")
	cell.name = id
	cell.custom_minimum_size = CELL
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.accessibility_name = "%s，%s" % [_item_name(kind, id), _item_hint(kind, false)]
	var note := ""
	if kind == "crest":
		note = _item_name(kind, id).get_slice("纹章", 0)
	if not owner.is_empty():
		var owner_label := "已装" if owner == character_id else _wearer_name(owner)
		cell.accessibility_name += "，" + owner_label
		if note.is_empty():
			note = owner_label
	if _can_equip(kind, id):
		cell.mouse_default_cursor_shape = Control.CURSOR_DRAG
	cell.set_drag_forwarding(_drag_item.bind(cell, kind, id), Callable(), Callable())
	if kind == "weapon":
		cell.pressed.connect(_camp.open_forge.bind(id))
	else:
		cell.pressed.connect(_request_equip.bind(kind, id))
	cell.mouse_entered.connect(_show_item_info.bind(cell, kind, id))
	cell.mouse_exited.connect(_hide_item_info.bind(cell))
	inventory.add_child(cell)
	var art := _image()
	art.name = "ItemArt"
	art.texture = _item_icon(kind, id)
	cell.add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	art.offset_left = -16
	art.offset_right = 16
	art.offset_top = 5 if not note.is_empty() else 10
	art.offset_bottom = art.offset_top + 32
	if not note.is_empty():
		var label := _label(note, Types.CAPTION, WEARER)
		label.clip_text = true
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(label)
		label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		label.offset_top = -17
		label.offset_bottom = -3


func _drag_item(_position: Vector2, cell: Button, kind: String, id: String) -> Variant:
	if not _can_equip(kind, id):
		return null
	_hide_item_info()
	cancel_change()
	var preview := _image()
	preview.texture = _item_icon(kind, id)
	preview.size = Vector2(42, 42)
	preview.position = Vector2(-21, -21)
	cell.set_drag_preview(preview)
	return {"book": self, "kind": kind, "item": id}


func _can_drop_on(_position: Vector2, data: Variant, kind: String) -> bool:
	return data is Dictionary and data.get("book") == self and data.get("kind") == kind and _can_equip(kind, data.item)


func _drop_on(position: Vector2, data: Variant, kind: String) -> void:
	if _can_drop_on(position, data, kind):
		_request_equip(kind, data.item)


func _notification(what: int) -> void:
	if _gear_cards.is_empty() or not is_inside_tree():
		return
	if what == NOTIFICATION_DRAG_BEGIN:
		var data: Variant = get_viewport().gui_get_drag_data()
		if data is Dictionary and data.get("book") == self:
			_style_button(_gear_cards[data.kind].button, &"brass")
	elif what == NOTIFICATION_DRAG_END:
		_refresh_equipment()


func _owner(kind: String, item: String) -> String:
	for id: String in _camp.character_ids:
		if _camp.expedition.loadout(id).get(kind) == item:
			return id
	return ""


func _wearer_name(id: String) -> String:
	return String(_camp.CHARACTER_META[id].name) if id in _camp.recruited_character_ids else "已占用"


func _can_equip(kind: String, item: String) -> bool:
	var list: Array[String] = _camp.owned_weapons if kind == "weapon" else _camp.owned_crests
	return not character_id.is_empty() and item in list and _owner(kind, item).is_empty()


func _request_equip(kind: String, item: String) -> void:
	if _can_equip(kind, item):
		_request_change(kind, item)


func _press_slot(kind: String) -> void:
	var item: Variant = _camp.expedition.loadout(character_id).get(kind)
	if item == null:
		return
	if kind == "weapon":
		_camp.open_forge(item)
	else:
		_request_unequip(kind)


func _on_weapon_slot_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		if event.pressed:
			_weapon_unequip_held = true
		elif _weapon_unequip_held:
			_weapon_unequip_held = false
			_request_unequip("weapon")
		weapon_slot.accept_event()


func _request_unequip(kind: String) -> void:
	if _camp.expedition.loadout(character_id).get(kind) != null:
		_request_change(kind, null)


func _request_change(kind: String, item: Variant) -> void:
	_hide_item_info()
	var old: Variant = _camp.expedition.loadout(character_id).get(kind)
	_pending = {"character": character_id, "kind": kind, "item": item, "old": old}
	_last_item = String(item) if item != null else String(old)
	_refresh_equipment()
	_refresh_details()
	cancel_equipment.grab_focus()


func _confirm_change() -> void:
	if _pending.is_empty():
		return
	var change := _pending.duplicate()
	_pending.clear()
	var actual: Variant = _camp.expedition.loadout(change.character).get(change.kind)
	if character_id != change.character or actual != change.old:
		refresh()
		return
	if _camp.expedition.equip(change.character, change.kind, change.item) == OK:
		_camp._refresh_all()
	else:
		refresh()
	_focus_last_item()


func cancel_change() -> bool:
	if _pending.is_empty():
		return false
	_pending.clear()
	_refresh_equipment()
	_refresh_details()
	_focus_last_item()
	return true


func _focus_last_item() -> void:
	var item := inventory.get_node_or_null(NodePath(_last_item)) as Button
	if item != null:
		item.grab_focus()
	else:
		focus_character()


func _inspect_slot(slot: Control, kind: String) -> void:
	var item: Variant = _camp.expedition.loadout(character_id).get(kind)
	if item != null:
		_show_item_info(slot, kind, item)


func _weapon_stats(id: String, wearer: String) -> Dictionary:
	if equipped_weapon_stats.is_valid() and not wearer.is_empty():
		return equipped_weapon_stats.call(wearer)
	return _camp.forge_state.compute_weapon_combat_profile(id)

func _show_item_info(anchor: Control, kind: String, id: String) -> void:
	if get_viewport().gui_is_dragging():
		return
	var owner := _owner(kind, id)
	var notes := PackedStringArray()
	if not owner.is_empty():
		notes.append(_wearer_name(owner) + "已装备" if owner in _camp.recruited_character_ids else "已占用")
	var hint := _item_hint(kind, anchor == weapon_slot or anchor == crest_slot)
	if not hint.is_empty():
		notes.append(hint)
	var note := " · ".join(notes)
	var title := _item_name(kind, id)
	var art := _item_icon(kind, id)
	if kind == "weapon":
		var profile := _weapon_stats(id, owner)
		if profile.is_empty():
			return
		var recording := ""
		var wearer := character_id if owner.is_empty() else owner
		if not wearer.is_empty():
			var crest: Variant = _camp.expedition.loadout(wearer).get("crest")
			var air := crest != null and CrestArt.is_sky(crest)
			recording = HoverDescriptions.attack_recording(_camp.CHARACTER_META[wearer].template, id, air, profile.pull_instead_of_push)
		_hovered_item = anchor
		_item_card.show_weapon(title, art, profile, HoverDescriptions.weapon(id, profile).body, recording, note)
	else:
		_hovered_item = anchor
		_item_card.show_crest(title, art, _camp.crest_progress.get(id, {}), CrestArt.is_sky(id), note)
	_place_item_card()


func _item_hint(kind: String, equipped: bool) -> String:
	if kind == "weapon":
		return "点击进锻造 · 右键卸下" if equipped else "点击进锻造"
	return "点击可卸下" if equipped else ""


func _place_item_card() -> void:
	if not _item_card.visible or not is_instance_valid(_hovered_item):
		return
	var source := _hovered_item.get_global_rect()
	var bounds := get_viewport_rect().grow(-12)
	var extent := _item_card.size
	# 背包提示优先覆盖下方空格，装备槽提示落在右侧，保留人物与现装可读。
	var from_inventory := inventory.is_ancestor_of(_hovered_item)
	var left := source.position.x if from_inventory else source.end.x + 10
	var top := source.end.y + 8 if from_inventory else source.position.y
	if not from_inventory and left + extent.x > bounds.end.x:
		left = source.position.x - extent.x - 10
	var origin := Vector2(
		clampf(left, bounds.position.x, maxf(bounds.position.x, bounds.end.x - extent.x)),
		clampf(top, bounds.position.y, maxf(bounds.position.y, bounds.end.y - extent.y))
	)
	var experience := _experience_plate.get_global_rect()
	if Rect2(origin, extent).intersects(experience):
		origin.y = minf(experience.end.y + 6, bounds.end.y - extent.y)
	_item_card.position = origin.round()


func _hide_item_info(anchor: Control = null) -> void:
	if anchor != null and _hovered_item != anchor:
		return
	_hovered_item = null
	_item_card.hide()


func _refresh_details() -> void:
	var pending := not _pending.is_empty()
	_detail_title.visible = pending
	cancel_equipment.visible = pending
	confirm_equipment.visible = pending
	if pending:
		var actor: String = _camp.CHARACTER_META[_pending.character].name
		var removing: bool = _pending.item == null
		confirm_equipment.text = "确认卸下" if removing else "确认装备"
		var action := "卸下" if removing else "装备"
		var item := _item_name(_pending.kind, _pending.old if removing else _pending.item)
		_detail_title.text = "%s「%s」" % [action, item]
		if removing:
			_detail_text.text = "将%s身上的%s放回背包。" % [actor, KINDS[_pending.kind]]
		elif _pending.old != null:
			_detail_text.text = "给%s装备，原有的「%s」放回背包。" % [actor, _item_name(_pending.kind, _pending.old)]
		else:
			_detail_text.text = "给%s装备此%s。" % [actor, KINDS[_pending.kind]]
	else:
		_detail_title.text = ""
		_detail_text.text = "拖动装备，点击武器进锻造。\n右键已装武器可卸下。"


func _item_name(kind: String, id: String) -> String:
	return String(_camp.WEAPON_NAMES.get(id, Catalog.get_weapon_name(id))) if kind == "weapon" else String(_camp.crest_names.get(id, id))


func _item_icon(kind: String, id: String, large := false) -> Texture2D:
	if kind == "crest":
		return CrestArt.texture_for(id)
	return Book.weapon_plate(id) if large else Book.glyph(StringName(id))


func _label(caption: String, font_size: int, ink := INK) -> Label:
	var label := Label.new()
	label.text = caption
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", ink)
	return label


func _image() -> TextureRect:
	var image := TextureRect.new()
	image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return image


func _button(caption: String, family := &"clasp") -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 39
	button.expand_icon = true
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", FONT)
	button.add_theme_font_size_override("font_size", Types.BODY)
	button.add_theme_constant_override("icon_max_width", 28)
	for state in [&"font_color", &"font_focus_color", &"font_hover_color", &"font_pressed_color"]:
		button.add_theme_color_override(state, INK)
	button.add_theme_stylebox_override("focus", Book.style(&"focus"))
	_style_button(button, family)
	return button


func _style_button(button: Button, family: StringName) -> void:
	for state in [&"normal", &"hover", &"pressed", &"disabled"]:
		button.add_theme_stylebox_override(state, Book.style(family, state, 10, 4))
	button.add_theme_stylebox_override("hover_pressed", Book.style(family, &"pressed", 10, 4))


func _clear(container: Container) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()
