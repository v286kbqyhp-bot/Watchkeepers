extends "res://camp/expedition.gd"
## 只属于本关草稿的战备。装备归属沿用营地的互斥规则，开局武器从作者的出战名单读取。
const Camp := preload("res://camp/camp_scene.gd")
const CrestArt := preload("res://art/crests/crest_art.gd")
const Catalog := preload("res://forge/forge_catalog.gd")
const Forge := preload("res://forge/forge_state.gd")

var forge: Forge
var crests: Array[String] = []
var progress := {}
var party: Array[Dictionary]
var _draft_weapons := {}
var _baseline_forge := Forge.new()
var _defaults := {}

func configure(draft: Array[Dictionary], saved: Dictionary = {}) -> void:
	party = draft
	forge = Forge.new()
	forge.economy = Camp.ECONOMY
	forge.dust_g = 0
	forge.coins = 0
	forge.setup_inventory(["weapon_staff", "weapon_bow", "weapon_sword"], [], [])
	_equipment.clear()
	_draft_weapons.clear()
	progress.clear()
	crests.clear()
	_owned = {"weapon": forge.owned_weapons, "crest": crests}
	for id: String in Camp.CHARACTER_META:
		_equipment[id] = {"weapon": null, "crest": add_crest("crest_common")}
	sync_draft_weapons()
	_defaults = _snapshot()
	if saved.is_empty(): return

	forge.dust_g = maxi(0, saved.get("crystals", 0))
	forge.coins = maxi(0, saved.get("coins", 0))
	if saved.has("weapons"): forge.setup_inventory(saved.weapons, [], [])
	crests.assign(saved.get("crests", crests).duplicate())
	progress = saved.get("crest_progress", {}).duplicate(true)
	for id: String in _equipment:
		var slots: Dictionary = saved.get("loadouts", {}).get(id, {})
		for kind: String in slots:
			if _owned.has(kind) and (slots[kind] == null or slots[kind] in _owned[kind]):
				_equipment[id][kind] = slots[kind]
	forge.weapon_upgrades.merge(saved.get("upgrades", {}).duplicate(true), true)
	forge.weapon_rune_slots.merge(saved.get("slots", {}).duplicate(true), true)
	forge.rune_inventory.assign(saved.get("runes", []).duplicate(true))
	forge._uid_counter = maxi(1, saved.get("next_rune_id", 1))

func add_weapon(id: String) -> void:
	if id in Catalog.WEAPONS and id not in forge.owned_weapons:
		forge.owned_weapons.append(id)
		forge._ensure_weapon_initialized(id)

func add_crest(type: String) -> String:
	if type not in CrestArt.DEFINITIONS: return ""
	var index := 1
	while "%s_%d" % [type, index] in crests: index += 1
	var id := "%s_%d" % [type, index]
	crests.append(id)
	return id

func spare_items(item: String) -> Array:
	if item in Catalog.RUNES:
		return forge.rune_inventory.filter(func(rune): return rune.rune_id == item)
	var kind := "weapon" if item in Catalog.WEAPONS else "crest"
	var candidates: Array = [item] if item in forge.owned_weapons else crests.filter(
		func(id: String): return id.begins_with(item + "_"))
	return candidates.filter(func(id): return _equipment.values().all(func(gear): return gear[kind] != id))

func remove_spare(item: String) -> void:
	var spare := spare_items(item)
	if spare.is_empty(): return
	if item in Catalog.RUNES:
		forge.rune_inventory.erase(spare.back())
	elif item in Catalog.WEAPONS:
		forge.owned_weapons.erase(item)
	else:
		crests.erase(spare.back())
		progress.erase(spare.back())

func sync_draft_weapons() -> void:
	for entry in party:
		var id := character_id_for(entry.template)
		if id.is_empty() or _draft_weapons.get(id) == entry.weapon: continue
		add_weapon(entry.weapon)
		_draft_weapons[id] = entry.weapon
		_equipment[id].weapon = entry.weapon

func use_draft_weapon(template: String) -> void:
	_draft_weapons.erase(character_id_for(template))
	sync_draft_weapons()

static func character_id_for(template: String) -> String:
	for id: String in Camp.CHARACTER_META:
		if Camp.CHARACTER_META[id].template == template: return id
	return ""

func choose_crest(id: String, type: String) -> void:
	var current: Variant = loadout(id).get("crest")
	if current != null and str(current).begins_with(type + "_"): return
	for item in crests:
		if item.begins_with(type + "_") and equip(id, "crest", item) == OK: return
	var item := add_crest(type)
	if not item.is_empty(): equip(id, "crest", item)

func set_experience(id: String, value: int) -> void:
	var crest: Variant = loadout(id).get("crest")
	if crest == null: return
	if value <= 0: progress.erase(crest)
	else: progress[crest] = {"experience": value}

func set_slot(weapon: String, index: int, rune_id: String) -> void:
	if weapon not in forge.owned_weapons or index < 0 or index >= forge.get_slots(weapon).size(): return
	if rune_id.is_empty():
		forge.clear_rune_permanently(weapon, index)
	elif rune_id in Catalog.RUNES:
		var old: Variant = forge.get_slot_entry(weapon, index)
		if old == null or old.rune_id != rune_id:
			forge._set_slot_direct(weapon, index, rune_id, false, 0)

func _snapshot() -> Dictionary:
	var gear := {}
	for id: String in _equipment:
		var slots := {"crest": _equipment[id].crest}
		# 沿用关卡武器，直到在战备书中为该角色另选武器。
		if _equipment[id].weapon != _draft_weapons.get(id): slots.weapon = _equipment[id].weapon
		gear[id] = slots
	return {"crystals": forge.dust_g, "coins": forge.coins, "crests": crests,
		"weapons": forge.owned_weapons, "loadouts": gear, "crest_progress": progress,
		"slots": forge.weapon_rune_slots, "upgrades": forge.weapon_upgrades,
		"runes": forge.rune_inventory, "next_rune_id": forge._uid_counter}.duplicate(true)

func saved_configuration() -> Dictionary:
	sync_draft_weapons()
	var current := _snapshot()
	return {} if current == _defaults else current

func battle_setup() -> Dictionary:
	sync_draft_weapons()
	var profiles := {}
	for entry in party:
		var id := character_id_for(entry.template)
		var gear := loadout(id)
		var weapon := str(gear.weapon) if gear.weapon != null else ""
		var crest := str(gear.crest) if gear.crest != null else ""
		var stats := forge.compute_weapon_combat_profile(weapon)
		var base := _baseline_forge.compute_weapon_combat_profile(entry.weapon)
		var power := int(stats.get("attack_power", 0))
		if weapon == entry.weapon:
			power += int(entry.attack_power) - int(base.get("attack_power", 0))
		var max_hp := clampi(entry.max_health + int(stats.get("hp_delta", 0)) - int(base.get("hp_delta", 0)), 1, 12)
		var hp := clampi(max_hp - (entry.max_health - entry.health), 1, max_hp) if entry.health > 0 else 0
		profiles[entry.template] = {"weapon": weapon, "crest": crest, "party_id": id,
			"starting_crest_experience": int(progress.get(crest, {}).get("experience", 0)),
			"unit_type": "空中" if CrestArt.is_sky(crest) else "陆地",
			"attack_power": maxi(0, power), "max_health": max_hp, "health": hp,
			"movement_power": clampi(entry.movement_power + int(stats.get("move_delta", 0)), 0, 14),
			"forge_modifiers": stats}
	return {"party": profiles, "dust": forge.dust_g, "weapons": forge.owned_weapons.duplicate(), "crests": crests.duplicate()}
