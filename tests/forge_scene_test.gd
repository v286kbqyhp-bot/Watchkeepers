extends SceneTree
## 武器锻造界面（res://forge/forge_scene.tscn）功能、经济口径、低储备提醒、逐层返回与营地联动回归测试。
## 支持无头逻辑验证（--headless）、真实 GPU 渲染出图，以及交互审阅（追加 -- --review）。

const FORGE_SCENE := preload("res://forge/forge_scene.tscn")
const CAMP_SCENE := preload("res://camp/camp_scene.tscn")
const ECONOMY := preload("res://economy/prototype.tres")

var failures := 0
var out_dir := ""


func _init() -> void:
	out_dir = ProjectSettings.globalize_path("res://../docs/art/forge")
	if "--review" in OS.get_cmdline_user_args():
		call_deferred("_run_review")
	else:
		call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("FAIL: ", msg)


func _frames(n: int = 4) -> void:
	for _i in n:
		await process_frame


func _is_headless() -> bool:
	return DisplayServer.get_name() == "headless"


func _capture(filename: String) -> void:
	if _is_headless():
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	await _frames(5)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img != null:
		img.save_png(out_dir.path_join(filename))


func _click_control(ctrl: Control) -> void:
	var pt := ctrl.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = pt
	root.push_input(motion)
	await _frames(1)
	for pressed_state in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed_state
		ev.position = pt
		root.push_input(ev)
		await _frames(1)


