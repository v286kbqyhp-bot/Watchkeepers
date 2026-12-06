extends SceneTree
## 通过编辑侧栏保存总回合数，经试玩与营地实打七轮，观察末轮伤害和战果信号。
const Level = preload("res://levels/level_data.gd")
const Files = preload("res://level_editor/level_files.gd")
const Editor = preload("res://level_editor/level_editor.tscn")
const Camp = preload("res://camp/camp_scene.tscn")
const Battle = preload("res://battle/battle_scene.tscn")
const RoundCard = preload("res://battle/presentation/battle_round_card.gd")
const HeroCell := Vector2i(1,4)
const DruidCell := Vector2i(2,5)

var stage := SubViewport.new()
var ui: Control
var checks := 0
var failures := 0
var path := "user://round-objective-%d.tres" % OS.get_process_id()

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func settle(count := 5) -> void:
	for i in 180:
		if not stage.is_input_disabled(): break
		RenderingServer.force_draw(false)
		await process_frame
	for i in count: await process_frame

func hover(point: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	event.global_position = point
	stage.push_input(event, true)

func click(point: Vector2) -> void:
	await settle(0) # 转场期间真实视口锁住输入，等遮罩放行后再按。
	hover(point)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.global_position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		stage.push_input(event, true)
		await settle()

func capture(name: String) -> void:
	var folder := OS.get_environment("ROUND_OBJECTIVE_CAPTURE_DIR")
	if folder.is_empty(): return
	DirAccess.make_dir_recursive_absolute(folder)
	await settle(3)
	RenderingServer.force_draw(false)
	check(stage.get_texture().get_image().save_png(folder.path_join(name + ".png")) == OK, "Save " + name)

func enter_digit(field: LineEdit, digit: String) -> void:
	await click(field.get_global_rect().get_center())
	field.select_all()
	for down in [true, false]:
		var key := InputEventKey.new()
		key.keycode = digit.unicode_at(0) as Key
		key.unicode = digit.unicode_at(0)
		key.pressed = down
		stage.push_input(key, true)
	await settle()

func check_hover_drop(hud: Control, record_motion := false) -> void:
	hover(hud.round_panel.get_global_rect().get_center())
	await settle()
	check(hud.round_hovered and hud.remaining_label.is_visible_in_tree() and hud.round_popup.is_visible_in_tree() and not hud.order_popup.is_visible_in_tree() and ui.attack_order_numbers().is_empty(), "Hovering the round counter gives stage and remaining turns in its own popup")
	var folder := OS.get_environment("ROUND_OBJECTIVE_CAPTURE_DIR") if record_motion else ""
	var frames: Array[Image] = []
	var area := Rect2i(300, 4, 964, 400)
	if not folder.is_empty():
		RenderingServer.force_draw(false)
		frames.append(stage.get_texture().get_image().get_region(area))
	hover(hud.order_panel.get_global_rect().get_center())
	var partial := false
	var reduced := DisplayServer.accessibility_should_reduce_animation()
	var deadline := Time.get_ticks_msec() + 2000
	while hud._revealed < 1.0 and Time.get_ticks_msec() < deadline:
		await process_frame
		partial = partial or (hud.order_popup.size.y > 0 and hud.order_popup.size.y < hud._sheet.size.y)
		if not folder.is_empty():
			RenderingServer.force_draw(false)
			frames.append(stage.get_texture().get_image().get_region(area))
	check(hud.order_hovered and hud._revealed == 1 and (reduced or partial), "An actual mouse entry reveals progressively clipped rows under the attack tab")
	var trigger: Rect2 = hud.order_panel.get_global_rect()
	var popup: Rect2 = hud.order_popup.get_global_rect()
	check(popup.position.y >= trigger.end.y and popup.end.x >= trigger.position.x and (not hud.mission_panel.visible or not popup.intersects(hud.mission_panel.get_global_rect())), "Order opens directly below the sword and leaves the objectives readable")
	hover(popup.get_center())
	check(not hud.order_popup.visible and ui.attack_order_numbers().is_empty(), "Moving onto the floating sheet immediately closes it and clears board numbers")
	if not folder.is_empty():
		await settle(2)
		RenderingServer.force_draw(false)
		frames.append(stage.get_texture().get_image().get_region(area))
		for i in frames.size(): frames[i].save_png(folder.path_join("attack-drop-%02d.png" % i))
	hover(hud.order_panel.get_global_rect().get_center())
	if hud._drop and hud._drop.is_running(): await hud._drop.finished

func real_wave_overlay() -> void:
	var level := fixed_level()
	level.units.resize(4) # 两名玩家和两名实际能出手的地精，留出地下名额。
	level.level_number = 3
	level.turn_limit = 7
	var editor = Editor.instantiate()
	editor.level = level
	stage.add_child(editor)
	await settle()
	editor.playtest()
	ui = editor.playtest_scene.get_node("AttackInteraction")
	ui.goblin_phase.rng.seed = 421
	ui.deployment.place(HeroCell)
	ui.deployment.place(DruidCell)
	await advance()
	var hud = ui.turn_hud
	await check_hover_drop(hud, true)
	check(ui.goblin_phase.attack_order().size() == 2 and ui.goblin_phase.reinforcements.pending.size() == 3,
		"The first real wave contains two committed attacks and three reserved holes")
	check(hud._attack_range.text == "1–2" and hud._emergence_range.text == "3" and hud._site_count.text == "3处",
		"The emergence batch takes one position after the two attackers")
	await capture("attack-order-open")
	editor.free()
	await settle()

func advance() -> void:
	await settle() # 新建的试玩窗口先完成布局，再读取传送按钮的真实位置。
	await click(ui.end_turn_button.get_global_rect().get_center())
	var timeout := Time.get_ticks_msec() + 10000
	while (ui.goblin_phase.advancing or ui.goblin_phase.busy or ui.combat.busy or ui.host.transfer_fx.running) and Time.get_ticks_msec() < timeout: await process_frame
	check(not ui.goblin_phase.busy and not ui.goblin_phase.advancing, "Finish the transition through the real button")

func fixed_level() -> Level:
	var level: Level = preload("res://levels/default_level.tres").duplicate(true)
	level.units.assign([{"template":"elf","cell":HeroCell,"max_health":12,"health":12},
		{"template":"druid","cell":DruidCell,"max_health":12,"health":12}])
	for cell in [Vector2i(0,4), Vector2i(3,5), Vector2i(7,7), Vector2i(7,1), Vector2i(7,3), Vector2i(5,0)]:
		level.units.append({"template":"goblin_raider","cell":cell,"movement_power":0})
	return level

func layout(footer: Control) -> void:
	var hud = ui.turn_hud
	for dims in [Vector2i(640,360), Vector2i(800,600), Vector2i(2739,1541), Vector2i(1280,720)]:
		stage.size = dims
		await settle()
		var bounds := Rect2(Vector2.ZERO, Vector2(dims))
		var round_rect: Rect2 = hud.round_panel.get_global_rect()
		var order_rect: Rect2 = hud.order_panel.get_global_rect()
		var occupied: Array[Rect2] = []
		if hud.mission_panel.visible: occupied.append(hud.mission_panel.get_global_rect())
		for item: Control in [hud.settings_button, hud.budget, hud.order_panel, hud.round_panel]:
			var rect := item.get_global_rect()
			check(bounds.encloses(rect) and occupied.all(func(area): return not area.intersects(rect)), "The four top controls clear the right-hand tasks and each other at %s" % dims)
			occupied.append(rect)
		check_forecast_bar(hud.budget)
		check(hud.round_panel.get_theme_stylebox("panel") is StyleBoxEmpty and hud.order_panel.get_theme_stylebox("panel") is StyleBoxEmpty and hud.mission_panel.get_theme_stylebox("panel").texture == hud.Field.PAPER and hud._sheet.get_theme_stylebox("panel").texture == hud.Field.CLOTH, "Unboxed sword and round, paper objective and cloth order popup")
		check(hud.order_label.get_theme_font("font") == hud.Field.FONT and hud.round_label.get_theme_font("font") == hud.Field.HEADING and hud.order_label.get_theme_font_size("font_size") < hud.round_label.get_theme_font_size("font_size"), "The attack order lettering is smaller than the bold round reading")
		check(hud._sword.get_global_rect().size.x >= 16 and hud.order_panel.get_global_rect().encloses(hud._sword.get_global_rect()) and hud.order_label.get_global_rect().position.x >= hud._sword.get_global_rect().end.x - 1, "The attack order badge pairs the sword icon beside its title")
		var footer_button: Rect2 = ui.end_turn_button.get_global_rect()
		var hud_scale := maxf(1.0, minf(dims.x / 1280.0, dims.y / 720.0))
		var phase_size := Vector2(104, 34) if dims.x == 640 else Vector2(136, 42)
		check(footer_button.size.is_equal_approx(phase_size * hud_scale) and footer_button.end.x >= dims.x - 26 * hud_scale and footer_button.end.y >= dims.y - 18 * hud_scale, "The phase button fits its reference rectangle in the bottom-right corner at %s" % dims)
		check(bounds.encloses(round_rect) and bounds.encloses(order_rect) and not round_rect.intersects(order_rect), "Distinct visible charts at %s" % dims)
		check(bounds.encloses(ui.panel.get_global_rect()) and bounds.encloses(footer.get_global_rect()), "Footer fits at %s" % dims)
		check(ui.hint.size.y >= ui.hint.get_line_height(), "A visible line remains for the command hint at %s" % dims)
		var gap := Vector2((order_rect.end.x + round_rect.position.x) / 2, order_rect.get_center().y)
		if round_rect.end.y <= order_rect.position.y:
			gap = Vector2(order_rect.get_center().x, (round_rect.end.y + order_rect.position.y) * 0.5)
		hover(gap)
		check(ui._over_board(gap) and not hud.order_hovered, "Space between charts passes through to the board")
		hover(order_rect.get_center())
		await settle()
		check(hud.order_popup.is_visible_in_tree() and bounds.encloses(hud.order_popup.get_global_rect()) and not hud.order_popup.get_global_rect().intersects(round_rect), "Hover sheet clears the round progress at %s" % dims)
	hover(Vector2.ZERO)

func battle_settings() -> void:
	var hud = ui.turn_hud
	var config := "user://hud-options-%d.cfg" % OS.get_process_id()
	hud.preferences_path = config
	await click(hud.settings_button.get_global_rect().get_center())
	check(hud.settings_overlay.is_visible_in_tree() and hud.display_options.screen_size.has_focus(), "Battle settings open with the screen-size control focused")
	await capture("battle-settings")
	var unit: Node2D = ui.deployment.selected_unit
	var outside: Vector2 = ui.deployment.buttons[ui.deployment.units.back()].get_global_rect().get_center()
	await click(outside)
	check(not hud.settings_overlay.visible and ui.is_deploying() and ui.deployment.selected_unit == unit and not ui.roster.records[unit].deployed, "An outside click closes settings without changing deployment")
	await click(hud.settings_button.get_global_rect().get_center())
	var sizes: OptionButton = hud.display_options.screen_size
	sizes.item_selected.emit(sizes.selected)
	var saved := ConfigFile.new()
	check(saved.load(config) == OK and saved.get_value("display", "window_size") == root.size, "Battle options use the shared display preference format")
	await click(hud.display_options.close_button.get_global_rect().get_center())
	check(not hud.settings_overlay.visible and hud.settings_button.has_focus(), "Return from settings keeps the same battle and restores button focus")
	var key := InputEventKey.new()
	key.keycode = KEY_ESCAPE
	key.pressed = true
	stage.push_input(key, true)
	check(hud.settings_overlay.visible and ui.is_deploying(), "Escape opens settings during deployment")
	stage.push_input(key, true)
	check(not hud.settings_overlay.visible and ui.is_deploying(), "Escape returns to the same deployment")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(config))

