extends "res://../tests/battle_prep_layout_test.gd"
## 在实际编辑器打开战备，换装后检查部署副本、保存重开和清零。
const Editor := preload("res://level_editor/level_editor.tscn")
const Second := preload("res://levels/first_island/02.tres")
const Kit := preload("res://level_editor/playtest_loadout.gd")
var editor: Control

func choose(picker: OptionButton, id: String) -> void:
	for index in picker.item_count:
		if picker.get_item_metadata(index) == id:
			picker.select(index)
			picker.item_selected.emit(index)
			return
	check(false, "缺少选项 " + id)

func enter_number(box: SpinBox, value: int) -> void:
	box.get_line_edit().grab_focus()
	box.get_line_edit().text = str(value)
	box.apply()
	box.get_line_edit().release_focus()

func open_equipment() -> Control:
	var button := editor.editor_panel.party_section.get_node("PlaytestEquipmentButton") as Button
	await click_control(button)
	return editor.equipment_panel

func check_defaults(kit: Kit) -> void:
	check(kit.forge.dust_g == 0 and kit.forge.coins == 0, "水晶与硬币从零开始")
	check(kit.progress.is_empty() and kit.forge.rune_inventory.is_empty(), "经验与符文背包清零")
	var seen := {}
	var profiles: Dictionary = kit.battle_setup().party
	for member: Dictionary in editor.party_config:
		var data: Dictionary = profiles[member.template]
		check(data.weapon == member.weapon and data.attack_power == member.attack_power, "保留作者的武器与基础攻击")
		check(data.crest.begins_with("crest_common_") and not seen.has(data.crest) and data.unit_type == "陆地", "每人一枚独立普通纹章")
		check(data.starting_crest_experience == 0 and data.forge_modifiers.rune_badges.is_empty(), "每人零经验、武器空槽")
		check(kit.forge.total_upgraded_count(data.weapon) == 0, "武器没有强化")
		seen[data.crest] = true

func run() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	stage = SubViewport.new()
	stage.size = Vector2i(1280, 720)
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	stage.notify_mouse_entered()
	editor = Editor.instantiate()
	editor.level = Second
	stage.add_child(editor)
	await frames()
	var kit: Kit = editor.playtest_kit
	var draft: Array = editor.party_config.duplicate(true)
	check_defaults(kit)
	var panel: Control = await open_equipment()
	if not is_instance_valid(panel):
		check(false, "点试玩战备进入本关装备册")
		quit(1)
		return
	var capture_path := OS.get_environment("PLAYTEST_EQUIPMENT_CAPTURE")
	if not capture_path.is_empty():
		await move_pointer(Vector2(4, 4))
		await RenderingServer.frame_post_draw
		stage.get_texture().get_image().save_png(capture_path)
	stage.size = Vector2i(800, 480)
	await frames()
	var viewport_rect := Rect2(Vector2.ZERO, Vector2(stage.size))
	check(viewport_rect.encloses(panel.reset_button.get_global_rect()) and viewport_rect.encloses(panel.prep.weapon_slot.get_global_rect()), "小窗口内装备和清零均可操作")
	stage.size = Vector2i(1280, 720)
	await frames()
	await click_control(panel.prep.character_tabs.get_node("ranger_3"))
	check(panel.prep._gear_cards.weapon.stats.text.contains("攻击力 %d" % kit.battle_setup().party.druid.attack_power), "书中属性包含此关手配的攻击力")
	await click_control(panel.prep.character_tabs.get_node("ranger_2"))
	check(panel.prep.character_id == "ranger_2", "真实头像切换到第二波精灵")
	choose(panel.crest_picker, "crest_sky")
	enter_number(panel.experience, 26)
	enter_number(panel.crystals, 15)
	enter_number(panel.coins, 4)
	choose(panel.item_picker, "weapon_hammer")
	await click_control(panel.add_item)
	var hammer: Button = panel.prep.inventory.get_node("weapon_hammer")
	check(await drag_item(hammer, panel.prep.weapon_slot), "从背包拖战锤到武器槽")
	await click_control(panel.prep.confirm_equipment)
	check(kit.loadout("ranger_2").weapon == "weapon_hammer", "确认后由精灵装备战锤")
	choose(panel.rune_pickers[0], "rune_sharp")
	choose(panel.item_picker, "rune_flame")
	await click_control(panel.add_item)
	await click_control(panel.add_item)
	await click_control(panel.remove_item)
	check(kit.forge.rune_inventory.size() == 1 and kit.forge.dust_g == 15, "直接配置背包与符文槽不消耗测试水晶")
	await click_control(panel.prep.weapon_slot)
	await frames()
	check(is_instance_valid(panel.forge) and panel.forge.state == kit.forge, "点击手持武器打开实际锻造炉，绑定本关测试库存")
	await click_control(panel.forge.top_back_btn)
	check(panel.forge == null and panel.prep.character_id == "ranger_2", "返回战备后仍是同一位队员")
	await click_control(panel.prep._close)
	check(editor.equipment_panel == null and editor.party_config == draft, "返回地图保留原有名单与属性")
	var path := "user://playtest-equipment-%d.tres" % OS.get_process_id()
	check(editor.save_level_file(path) and editor.load_level_file(path), "另存并重新打开关卡")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	kit = editor.playtest_kit
	check(kit.forge.dust_g == 15 and kit.forge.coins == 4 and kit.forge.rune_inventory.size() == 1, "钱包与松散符文随关卡副本回读")
	await click_control(editor.playtest_button)
	var battle: Control = editor.playtest_scene
	var ui: Control = battle.get_node("AttackInteraction")
	var elf: Dictionary = ui.deployment.reserves.elf.data
	check(elf.crest.begins_with("crest_sky_") and elf.starting_crest_experience == 26 and elf.unit_type == "空中", "第二波保留精灵的天空纹章和 26 EXP")
	check(elf.weapon == "weapon_hammer" and elf.forge_modifiers.sharp_full_hp_bonus == 1, "第二波的武器与锋锐来自试玩战备")
	check(ui.deployment.reserves.druid.data.starting_crest_experience == 0 and ui.deployment.reserves.druid.data.forge_modifiers.rune_badges.is_empty(), "其他援军的装备经验独立")
	check(battle.preview_setup.dust == 15 and not ui.expedition_receipt.is_valid(), "测试钱包仅用于本次结算")
	battle.restart_level()
	await frames(10)
	ui = battle.get_node("AttackInteraction")
	check(ui.deployment.reserves.elf.data.starting_crest_experience == 26, "重开本场恢复同一份装备起点")
	editor.stop_playtest()
	await frames()
	panel = await open_equipment()
	await click_control(panel.reset_button)
	check_defaults(kit)
	check(kit.saved_configuration().is_empty() and "weapon_hammer" not in kit.forge.owned_weapons, "清零还原本关初始武器和普通纹章")
	await click_control(panel.prep._close)
	check(editor.capture_level().playtest_inventory.is_empty() and Second.playtest_inventory.is_empty(), "清零后关卡草稿和原始资源均无附加配置")
	editor.free()
	await frames()
	print("Playtest equipment failures=", failures)
	quit(1 if failures else 0)
