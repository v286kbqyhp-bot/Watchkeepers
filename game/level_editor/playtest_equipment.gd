extends Control
## 关卡编辑器在同一份试玩库存上打开营地的战备书与锻造炉。
signal closed
const Kit := preload("res://level_editor/playtest_loadout.gd")
const Prep := preload("res://camp/battle_prep_panel.gd")
const BookPopup := preload("res://art/ui/book_popup.gd")
const ForgeScene := preload("res://forge/forge_scene.tscn")
const CHARACTER_META := Kit.Camp.CHARACTER_META
const WEAPON_NAMES := Kit.Camp.WEAPON_NAMES

var expedition: Kit
var preferred_character := ""
var preferences_path := ""
var character_ids: Array[String] = []
var recruited_character_ids: Array[String]:
	get: return character_ids
var owned_weapons: Array[String]:
	get: return expedition.forge.owned_weapons
var owned_crests: Array[String]:
	get: return expedition.crests
var crest_progress: Dictionary:
	get: return expedition.progress
var forge_state: ForgeState:
	get: return expedition.forge
var crest_names: Dictionary:
	get:
		var names := {}
		for id in owned_crests:
			names[id] = "%s #%s" % [Kit.CrestArt.definition_for(id).name, id.get_slice("_", 2)]
		return names

var modal_host := CenterContainer.new()
var prep := Prep.new()
var forge: Control
var crest_picker := OptionButton.new()
var rune_pickers: Array[OptionButton] = []
var experience := SpinBox.new()
var crystals := SpinBox.new()
var coins := SpinBox.new()
var item_picker := OptionButton.new()
var add_item := Button.new()
var remove_item := Button.new()
var spare_count := Label.new()
var reset_button := Button.new()
var _sheet := VBoxContainer.new()

func recruited_party() -> Array[String]:
	return character_ids

func _ready() -> void:
	name = "PlaytestEquipment"
	z_index = 80
	mouse_filter = MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	character_ids.assign(CHARACTER_META.keys())
	var backdrop := BookPopup.new()
	add_child(backdrop)
	backdrop.color = Color.BLACK
	backdrop.dismiss_requested.connect(_close)
	modal_host.z_as_relative = false
	modal_host.z_index = 81
	modal_host.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(modal_host)
	modal_host.add_child(_sheet)
	_sheet.add_theme_constant_override("separation", 6)
	prep.custom_minimum_size = Vector2(900, 400)
	prep.equipped_weapon_stats = _equipped_stats
	_sheet.add_child(prep)
	prep.setup(self, preferred_character, "返回关卡编辑")
	prep.fit(prep.custom_minimum_size)
	prep.close_requested.connect(_close)
	_build_test_controls()
	prep.character_changed.connect(func(_id: String): _sync_controls())
	resized.connect(_fit_sheet)
	modal_host.minimum_size_changed.connect(_fit_sheet, CONNECT_DEFERRED)
	_fit_sheet()
	_refresh_all()
	prep.focus_character()

func _fit_sheet() -> void:
	var factor := minf(1.0, minf(size.x / 956.0, size.y / 608.0))
	if factor <= 0: return
	modal_host.scale = Vector2.ONE * factor
	modal_host.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	modal_host.offset_right = size.x / factor - size.x
	modal_host.offset_bottom = size.y / factor - size.y

func _build_test_controls() -> void:
	var paper := PanelContainer.new()
	paper.name = "PlaytestValues"
	paper.add_theme_stylebox_override("panel", Prep.Book.workbook_style(18, 10, false))
	_sheet.add_child(paper)
	var rows := VBoxContainer.new()
	paper.add_child(rows)
	var gear := HBoxContainer.new()
	gear.add_theme_constant_override("separation", 8)
	rows.add_child(gear)
	_field(gear, "纹章", crest_picker)
	_choice(crest_picker, "未装备", "")
	for type: String in Kit.CrestArt.DEFINITIONS:
		_choice(crest_picker, Kit.CrestArt.DEFINITIONS[type].name, type)
	crest_picker.item_selected.connect(func(_index: int):
		var type := str(crest_picker.get_selected_metadata())
		if type.is_empty(): expedition.equip(prep.character_id, "crest", null)
		else: expedition.choose_crest(prep.character_id, type)
		_refresh_all())
	_number(gear, "纹章经验", experience, func(value: float):
		expedition.set_experience(prep.character_id, int(value))
		prep.refresh())
	for index in 2:
		var picker := OptionButton.new()
		rune_pickers.append(picker)
		_field(gear, "符文槽 %d" % (index + 1), picker)
		_choice(picker, "空槽", "")
		for id: String in Kit.Catalog.RUNES: _choice(picker, Kit.Catalog.RUNES[id].name, id)
		picker.item_selected.connect(_set_rune.bind(index))

	var inventory := HBoxContainer.new()
	inventory.add_theme_constant_override("separation", 8)
	rows.add_child(inventory)
	_number(inventory, "水晶", crystals, func(value: float): forge_state.dust_g = int(value))
	_number(inventory, "强化硬币", coins, func(value: float): forge_state.coins = int(value))
	_field(inventory, "背包", item_picker)
	for id: String in Kit.Catalog.WEAPONS: _choice(item_picker, Kit.Catalog.get_weapon_name(id), id)
	for id: String in Kit.CrestArt.DEFINITIONS: _choice(item_picker, Kit.CrestArt.DEFINITIONS[id].name, id)
	for id: String in Kit.Catalog.RUNES: _choice(item_picker, Kit.Catalog.RUNES[id].name, id)
	item_picker.item_selected.connect(func(_i: int): _sync_controls())
	_button(inventory, remove_item, "−", _remove_item)
	remove_item.accessibility_name = "移除一件未装备物品"
	inventory.add_child(spare_count)
	spare_count.add_theme_font_override("font", Prep.FONT)
	spare_count.add_theme_color_override("font_color", Prep.INK)
	spare_count.tooltip_text = "背包中未装备的数量"
	_button(inventory, add_item, "+", _grant_item)
	add_item.accessibility_name = "添加一件物品"
	_button(inventory, reset_button, "清零试玩", _reset_loadout)