func check_forecast_bar(budget: PanelContainer) -> void:
	var gauge: Control = budget.gauge
	var inside := gauge.get_global_rect().grow(-1)
	var last := inside.position.x
	for amount: Label in [gauge.tax_label, gauge.net_label, gauge.loss_label]:
		if not amount.visible: continue
		var area := amount.get_global_rect()
		check(inside.encloses(area) and area.position.x >= last, "Amount %s at %s fits inside track %s after %s at %s" % [amount.text, area, inside, last, stage.size])
		check(amount.text.trim_prefix("+").trim_prefix("−").is_valid_int(), "Only signed numbers appear on the track")
		last = area.end.x
	check(gauge.size.x >= 172 and gauge.size.y >= 26, "Even the compact track is wide and tall enough for its readouts")

func check_segment_pixels(gauge: Control, shares: Vector3i) -> void:
	RenderingServer.force_draw(false)
	var frame := stage.get_texture().get_image()
	var span := floori(gauge.size.x) - 4
	var total := shares.x + shares.y + shares.z
	var colors := [gauge.Field.GOLD, gauge.GREEN, gauge.GRAY]
	var amounts := [gauge.tax_label, gauge.net_label, gauge.loss_label]
	var left := 2
	var cumulative := 0
	for i in 3:
		cumulative += shares[i]
		var right := 2 + roundi(float(span) * cumulative / total)
		if shares[i] > 0:
			var sample := Vector2((left + right) * 0.5, 5)
			var pixel := Vector2i(gauge.get_global_transform() * sample)
			check(frame.get_pixelv(pixel).is_equal_approx(colors[i]), "Segment %d has its own fill color at %s for %s" % [i, pixel, shares])
			if amounts[i].visible:
				var rect: Rect2 = amounts[i].get_rect()
				check(rect.position.x >= left and rect.end.x <= right and absf(rect.get_center().x - sample.x) <= 1, "Each visible amount stays centered inside its own color")
		left = right

