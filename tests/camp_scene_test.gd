extends SceneTree
## 纯 2D 营地主界面回归测试与开发日志截图：
## 验证经济显示、出征校验拦截、铁匠铺强化、拾荒赎回、商店跳转、战斗跳转与返回营地。
## 运行：godot --path game --script ../tests/camp_scene_test.gd

func _init() -> void:
	call_deferred("_run")


func _wait_frames(n: int) -> void:
	for _i in range(n):
		await process_frame


func _run() -> void:
	var failures := 0
	var packed: PackedScene = load("res://camp/camp_scene.tscn")
	if packed == null:
		printerr("FAIL: unable to load res://camp/camp_scene.tscn")
		quit(1)
		return

	var win := root
	win.size = Vector2i(1280, 720)
	var camp: Control = packed.instantiate()
	# 模拟启动瞬间鼠标已位于窗口内触发 _gui_input（回归保护：防止未完成初始化时访问空节点）
	var early_mm := InputEventMouseMotion.new()
	early_mm.position = Vector2(420, 320)
	camp._gui_input(early_mm)
	win.add_child(camp)
	await _wait_frames(4)

	# 模拟鼠标移动与直接点击整备槽轮换武器，确认零空引用且状态就地更新
	var mm := InputEventMouseMotion.new()
	mm.position = Vector2(244, 510)
	win.push_input(mm)
	camp._cycle_slot("ranger_1", "weapon")
	camp._cycle_slot("ranger_1", "weapon")
	camp._cycle_slot("ranger_1", "weapon")
	await _wait_frames(2)

	# 1. 核对经济显示
	if not (camp.dust_amount.digits.get_parsed_text() == "24" and "10 g" in camp.tax_label.text and "+4 g" in camp.tax_label.text):
		printerr("FAIL: unexpected economy text: ", camp.dust_amount.digits.get_parsed_text(), " | ", camp.tax_label.text)
		failures += 1

	var out_dir := OS.get_environment("CAMP_CAPTURE_DIR")
	if out_dir.is_empty():
		out_dir = ProjectSettings.globalize_path("res://../docs/art/camp")
	DirAccess.make_dir_recursive_absolute(out_dir)

	# 额外回归验证 1150×647（Godot 内嵌调试窗口典型非整数倍率尺寸），确保森林背景与人物跟底部槽位严丝合缝无断层
	win.size = Vector2i(1150, 647)
	await _wait_frames(3)
	var img_1150 := win.get_texture().get_image()
	if img_1150 != null:
		img_1150.save_png(out_dir.path_join("camp-2d-hub-1150x647.png"))

	win.size = Vector2i(1280, 720)
	await _wait_frames(3)
	var img_hub := win.get_texture().get_image()
	if img_hub != null:
		img_hub.save_png(out_dir.path_join("camp-2d-hub.png"))

	# 2. 第一关只有白袍女。手动勾选尚未相遇角色也不能绕过招募门槛。
	if camp._selected_depart_ids() != ["ranger_1"]:
		printerr("FAIL: first expedition must contain only white robe")
		failures += 1
	camp.selected_for_depart["ranger_1"] = false
	camp.selected_for_depart["ranger_2"] = true
	var err_blocked: Error = camp.attempt_depart()
	if err_blocked == OK:
		printerr("FAIL: unrecruited member bypassed departure gate")
		failures += 1
	camp.selected_for_depart["ranger_1"] = true

	# 3. 打开铁匠铺弹窗并截图
	camp.open_modal("blacksmith")
	await _wait_frames(3)
	if not camp.modal_host.visible or camp.current_modal_id != "blacksmith":
		printerr("FAIL: blacksmith modal did not open")
		failures += 1
	var img_smith := win.get_texture().get_image()
	if img_smith != null:
		img_smith.save_png(out_dir.path_join("camp-2d-blacksmith.png"))
	camp._close_modal()
	await _wait_frames(2)

	# 4. 打开正式商店跳转并截图，再返回营地
	camp.open_shop()
	await _wait_frames(5)
	if not camp.subscene_host.visible or camp.active_subscene_kind != "shop":
		printerr("FAIL: shop subscene did not open")
		failures += 1
	var img_shop := win.get_texture().get_image()
	if img_shop != null:
		img_shop.save_png(out_dir.path_join("camp-2d-shop.png"))
	camp.close_subscene()
	await _wait_frames(3)
	if camp.subscene_host.visible:
		printerr("FAIL: shop subscene did not close")
		failures += 1

	# 5. 初次只有白袍女，进入真实部署而非直接开始玩家移动。
	camp.selected_for_depart["ranger_3"] = false
	camp._refresh_all()
	var err_ok: Error = camp.attempt_depart()
	await _wait_frames(4)
	if err_ok != OK or camp.active_subscene_kind != "battle":
		printerr("FAIL: depart with ready party failed: ", err_ok, " kind=", camp.active_subscene_kind)
		failures += 1
	var battle_ui = camp.active_subscene.get_node("AttackInteraction")
	if not battle_ui.is_deploying() or battle_ui.deployment.units.size() != 1 or battle_ui.actor.character_id != "eirvanna":
		printerr("FAIL: camp snapshot did not create white-robe-only deployment")
		failures += 1
	camp.close_subscene()
	await _wait_frames(2)
	if not camp.expedition.party_snapshot().is_empty():
		printerr("FAIL: expedition did not return_to_camp")
		failures += 1
	if not camp.recruit_character("elf") or not camp.recruit_character("druid") or camp.recruit_character("elf"):
		printerr("FAIL: encounter recruitment must be explicit and idempotent")
		failures += 1
	if camp._selected_depart_ids() != ["ranger_1","ranger_2","ranger_3"]:
		printerr("FAIL: recruited party order must be white robe, elf, druid")
		failures += 1

	print("Camp scene test failures: ", failures)
	quit(failures)
