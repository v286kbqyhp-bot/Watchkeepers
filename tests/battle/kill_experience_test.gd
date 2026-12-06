extends SceneTree
## 在正式战场打倒地精，核对击杀记账、倒地末帧、飘字像素和撤回。
const Battle = preload("res://battle/battle_scene.tscn")
const Level = preload("res://levels/level_data.gd")
const Board = preload("res://battle/board/board_state.gd")
const Notice = preload("res://battle/presentation/unit_action_notice.gd")
const ORIGIN := Vector2i(2, 3)
const TARGET := Vector2i(3, 3)
var stage := SubViewport.new()
var ui
var failures := 0
var folder := OS.get_environment("KILL_EXPERIENCE_CAPTURE_DIR")
var frame_number := 0

func _initialize() -> void:
	run.call_deferred()

func check(value: bool, message: String) -> bool:
	if not value:
		failures += 1
		push_error(message)
	return value

func notices() -> Array[Notice]:
	var active: Array[Notice] = []
	for child in ui.get_children():
		if child is Notice and child != ui.action_notice and child.is_visible_in_tree(): active.append(child)
	return active

func frame(capture := false) -> void:
	await process_frame
	if capture and not folder.is_empty():
		if frame_number % 3 == 0:
			await RenderingServer.frame_post_draw
			stage.get_texture().get_image().save_png(folder.path_join("%04d.png" % (frame_number / 3)))
		frame_number += 1

func complete_attack(capture := false) -> void:
	for i in 1100:
		if not ui.combat.busy: return
		await frame(capture)
	check(false, "攻击须完成并清理敌人")

func inspect_ink(label: Label, description: String) -> void:
	await RenderingServer.frame_post_draw
	var image := stage.get_texture().get_image()
	var rect := Rect2i(label.get_global_rect()).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	var ink := label.get_theme_color("font_color")
	var pixels := 0
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			if image.get_pixel(x, y).is_equal_approx(ink): pixels += 1
	check(pixels > 10, description)

func click_portrait() -> void:
	var point: Vector2 = ui.unit_tooltip.portrait_button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	stage.push_input(motion, true)
	for i in 2: await frame()
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.global_position = point
		event.pressed = down
		stage.push_input(event, true)
		for i in 4: await frame()

func verify_bar(total: int) -> void:
	var gauge: Control = ui.unit_tooltip.experience
	var meter: ProgressBar = gauge.meter
	if not check(gauge.is_visible_in_tree(), "点开资料框后经验条可见"): return
	check(meter.value == mini(total, 75) and meter.max_value == 75 and not meter.show_percentage, "属性框经验条与纹章累计进度一致")
	check(gauge._labels[0].text == "LV1" and gauge._labels[1].text == "LV2", "条上仅标两次升级")
	check(gauge._labels[0].get_theme_color("font_color") == (gauge.Field.GOLD if total >= 25 else gauge.Field.MUTED), "LV1 在累计 25 时点亮")
	check(gauge._labels[1].get_theme_color("font_color") == (gauge.Field.GOLD if total >= 75 else gauge.Field.MUTED), "LV2 在累计 75 时点亮")
	await RenderingServer.frame_post_draw
	var image := stage.get_texture().get_image()
	var rect := Rect2i(meter.get_global_rect())
	if not check(Rect2i(Vector2i.ZERO, image.get_size()).encloses(rect), "经验条完整处于可见视口"): return
	var width := 0
	for x in range(rect.position.x, rect.end.x):
		if image.get_pixel(x, rect.get_center().y).is_equal_approx(gauge.Gauge.GREEN): width += 1
	check(absi(width - roundi(rect.size.x * minf(total, 75) / 75.0)) <= 2, "实际填充长度对应累计经验（两处刻度除外）")