func check_mission_list(hud: Control, requirements: Array) -> float:
	var card: Control = hud.mission_panel
	var bounds := card.get_global_rect()
	var header: Rect2 = card.title.get_global_rect()
	var badge: Rect2 = hud.round_panel.get_global_rect()
	check(absf(bounds.end.x - badge.end.x) <= 1.5 and bounds.position.y >= badge.end.y and bounds.position.x > stage.size.x * 0.5, "The mission card stays on the right beneath the round badge")
	check(card.title.text == "任务" and card.title.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER and absf(header.get_center().x - bounds.get_center().x) <= 1, "The heading is centered inside the card")
	check(card.is_visible_in_tree() and card.rows.columns == 2 and card.rows.get_child_count() == requirements.size() * 2 and is_equal_approx(card.size.y, card.get_combined_minimum_size().y), "Only the objective and reward columns occupy the card")
	var req_x := 0.0
	var reward_right := 0.0
	var last_y := header.end.y
	for i in requirements.size():
		var requirement: Label = card.rows.get_child(i * 2)
		var reward: Control = card.rows.get_child(i * 2 + 1)
		var icon: TextureRect = reward.get_child(0)
		var amount: Label = reward.get_child(1)
		check(requirement.text == requirements[i] and reward.accessibility_name == "强化硬币 ×1", "The exact bonus requirement is paired with its coin in row %d" % (i + 1))
		check(reward.get_child_count() == 2 and icon.texture.atlas == hud.Book.glyph(&"coin").atlas and amount.text == "×1", "Only the actual coin icon and quantity are drawn")
		var rect := requirement.get_global_rect()
		var value_rect := amount.get_global_rect()
		check(rect.position.y >= last_y - 1 and rect.end.x < value_rect.position.x and bounds.encloses(value_rect), "The reward stays to the right of its own row")
		check(i == 0 or (is_equal_approx(rect.position.x, req_x) and is_equal_approx(value_rect.end.x, reward_right)), "The requirements and the rightmost amounts align in columns")
		req_x = rect.position.x
		reward_right = value_rect.end.x
		last_y = rect.end.y
	return bounds.size.y

