extends SceneTree
const Stock := preload("res://shop/shop_stock.gd")
var failures := 0
var checks := 0

func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error(message)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var known := Stock.known_items({"owned_crests":["crest_sky_1"], "redeemable_crests":[{"id":"crest_veteran_4"}],
		"redeemable_sales":{"a":{"offer":{"id":"rune_xi"}},"b":{"offer":{"id":"weapon_sword"},"slots":[{"rune_id":"rune_flame"}]}}},
		{"rune_inventory":[{"rune_id":"rune_value"}],"weapon_rune_slots":{"weapon_staff":[null,{"rune_id":"rune_sharp"}]}})
	check(known.size() == 7 and "rune_tough" not in known, "已有、镶嵌、出售和遗失物品按种类恢复，不解锁从未见过的物品")
	for seed_value in 256:
		var stock := Stock.create(["rune_sharp"], seed_value)
		check(Stock.valid(stock) and stock.unlocked.size() == 2, "初始池仅含已知种类和普通纹章")
		var initial: Array = stock.unlocked.duplicate()
		var added := Stock.finish_expedition(stock,"one",{"rune_flame":2},true)
		check(added == ["rune_flame"] and stock.unlocked.size() == 3 and "rune_flame" in stock.offers, "新奖励解锁一次并上架，不额外抽保底")
		added = Stock.finish_expedition(stock,"two",{"coin":1},true)
		check(added.size() == 1 and stock.unlocked.size() == 4 and added[0] in stock.offers, "仅硬币的首通补抽一个尚未解锁种类并上架")
		stock.sold[0] = true
		var before: Array = stock.unlocked.duplicate()
		var old_count: int = stock.refresh_count
		Stock.finish_expedition(stock,"two",{"coin":1},true)
		check(stock.unlocked == before and stock.sold.is_empty() and stock.refresh_count == old_count + 1, "重打不扩池，但正式战果回营换货补充已售位置")
		Stock.finish_expedition(stock,"loss",{"coin":1},false)
		check(stock.unlocked == before and "loss" not in stock.cleared, "失败回营换货但不发首通保底")
		for stage in 10:
			Stock.finish_expedition(stock,str(stage),{},true)
		check(stock.unlocked.size() == Stock.all_ids().size() and Stock.valid(stock), "池子全部解锁后继续回营不会报错或重复扩池")
		for turn in 8:
			var previous: Array = stock.offers.duplicate()
			var missing := Stock.Forge.RUNE_ORDER.filter(func(id): return id not in previous)
			Stock.refresh(stock)
			check(missing.size() == 1 and missing[0] in stock.offers, "五种符文四个货位时，必上上一批未出现的种类，达到最小重复")
			check(stock.offers != previous and stock.offers[2] == Stock.COMMON and Stock.valid(stock), "候选充足时货架会变化，普通纹章始终保留")
		var same := stock.duplicate(true)
		Stock.finish_expedition(stock,"future",{},true)
		Stock.finish_expedition(same,"future",{},true)
		check(stock == same, "保存的随机状态决定后续货架，重新载入不重抽")
		check(initial.all(func(id): return id in stock.unlocked), "扩池永不移除原种类")
	var empty := Stock.create([],123)
	check(Stock.valid(empty) and empty.offers[0] == "", "无已知符文时不捏造解锁，不影响普通纹章供应")
	var rewards := Stock.create([],123)
	var introduced := Stock.finish_expedition(rewards,"chest",{"crest_veteran":1,"rune_xi":1,"coin":2},true)
	check(introduced.size() == 2 and introduced.all(func(id): return id in rewards.offers), "宝箱和关卡给出多个新物品时全部解锁并上架，不额外保底")
	var invalid := rewards.duplicate(true)
	invalid.offers[0] = "rune_flame"
	check(not Stock.valid(invalid), "拒绝货架出现未解锁种类的存档")
	invalid = rewards.duplicate(true)
	invalid.sold[8] = true
	check(not Stock.valid(invalid), "拒绝非法已售位置")
	root.get_node("BackgroundMusic").queue_free()
	await process_frame
	await process_frame
	print("Shop stock checks=",checks," failures=",failures)
	quit(failures)
