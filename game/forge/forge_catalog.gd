class_name ForgeCatalog
extends RefCounted
## 武器锻造配表与只读查询（对接 docs/design/武器设计文档.md 与 game/economy/prototype.tres）。
## 所有武器与符文数值均为首轮试算值，经济单价统一从 EconomyConfig 读取，不在界面内硬编码。

const WEAPON_ORDER: Array[String] = [
	"weapon_sword",
	"weapon_bow",
	"weapon_staff",
	"weapon_hammer",
]

const WEAPONS: Dictionary = {
	"weapon_sword": {
		"id": "weapon_sword",
		"name": "长剑",
		"base_attack": 2,
		"rune_slots": 2,
		"initial_owned": true,
		"craft_multiplier": 1.0,
		"effect_summary": "相邻 1 格 · 攻击力 2（试算）· 沿攻击方向推 1 格",
		"craft_desc": "选择上下左右相邻 1 格，造成 2 点直接伤害（试算）并将目标沿攻击方向推 1 格。",
		"upgrades": [
			{
				"id": "sword_damage",
				"title": "长剑 · 伤害 +1",
				"preview_before": "攻击力 2 → ",
				"preview_after": "3",
				"upgraded_desc": "攻击力 2 → 3（试算）",
				"coin_cost": 1,
			},
			{
				"id": "sword_hp",
				"title": "持有者最大生命 +2",
				"preview_before": "未强化",
				"preview_after": "",
				"selected_before": "最大生命 +0 → ",
				"selected_after": "+2",
				"upgraded_desc": "持有者最大生命 +2",
				"coin_cost": 1,
			},
		],
	},
	"weapon_bow": {
		"id": "weapon_bow",
		"name": "长弓",
		"base_attack": 1,
		"rune_slots": 2,
		"initial_owned": true,
		"craft_multiplier": 1.0,
		"effect_summary": "直线首个目标 · 攻击力 1（试算）· 生命 -1 · 推 1 格",
		"craft_desc": "直线射击首个单位或石地，造成 1 点伤害（试算）并沿射击方向推 1 格；基础效果生命值 -1。",
		"upgrades": [
			{
				"id": "bow_hp",
				"title": "持有者最大生命 +1",
				"preview_before": "生命修正 -1 → ",
				"preview_after": "0",
				"upgraded_desc": "抵消基础生命 -1 惩罚",
				"coin_cost": 1,
			},
			{
				"id": "bow_move",
				"title": "持有者移动力 +1",
				"preview_before": "基础移动力 3 → ",
				"preview_after": "4",
				"upgraded_desc": "持有者移动力 +1",
				"coin_cost": 1,
			},
		],
	},
	"weapon_staff": {
		"id": "weapon_staff",
		"name": "法杖",
		"base_attack": 1,
		"rune_slots": 2,
		"initial_owned": true,
		"craft_multiplier": 1.0,
		"effect_summary": "直线 2–4 格抛射 · 中心 1 伤 + 四周推 1 格 · 点燃草地",
		"craft_desc": "同一直线 2–4 格抛射，中心格造成 1 点伤害（试算），四周相邻 4 格向外推 1 格；落点草地引燃。",
		"upgrades": [
			{
				"id": "staff_damage",
				"title": "法杖 · 目标格伤害 +1",
				"preview_before": "中心伤害 1 → ",
				"preview_after": "2",
				"upgraded_desc": "目标格直接伤害 1 → 2（试算）",
				"coin_cost": 1,
			},
			{
				"id": "staff_safe_collector",
				"title": "攻击不伤害水晶采集器",
				"preview_before": "未强化",
				"preview_after": "",
				"selected_before": "采集器保护：",
				"selected_after": "免疫本武器伤害",
				"upgraded_desc": "本武器攻击不伤害水晶采集器",
				"coin_cost": 1,
			},
		],
	},
	"weapon_hammer": {
		"id": "weapon_hammer",
		"name": "战锤",
		"base_attack": 1,
		"rune_slots": 1,
		"initial_owned": false,
		"craft_multiplier": 1.0,
		"effect_summary": "相邻 1 格 · 生命 +1 · 前方横排三格推 1 格（试算）",
		"craft_desc": "选择上下左右相邻 1 格，基础生命值 +1，对前方横排三格造成 1 点伤害（试算）并同向推 1 格。",
		"upgrades": [
			{
				"id": "hammer_hp",
				"title": "持有者最大生命 +1",
				"preview_before": "生命加成 +1 → ",
				"preview_after": "+2",
				"upgraded_desc": "持有者最大生命累计 +2",
				"coin_cost": 1,
			},
			{
				"id": "hammer_move",
				"title": "持有者移动力 +1",
				"preview_before": "基础移动力 3 → ",
				"preview_after": "4",
				"upgraded_desc": "持有者移动力 +1",
				"coin_cost": 1,
			},
		],
	},
}

