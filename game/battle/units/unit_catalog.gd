extends RefCounted
## 单位原型数据；角色与地精数值沿用设计稿，地精为试算。
const EIRVANNA_NAME := "艾琳"
const ELF_NAME := "凯尔"
const DRUID_NAME := "布兰"
const IDS := ["elf", "goblin_raider", "goblin_slinger", "goblin_brute", "druid", "collector", "eirvanna", "dragon", "goblin_archer"]
const LABELS := ["精灵角色", "基础地精", "投石地精（试算）", "蛮兵地精（试算）", "德鲁伊角色", "水晶采集器", EIRVANNA_NAME, "飞行龙", "射箭地精"]
static func character_id(template: String) -> String:
	return template if template in ["elf","druid","eirvanna","dragon","goblin_archer"] else "goblin"

static func player_display_name(template: String, saved_name: String) -> String:
	var label := saved_name.trim_prefix("守望者·")
	match [template, label]:
		["eirvanna", "白袍女"]: return EIRVANNA_NAME
		["elf", "精灵"]: return ELF_NAME
		["druid", "德鲁伊"]: return DRUID_NAME
	return label

static func defaults(template: String) -> Dictionary:
	var data := {"template":template, "kind":"player", "name":ELF_NAME, "health":3, "max_health":3,
		"movement_power":3, "moves_left":1, "unit_type":"陆地", "weapon":"weapon_sword",
		"attack_power":2, "skill_cooldown":0, "statuses":[], "collector_state":"working"}
	match template:
		# 飞行近战外观已确认；数值暂沿用基础敌人的可编辑试算值。
		"dragon": data.merge({"kind":"goblin","name":"飞行龙","unit_type":"空中","weapon":"","attack_power":1},true)
		"eirvanna": data.merge({"name":EIRVANNA_NAME,"weapon":"weapon_staff","attack_power":1},true)
		"druid": data.merge({"name":DRUID_NAME,"weapon":"weapon_staff","attack_power":1},true)
		"goblin_raider": data.merge({"kind":"goblin","name":"基础地精","attack_power":1},true)
		"goblin_archer": data.merge({"kind":"goblin","name":"射箭地精","weapon":"weapon_bow","attack_power":1},true) # 生命3／移动3暂沿用基础地精试算值。
		"goblin_slinger": data.merge({"kind":"goblin","name":"投石地精","health":2,"max_health":2,"movement_power":2,"weapon":"weapon_staff","attack_power":1,"skill_cooldown":3},true)
		"goblin_brute": data.merge({"kind":"goblin","name":"蛮兵地精","health":5,"max_health":5,"movement_power":2,"weapon":"weapon_hammer"},true)
		"collector": data.merge({"kind":"collector","name":"水晶采集器","health":1,"max_health":1,"movement_power":0,"moves_left":0,"weapon":"","attack_power":0},true)
	return data

