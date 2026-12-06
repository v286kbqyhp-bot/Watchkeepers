extends RefCounted

const COMMON := preload("res://art/crests/crest_common_color.png")
const SKY := preload("res://art/crests/crest_sky_color.png")
const UP := preload("res://art/crests/crest_up_color.png")

const SHOP_STOCK := ["crest_common", "crest_sky", "crest_veteran", "crest_common"]
const DEFINITIONS := {
	"crest_common": {"name": "普通纹章", "price_key": "common_crest", "desc": "角色出征必需。击杀地精积累经验并抽取升级效果。"},
	"crest_sky": {"name": "天空纹章", "price_key": "legendary_crest", "desc": "装备者变为空中单位。"},
	"crest_veteran": {"name": "UP纹章", "price_key": "legendary_crest", "desc": "每次直接击杀地精时，额外获得 2 点经验。"},
}

static func is_sky(id: String) -> bool:
	return id == "crest_sky" or id.begins_with("crest_sky_")

static func definition_for(id: String) -> Dictionary:
	for type in DEFINITIONS:
		if id == type or id.begins_with(type + "_"):
			return DEFINITIONS[type]
	return DEFINITIONS.crest_common

static func texture_for(id: String) -> Texture2D:
	if is_sky(id):
		return SKY
	if id == "crest_veteran" or id.begins_with("crest_veteran_"):
		return UP
	if id == "crest_common" or id.begins_with("crest_common_") or id.begins_with("crest_bought_"):
		return COMMON
	return null
