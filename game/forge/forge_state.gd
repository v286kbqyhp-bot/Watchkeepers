class_name ForgeState
extends RefCounted
## 武器锻造运行态与交易结算逻辑（纯数据与规则，供正式锻造界面、营地同步与自动化测试共用）。
## 所有价格、手续费与低储备提醒统一委托给 game/economy/balance.gd。

const CATALOG := preload("res://forge/forge_catalog.gd")

## 当前营地阶段（1 起算，影响硬币售价、武器制作价与下次税额提醒线）。
var stage: int = 1
## 营地打开锻造时传入即将出征的关卡，用于显示税额和计算储备提醒。
var next_level: Resource
## 当前粉尘余额（单位：g，整克结算）。
var dust_g: int = 24
## 当前强化硬币数量（单位：枚）。
var coins: int = 2
## 本次回营是否已触发过低储备提醒（每次回营最多打断提醒一次）。
var warned_this_visit: bool = false
## 经济规则配表实例（默认加载 res://economy/prototype.tres）。
var economy: Resource

## 已持有的成品武器 ID 列表（不可重复获取同一种武器）。
var owned_weapons: Array[String] = []
## 已解锁的武器图纸 ID 列表（制作完成后仍保留在列表中，但标记为已持有不可重制）。
var unlocked_blueprints: Array[String] = []
## 每把武器的自身能力强化记录：weapon_id -> Dictionary[upgrade_id, bool]
var weapon_upgrades: Dictionary = {}
## 每把武器的符文槽状态：weapon_id -> Array[Variant]（空槽为 null，已装配为 {"rune_id": String, "upgraded": bool, "invested_coins": int}）
var weapon_rune_slots: Dictionary = {}
## 未装配库存符文列表：Array[Dictionary]（每项 {"uid": String, "rune_id": String}）
var rune_inventory: Array[Dictionary] = []

var _uid_counter: int = 1


static func create_default(econ: Resource = null) -> ForgeState:
	var st := ForgeState.new()
	st.economy = econ if econ != null else load("res://economy/prototype.tres")
	st.stage = 1
	st.dust_g = 24
	st.coins = 2
	st.warned_this_visit = false
	st.setup_inventory(
		["weapon_sword", "weapon_bow", "weapon_staff"],
		["weapon_hammer"],
		["rune_value", "rune_flame"]
	)
	# 默认示例状态与审阅稿一致：长剑槽位 1 装配「锋锐」，便于直接检查升级与装拆双流程。
	st._set_slot_direct("weapon_sword", 0, "rune_sharp", false, 0)
	return st


func setup_inventory(weapons: Array, blueprints: Array, inventory_runes: Array) -> void:
	owned_weapons.clear()
	for w in weapons:
		var wid := String(w)
		if CATALOG.WEAPONS.has(wid) and not owned_weapons.has(wid):
			owned_weapons.append(wid)
			_ensure_weapon_initialized(wid)

	unlocked_blueprints.clear()
	for bp in blueprints:
		unlock_blueprint(String(bp))

	rune_inventory.clear()
	for r in inventory_runes:
		if r is Dictionary:
			add_inventory_rune(String(r.get("rune_id", r.get("id", ""))))
		else:
			add_inventory_rune(String(r))


func unlock_blueprint(weapon_id: String) -> void:
	if CATALOG.WEAPONS.has(weapon_id) and not unlocked_blueprints.has(weapon_id):
		unlocked_blueprints.append(weapon_id)
		_ensure_weapon_initialized(weapon_id)


func _ensure_weapon_initialized(weapon_id: String) -> void:
	if not weapon_upgrades.has(weapon_id):
		weapon_upgrades[weapon_id] = {}
	var slot_count := CATALOG.get_weapon_slot_count(weapon_id)
	if not weapon_rune_slots.has(weapon_id):
		var arr: Array = []
		arr.resize(slot_count)
		for i in slot_count:
			arr[i] = null
		weapon_rune_slots[weapon_id] = arr
	else:
		var existing: Array = weapon_rune_slots[weapon_id]
		if existing.size() != slot_count:
			existing.resize(slot_count)