func run() -> void:
	stage.size = Vector2i(640, 360)
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	stage.notify_mouse_entered()
	if not folder.is_empty(): DirAccess.make_dir_recursive_absolute(folder)
	var level := Level.new()
	level.units.assign([{"template":"elf", "cell":ORIGIN, "weapon":"weapon_sword"},
		{"template":"goblin_raider", "cell":TARGET, "health":1},
		{"template":"eirvanna", "cell":Vector2i(1, 5)}])
	var battle := Battle.instantiate()
	battle.level = level
	battle.get_node("BattleMusic").free()
	stage.add_child(battle)
	ui = battle.get_node("AttackInteraction")
	var hero: Node2D = ui.roster.unit_at(ORIGIN)
	var victim: Node2D = ui.roster.unit_at(TARGET)
	var landing := TARGET + Vector2i.RIGHT
	for i in 8: await frame(true)
	check(not ui.unit_tooltip.experience.is_visible_in_tree() and ui.unit_tooltip.experience.meter.value == 0,
		"初始只显示头像，经验条从零开始")
	await click_portrait()
	for total in [0, 24, 25, 74, 75, 96]:
		ui.roster.records[hero].starting_crest_experience = total
		for i in 2: await frame()
		await verify_bar(total)
	ui.roster.records[hero].starting_crest_experience = 0
	await click_portrait()
	check(ui.combat.start(hero, TARGET), "独立试玩角色正常出剑")
	var saw_death := false
	for i in 700:
		if not ui.combat.busy: break
		if ui.roster.records.has(victim) and ui.roster.records[victim].health <= 0:
			saw_death = true
			check(notices().is_empty(), "倒地仍在播放时不提前飘字")
		await frame(true)
	check(saw_death and ui.roster.unit_at(landing) == null, "命中、推动与倒地都发生在飘字之前")
	var active := notices()
	if check(active.size() == 1, "一只地精只飘一次经验"):
		var label := active[0]
		var point: Vector2 = ui._screen_point(Board.to_world(landing))
		check(label.text == "+3 EXP" and absf(label.get_global_rect().get_center().x - point.x) <= 1, "普通击杀在最终停留格显示 +3 EXP")
		check(label.mouse_filter == Control.MOUSE_FILTER_IGNORE and not ui.combat.busy, "飘字不拦输入或延长战斗结算")
		await inspect_ink(label, "经验提示的像素字确实渲染在死亡格上方")
		check(not ui.unit_tooltip.expanded and not ui.unit_tooltip.experience.is_visible_in_tree() and ui.unit_tooltip.experience.meter.value == 3, "击杀后收起头像不显示经验条")
		var y := label.position.y
		for i in 42: await frame(true)
		check(label.position.y < y and label.modulate.a < 0.9, "使用原提示的上浮与淡出")
		for i in 23: await frame(true)
		check(notices().is_empty(), "淡出结束后场上清空提示")
	await click_portrait()
	await verify_bar(3)
	await click_portrait()
	var local_id := str(ui.roster.records[hero].id)
	check(ui.combat.crest_experience_earned(local_id, "") == 3, "试玩角色独立记账")
	ui.undo_last_action()
	for i in 2: await frame()
	check(ui.combat.goblin_kills.is_empty() and ui.roster.unit_at(TARGET) != null, "撤回恢复地精并撤销本次经验")
	check(ui.unit_tooltip.experience.meter.value == 0, "撤回后经验条恢复")
	check(ui.combat.start(hero, TARGET), "可以重做同一击")
	await complete_attack()
	check(notices().size() == 1 and ui.combat.crest_experience_earned(local_id, "") == 3, "重做只计一次")
	ui.undo_last_action()
	await frame()
	check(notices().is_empty() and ui.combat.goblin_kills.is_empty(), "飘字途中撤回立即收起对应反馈")

	ui.roster.apply_party_loadout([{"id":"ranger_2", "crest":"crest_veteran_1", "weapon":"weapon_hammer",
		"starting_crest_experience":12}])
	for i in 2: await frame()
	check(ui.unit_tooltip.experience.meter.value == 12, "换装后显示新纹章原有的经验")
	for side in [Vector2i.UP, Vector2i.DOWN]:
		ui.roster.place("goblin_raider", TARGET + side, {"health":1})
	check(ui.combat.start(hero, TARGET), "UP 纹章持有者挥锤")
	await complete_attack()
	active = notices()
	check(active.size() == 3 and active.all(func(n): return n.text == "+5 EXP"), "三只地精各自飘出 UP 纹章的实际经验")
	for side in [Vector2i.ZERO, Vector2i.UP, Vector2i.DOWN]:
		var point: Vector2 = ui._screen_point(Board.to_world(landing + side))
		check(active.any(func(n): return absf(n.get_global_rect().get_center().x - point.x) <= 1), "同时死亡的提示各自对齐落点")
	check(ui.combat.crest_experience_earned("ranger_2", "crest_veteran_1") == 15, "一次三杀分别入账")
	for i in 64: await frame()
	await click_portrait()
	await verify_bar(27)
	if not folder.is_empty():
		stage.get_texture().get_image().save_png(folder.path_join("experience-lv1.png"))
	await click_portrait()
	check(notices().is_empty(), "结束的飘字自行消失")

	var blocker: Node2D = ui.roster.place("goblin_raider", Vector2i(5, 4), {"health":2})
	await ui.combat.damage_spawn_blocker(blocker)
	check(notices().is_empty() and ui.combat.blocked_goblin_kills == 0, "堵洞只受伤不发经验")
	await ui.combat.damage_spawn_blocker(blocker)
	active = notices()
	check(active.size() == 1 and active[0].text == "每人 +1 EXP", "堵洞击杀说明每名出战者获得的经验")
	check(ui.combat.crest_experience_earned("ranger_2", "crest_veteran_1") == 16 and
		ui.combat.crest_experience_earned("ranger_1", "crest_common_1") == 1, "共享经验每枚纹章各 1 点")
	for i in 64: await frame()
	check(ui.unit_tooltip.experience.meter.value == 28, "共享经验也计入经验条")
	var shooter := Vector2i(6, 4)
	var target := shooter + Vector2i.DOWN
	ui.roster.place("goblin_archer", shooter)
	ui.roster.place("goblin_raider", target, {"health":1})
	ui.combat.resolve("", shooter, target, 1, {"push":false})
	ui.combat._complete()
	check(notices().is_empty() and ui.combat.crest_experience_earned("ranger_2", "crest_veteran_1") == 16, "敌方误杀不会发给玩家")
	ui.roster.place("goblin_raider", TARGET)
	battle.view.get_child(0).state.set_cell(landing, {"surface":"chasm"})
	ui.combat.resolve("weapon_sword", ORIGIN, TARGET, 0)
	active = notices()
	check(active.size() == 1 and active[0].text == "+5 EXP" and ui.roster.unit_at(landing) == null,
		"零伤害将满血地精推入断层，在坠落格即时显示击杀者的经验")
	battle.free()
	await editor_playtest()
	stage.free()
	print("Kill experience failures=", failures)
	quit(1 if failures else 0)