func mission_sizes(hud: Control, first: Level) -> void:
	var no_bonus: Level = first.duplicate(true)
	no_bonus.mission.bonus_goals.clear()
	var pair: Level = first.duplicate(true)
	pair.mission.bonus_goals = PackedStringArray(["protect_all", "all_standing"])
	var extra: Level = pair.duplicate(true)
	extra.mission.bonus_goals.append("no_falls")
	var original := stage.size
	for extent: Vector2i in [Vector2i(640, 360), Vector2i(1280, 720)]:
		stage.size = extent
		hud.set_mission(extra)
		await settle()
		var three := check_mission_list(hud, ["保住全部水晶采集器", "不要有角色死亡", "全队无人坠入断层"])
		hud.set_mission(pair)
		await settle()
		var two := check_mission_list(hud, ["保住全部水晶采集器", "不要有角色死亡"])
		var card: Rect2 = hud.mission_panel.get_global_rect()
		hud.set_mission(first)
		await settle()
		var one := check_mission_list(hud, ["保住全部水晶采集器"])
		check(three > two and two > one and absf((three - two) - (two - one)) < 1, "Adding or removing a task changes the height by one line")
		var diamond := PackedVector2Array()
		for corner in ui.Board.diamond(ui.Board.CENTER, ui.Board.SIDE):
			diamond.append(ui._screen_point(corner))
		var card_polygon := PackedVector2Array([card.position, Vector2(card.end.x, card.position.y), card.end, Vector2(card.position.x, card.end.y)])
		check(Geometry2D.intersect_polygons(diamond, card_polygon).is_empty(), "The task card clears the playable diamond")
		for empty_level: Level in [no_bonus, Level.new()]:
			hud.set_mission(empty_level)
			await settle()
			check(not hud.mission_panel.is_visible_in_tree() and hud.mission_panel.rows.get_child_count() == 0 and ui._over_board(card.get_center()), "A level without bonus goals leaves the board visible and receives pointer input at the former card")
	stage.size = original
	hud.set_mission(first)
	await settle()