func _set_slot_direct(weapon_id: String, slot_idx: int, rune_id: String, upgraded: bool, invested: int) -> void:
	_ensure_weapon_initialized(weapon_id)
	var slots: Array = weapon_rune_slots[weapon_id]
	if slot_idx < 0 or slot_idx >= slots.size():
		return
	var clean_id := CATALOG.normalize_rune_id(rune_id)
	if not CATALOG.RUNES.has(clean_id):
		return
	slots[slot_idx] = {
		"uid": "rune_inst_%d" % _next_uid(),
		"rune_id": clean_id,
		"upgraded": upgraded,
		"invested_coins": invested,
	}


func _next_uid() -> int:
	var v := _uid_counter
	_uid_counter += 1
	return v


func add_inventory_rune(rune_id: String) -> Dictionary:
	var clean_id := CATALOG.normalize_rune_id(rune_id)
	if not CATALOG.RUNES.has(clean_id):
		return {}
	var entry := {
		"uid": "rune_inst_%d" % _next_uid(),
		"rune_id": clean_id,
	}
	rune_inventory.append(entry)
	return entry


func uncrafted_blueprints() -> Array[String]:
	var remaining: Array[String] = []
	for blueprint_id in unlocked_blueprints:
		if not owned_weapons.has(blueprint_id):
			remaining.append(blueprint_id)
	return remaining


func find_inventory_index(rune_uid: String) -> int:
	for i in rune_inventory.size():
		if String(rune_inventory[i].uid) == rune_uid:
			return i
	return -1


func coin_price_g() -> int:
	return int(economy.price_g("coin", stage))


func craft_price_g(weapon_id: String) -> int:
	var mult := 1.0
	if CATALOG.WEAPONS.has(weapon_id):
		mult = float(CATALOG.WEAPONS[weapon_id].get("craft_multiplier", 1.0))
	return int(economy.price_g("weapon_craft", stage, mult))


func rune_install_cost_g() -> int:
	return int(economy.rune_install_g)


func rune_remove_cost_g() -> int:
	return int(economy.rune_remove_g)


func next_tax_g() -> int:
	return next_level.tax_g(economy) if next_level != null else economy.tax_g(stage)


## 判断支付 cost_g 粉尘后是否需要弹出 NPC 低储备提醒（余额低于下次税额的 warning_percent% 且本次回营未提醒过）。
func would_trigger_low_reserve_warning(cost_g: int) -> bool:
	if cost_g <= 0 or dust_g < cost_g:
		return false
	return bool(economy.needs_warning(dust_g - cost_g, next_tax_g(), warned_this_visit))


func get_slots(weapon_id: String) -> Array:
	_ensure_weapon_initialized(weapon_id)
	return weapon_rune_slots[weapon_id]


func get_slot_entry(weapon_id: String, slot_idx: int) -> Variant:
	var slots := get_slots(weapon_id)
	if slot_idx < 0 or slot_idx >= slots.size():
		return null
	return slots[slot_idx]