func _run_review() -> void:
	root.title = "武器锻造界面审阅"
	root.size = Vector2i(1280, 720)
	var forge: Control = FORGE_SCENE.instantiate()
	root.add_child(forge)
	await _frames(4)


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var forge: Control = FORGE_SCENE.instantiate()
	root.add_child(forge)
	await _frames(6)

	var st: ForgeState = forge.state
	_check(st.dust_g == 24 and st.coins == 2, "default resources 24g / 2 coins")
	_check(st.coin_price_g() == ECONOMY.price_g("coin", 1), "coin price matches economy table")
	_check(st.craft_price_g("weapon_hammer") == ECONOMY.price_g("weapon_craft", 1), "craft price matches economy table")
	_check(st.rune_install_cost_g() == ECONOMY.rune_install_g, "rune install cost matches economy table")
	_check(st.rune_remove_cost_g() == ECONOMY.rune_remove_g, "rune remove cost matches economy table")

	# 1. 升级界面初始状态与截图
	_check(forge.current_view == "upgrade", "starts on upgrade view")
	_check(forge.selected_weapon_id == "weapon_sword", "default selected weapon is sword")
	await _capture("01-upgrade-view.png")

	# 2. 切到制作界面截图（制作前）
	await _click_control(forge.mode_craft_btn)
	_check(forge.current_view == "craft", "switched to craft view")
	await _capture("02-craft-view.png")
	await _click_control(forge.mode_upgrade_btn)
	_check(forge.current_view == "upgrade", "returned to upgrade view")

	# 3. 强化长剑伤害 +1 与槽位 1 锋锐符文（消耗 2 枚硬币），验证不可重复强化与硬币不足禁用
	forge.select_upgrade_option("weapon:sword_damage")
	var up1: bool = forge.trigger_selected_upgrade()
	_check(up1 and st.coins == 1, "upgraded sword_damage for 1 coin")
	await _frames(3)
	await _capture("07-anvil-strike-sparks.png")
	_check(st.upgrade_option("weapon_sword", "weapon:sword_damage") == ERR_ALREADY_EXISTS, "duplicate weapon upgrade rejected")

	forge.select_upgrade_option("rune:0")
	var up2: bool = forge.trigger_selected_upgrade()
	_check(up2 and st.coins == 0, "upgraded equipped rune_sharp for 1 coin")
	var slot0_data: Dictionary = st.get_slot_entry("weapon_sword", 0)
	_check(bool(slot0_data.upgraded) and int(slot0_data.invested_coins) == 1, "slot 0 records invested coin")

	forge.select_upgrade_option("weapon:sword_hp")
	_check(not forge.trigger_selected_upgrade() and st.coins == 0, "upgrade blocked when coins == 0")

	# 4. 进入符文界面（已强化锋锐详情 + 空槽 2 装配预览截图）
	forge.open_rune_assembly(0)
	_check(forge.current_view == "rune" and forge.selected_rune_slot == 0 and forge.rune_detail_open, "opened rune assembly focused on slot 0")
	await _capture("03-rune-remove-detail.png")

	forge.select_rune_slot(1)
	var value_uid := String(st.rune_inventory[0].uid)
	forge.select_inventory_rune(value_uid)
	_check(forge.selected_rune_slot == 1 and forge.selected_inventory_uid == value_uid and forge.rune_detail_open, "selected empty slot 2 + inventory rune value")
	await _capture("04-rune-install-detail.png")

	# 验证 Esc 逐层返回：详情侧框 -> 符文大框 -> 升级界面
	forge.handle_escape_step()
	_check(forge.current_view == "rune" and not forge.rune_detail_open, "first Esc closes rune detail sidebar only")
	forge.handle_escape_step()
	_check(forge.current_view == "upgrade" and forge.selected_weapon_id == "weapon_sword", "second Esc returns to upgrade view on same weapon")

	# 5. 购买强化硬币浮层截图与成交验证（买币不自动强化武器）
	forge.open_buy_coin_modal()
	_check(forge.active_modal == "buy_coin" and forge.modal_backdrop.visible, "buy coin modal opened")
	await _capture("05-buy-coin-modal.png")
	var bought_coin: bool = forge.confirm_buy_coin()
	_check(bought_coin and st.dust_g == 14 and st.coins == 1, "bought 1 coin: dust 24 -> 14, coins 0 -> 1")
	_check(not bool(st.weapon_upgrades["weapon_sword"].get("sword_hp", false)), "buying coin must not auto-upgrade weapon")

	# 6. 制作战锤（14g -> 8g，恰好等于下次税额 10g 的 80% 线，不打断成交）并测试「前往升级」
	forge.switch_mode("craft")
	forge.select_blueprint("weapon_hammer")
	var crafted: bool = forge.trigger_craft_or_go_upgrade()
	_check(crafted and st.dust_g == 8 and st.owned_weapons.has("weapon_hammer"), "crafted warhammer: dust 14 -> 8")
	_check(st.craft_weapon("weapon_hammer") == ERR_ALREADY_EXISTS, "duplicate weapon crafting rejected")
	var jumped_to_hammer: bool = forge.trigger_craft_or_go_upgrade()
	_check(jumped_to_hammer and forge.current_view == "upgrade" and forge.selected_weapon_id == "weapon_hammer", "go-to-upgrade jumps to newly crafted warhammer")
	_check(st.get_slots("weapon_hammer").size() == 1, "warhammer uses 1 rune slot from catalog")

	# 7. 拆卸已强化锋锐触发低储备提醒（8g -> 7g < 8g）：先取消不扣费，再继续成交并验证退回 1 枚硬币
	forge.select_weapon("weapon_sword")
	forge.open_rune_assembly(0)
	var immediate_rm: bool = forge.trigger_remove_rune_paid()
	_check(not immediate_rm and forge.active_modal == "low_reserve", "dust 8 -> 7 (<80% of 10g tax) opens low-reserve warning")
	await _capture("06-low-reserve-modal.png")
	forge.close_modal()
	_check(st.dust_g == 8 and st.get_slot_entry("weapon_sword", 0) != null and not st.warned_this_visit, "canceling low-reserve warning keeps resources untouched")

	forge.trigger_remove_rune_paid()
	forge.confirm_low_reserve_proceed()
	_check(st.dust_g == 7 and st.coins == 2 and st.warned_this_visit, "confirming paid removal deducts 1g, refunds 1 coin (1 -> 2), marks warned")
	_check(st.get_slot_entry("weapon_sword", 0) == null and st.rune_inventory.size() == 3, "removed rune returned to inventory")

	# 8. 本次回营已提醒过一次，再次消费粉尘（装配符文 7g -> 6g）不再重复打断；同时验证已占用槽位禁止覆盖与免费清除
	forge.select_rune_slot(0)
	forge.select_inventory_rune(String(st.rune_inventory[0].uid))
	var installed_no_nag: bool = forge.trigger_install_rune()
	_check(installed_no_nag and forge.active_modal == "" and st.dust_g == 6, "second low-reserve spend in same visit proceeds without duplicate modal")

	# 选中已占用的槽位 0 再选库存符文，禁止直接覆盖
	forge.select_rune_slot(0)
	forge.select_inventory_rune(String(st.rune_inventory[0].uid))
	_check(not forge.trigger_install_rune(), "occupied slot refuses direct overwrite")

	# 免费永久清除槽位 0 上的符文（0g，库存数量不增加）
	var inv_count_before: int = st.rune_inventory.size()
	forge.select_rune_slot(0)
	forge.open_clear_rune_modal()
	_check(forge.active_modal == "clear_rune", "free clear opens confirmation modal")
	forge.confirm_clear_rune_permanently()
	_check(st.get_slot_entry("weapon_sword", 0) == null and st.dust_g == 6 and st.rune_inventory.size() == inv_count_before, "free clear permanently removes rune at 0g")

	# 9. 多分辨率自适应包含检查
	for dims in [Vector2i(1280, 720), Vector2i(1150, 647), Vector2i(800, 600), Vector2i(1600, 1000)]:
		root.size = dims
		await _frames(3)
		var win_rect := Rect2(Vector2.ZERO, Vector2(dims))
		var stage_rect := Rect2(forge.ui_stage.position, forge.DESIGN_SIZE * forge.ui_stage.scale)
		_check(win_rect.encloses(stage_rect.grow(-1.0)), "ui_stage fits inside %s" % [dims])

	forge.queue_free()
	await _frames(3)

	# 10. 正式营地场景联动验证（锻造炉按钮切入子场景、数据双向同步、制作不自动装备角色、返回营地）
	root.size = Vector2i(1280, 720)
	var camp: Control = CAMP_SCENE.instantiate()
	root.add_child(camp)
	await _frames(6)

	await _click_control(camp.nav_buttons[2])
	_check(camp.active_subscene_kind == "forge" and camp.subscene_host.visible, "clicking camp BlacksmithButton opens forge subscene")
	var camp_forge: Control = camp.active_subscene
	camp_forge.switch_mode("craft")
	camp_forge.select_blueprint("weapon_hammer")
	camp_forge.trigger_craft_or_go_upgrade()
	_check(camp.dust_balance_g == 18 and camp.owned_weapons.has("weapon_hammer"), "crafting in forge syncs camp dust and owned_weapons")
	for cid in camp.character_ids:
		_check(camp.expedition.loadout(cid).get("weapon", null) != "weapon_hammer", "crafted warhammer is not auto-equipped onto any hero")

	await _click_control(camp_forge.top_back_btn)
	_check(not camp.subscene_host.visible and camp.ui_stage.visible, "clicking < 返回营地 closes forge subscene and restores camp UI")

	# 11. 锻造强化与符文效果真实打通出征及战斗结算验证（采集器保护、锋锐满血增伤、逆转拉动、天空纹章空中类型、价值出售加成）
	var fstate: ForgeState = camp.forge_state
	fstate.coins = 5
	fstate.dust_g = 30
	_check(fstate.upgrade_option("weapon_staff", "weapon:staff_damage") == OK, "upgrade staff damage")
	_check(fstate.upgrade_option("weapon_staff", "weapon:staff_safe_collector") == OK, "upgrade staff collector protection")
	var tough_entry := fstate.add_inventory_rune("rune_tough")
	_check(fstate.install_rune("weapon_bow", 0, String(tough_entry.uid), true) == OK, "install rune_tough on bow")
	var val_entry := fstate.add_inventory_rune("rune_value")
	_check(fstate.install_rune("weapon_hammer", 0, String(val_entry.uid), true) == OK, "install rune_value on hammer")
	_check(fstate.weapon_resale_value_g("weapon_hammer") == ECONOMY.resale_g(ECONOMY.price_g("weapon_craft", 1)) + 1, "rune_value adds +1g to weapon resale value")

	camp._sync_from_forge_state()
	camp.selected_for_depart["ranger_3"] = false
	camp._refresh_all()
	var dep_err: Error = camp.attempt_depart()
	await _frames(4)
	_check(dep_err == OK and camp.active_subscene_kind == "battle", "depart into battle with forged loadouts")

	var battle: Control = camp.active_subscene
	var b_ui = battle.get_node("AttackInteraction")
	var b_roster = b_ui.roster
	var b_world = battle.view.get_child(0)
	var b_state = b_world.state

	var player_units: Array[Node2D] = []
	for u: Node2D in b_roster.records:
		if b_roster.records[u].kind == "player":
			player_units.append(u)
	_check(player_units.size() >= 1, "battle has player unit")
	if player_units.size() >= 1:
		var u0_rec: Dictionary = b_roster.records[player_units[0]]
		_check(u0_rec.weapon == "weapon_staff" and int(u0_rec.attack_power) == 2, "forged staff attack_power=2 applied in battle")
		_check(bool(u0_rec.get("forge_modifiers", {}).get("safe_collector", false)), "staff collector protection applied in battle")

		# 验证法杖「攻击不伤害水晶采集器」在真实战斗结算中保护 (5,6) 采集器不被摧毁
		b_state.set_cell(Vector2i(5, 6), {"surface": "plain", "collector": true, "terrain_health": 1, "collector_state": "working"})
		b_ui.combat.resolve("weapon_staff", Vector2i(5, 3), Vector2i(5, 6), int(u0_rec.attack_power), {}, u0_rec.get("forge_modifiers", {}))
		_check(b_state.terrain_health(Vector2i(5, 6)) == 1 and b_state.get_cell(Vector2i(5, 6)).get("collector_state", "") == "working", "safe_collector prevents staff from destroying crystal collector")

		# 验证「逆转」符文将推动改为向自身方向拉动 1 格，以及「锋锐」基础满血 +1 伤害
		var goblin: Node2D = b_ui.enemy
		if goblin != null:
			var BoardScript = load("res://battle/board/board_state.gd")
			b_state.set_cell(Vector2i(2, 3), {"surface": "plain"})
			b_state.set_cell(Vector2i(3, 3), {"surface": "plain"})
			goblin.position = BoardScript.to_world(Vector2(3, 3))
			var g_rec: Dictionary = b_roster.records[goblin]
			g_rec.max_health = 4
			g_rec.health = 4
			b_ui.combat.resolve("weapon_bow", Vector2i(1, 3), Vector2i(3, 3), 1, {}, {"pull_instead_of_push": true, "sharp_full_hp_bonus": 1})
			_check(BoardScript.from_world(goblin.position) == Vector2i(2, 3), "rune_tough pulls enemy from (3,3) toward attacker at (2,3)")
			_check(int(g_rec.health) == 2, "rune_sharp base bonus deals 1+1=2 damage to full-HP target")

	if player_units.size() >= 2:
		var u1_rec: Dictionary = b_roster.records[player_units[1]]
		_check(String(u1_rec.unit_type) == "空中", "crest_sky_1 grants airborne unit_type in battle")

	camp.close_subscene()
	camp.queue_free()
	await _frames(2)
	print("Forge scene test failures: %d" % failures)
	quit(failures)