func forecast_and_objectives() -> void:
	var battle = Battle.instantiate()
	# 两台中损失一台的收支样例使用独立地图，作者可继续增删首关采集器。
	var fixture: Level = preload("res://levels/first_island/01.tres").duplicate(true)
	fixture.cells = {Vector2i(2,2): {"collector":true}, Vector2i(3,4): {"collector":true}}
	fixture.tax_override_g = 1
	fixture.units.clear()
	fixture.reinforcement_waves.clear()
	battle.level = fixture
	stage.add_child(battle)
	battle.start_deployment(true)
	ui = battle.get_node("AttackInteraction")
	await settle()
	var hud = ui.turn_hud
	var board: Resource = battle.view.get_child(0).state
	var party: Dictionary = ui.roster.records[ui.deployment.selected_unit]
	check(party.name == "艾琳" and ui.deployment.buttons[ui.deployment.selected_unit].text == "艾琳", "The roster and placement button use the existing camp character name")
	check(hud.mission_panel.rows.get_child(0).text == battle.level.mission.goal_text(battle.level.mission.bonus_goals[0]), "The task list reads the actual bonus requirement")
	await mission_sizes(hud, battle.level)
	var sites: Array[Vector2i] = board.flag_cells("collector")
	var tax := fixture.tax_g()
	var gross: int = ui.Economy.harvest_g(battle.level.level_number, sites.size(), sites.size(), false)
	var budget = hud.budget
	var gauge = budget.gauge
	check(budget.find_children("*", "Label", true, false).size() == 3, "Only the three segment amounts belong to the normal forecast")
	check(not budget.popup.visible and gauge.tax_label.text == ("−%d" % tax) and gauge.net_label.text == ("+%d" % (gross - tax)) and not gauge.loss_label.visible, "Intact harvest allocates tax first, then net income, with no loss segment")
	check_forecast_bar(budget)
	await capture("camp-deployment")
	ui.combat._hurt_terrain(sites.front(), 1, board)
	var partial: int = ui.Economy.harvest_g(battle.level.level_number, sites.size()-1, sites.size(), false)
	check(ui.harvest_projection().surviving == sites.size() - 1 and hud.mission_panel.rows.get_child_count() == 2, "A destroyed collector changes harvest without adding a task row")
	check(gauge.tax_label.text == ("−%d" % tax) and gauge.net_label.text == ("+%d" % (partial - tax)) and gauge.loss_label.text == ("−%d" % (gross - partial)), "Tax, net and missed harvest partition the same full yield exactly once")
	check(budget.accessibility_description.contains("未采集 −%d" % (gross - partial)), "The spoken loss preserves the same minus sign as the bar")
	check_forecast_bar(budget)
	await settle()
	check_segment_pixels(gauge, Vector3i(tax, partial - tax, gross - partial))
	var full_size := stage.size
	stage.size = Vector2i(640, 360)
	hud.update_forecast(10, 15, 1, 2, 30) # 固定比例单独检查窄段与悬停，不依赖当前关卡的产量。
	await settle()
	check(gauge.tax_label.visible and not gauge.net_label.visible and gauge.loss_label.visible, "In the compact battle the five-crystal segment keeps a green sliver without text")
	check_segment_pixels(gauge, Vector3i(10, 5, 15))
	var narrow: Rect2 = gauge.get_global_rect()
	hover(Vector2(narrow.position.x + narrow.size.x * 5.0 / 12.0, narrow.get_center().y))
	await settle()
	check(budget.popup.visible and hud.yield_label.text == "+5" and budget.loss_label.text == "−15", "Hovering the unlabeled green sliver reveals +5 net and −15 uncollected")
	stage.size = full_size
	await settle()
	check(gauge.net_label.visible, "Widening the battle restores the five-crystal label inside the green segment")
	ui._refresh_forecast()
	var track: Rect2 = gauge.get_global_rect()
	for fraction in [0.1, 0.42, 0.85]:
		hover(Vector2(track.position.x + track.size.x * fraction, track.get_center().y))
		await settle()
		check(budget.popup.visible and budget._capacity.text == str(gross) and budget._harvest.text == str(partial) and hud.tax_label.text == ("−%d" % tax) and hud.yield_label.text == ("+%d" % (partial - tax)) and budget.loss_label.text == ("−%d" % (gross - partial)), "Hover over any color shows the five actual figures")
	var narrow_examples := [Vector3i(1, 15, 14), Vector3i(14, 1, 15), Vector3i(10, 19, 1)]
	var labels := [gauge.tax_label, gauge.net_label, gauge.loss_label]
	for i in narrow_examples.size():
		var shares: Vector3i = narrow_examples[i]
		hud.update_forecast(shares.x, shares.x + shares.y, 1, 2, 30)
		hover(labels[i].get_global_rect().get_center())
		await settle()
		check_segment_pixels(gauge, shares)
		check(gauge.tax_label.visible == (shares.x > 1) and gauge.net_label.visible == (shares.y > 1) and gauge.loss_label.visible == (shares.z > 1), "A narrow segment keeps its color and hides only its number for %s" % shares)
		check(budget.popup.visible and hud.tax_label.text == ("−%d" % shares.x) and hud.yield_label.text == ("+%d" % shares.y) and budget.loss_label.text == ("−%d" % shares.z), "Hidden numbers remain readable in the open breakdown")
	hud.update_forecast(10, 2, 0, 2, 30)
	await settle()
	check_segment_pixels(gauge, Vector3i(2, 0, 28))
	check(not gauge.net_label.visible and budget.net_label.text == "−8" and budget.tax_label.text == "−10", "When harvest cannot cover tax, the bar allocates the actual harvest and the breakdown reports the full shortfall")
	hud.update_forecast(10, 0, 0, 0, 0)
	hover(budget._crystal.get_global_rect().get_center())
	await settle()
	check(not gauge.tax_label.visible and not gauge.net_label.visible and not gauge.loss_label.visible and budget.popup.visible and budget._capacity.text == "0", "An empty map has no segments or labels and still has a readable forecast")
	hover(hud.round_panel.get_global_rect().get_center())
	await settle()
	check(not hud.budget.popup.visible, "The breakdown closes on leaving the forecast")
	check(hud._round_tip.is_visible_in_tree() and hud._round_tip.text == battle.level.mission.opening_tip and not hud.mission_panel.is_ancestor_of(hud._round_tip), "The saved briefing opens with the round counter and stays outside the task list")
	battle.free()
	await settle()