func _field(row: Control, title: String, control: Control) -> void:
	var group := HBoxContainer.new()
	group.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(group)
	var label := Label.new()
	label.text = title
	label.add_theme_font_override("font", Prep.FONT)
	label.add_theme_font_size_override("font_size", Prep.Types.BODY)
	label.add_theme_color_override("font_color", Prep.INK)
	group.add_child(label)
	control.accessibility_name = title
	control.size_flags_horizontal = SIZE_EXPAND_FILL
	group.add_child(control)
	if control is OptionButton:
		BookPopup.style_button(control, &"annotation", 7)
		control.get_popup().add_theme_font_override("font", Prep.FONT)
		control.get_popup().add_theme_font_size_override("font_size", BookPopup.BODY_SIZE)

func _number(row: Control, title: String, box: SpinBox, change: Callable) -> void:
	_field(row, title, box)
	box.min_value = 0
	box.max_value = 9999
	box.allow_greater = true
	box.update_on_text_changed = true
	box.rounded = true
	box.custom_minimum_size.x = 76
	box.value_changed.connect(change)

func _button(row: Control, button: Button, caption: String, callback: Callable) -> void:
	button.text = caption
	BookPopup.style_button(button, &"clasp", 7)
	row.add_child(button)
	button.pressed.connect(callback)

func _choice(picker: OptionButton, caption: String, id: String) -> void:
	picker.add_item(caption)
	picker.set_item_metadata(picker.item_count - 1, id)

func _select(picker: OptionButton, id: String) -> void:
	for index in picker.item_count:
		if picker.get_item_metadata(index) == id:
			picker.select(index)
			return

func _sync_controls() -> void:
	var gear := expedition.loadout(prep.character_id)
	var crest := str(gear.crest) if gear.crest != null else ""
	_select(crest_picker, crest.rsplit("_", true, 1)[0] if not crest.is_empty() else "")
	experience.editable = not crest.is_empty()
	experience.set_value_no_signal(crest_progress.get(crest, {}).get("experience", 0))
	coins.set_value_no_signal(forge_state.coins)
	crystals.set_value_no_signal(forge_state.dust_g)
	var slots: Array = forge_state.get_slots(gear.weapon) if gear.weapon != null else []
	for index in rune_pickers.size():
		var picker := rune_pickers[index]
		picker.get_parent().visible = index < slots.size()
		if index < slots.size(): _select(picker, slots[index].rune_id if slots[index] != null else "")
	var item := str(item_picker.get_selected_metadata())
	var count := expedition.spare_items(item).size()
	spare_count.text = str(count)
	remove_item.disabled = count == 0
	add_item.disabled = item in owned_weapons

func _equipped_stats(id: String) -> Dictionary:
	var data: Dictionary = expedition.battle_setup().party[CHARACTER_META[id].template]
	var stats: Dictionary = data.forge_modifiers
	stats.merge({"attack_power": data.attack_power, "hero_max_health": data.max_health,
		"hero_movement_power": data.movement_power}, true)
	return stats

func _set_rune(_selected: int, index: int) -> void:
	var weapon: Variant = expedition.loadout(prep.character_id).weapon
	if weapon != null:
		expedition.set_slot(weapon, index, rune_pickers[index].get_selected_metadata())
		_refresh_all()

func _grant_item() -> void:
	var id := str(item_picker.get_selected_metadata())
	if id in Kit.Catalog.WEAPONS: expedition.add_weapon(id)
	elif id in Kit.Catalog.RUNES: forge_state.add_inventory_rune(id)
	else: expedition.add_crest(id)
	_refresh_all()

func _remove_item() -> void:
	expedition.remove_spare(item_picker.get_selected_metadata())
	_refresh_all()

func _reset_loadout() -> void:
	prep.cancel_change()
	expedition.configure(expedition.party)
	_refresh_all()

func _refresh_all() -> void:
	prep.refresh()
	_sync_controls()

func open_forge(weapon_id: String) -> void:
	if is_instance_valid(forge): return
	prep.cancel_change()
	modal_host.hide()
	forge = ForgeScene.instantiate()
	forge.z_as_relative = false
	forge.z_index = 85
	forge.return_label = "返回战备"
	forge.preferences_path = preferences_path
	forge.bind_state(forge_state)
	forge.return_to_camp_requested.connect(_close_forge)
	add_child(forge)
	forge.select_weapon(weapon_id)

func _close_forge() -> void:
	forge.hide()
	forge.queue_free()
	forge = null
	modal_host.show()
	_refresh_all()
	prep.focus_character()

func _unhandled_key_input(event: InputEvent) -> void:
	if not is_instance_valid(forge) and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if not prep.cancel_change(): _close()

func _close() -> void:
	if not is_instance_valid(forge): closed.emit()
