extends RefCounted
## 奖池 ID 与锻造、钱包和营地物品对应。武器图纸解锁同 ID 的锻造配方。
const Forge = preload("res://forge/forge_catalog.gd")
const Crests := preload("res://art/crests/crest_art.gd")
const COIN := "coin"
const CRYSTAL := "crystal"
const CREST := "crest_common"
const BLUEPRINT_PREFIX := "blueprint:"

static func chest_items() -> Array:
	return [CRYSTAL, COIN] + Crests.DEFINITIONS.keys() + Forge.RUNE_ORDER

static func blueprint_weapon(id: String) -> String:
	if id.begins_with(BLUEPRINT_PREFIX):
		var weapon := id.trim_prefix(BLUEPRINT_PREFIX)
		if Forge.WEAPONS.has(weapon): return weapon
	return ""

static func title(id: String) -> String:
	match id:
		COIN: return "强化硬币"
		CRYSTAL: return "水晶"
	if Crests.DEFINITIONS.has(id): return Crests.DEFINITIONS[id].name
	if Forge.RUNES.has(id): return String(Forge.RUNES[id].name) + "符文"
	var weapon := blueprint_weapon(id)
	return Forge.get_weapon_name(weapon) + "图纸" if not weapon.is_empty() else ""