func seven_turns(preview: bool) -> void:
	var phase = ui.goblin_phase
	var hud = ui.turn_hud
	phase.rng.seed = 421
	var results: Array = []
	phase.battle_finished.connect(func(result): results.append({"outcome":result,"done":phase.completed_rounds,"hp":ui.roster.records[ui.actor].health}))
	check(ui.is_deploying() and hud.stage_label.text == "第三关" and hud.round_label.text == "回合 0/7", "Deployment has the saved stage and total")
	check(ui.deployment.place(HeroCell if preview else Vector2i(1,1)), "Deploy the first party member")
	if preview: check(ui.deployment.place(DruidCell), "Deploy the second player")
	await advance()
	for n in range(1, 8):
		check(phase.round_index == n and phase.completed_rounds == n-1 and phase.phase == "telegraph", "Round %d starts only after the previous volley" % n)
		check(hud.round_label.text == "回合 %d/7" % n and hud.remaining_label.text == "剩余 %d 回合" % (8-n), "Round and remaining counter agree at %d" % n)
		check(results.is_empty() and not hud.result_panel.visible, "No premature victory in round %d" % n)
		if n == 3 and preview:
			await check_hover_drop(hud)
			var list: Array = phase.attack_order()
			var numbers: Array = ui.attack_order_numbers()
			check(list.size() == 2 and numbers.size() == list.size() and hud._attack_range.text == "1–2" and not hud._emergence_row.visible,
				"Two queued enemies share one numbered attack phase; no unscheduled emergence row")
			for i in mini(list.size(), numbers.size()):
				check(numbers[i].unit == list[i] and numbers[i].text == str(i+1), "Board number matches real attack %d" % (i+1))
			await capture("turn-3-of-7")
			if not OS.get_environment("ROUND_OBJECTIVE_CAPTURE_DIR").is_empty():
				for dim in [Vector2i(640,360), Vector2i(2739,1541)]:
					stage.size = dim
					await settle()
					hover(hud.order_label.get_global_rect().get_center())
					if hud._drop and hud._drop.is_running(): await hud._drop.finished
					await capture("turn-3-%d" % dim.x)
				stage.size = Vector2i(1280,720)
				await settle()
			hover(Vector2.ZERO)
		await advance()
	if hud.result_panel.running: await hud.result_panel.tally_finished
	await settle(3)
	check(results.size() == 1 and results[0].outcome == &"victory" and results[0].done == 7, "Seventh complete round emits victory once")
	if preview and not results.is_empty():
		check(results[0].hp == 5, "The seventh attack and reaction are finished before victory")
		check(hud.result_panel.get_node("%Survivors").get_child_count() == 2, "Both surviving party members appear on the result sheet")
	check(hud.result_panel.visible and hud.result_label.text == "战斗胜利" and hud.remaining_label.text == "剩余 0 回合" and ui.end_turn_button.disabled, "Win panel, zero remaining and disabled end button")
	await phase.start_next_round()
	await phase.end_turn()
	check(phase.round_index == 7 and results.size() == 1, "Repeated advance cannot start an eighth round or emit twice")
	if preview:
		check(ui.host.get_parent().return_to_editor_button.is_visible_in_tree() and not ui.host.get_parent().return_to_editor_button.disabled, "The settled sheet enables returning to the editor")
	if preview: await capture("victory-7")