const RUNE_ORDER: Array[String] = [
	"rune_sharp",
	"rune_value",
	"rune_flame",
	"rune_tough",
	"rune_xi",
]

const RUNES: Dictionary = {
	"rune_sharp": {
		"id": "rune_sharp",
		"name": "锋锐",
		"scene": "res://runes/types/rune_sharp.tscn",
		"accent_color": Color("#5aa9e6"),
		"base_desc": "攻击满生命值目标时，直接伤害 +1。（试算）",
		"upgraded_desc": "攻击任意目标时，直接伤害 +1。（试算）",
		"upgrade_hint": "满血增伤 → 任意目标直接伤害 +1",
		"coin_cost": 1,
	},
	"rune_value": {
		"id": "rune_value",
		"name": "价值",
		"scene": "res://runes/types/rune_value.tscn",
		"accent_color": Color("#d99c30"),
		"base_desc": "出售时额外获得 1 g 粉尘。（试算）",
		"upgraded_desc": "出售额外 +1 g 粉尘，且击杀地精掉落率提高。（试算）",
		"upgrade_hint": "附加击杀地精掉落物品概率提高",
		"coin_cost": 1,
	},
	"rune_flame": {
		"id": "rune_flame",
		"name": "烈焰",
		"scene": "res://runes/types/rune_flame.tscn",
		"accent_color": Color("#d95338"),
		"base_desc": "持有者免疫火焰伤害。（试算）",
		"upgraded_desc": "免疫火焰伤害；相邻四格敌方单位处于燃烧状态。（试算）",
		"upgrade_hint": "相邻四格敌方单位附加燃烧状态",
		"coin_cost": 1,
	},
	"rune_tough": {
		"id": "rune_tough",
		"name": "逆转",
		"scene": "res://runes/types/rune_tough.tscn",
		"accent_color": Color("#9d58d9"),
		"base_desc": "将本单位的推动效果改为拉动。（试算）",
		"upgraded_desc": "推动改为拉动，且持有者不再受到碰撞伤害。（试算）",
		"upgrade_hint": "持有者免疫碰撞伤害",
		"coin_cost": 1,
	},
	"rune_xi": {
		"id": "rune_xi",
		"name": "牵引",
		"scene": "res://runes/types/rune_xi.tscn",
		"accent_color": Color("#38a86b"),
		"base_desc": "派出史莱姆将相邻目标向自身牵引 1 格（CD=2，试算）。",
		"upgraded_desc": "派出史莱姆牵引目标 1 格，且牵引造成伤害。（试算）",
		"upgrade_hint": "史莱姆牵引额外造成伤害",
		"coin_cost": 1,
	},
}


static func get_weapon(weapon_id: String) -> Dictionary:
	return WEAPONS.get(weapon_id, {}).duplicate(true)


static func get_weapon_name(weapon_id: String) -> String:
	if WEAPONS.has(weapon_id):
		return String(WEAPONS[weapon_id].name)
	return weapon_id


static func get_weapon_slot_count(weapon_id: String) -> int:
	if WEAPONS.has(weapon_id):
		return int(WEAPONS[weapon_id].rune_slots)
	return 0


static func get_rune(rune_id: String) -> Dictionary:
	var clean_id := normalize_rune_id(rune_id)
	return RUNES.get(clean_id, {}).duplicate(true)


static func normalize_rune_id(rune_id: String) -> String:
	if RUNES.has(rune_id):
		return rune_id
	for id in RUNE_ORDER:
		if rune_id.begins_with(id):
			return id
	return rune_id