## 返回指定武器在「升级」界面展示的全部能力条目（武器固有强化项 + 当前已装配符文的强化项）。
func list_upgrade_options(weapon_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not CATALOG.WEAPONS.has(weapon_id):
		return out
	_ensure_weapon_initialized(weapon_id)
	var up_map: Dictionary = weapon_upgrades[weapon_id]
	var w_def: Dictionary = CATALOG.WEAPONS[weapon_id]
	for raw_up in w_def.upgrades:
		var up: Dictionary = raw_up
		var uid := String(up.id)
		var is_done := bool(up_map.get(uid, false))
		var title := String(up.title)
		if up.has("profile_stat"):
			var stat := String(up.profile_stat)
			var current := int(compute_weapon_combat_profile(weapon_id)[stat])
			title += " %d" % current
			if not is_done:
				var projected := int(compute_weapon_combat_profile(weapon_id, uid)[stat])
				title += " → %d" % projected
		out.append({
			"key": "weapon:" + uid,
			"kind": "weapon",
			"upgrade_id": uid,
			"slot_index": -1,
			"title": title,
			"preview_before": String(up.get("preview_before", "")),
			"preview_after": String(up.get("preview_after", "")),
			"selected_before": String(up.get("selected_before", up.get("preview_before", ""))),
			"selected_after": String(up.get("selected_after", up.get("preview_after", ""))),
			"upgraded_desc": String(up.get("upgraded_desc", "")),
			"coin_cost": int(up.get("coin_cost", 1)),
			"upgraded": is_done,
		})

	var slots := get_slots(weapon_id)
	for i in slots.size():
		var slot_data: Variant = slots[i]
		if slot_data == null:
			continue
		var rid := String(slot_data.rune_id)
		var r_def := CATALOG.get_rune(rid)
		if r_def.is_empty():
			continue
		var r_done := bool(slot_data.upgraded)
		out.append({
			"key": "rune:%d" % i,
			"kind": "rune",
			"upgrade_id": rid,
			"slot_index": i,
			"title": "%s · 符文强化" % String(r_def.name),
			"preview_before": "已装配 · %s" % String(r_def.get("upgrade_hint", "可选能力见配表")),
			"preview_after": "",
			"selected_before": "强化后：",
			"selected_after": String(r_def.get("upgraded_desc", "")),
			"upgraded_desc": String(r_def.get("upgraded_desc", "已强化")),
			"coin_cost": int(r_def.get("coin_cost", 1)),
			"upgraded": r_done,
		})
	return out


func are_all_options_upgraded(weapon_id: String) -> bool:
	var opts := list_upgrade_options(weapon_id)
	if opts.is_empty():
		return false
	for opt in opts:
		if not bool(opt.upgraded):
			return false
	return true


func total_upgraded_count(weapon_id: String) -> int:
	var count := 0
	for opt in list_upgrade_options(weapon_id):
		if bool(opt.upgraded):
			count += 1
	return count


func get_upgrade_option(weapon_id: String, option_key: String) -> Dictionary:
	for option in list_upgrade_options(weapon_id):
		if option.key == option_key:
			return option
	return {}


## 每项强化最多生效一份。撤回后可以再次购买。
func upgrade_option(weapon_id: String, option_key: String) -> Error:
	if not owned_weapons.has(weapon_id):
		return ERR_DOES_NOT_EXIST
	var target := get_upgrade_option(weapon_id, option_key)
	if target.is_empty():
		return ERR_INVALID_PARAMETER
	if bool(target.upgraded):
		return ERR_ALREADY_EXISTS
	var cost := int(target.coin_cost)
	if coins < cost:
		return ERR_CANT_ACQUIRE_RESOURCE

	coins -= cost
	if String(target.kind) == "weapon":
		weapon_upgrades[weapon_id][String(target.upgrade_id)] = true
	elif String(target.kind) == "rune":
		var idx := int(target.slot_index)
		var slot_entry: Dictionary = weapon_rune_slots[weapon_id][idx]
		slot_entry.upgraded = true
		slot_entry.invested_coins = cost
	return OK


func revert_upgrade(weapon_id: String, option_key: String) -> Error:
	if not owned_weapons.has(weapon_id):
		return ERR_DOES_NOT_EXIST
	var target := get_upgrade_option(weapon_id, option_key)
	if target.is_empty():
		return ERR_INVALID_PARAMETER
	if not target.upgraded:
		return ERR_DOES_NOT_EXIST

	if target.kind == "weapon":
		weapon_upgrades[weapon_id].erase(target.upgrade_id)
		coins += int(target.coin_cost)
	else:
		var slot_entry: Dictionary = weapon_rune_slots[weapon_id][int(target.slot_index)]
		coins += maxi(0, int(slot_entry.get("invested_coins", 0)))
		slot_entry.upgraded = false
		slot_entry.invested_coins = 0
	return OK


## 购买 1 枚强化硬币（只增加硬币与扣减粉尘，绝不自动强化武器）。
func buy_upgrade_coin(acknowledge_low_reserve: bool = false) -> Error:
	var cost := coin_price_g()
	if dust_g < cost:
		return ERR_CANT_ACQUIRE_RESOURCE
	if would_trigger_low_reserve_warning(cost):
		if not acknowledge_low_reserve:
			return ERR_BUSY
		warned_this_visit = true
	dust_g -= cost
	coins += 1
	return OK


## 按已解锁图纸制作一把武器成品（同一种武器不可重复获取，制作后不自动装备到角色）。
func craft_weapon(weapon_id: String, acknowledge_low_reserve: bool = false) -> Error:
	if not CATALOG.WEAPONS.has(weapon_id):
		return ERR_DOES_NOT_EXIST
	if owned_weapons.has(weapon_id):
		return ERR_ALREADY_EXISTS
	if not unlocked_blueprints.has(weapon_id):
		return ERR_LOCKED
	var cost := craft_price_g(weapon_id)
	if dust_g < cost:
		return ERR_CANT_ACQUIRE_RESOURCE
	if would_trigger_low_reserve_warning(cost):
		if not acknowledge_low_reserve:
			return ERR_BUSY
		warned_this_visit = true
	dust_g -= cost
	owned_weapons.append(weapon_id)
	_ensure_weapon_initialized(weapon_id)
	return OK


## 将库存中的一枚符文装配到指定武器的空槽位（槽位已占用时拒绝直接覆盖）。
func install_rune(weapon_id: String, slot_idx: int, rune_uid: String, acknowledge_low_reserve: bool = false) -> Error:
	if not owned_weapons.has(weapon_id):
		return ERR_DOES_NOT_EXIST
	var slots := get_slots(weapon_id)
	if slot_idx < 0 or slot_idx >= slots.size():
		return ERR_INVALID_PARAMETER
	if slots[slot_idx] != null:
		return ERR_ALREADY_IN_USE
	var inv_idx := find_inventory_index(rune_uid)
	if inv_idx == -1:
		return ERR_DOES_NOT_EXIST
	var cost := rune_install_cost_g()
	if dust_g < cost:
		return ERR_CANT_ACQUIRE_RESOURCE
	if would_trigger_low_reserve_warning(cost):
		if not acknowledge_low_reserve:
			return ERR_BUSY
		warned_this_visit = true

	dust_g -= cost
	var inv_item: Dictionary = rune_inventory[inv_idx]
	rune_inventory.remove_at(inv_idx)
	slots[slot_idx] = {
		"uid": String(inv_item.uid),
		"rune_id": String(inv_item.rune_id),
		"upgraded": false,
		"invested_coins": 0,
	}
	return OK


## 付费完整拆卸槽位中的符文：扣除拆卸费，符文回到未装配库存，并全额返还该符文已投入的强化硬币。
func remove_rune_paid(weapon_id: String, slot_idx: int, acknowledge_low_reserve: bool = false) -> Dictionary:
	if not owned_weapons.has(weapon_id):
		return {"error": ERR_DOES_NOT_EXIST}
	var slots := get_slots(weapon_id)
	if slot_idx < 0 or slot_idx >= slots.size() or slots[slot_idx] == null:
		return {"error": ERR_INVALID_PARAMETER}
	var cost := rune_remove_cost_g()
	if dust_g < cost:
		return {"error": ERR_CANT_ACQUIRE_RESOURCE}
	if would_trigger_low_reserve_warning(cost):
		if not acknowledge_low_reserve:
			return {"error": ERR_BUSY}
		warned_this_visit = true

	var slot_entry: Dictionary = slots[slot_idx]
	var refunded := int(slot_entry.get("invested_coins", 0))
	dust_g -= cost
	coins += refunded
	slots[slot_idx] = null
	var returned_item := {
		"uid": String(slot_entry.uid),
		"rune_id": String(slot_entry.rune_id),
	}
	rune_inventory.append(returned_item)
	return {
		"error": OK,
		"cost_g": cost,
		"refunded_coins": refunded,
		"rune_id": String(slot_entry.rune_id),
	}


## 免费清除槽位中的符文：0 g 粉尘，永久销毁该符文（不进入库存，不返还强化硬币）。
func clear_rune_permanently(weapon_id: String, slot_idx: int) -> Error:
	if not owned_weapons.has(weapon_id):
		return ERR_DOES_NOT_EXIST
	var slots := get_slots(weapon_id)
	if slot_idx < 0 or slot_idx >= slots.size() or slots[slot_idx] == null:
		return ERR_INVALID_PARAMETER
	slots[slot_idx] = null
	return OK


## 汇总营地与战斗共用的装备属性。传入固有强化 ID 时，在副本上预览购买后的属性。
func compute_weapon_combat_profile(weapon_id: String, preview_upgrade_id := "") -> Dictionary:
	var w_def := CATALOG.get_weapon(weapon_id)
	if w_def.is_empty():
		return {}
	_ensure_weapon_initialized(weapon_id)
	var up_map: Dictionary = weapon_upgrades.get(weapon_id, {})
	if not preview_upgrade_id.is_empty():
		up_map = up_map.duplicate()
		up_map[preview_upgrade_id] = true

	var attack_power := int(w_def.get("base_attack", 1))
	var hp_delta := 0
	var move_delta := 0
	var safe_collector := false

	# 基础武器生命修正（对齐《武器设计文档》：长弓 -1，法杖 -1，战锤 +1，长剑 0）
	match weapon_id:
		"weapon_bow", "weapon_staff":
			hp_delta = -1
		"weapon_hammer":
			hp_delta = 1

	# 武器固有强化项生效
	if bool(up_map.get("sword_damage", false)):
		attack_power += 1
	if bool(up_map.get("sword_hp", false)):
		hp_delta += 2
	if bool(up_map.get("bow_hp", false)):
		hp_delta += 1
	if bool(up_map.get("bow_move", false)):
		move_delta += 1
	if bool(up_map.get("staff_damage", false)):
		attack_power += 1
	if bool(up_map.get("staff_safe_collector", false)):
		safe_collector = true
	if bool(up_map.get("hammer_hp", false)):
		hp_delta += 1
	if bool(up_map.get("hammer_move", false)):
		move_delta += 1

	# 已装配符文与符文强化生效
	var flat_attack_bonus := 0
	var sharp_full_hp_bonus := 0
	var pull_instead_of_push := false
	var collision_immune := false
	var fire_immune := false
	var flame_aura := false
	var resale_bonus_g := 0
	var drop_rate_bonus := false
	var slime_pull_skill := false
	var slime_damage := false
	var rune_badges: Array[String] = []

	for slot_entry in get_slots(weapon_id):
		if slot_entry == null:
			continue
		var rid := String(slot_entry.rune_id)
		var is_up := bool(slot_entry.upgraded)
		var r_def := CATALOG.get_rune(rid)
		var r_name := String(r_def.get("name", rid))
		rune_badges.append(("%s★" % r_name) if is_up else r_name)
		match rid:
			"rune_sharp":
				if is_up:
					flat_attack_bonus += 1
				else:
					sharp_full_hp_bonus += 1
			"rune_value":
				resale_bonus_g += 1
				if is_up:
					drop_rate_bonus = true
			"rune_tough":
				pull_instead_of_push = true
				if is_up:
					collision_immune = true
			"rune_flame":
				fire_immune = true
				if is_up:
					flame_aura = true
			"rune_xi":
				slime_pull_skill = true
				if is_up:
					slime_damage = true

	return {
		"weapon_id": weapon_id,
		"attack_power": attack_power + flat_attack_bonus,
		"flat_attack_bonus": flat_attack_bonus,
		"hp_delta": hp_delta,
		"hero_max_health": maxi(1, 3 + hp_delta),
		"move_delta": move_delta,
		"hero_movement_power": maxi(1, 3 + move_delta),
		"safe_collector": safe_collector,
		"sharp_full_hp_bonus": sharp_full_hp_bonus,
		"pull_instead_of_push": pull_instead_of_push,
		"collision_immune": collision_immune,
		"fire_immune": fire_immune,
		"flame_aura": flame_aura,
		"resale_bonus_g": resale_bonus_g,
		"drop_rate_bonus": drop_rate_bonus,
		"slime_pull_skill": slime_pull_skill,
		"slime_damage": slime_damage,
		"rune_badges": rune_badges,
	}


## 计算武器整件出售可得粉尘（含「价值」符文的 +1 g 出售加成）。
func weapon_resale_value_g(weapon_id: String) -> int:
	var base_val := craft_price_g(weapon_id)
	var prof := compute_weapon_combat_profile(weapon_id)
	return int(economy.resale_g(base_val)) + int(prof.get("resale_bonus_g", 0))