func sudden_loss(collector: bool) -> void:
	var l := Level.new()
	l.turn_limit = 1
	l.units.assign([{"template":"elf","cell":Vector2i(1,1),"health":1},{"template":"goblin_raider","cell":Vector2i(2,1),"movement_power":0}])
	if collector:
		l.units[0].cell = Vector2i(7,7)
		l.cells[Vector2i(1,1)] = {"collector":true}
	var battlefield = Battle.instantiate()
	battlefield.level = l
	stage.add_child(battlefield)
	await settle()
	ui = battlefield.get_node("AttackInteraction")
	await ui.goblin_phase.plan()
	await advance()
	check(ui.goblin_phase.outcome == &"defeat" and ui.goblin_phase.completed_rounds == 0 and ui.turn_hud.result_label.text == "战斗失败", "Losing the last %s during the final volley takes precedence over survival" % ("collector" if collector else "player"))
	battlefield.free()
	await settle()

func one_round_preview() -> void:
	var level := fixed_level()
	level.turn_limit = 1
	level.level_number = 8
	var editor = Editor.instantiate()
	editor.level = level
	stage.add_child(editor)
	await settle()
	editor.playtest()
	ui = editor.playtest_scene.get_node("AttackInteraction")
	ui.deployment.place(HeroCell)
	ui.deployment.place(DruidCell)
	await advance()
	var phase = ui.goblin_phase
	check(phase.round_index == 1 and phase.reinforcements.pending.is_empty() and not phase.is_finished(),
		"A one-round level gives the player a turn with no future emergence warning")
	await advance()
	check(phase.outcome == &"victory" and phase.round_index == 1 and ui.turn_hud.result_detail.text.contains("第八关"),
		"The displayed stage number is independent from the one-round victory")
	editor.free()
	await settle()

