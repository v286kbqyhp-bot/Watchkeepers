extends SceneTree

const BASE = preload("res://economy/prototype.tres")
var failures := 0


func check(condition: bool, label: String) -> void:
	if not condition:
		printerr(label)
		failures += 1


func _initialize() -> void:
	# Exercise fixed inputs on a private copy so editing the live balance doesn't break tests.
	var b = BASE.duplicate()
	b.collector_yield_g = 2
	b.tax_base_g = 10
	b.tax_growth = 1.2
	b.all_destroyed_ratio = 0.07
	b.retreat_ratio = 0.5
	b.price_growth = 1.5
	b.base_prices_g["rune"] = 4
	check(b.tax_g(2) == 12, "stage tax growth")
	check(b.price_g("rune", 2) == 6, "stage price growth")
	check(b.harvest_g(1, 1, 1, false) == 2 and b.harvest_g(1, 1, 3, false) == 2, "one intact collector yields two regardless of starting count")
	check(b.harvest_g(1, 2, 3, false) == 4 and b.harvest_g(1, 3, 3, false) == 6, "each additional intact collector adds two")
	check(b.harvest_g(1, 2, 3, true) == 2, "early retreat halves the surviving collectors' yield")
	check(b.harvest_g(1, 0, 0, false) == 0 and b.harvest_g(1, 0, 3, true) == 0, "empty and fully destroyed small fields")
	check(b.harvest_g(1, 0, 8, true) == 1, "total loss recovers the configured share once")
	b.interest_step_g = 5
	b.interest_gain_g = 1
	b.interest_cap_g = 5
	check(b.interest_g(4) == 0 and b.interest_g(5) == 1 and b.interest_g(30) == 5, "interest")
	b.warning_percent = 80
	check(b.needs_warning(7, 10, false) and not b.needs_warning(8, 10, false), "threshold")
	check(not b.needs_warning(7, 10, true), "one warning per visit")
	print("Economy test failures: ", failures)
	quit(1 if failures else 0)
