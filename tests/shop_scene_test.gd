extends SceneTree
## 正式商店场景 res://shop/shop_scene.tscn 无头逻辑回归测试。

const SHOP_SCENE := preload("res://shop/shop_scene.tscn")
const ECONOMY := preload("res://economy/prototype.tres")

var failures := 0


func _check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		push_error("FAIL: %s" % msg)


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var shop: Control = SHOP_SCENE.instantiate()
	root.add_child(shop)
	await process_frame

	_check(shop.offers.size() == 4, "shop offers size should be 4")
	_check(shop.balance_g == 24, "initial balance should be 24")
	_check(shop.offers[3].id == "crest_common", "slot 3 should be confirmed common crest")

	var expected_rune_price: int = ECONOMY.price_g("rune", 1)
	var expected_crest_price: int = ECONOMY.price_g("common_crest", 1)
	_check(shop._price_of(shop.offers[0]) == expected_rune_price, "rune price matches economy table")
	_check(shop._price_of(shop.offers[3]) == expected_crest_price, "common crest price matches economy table")

	# 锁定第 2 格并刷新
	var locked_id: String = String(shop.offers[1].id)
	var old_slot0_id: String = String(shop.offers[0].id)
	shop.set_slot_locked(true, 1)
	var refreshed: bool = shop.refresh_shop()
	_check(refreshed, "refresh_shop should succeed with sufficient balance")
	_check(shop.balance_g == 22, "balance should deduct refresh_cost_g (24 -> 22)")
	_check(String(shop.offers[1].id) == locked_id, "locked slot 1 should remain unchanged")
	_check(String(shop.offers[0].id) != old_slot0_id, "unlocked slot 0 should rotate to new rune")
	_check(String(shop.offers[0].id) != String(shop.offers[1].id) and String(shop.offers[0].id) != String(shop.offers[2].id), "rune slots should not duplicate")

	# 购买第 1 格并验证信号与余额
	var purchased_events: Array = []
	shop.item_purchased.connect(func(slot: int, item: Dictionary, cost_g: int) -> void:
		purchased_events.append({"slot": slot, "id": item.id, "cost": cost_g})
	)
	var bought: bool = shop.buy_slot(0)
	_check(bought, "buy_slot(0) should succeed")
	_check(shop.balance_g == 22 - expected_rune_price, "balance should deduct rune price")
	_check(shop.sold_slots.has(0), "slot 0 should be marked sold")
	_check(purchased_events.size() == 1 and int(purchased_events[0].cost) == expected_rune_price, "item_purchased signal should fire with cost")
	_check(not shop.buy_slot(0), "buying already sold slot should return false")

	# 余额不足保护
	shop.set_balance_g(2)
	_check(not shop.buy_slot(3), "buying crest with insufficient dust should fail")
	_check(shop.balance_g == 2, "balance must stay unchanged on failed buy")

	shop.queue_free()
	await process_frame
	print("Shop scene test failures: %d" % failures)
	quit(failures)