func run() -> void:
	Engine.time_scale = 12
	root.size = Vector2i(1280,720)
	stage.size = root.size
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	stage.notify_mouse_entered()
	var legacy := Level.new()
	legacy.units.assign([{"template":"eirvanna", "name":"白袍女", "cell":Vector2i.ZERO}])
	check(legacy.initial_units()[0].name == "艾琳" and legacy.party_configuration()[0].name == "艾琳" and legacy.units[0].name == "白袍女", "An old map's appearance nickname resolves in memory without rewriting user data")
	legacy.format_version = 2
	legacy.player_party.assign([{"template":"eirvanna", "name":"自定义角色名", "enabled":true}])
	check(legacy.enabled_party()[0].name == "自定义角色名", "A custom character name survives migration")
	var original := fixed_level()
	check(original.validation_errors().is_empty() and original.level_number == 1 and original.turn_limit == 4, "Legacy files get stage one and four rounds")
	var invalid: Level = original.duplicate(true)
	invalid.level_number = 0
	invalid.turn_limit = 0
	check(invalid.validation_errors().size() == 2, "Reject nonpositive stage and duration")
	original.level_number = 3
	var editor = Editor.instantiate()
	editor.level = original
	stage.add_child(editor)
	await settle()
	var tools = editor.editor_panel
	var tabs: TabBar = tools.tabs.get_tab_bar()
	check(tools.tabs.get_tab_count() == 2 and tools.tabs.get_tab_title(0) == "单位" and tools.tabs.get_tab_title(1) == "地形", "The sidebar has just unit and terrain tabs")
	await click(tabs.get_global_transform() * tabs.get_tab_rect(1).get_center())
	check(tools.tabs.current_tab == 1 and tools.wave_picker.is_visible_in_tree(), "Switching to terrain keeps the wave controls available")
	var t: LineEdit = tools.turn_limit_spin.get_line_edit()
	await enter_digit(t, "7")
	check(editor.save_level_file(path), "Save while the duration still has focus")
	await settle()
	var cards = tools.find_children("*", "PanelContainer", true, false).filter(func(c): return c.get_script() == RoundCard)
	check(cards.is_empty(), "The editor does not duplicate the in-battle round card")
	await capture("editor-duration")
	check(original.turn_limit == 4 and original.level_number == 3, "Changing duration preserves the source level")
	check(editor.load_level_file(path), "Reopen the edited level")
	await settle()
	check(editor.level.level_number == 3 and editor.editor_panel.turn_limit_spin.value == 7, "Reopening preserves stage three and loads the seven-turn duration")
	await click(editor.playtest_button.get_global_rect().get_center())
	ui = editor.playtest_scene.get_node("AttackInteraction")
	await layout(editor.return_to_editor_button)
	await battle_settings()
	await seven_turns(true)
	await click(editor.return_to_editor_button.get_global_rect().get_center())
	check(not is_instance_valid(editor.playtest_scene) and editor.capture_level().turn_limit == 7, "Returning keeps the seven-turn draft")
	editor.free()
	await settle()
	var camp = Camp.instantiate()
	camp.expedition_level = Files.read(path).level
	stage.add_child(camp)
	await settle()
	check(camp.attempt_depart() == OK, "Use the actual camp departure with the saved level")
	ui = camp.active_subscene.get_node("AttackInteraction")
	await settle()
	check(ui.deployment.units.size() == 1 and ui.goblin_phase.reinforcements == null, "Camp loads the deployed party and its existing reinforcement mode")
	var expedition_party: Array = camp.expedition.party_snapshot().duplicate(true)
	var original_weapon: String = ui.roster.records[ui.deployment.units[0]].weapon
	var balance: int = camp.dust_balance_g
	var old_view: int = ui.host.view.get_instance_id()
	check(not ui._return_button.is_visible_in_tree() and ui.restart_button.is_visible_in_tree(), "Only restart is offered during the expedition")
	await click(ui.restart_button.get_global_rect().get_center())
	ui = camp.active_subscene.get_node("AttackInteraction")
	check(ui.host.view.get_instance_id() != old_view and ui.is_deploying() and ui.goblin_phase.round_index == 0 and ui.roster.records[ui.deployment.units[0]].weapon == original_weapon, "Starting over restores the opening party's equipment and deployment")
	check(camp.expedition.party_snapshot() == expedition_party and camp.dust_balance_g == balance and camp._battle_receipt.is_empty(), "Starting over preserves the expedition and has no economic settlement")
	await seven_turns(false)
	await click(camp.subscene_host.find_child("ReturnToCampButton", true, false).get_global_rect().get_center())
	check(not is_instance_valid(camp.active_subscene), "The victory screen keeps the return-to-camp control usable")
	camp.free()
	await settle()
	await one_round_preview()
	await forecast_and_objectives()
	await real_wave_overlay()
	await sudden_loss(false)
	await sudden_loss(true)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Level round objective checks=", checks, " failures=", failures)
	quit(1 if failures else 0)
