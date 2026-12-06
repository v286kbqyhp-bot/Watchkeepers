extends RefCounted
## 战役存档保存下一次可出征的营地状态。

const Camp := preload("res://camp/camp_scene.gd")
const Expedition := preload("res://camp/expedition.gd")
const Island := preload("res://camp/island_campaign.gd")
const VERSION := 1
const DIGEST_BYTES := 32
const CAMP_FIELDS := [
	"camp_stage", "dust_balance_g", "upgrade_coins", "unpaid_tax_g",
	"recruited_character_ids", "owned_weapons", "unlocked_blueprints",
	"owned_crests", "crest_names", "crest_progress", "weapon_levels", "redeemable_crests", "redeemable_sales",
	"tutorial_enabled", "tutorial_seen",
	"shop_progress",
]
const FORGE_FIELDS := [
	"weapon_upgrades", "weapon_rune_slots", "rune_inventory", "_uid_counter", "warned_this_visit",
]


static func _fields(source: Object, names: Array) -> Dictionary:
	var values := {}
	for field in names:
		values[field] = source.get(field)
	return values.duplicate(true)


static func capture(camp: Camp) -> Dictionary:
	var loadouts := {}
	for id in camp.character_ids:
		loadouts[id] = camp.expedition.loadout(id)
	return {
		"version": VERSION, "island_index": camp.campaign.index, "reward_rng": camp.campaign.rng.state,
		"camp": _fields(camp, CAMP_FIELDS), "forge": _fields(camp.forge_state, FORGE_FIELDS),
		"loadouts": loadouts,
	}


static func _matches_fields(values: Variant, defaults: Dictionary) -> bool:
	if not values is Dictionary:
		return false
	for key in defaults:
		if not values.has(key) or typeof(values[key]) != typeof(defaults[key]):
			return false
		if defaults[key] is Array and not defaults[key].is_same_typed(values[key]):
			return false
	return true


static func _build_expedition(data: Dictionary, characters: Array) -> RefCounted:
	var gear = Expedition.create(characters, data.camp.owned_weapons, data.camp.owned_crests)
	if gear == null:
		return null
	for id in characters:
		var slots: Variant = data.loadouts.get(id)
		if not slots is Dictionary:
			return null
		for slot in ["weapon", "crest"]:
			if not slots.has(slot) or gear.equip(id, slot, slots[slot]) != OK:
				return null
	return gear


static func restore(camp: Camp, data: Dictionary) -> void:
	# 背包在整备时就地修改，运行副本与上次落盘的数据分开持有。
	var copy := data.duplicate(true)
	copy.camp.merge({"crest_progress": {}, "redeemable_sales": {}, "tutorial_enabled":false, "tutorial_seen":{}})
	_migrate_crest_names(copy)
	_migrate_shop(copy)
	camp.expedition = _build_expedition(copy, camp.character_ids)
	camp.campaign.index = copy.island_index
	camp.campaign.rng.state = copy.reward_rng
	for field in CAMP_FIELDS:
		camp.set(field, copy.camp[field])
	for field in FORGE_FIELDS:
		camp.forge_state.set(field, copy.forge[field])
	camp.forge_state.owned_weapons.assign(camp.owned_weapons)
	camp.forge_state.unlocked_blueprints.assign(camp.unlocked_blueprints)
	camp.forge_state.stage = camp.camp_stage
	camp.forge_state.dust_g = camp.dust_balance_g
	camp.forge_state.coins = camp.upgrade_coins


static func _digest(payload: PackedByteArray) -> PackedByteArray:
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(payload)
	return hash.finish()


static func read_slot(path: String, defaults: Dictionary) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() <= DIGEST_BYTES or file.get_length() > 4 * 1024 * 1024:
		return {}
	var expected := file.get_buffer(DIGEST_BYTES)
	var payload := file.get_buffer(file.get_length() - DIGEST_BYTES)
	if _digest(payload) != expected:
		return {}
	var data: Variant = bytes_to_var(payload)
	if not data is Dictionary or data.get("version") != VERSION:
		return {}
	if not data.get("island_index") is int or data.island_index < 0 or data.island_index > Island.LEVELS.size():
		return {}
	if not data.get("reward_rng") is int or not data.get("loadouts") is Dictionary:
		return {}
	if data.get("camp") is Dictionary:
		data.camp.merge({"crest_progress": {}, "redeemable_sales": {}, "tutorial_enabled":false, "tutorial_seen":{}})
		var old_fields: Dictionary = defaults.camp.duplicate()
		old_fields.erase("shop_progress")
		if not _matches_fields(data.camp, old_fields): return {}
		if not _matches_fields(data.get("forge"), defaults.forge): return {}
		_migrate_shop(data)
	if not _matches_fields(data.get("camp"), defaults.camp) or not _matches_fields(data.get("forge"), defaults.forge):
		return {}
	if not _valid_crest_progress(data.camp.crest_progress):
		return {}
	if not Camp.ShopStock.valid(data.camp.shop_progress): return {}
	for id in data.camp.tutorial_seen:
		if not id is String or not data.camp.tutorial_seen[id] is bool or not data.camp.tutorial_seen[id]: return {}
	if _build_expedition(data, defaults.loadouts.keys()) == null:
		return {}
	_migrate_crest_names(data)
	return data

static func _migrate_crest_names(data: Dictionary) -> void:
	var id := "crest_common_druid"
	var old_name := "普通纹章（德鲁伊）"
	if data.camp.crest_names.get(id) == old_name:
		data.camp.crest_names[id] = "普通纹章"
	for entry in data.camp.redeemable_crests:
		if entry is Dictionary and entry.get("id") == id and entry.get("name") == old_name:
			entry.name = "普通纹章"
	var record: Variant = data.camp.redeemable_sales.get(id, {})
	if record is Dictionary:
		var offer: Variant = record.get("offer", {})
		if offer is Dictionary and offer.get("name") == old_name: offer.name = "普通纹章"

static func _migrate_shop(data: Dictionary) -> void:
	if data.camp.has("shop_progress"): return
	data.camp.shop_progress = Camp.ShopStock.create(Camp.ShopStock.known_items(data.camp, data.forge), data.reward_rng)
	# 旧档不补发历史保底，只根据已有、镶嵌、出售和遗失记录恢复种类。
	for level in Island.LEVELS.slice(0, data.island_index):
		data.camp.shop_progress.cleared.append(Camp.ShopStock.level_key(level))


static func _valid_crest_progress(progress: Dictionary) -> bool:
	for id in progress:
		var entry: Variant = progress[id]
		if not id is String or not entry is Dictionary:
			return false
		var experience: Variant = entry.get("experience", 0)
		var upgrades: Variant = entry.get("upgrades", [])
		if not experience is int or experience < 0 or not upgrades is Array:
			return false
		if upgrades.any(func(upgrade): return not upgrade is String or upgrade.is_empty()):
			return false
	return true


static func write_slot(path: String, data: Dictionary) -> Error:
	var temporary := "%s.%d.tmp" % [path, OS.get_process_id()]
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var payload := var_to_bytes(data)
	file.store_buffer(_digest(payload))
	file.store_buffer(payload)
	file.flush()
	var error := file.get_error()
	if error == OK and file.get_length() != DIGEST_BYTES + payload.size():
		error = ERR_FILE_CANT_WRITE
	file.close()
	if error == OK:
		error = DirAccess.rename_absolute(temporary, path)
	if error != OK:
		DirAccess.remove_absolute(temporary)
	return error
