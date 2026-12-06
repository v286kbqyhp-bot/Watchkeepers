extends RefCounted
## 商店与宝箱使用相同的物品名称、用途、分类和图标来源。
const Rewards := preload("res://levels/mission_rewards.gd")
const Book := preload("res://forge/forge_book_skin.gd")
const Currency := preload("res://art/currency/currency_amount.gd")
const BLUEPRINT := preload("res://forge/art/sprites/Scroll_1.png")

static func quantity_text(id: String, amount: int) -> String:
	return "%d g" % amount if id == Rewards.CRYSTAL else "×%d" % amount

static func details(id: String) -> Dictionary:
	if Rewards.Forge.RUNES.has(id):
		var rune: Dictionary = Rewards.Forge.RUNES[id]
		return {"id": id, "name": Rewards.title(id), "rarity": "符文", "rarity_color": rune.accent_color,
			"desc": rune.base_desc, "scene": rune.scene, "price_key": "rune"}
	if Rewards.Crests.DEFINITIONS.has(id):
		var crest := Rewards.Crests.definition_for(id).duplicate()
		var common: bool = crest.price_key == "common_crest"
		crest.merge({"id": id, "rarity": "普通纹章" if common else "传奇纹章",
			"rarity_color": Color("#56626a") if common else Color("#9c6934")})
		return crest
	var kind := &"coin" if id == Rewards.COIN else &"dust"
	return {"id": id, "name": Rewards.title(id), "rarity": "货币", "desc": Currency.DETAILS[kind],
		"rarity_color": Currency.PALETTE.COIN_TEXT if kind == &"coin" else Currency.PALETTE.DUST_TEXT}

static func icon(id: String, extent: int) -> TextureRect:
	if Rewards.Forge.RUNES.has(id): return Book.rune_icon(id, extent)
	var art := TextureRect.new()
	if id in [Rewards.COIN, Rewards.CRYSTAL]:
		art.texture = Currency.COIN if id == Rewards.COIN else Currency.CRYSTAL
	elif Rewards.Crests.DEFINITIONS.has(id): art.texture = Rewards.Crests.texture_for(id)
	else: art.texture = BLUEPRINT
	art.custom_minimum_size = Vector2.ONE * extent
	art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return art