func editor_playtest() -> void:
	var level := Level.new()
	level.format_version = 2
	level.player_party.assign([{"template":"elf", "enabled":true}])
	level.units.assign([{"template":"goblin_raider", "cell":TARGET, "health":1, "movement_power":0}])
	var editor = preload("res://level_editor/level_editor.tscn").instantiate()
	editor.level = level
	stage.add_child(editor)
	editor.playtest()
	if not check(is_instance_valid(editor.playtest_scene), "关卡编辑器打开试玩副本"): return
	editor.playtest_scene.get_node("BattleMusic").stop()
	ui = editor.playtest_scene.get_node("AttackInteraction")
	var hero: Node2D = ui.deployment.units[0]
	check(ui.deployment.place(ORIGIN), "通过试玩部署")
	await ui.deployment.finish()
	check(ui.combat.start(hero, TARGET), "从试玩的玩家回合击杀")
	await complete_attack()
	var active := notices()
	check(active.size() == 1 and active[0].text == "+3 EXP", "编辑器试玩同样显示 +3 EXP")
	for i in 2: await frame()
	check(not ui.unit_tooltip.experience.is_visible_in_tree(), "编辑器试玩的收起头像也没有经验条")
	await click_portrait()
	await verify_bar(3)
	if not folder.is_empty():
		await RenderingServer.frame_post_draw
		check(stage.get_texture().get_image().save_png(folder.path_join("portrait-exp.png")) == OK, "保存击杀后展开的经验条")
	editor.playtest_scene.restart_level()
	for i in 8: await frame()
	ui = editor.playtest_scene.get_node("AttackInteraction")
	check(ui.is_deploying() and ui.unit_tooltip.experience.meter.value == 0, "重置试玩回到部署并清除本次击杀经验")
	editor.stop_playtest()
	await frame()
	var draft: Dictionary = editor.interaction.roster.records[editor.interaction.roster.unit_at(TARGET)]
	check(draft.health == 1 and editor.interaction.combat.goblin_kills.is_empty(), "返回编辑后草稿和经验均不受试玩影响")
	editor.free()
