extends RefCounted
## 永久解锁与本次货架分开保存；换货只发生在出征战果正式回营时。
const Forge := preload("res://forge/forge_catalog.gd")
const Crests := preload("res://art/crests/crest_art.gd")
const RUNE_SLOTS := [0, 1, 4, 5]
const CREST_SLOTS := [2, 3, 6, 7]
const COMMON := "crest_common"

static func all_ids() -> Array:
	return Array(Forge.RUNE_ORDER) + Crests.DEFINITIONS.keys()

static func _add(ids: Array, id: String) -> void:
	if (Forge.RUNES.has(id) or Crests.DEFINITIONS.has(id)) and id not in ids: ids.append(id)

static func _crest_type(id: String) -> String:
	for kind: String in Crests.DEFINITIONS:
		if id == kind or id.begins_with(kind + "_"): return kind
	return COMMON if id.begins_with("crest_bought_") else ""

static func known_items(camp: Dictionary, forge: Dictionary) -> Array:
	var known: Array = [COMMON]
	for id: String in camp.get("owned_crests", []): _add(known, _crest_type(id))
	for entry: Dictionary in camp.get("redeemable_crests", []): _add(known, _crest_type(str(entry.get("id", ""))))
	for entry: Dictionary in forge.get("rune_inventory", []): _add(known, str(entry.get("rune_id", "")))
	for slots: Array in forge.get("weapon_rune_slots", {}).values():
		for rune in slots:
			if rune is Dictionary: _add(known, str(rune.get("rune_id", "")))
	for sale: Dictionary in camp.get("redeemable_sales", {}).values():
		var item: Dictionary = sale.get("offer", {})
		_add(known, _crest_type(str(item.get("id", ""))))
		_add(known, str(item.get("id", "")))
		for rune in sale.get("slots", []):
			if rune is Dictionary: _add(known, str(rune.get("rune_id", "")))
	return known

static func create(known: Array, seed_value: int) -> Dictionary:
	var unlocked: Array = [COMMON]
	for id: String in known: _add(unlocked, id)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var state := {"unlocked":unlocked, "offers":[], "sold":{}, "cleared":[], "rng_state":rng.state, "refresh_count":0}
	refresh(state)
	return state

static func level_key(level: Resource) -> String:
	return level.level_id if not level.level_id.is_empty() else "level:%d" % level.level_number

static func finish_expedition(state: Dictionary, key: String, rewards: Dictionary, victory: bool) -> Array:
	var added: Array = []
	for id: String in rewards:
		if int(rewards[id]) <= 0 or id in state.unlocked: continue
		_add(added, id)
	for id: String in added: _add(state.unlocked, id)
	if victory and key not in state.cleared:
		state.cleared.append(key)
		if added.is_empty():
			var locked := all_ids().filter(func(id): return id not in state.unlocked)
			if not locked.is_empty():
				var rng := RandomNumberGenerator.new()
				rng.state = state.rng_state
				var id: String = locked[rng.randi_range(0, locked.size() - 1)]
				state.unlocked.append(id)
				added.append(id)
				state.rng_state = rng.state
	refresh(state, added)
	return added

static func _shuffle(values: Array, rng: RandomNumberGenerator) -> void:
	for i in range(values.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var value = values[i]
		values[i] = values[j]
		values[j] = value

static func _category(pool: Array, previous: Array, added: Array, rng: RandomNumberGenerator, common := false) -> Array:
	if pool.is_empty(): return ["", "", "", ""]
	var chosen: Array = [COMMON] if common else []
	# 新解锁优先，其次上一批没出现的种类，最后才补老品；单批先尽量不重样。
	var groups := [pool.filter(func(id): return id in added), pool.filter(func(id): return id not in previous), pool.duplicate()]
	for group: Array in groups:
		_shuffle(group, rng)
		for id: String in group:
			if chosen.size() < 4 and id not in chosen: chosen.append(id)
	while chosen.size() < 4:
		var least := 4
		var candidates: Array = []
		for id: String in pool:
			var count := chosen.count(id)
			if count < least:
				least = count
				candidates = [id]
			elif count == least: candidates.append(id)
		chosen.append(candidates[rng.randi_range(0, candidates.size() - 1)])
	var offset := 1 if common else 0
	var movable := chosen.slice(offset)
	_shuffle(movable, rng)
	chosen = ([COMMON] if common else []) + movable
	if chosen == previous:
		for i in range(offset + 1, chosen.size()):
			if chosen[i] != chosen[offset]:
				var value = chosen[offset]
				chosen[offset] = chosen[i]
				chosen[i] = value
				break
	return chosen

static func refresh(state: Dictionary, added: Array = []) -> void:
	var rng := RandomNumberGenerator.new()
	rng.state = state.rng_state
	var previous: Array = state.offers if state.offers.size() == 8 else ["", "", "", "", "", "", "", ""]
	var runes := _category(state.unlocked.filter(func(id): return Forge.RUNES.has(id)), RUNE_SLOTS.map(func(slot): return previous[slot]), added, rng)
	var crests := _category(state.unlocked.filter(func(id): return Crests.DEFINITIONS.has(id)), CREST_SLOTS.map(func(slot): return previous[slot]), added, rng, true)
	var offers: Array = ["", "", "", "", "", "", "", ""]
	for i in 4:
		offers[RUNE_SLOTS[i]] = runes[i]
		offers[CREST_SLOTS[i]] = crests[i]
	state.offers = offers
	state.sold = {}
	state.rng_state = rng.state
	state.refresh_count += 1

static func valid(state: Dictionary) -> bool:
	for field in ["unlocked", "offers", "cleared"]:
		if not state.get(field) is Array or state[field].any(func(id): return not id is String): return false
	if not state.get("sold") is Dictionary or not state.get("rng_state") is int or not state.get("refresh_count") is int: return false
	if state.refresh_count < 1 or state.offers.size() != 8 or COMMON not in state.unlocked: return false
	if state.unlocked.any(func(id): return id not in all_ids() or state.unlocked.count(id) != 1): return false
	if state.cleared.any(func(id): return id.is_empty() or state.cleared.count(id) != 1): return false
	for slot in 8:
		var id: String = state.offers[slot]
		if id.is_empty():
			if slot in CREST_SLOTS or state.unlocked.any(func(item): return Forge.RUNES.has(item)): return false
		elif id not in state.unlocked or (slot in RUNE_SLOTS) != Forge.RUNES.has(id): return false
	if state.offers[2] != COMMON: return false
	for slot in state.sold:
		if not slot is int or slot < 0 or slot >= 8 or state.offers[slot].is_empty() or not state.sold[slot] is bool or not state.sold[slot]: return false
	return true
