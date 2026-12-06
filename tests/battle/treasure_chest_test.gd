extends SceneTree
## 在首关副本配置唯一的宝箱，从开场光束、开盖内光到正式结算核对同一份奖励。
const Editor := preload("res://level_editor/level_editor.tscn")
const Camp := preload("res://camp/camp_scene.tscn")
const First := preload("res://levels/first_island/01.tres")
const Board := preload("res://battle/board/board_state.gd")
const Item := preload("res://art/ui/reward_item.gd")
const Economy := preload("res://economy/prototype.tres")
const ScreenFade := preload("res://art/ui/screen_fade.gd")
const START := Vector2i(2, 2)
const CHEST := Vector2i(4, 2)
const BEYOND := Vector2i(5, 2)
const COLLECTOR := Vector2i(6, 5)
const LOOT := {"coin": 2, "crystal": 7, "crest_sky": 1, "rune_sharp": 2}

var stage := SubViewport.new()
var failures := 0
var capture_dir := OS.get_environment("CHEST_CAPTURE_DIR")
var clip_frame := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> bool:
	if not ok:
		failures += 1
		push_error(label)
	return ok

func frames(count: int) -> void:
	for i in count: await process_frame

func move_mouse(point: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	event.global_position = point
	stage.push_input(event, true)

func mouse(point: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = point
	event.global_position = point
	event.pressed = down
	stage.push_input(event, true)

func click(point: Vector2) -> void:
	move_mouse(point)
	mouse(point, true)
	await frames(4)
	mouse(point, false)
	await frames(4)

func key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		stage.push_input(event, true)
		await frames(2)

func pixels() -> Image:
	RenderingServer.force_draw(false)
	return stage.get_texture().get_image()

func capture(label: String) -> void:
	if not capture_dir.is_empty():
		check(pixels().save_png(capture_dir.path_join(label + ".png")) == OK, "保存实机图 " + label)

func check_pixel_art(sprite: Image, label: String) -> void:
	var colors := {}
	var levels: Array[float] = []
	var lit_gold := 0
	for y in sprite.get_height():
		for x in sprite.get_width():
			var c := sprite.get_pixel(x, y)
			if c.a < 0.5: continue
			colors[c.to_rgba32()] = true
			levels.append(c.get_luminance())
			if c.r > 0.74 and c.g > 0.55 and c.g - c.b > 0.18: lit_gold += 1
	levels.sort()
	check(not levels.is_empty() and levels[levels.size() / 2] > 0.48 and lit_gold > levels.size() * 0.18
		and colors.size() <= 128, label + "的像素色阶、木板亮度和金边高光")

func record_frame() -> void:
	if clip_frame % 5 == 0:
		var crop := pixels().get_region(Rect2i(312, 24, 656, 640))
		crop.save_png(capture_dir.path_join("clip-%03d.png" % (clip_frame / 5)))
	clip_frame += 1

func click_field(panel: Control, field: Control) -> void:
	panel.scrolls[0].ensure_control_visible(field)
	await frames(3)
	await click(field.get_global_rect().get_center())

func add_reward(panel: Control, id: String) -> void:
	var add: MenuButton = panel.chest_form.add_reward
	await click_field(panel, add)
	var menu := add.get_popup()
	if not check(menu.visible, "点击添加奖励打开菜单"): return
	var index := Item.Rewards.chest_items().find(id)
	check(not menu.is_item_disabled(index), "可以添加 " + id)
	var row_height := float(menu.size.y) / menu.item_count
	await click(Vector2(menu.position) + Vector2(menu.size.x * 0.5, row_height * (index + 0.5)))
	check(not menu.visible and panel.chest_form.quantities[id].is_visible_in_tree(), "选中奖励后新增独立数量行 " + id)

func type_quantity(panel: Control, id: String, amount: int) -> void:
	var quantity: SpinBox = panel.chest_form.quantities[id]
	var field := quantity.get_line_edit()
	await click_field(panel, field)
	field.select_all()
	for digit: String in str(amount):
		for down in [true, false]:
			var event := InputEventKey.new()
			event.keycode = OS.find_keycode_from_string(digit)
			event.unicode = digit.unicode_at(0)
			event.pressed = down
			stage.push_input(event, true)
	check(field.text == str(amount), "数量框接受键盘输入 " + id)

func remove_reward(panel: Control, id: String) -> void:
	var quantity: SpinBox = panel.chest_form.quantities[id]
	await click_field(panel, quantity.get_parent().get_child(-1))

func check_deleting(editor: Control, path: String) -> void:
	var panel = editor.editor_panel
	var world = editor.view.get_child(0)
	# 顶角的箱盖有可见像素投影到棋盘以外，内侧同一个像素则投影到后方另一格。
	var lid := Vector2(-5.5, -22.5)
	await click_field(panel, panel.chest_button)
	await enter(editor, Vector2i.ZERO)
	var edge := Board.to_world(Vector2.ZERO) + lid
	check(world.chest_at(edge) == Vector2i.ZERO and not Board.inside(Board.from_world(edge)), "边缘箱盖确实露在格外")
	await click_field(panel, panel.tool_buttons.select)
	await click(editor.interaction._screen_point(edge))
	check(panel.chest_form.is_visible_in_tree() and panel.chest_cell == Vector2i.ZERO, "选择工具点到棋盘外的箱盖")
	await click_field(panel, panel.tool_buttons.delete)
	check(world.state.chests.is_empty() and world.chest_views.is_empty(), "选中后点工具栏删除，箱体与数据立即清除")

	await click_field(panel, panel.chest_button)
	await enter(editor, Vector2i.ZERO)
	await click_field(panel, panel.tool_buttons.select)
	await click_field(panel, panel.tool_buttons.delete)
	await click(editor.interaction._screen_point(edge))
	check(world.state.chests.is_empty() and world.chest_views.is_empty(), "先选删除再点伸出棋盘的箱盖，也能清除宝箱")

	await click_field(panel, panel.chest_button)
	await enter(editor, Vector2i.ZERO)
	await click_field(panel, panel.chest_button)
	await click(editor.interaction._screen_point(edge))
	check(panel.chest_form.is_visible_in_tree() and panel.chest_cell == Vector2i.ZERO, "放置工具也能点箱盖打开已有宝箱")
	await remove_reward(panel, "coin")
	check(world.state.chests == {Vector2i.ZERO: {}} and panel.chest_form.delete_chest.is_visible_in_tree(), "移除最后一项后仍可以删除整只箱子")
	await click_field(panel, panel.chest_form.delete_chest)
	check(world.state.chests.is_empty() and not panel.chest_form.visible, "点击删除宝箱关闭配置并移除箱子")
	check(editor.save_level_file(path) and editor.Files.read(path).level.treasure_chests.is_empty(), "保存后重新读取也没有残留宝箱")

	await click_field(panel, panel.chest_button)
	await enter(editor, CHEST)
	var covered := Board.to_world(CHEST) + lid
	var behind := Board.from_world(covered)
	await click_field(panel, panel.unit_buttons.goblin_raider)
	await enter(editor, behind)
	var neighbor: Node2D = editor.interaction.roster.unit_at(behind)
	check(neighbor != null and behind != CHEST, "箱盖投影格里有另一只敌人")
	await click_field(panel, panel.tool_buttons.delete)
	await click(editor.interaction._screen_point(covered))
	check(world.state.chests.is_empty() and editor.interaction.roster.unit_at(behind) == neighbor,
		"删除笔刷点可见箱盖只删除箱子，保留后格敌人")
	await enter(editor, behind)
	check(editor.interaction.roster.records.is_empty(), "同一把删除笔刷可以继续点选敌人")

func enter(editor: Control, cell: Vector2i) -> void:
	await click(editor.interaction._screen_point(Board.to_world(cell)))

func draft() -> Resource:
	var level := First.duplicate(true)
	level.cells = {COLLECTOR: {"collector": true}}
	level.treasure_chests.clear()
	level.units.clear()
	level.reinforcement_waves.clear()
	level.auto_fill_opening = false
	level.turn_limit = 2
	level.mission.waves = PackedInt32Array()
	return level

func editor_roundtrip() -> Resource:
	var editor = Editor.instantiate()
	editor.level = draft()
	stage.add_child(editor)
	await frames(6)
	var panel = editor.editor_panel
	var path := "user://chest-review-%d.tres" % OS.get_process_id()
	await check_deleting(editor, path)
	await click_field(panel, panel.chest_button)
	check(panel.tool == "chest", "从单位页选择宝箱")
	await enter(editor, CHEST)
	var form = panel.chest_form
	check(form.quantities.coin.is_visible_in_tree() and form.quantities.coin.value == Economy.map_chest_coins, "新箱子显示默认硬币数量")
	for id: String in LOOT:
		if id != "coin": await add_reward(panel, id)
		await type_quantity(panel, id, LOOT[id])
	await enter(editor, BEYOND)
	check(not panel.can_apply_brush(BEYOND) and panel.message.text.contains("最多放置一只"), "编辑器拒绝第二个位置")
	check(editor.capture_level().treasure_chests == {CHEST: LOOT}, "同一只箱子保留全部奖励和各自输入的数量")
	await remove_reward(panel, "crystal")
	var rest := LOOT.duplicate()
	rest.erase("crystal")
	check(editor.capture_level().treasure_chests == {CHEST: rest} and not form.quantities.crystal.is_visible_in_tree(),
		"单独移除水晶保留其他三项")
	await add_reward(panel, "crystal")
	await type_quantity(panel, "crystal", LOOT.crystal)
	check(editor.save_level_file(path) and editor.Files.read(path).level.treasure_chests == {CHEST: LOOT}, "正在输入的数量直接保存也能读回")
	await enter(editor, CHEST)
	panel.scrolls[0].ensure_control_visible(panel.chest_form)
	move_mouse(Vector2(12, 240))
	await frames(4)
	check(panel.chest_form.is_visible_in_tree() and not panel.unit_form.visible, "编辑宝箱展示奖励及数量")
	for id: String in LOOT:
		check(form.quantities[id].is_visible_in_tree() and form.quantities[id].value == LOOT[id], "同时显示奖励和数量 " + id)
	capture("editor")
	var snapshot = editor.capture_level()
	check(snapshot.treasure_chests == {CHEST: LOOT}, "第二次落笔后原箱与奖励保持原样")
	var invalid = snapshot.duplicate(true)
	invalid.treasure_chests[BEYOND] = {"coin": 9}
	check(invalid.validation_errors().has("每关最多放置一只宝箱。"), "关卡文件校验拦住多箱数据")
	var guarded: Board = snapshot.create_board()
	check(not guarded.set_chest(BEYOND, {"coin": 9}) and guarded.chests == snapshot.treasure_chests,
		"运行时棋盘也拒绝第二只")
	if not check(editor.save_level_file(path) and editor.load_level_file(path), "正常保存并重新打开带宝箱的关卡"):
		editor.free()
		return null
	await frames(5)
	check(editor.capture_level().treasure_chests == snapshot.treasure_chests, "重开后宝箱内容和坐标一致")
	check(editor.view.get_child(0).chest_views[CHEST].is_visible_in_tree(), "重开的编辑地图显示原位箱体")
	panel = editor.editor_panel
	await enter(editor, CHEST)
	for id: String in LOOT:
		var quantity: SpinBox = panel.chest_form.quantities[id]
		check(quantity.is_visible_in_tree() and quantity.value == LOOT[id], "重开点选宝箱恢复数量行 " + id)
	await click(editor.playtest_button.get_global_rect().get_center())
	await frames(3)
	if not check(is_instance_valid(editor.playtest_scene), "从同窗试玩进入"):
		editor.free()
		return null
	var ui = editor.playtest_scene.get_node("AttackInteraction")
	var world = ui.host.view.get_child(0)
	var chest: Node2D = world.chest_views[CHEST]
	await deploy(ui, true)
	await walk(ui, BEYOND)
	check(ui.collected_chest.is_empty() and ui.host.view.get_child(0).chest_views.has(CHEST), "路过宝箱时留在原格")
	await key(KEY_Z)
	await walk(ui, CHEST)
	check(ui.collected_chest.is_empty() and ui.host.view.get_child(0).chest_views.has(CHEST), "停在箱子上也不提前拾取")
	await key(KEY_Z)
	await ui.goblin_phase.end_turn()
	check(Board.from_world(ui.actor.position) == START and ui.collected_chest == LOOT
		and not ui.has_unclaimed_chest(), "第一回合远程收取全部奖励且只收取一次")
	check(world.chest_views.get(CHEST) == chest and chest.is_visible_in_tree() and chest.position == Board.to_world(CHEST),
		"第一回合结算后，同一只宝箱仍在原格显示")
	await key(KEY_R)
	await frames(6)
	ui = editor.playtest_scene.get_node("AttackInteraction")
	check(ui.deployment.active and ui.collected_chest.is_empty() and ui.host.view.get_child(0).state.chests == snapshot.treasure_chests,
		"R 重开恢复宝箱并清空拾取记录")
	await deploy(ui)
	ui.combat.resolve("weapon_bow", COLLECTOR + Vector2i.UP, COLLECTOR, 1)
	await ui.host.transfer_fx.wait_until_settled()
	check(ui.turn_hud.chest_reveal == null and ui.turn_hud.result_panel.visible, "地图有宝箱但未拾取时直接结算")
	ui.turn_hud.result_panel.finish_tally()
	await frames(4)
	await click(editor.return_to_editor_button.get_global_rect().get_center())
	await frames(4)
	check(editor.capture_level().treasure_chests == snapshot.treasure_chests, "返回编辑后已拾取的箱子和内容恢复")
	var loaded = editor.Files.read(path).level
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	editor.free()
	return loaded

func deploy(ui: Control, record_arrival := false) -> void:
	if ScreenFade.is_active(ui):
		await ui.get_viewport().get_meta(ScreenFade.META).finished
	var world = ui.host.view.get_child(0)
	var chest = world.chest_views[CHEST]
	check(ui.deployment.active and chest.is_visible_in_tree() and not ui.deployment.legal(CHEST, ui.actor), "落位前宝箱已在地图上，部署不可直接领奖")
	check(ui.deployment.place(START), "部署艾琳")
	ui.deployment.finish()
	if not DisplayServer.accessibility_should_reduce_animation():
		await frames(29)
		check(ui.host.transfer_fx.is_playing(chest) and chest.visible and chest.scale.x < 1 and chest.sprite.material.get_shader_parameter("transfer_light").a > 0,
			"宝箱与队员共用正在运行的传送光束、缩放与剪影")
		if record_arrival: capture("arrival")
	await ui.host.transfer_fx.wait_until_settled()
	for i in 240:
		if not ui.goblin_phase.busy and not ui.goblin_phase.advancing: break
		await process_frame
	check(chest.visible and chest.scale.is_equal_approx(Vector2.ONE) and ui.roster.unit_at(CHEST) == null and world.state.terrain_max_health(CHEST) == 0,
		"登场后箱子可见，可以走入，没有生命值和战斗单位记录")
	if record_arrival: capture("board")
	if record_arrival: check_pixel_art(chest.sprite.texture.get_image(), "地图宝箱")

func walk(ui: Control, cell: Vector2i) -> void:
	if not ui.selected: await click(ui._screen_point(ui.actor.position))
	await click(ui._screen_point(Board.to_world(cell)))
	for i in 120:
		if ui.actor.anim_state != "walk": break
		await process_frame
	check(Board.from_world(ui.actor.position) == cell, "实机移动到目标格 " + str(cell))

func inspect_box(ui: Control, expected: Dictionary, record: bool) -> void:
	var reveal = ui.turn_hud.chest_reveal
	var sheet = ui.turn_hud.result_panel
	if not check(is_instance_valid(reveal) and reveal.chest_button.is_visible_in_tree() and not sheet.visible, "撤离后先等待点开宝箱"): return
	await frames(3)
	var side: int = reveal._art.region.size.x
	check(side == 80 and int(reveal.chest_button.size.x) % side == 0 and reveal.chest_button.size.y >= stage.size.y * 0.6,
		"两种视口下均以整数倍放大原生像素宝箱")
	check(reveal._light.get_shader_parameter("strength") == 0.0, "闭合宝箱没有箱内发光")
	if record: check_pixel_art(reveal.OPENING.get_image().get_region(Rect2i(reveal._art.region)), "开箱图集")
	var filming := record and not capture_dir.is_empty()
	if filming:
		clip_frame = 0
		process_frame.connect(record_frame)
		await frames(30)
	if record: capture("closed")
	var point: Vector2 = reveal.chest_button.get_global_rect().get_center()
	mouse(point, true)
	move_mouse(Vector2(8, 8))
	mouse(Vector2(8, 8), false)
	await frames(4)
	check(not reveal.chest_button.disabled and not reveal.book.visible, "从箱子拖出后松开不会开箱")
	move_mouse(point)
	mouse(point, true)
	await frames(5)
	check(not reveal.chest_button.disabled and not reveal.book.visible, "按住宝箱时不会提前打开")
	mouse(point, false)
	await frames(3)
	if not DisplayServer.accessibility_should_reduce_animation():
		await frames(125)
		check(reveal.chest_button.disabled and reveal._art.region.position != Vector2.ZERO and not reveal.book.visible, "先显示原版开盖动画的中间帧")
		check(reveal._light.get_shader_parameter("strength") > 0.8, "箱盖掀开后内光增强")
		if record: capture("opening")
		if record: verify_glow(reveal)
	for i in 240:
		if reveal.book.visible: break
		await process_frame
	await frames(4)
	if not check(reveal.book.visible and reveal.entries.get_child_count() == expected.size(), "奖励书页仅列出这只箱子的实际内容"): return
	check(not sheet.visible, "阅读书页期间结算继续等待")
	var button_rect: Rect2 = reveal.settle_button.get_global_rect()
	var page_rect: Rect2 = reveal.book.get_global_rect()
	check(reveal.settle_button.text == "进入结算" and page_rect.encloses(button_rect)
		and button_rect.position.x > page_rect.get_center().x and button_rect.position.y > page_rect.get_center().y,
		"书页右下角显示进入结算")
	if record: capture("book")
	if filming: await frames(40)
	for id: String in expected:
		var row: Control = reveal.entries.get_node_or_null(id)
		if not check(row != null, "书页列出 " + id): continue
		var count := "%d g" % expected[id] if id == "crystal" else "×%d" % expected[id]
		move_mouse(row.get_global_rect().get_center())
		await frames(16)
		var tip = reveal.tooltip
		check(tip.is_visible_in_tree() and tip.modulate.a > 0.8 and tip.heading.get_parsed_text() == Item.Rewards.title(id)
			and tip.body.text == Item.details(id).desc and reveal.quantity.text.contains(count), "真实悬停显示名称、用途与本箱数量 " + id)
		check(Rect2(Vector2.ZERO, stage.size).encloses(tip.get_global_rect()), "悬停浮框在视口内")
		if id == "coin":
			check(tip.body.get_line_count() * tip.body.get_line_height() <= tip.body.size.y + 2 and
				tip.body.get_rect().end.y <= reveal.quantity.position.y, "长用途说明完整排在数量上方")
			if not record and stage.size.x == 640: capture("compact")
		if record and id == "rune_sharp":
			capture("hover")
			if filming: await frames(50)
	move_mouse(Vector2(10, 10))
	await frames(22)
	check(not reveal.tooltip.showing and reveal.tooltip.modulate.a < 0.02, "离开奖励后浮框收起")
	await click(reveal.settle_button.get_global_rect().get_center())

func verify_glow(reveal: Control) -> void:
	var strength: float = reveal._light.get_shader_parameter("strength")
	var lit := pixels()
	reveal._light.set_shader_parameter("strength", 0.0)
	var off := pixels()
	reveal._light.set_shader_parameter("strength", strength)
	var mask: Image = reveal.INTERIOR.get_image()
	var sprite: Image = reveal.OPENING.get_image()
	var region := Rect2i(reveal._art.region)
	var rect: Rect2 = reveal.chest_button.get_global_rect()
	var zoom := rect.size / Vector2(region.size)
	var lit_pixels := 0
	var opaque_quiet := 0
	for y in range(2, region.size.y - 2):
		for x in range(2, region.size.x - 2):
			var sample := Vector2i(x, y)
			var texel := region.position + sample
			var at := Vector2i(rect.position + (Vector2(sample) + Vector2.ONE * 0.5) * zoom)
			var before := off.get_pixelv(at)
			var after := lit.get_pixelv(at)
			if mask.get_pixelv(texel).r > 0.55:
				if after.get_luminance() - before.get_luminance() > 0.15: lit_pixels += 1
			elif mask.get_pixelv(texel + Vector2i.LEFT).r == 0 and mask.get_pixelv(texel + Vector2i.RIGHT).r == 0 \
					and mask.get_pixelv(texel + Vector2i.UP).r == 0 and mask.get_pixelv(texel + Vector2i.DOWN).r == 0 \
					and mask.get_pixelv(texel).r == 0 and sprite.get_pixelv(texel).a > 0.9:
				if before == after: opaque_quiet += 1
	check(lit_pixels > 180 and opaque_quiet > 800, "实际 Shader 提亮箱内并保留箱盖、金锁与箱体外观")

func camp_result(level: Resource, defeat: bool) -> void:
	var camp = Camp.instantiate()
	camp.expedition_level = level
	stage.add_child(camp)
	var coins: int = camp.upgrade_coins
	var wallet: int = camp.dust_balance_g
	var crests: int = camp.owned_crests.size()
	var runes: int = camp.forge_state.rune_inventory.size()
	check(camp.attempt_depart() == OK, "营地出征")
	var ui = camp.active_subscene.get_node("AttackInteraction")
	await frames(4)
	await deploy(ui)
	var loot: Dictionary = level.treasure_chests[CHEST]
	await walk(ui, CHEST)
	check(ui.collected_chest.is_empty() and ui.host.view.get_child(0).chest_views.has(CHEST), "走到宝箱仍等待回合结束")
	await key(KEY_Z)
	check(ui.collected_chest.is_empty() and ui.host.view.get_child(0).state.chests.get(CHEST) == loot, "Z 只撤回移动，宝箱一直保留")
	await ui.goblin_phase.end_turn()
	check(ui.collected_chest == loot and Board.from_world(ui.actor.position) == START, "营地出征首轮结束自动收箱，不要求靠近")
	await walk(ui, CHEST)
	await key(KEY_Z)
	check(ui.collected_chest == loot and not ui.has_unclaimed_chest() and ui.host.view.get_child(0).chest_views[CHEST].is_visible_in_tree(),
		"下一回合撤回移动后，宝箱留在图上，领取记录保留")
	if defeat:
		ui.combat.resolve("weapon_bow", COLLECTOR + Vector2i.UP, COLLECTOR, 1)
	else:
		await ui.goblin_phase.end_turn()
	await ui.host.transfer_fx.wait_until_settled()
	await frames(3)
	var receipt: Dictionary = camp._battle_receipt.duplicate(true)
	check(receipt.chest == loot, "账单保留本关宝箱的完整内容")
	if defeat: stage.size = Vector2i(640, 360)
	await frames(4)
	await inspect_box(ui, loot, not defeat)
	var sheet = ui.turn_hud.result_panel
	if not check(sheet.visible and ui.turn_hud.chest_reveal == null, "单次确认后正式结算"): return
	if not defeat and process_frame.is_connected(record_frame):
		for frame in 420:
			if not sheet.running: break
			await process_frame
		check(not sheet.running and sheet._return_button.visible, "逐项结算播完后显示回营按钮")
		await frames(32)
		process_frame.disconnect(record_frame)
	sheet.finish_tally()
	await frames(4)
	var chest_row = sheet.get_node("%Rewards").get_children().back()
	check(chest_row.heading.get_parsed_text() == "宝箱奖励" and chest_row.items.size() == loot.size(),
		"结算窗中独立列出宝箱奖励")
	for entry: HBoxContainer in chest_row.items:
		var id := String(entry.name)
		check(entry.get_child(0).is_visible_in_tree() and entry.get_child(1).get_parsed_text() == Item.quantity_text(id, loot.get(id, 0)),
			"正式结算的图标与数量对应 " + id)
	if not defeat: capture("settlement")
	check(camp.upgrade_coins == coins and camp.forge_state.rune_inventory.size() == runes and camp.owned_crests.size() == crests,
		"拾取、开箱与结算预览均不先改库存")
	var expected := loot.duplicate()
	if not defeat: expected.coin += 1
	check(receipt.rewards == expected and receipt.mission_rewards == ({} if defeat else {"coin": 1})
		and receipt.coins == expected.coin, "箱内硬币、水晶、纹章和符文与额外任务分别结算")
	await click(sheet._return_button.get_global_rect().get_center())
	check(camp.active_subscene == null and camp.upgrade_coins == coins + receipt.coins and camp.dust_balance_g == wallet + Economy.net_crystals(receipt),
		"回营按同一账单一次性发放水晶及硬币")
	var crest_prefix := "crest_veteran_" if defeat else "crest_sky_"
	check(camp.owned_crests.size() == crests + 1 and
		camp.owned_crests.any(func(id): return id.begins_with(crest_prefix)) and
		camp.forge_state.rune_inventory.size() == runes + receipt.runes.size(), "回营有正确纹章类型和符文实例数")
	camp.free()
	stage.size = Vector2i(1280, 720)

func run() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	process_frame.connect(func(): RenderingServer.force_draw(false))
	if not capture_dir.is_empty(): DirAccess.make_dir_recursive_absolute(capture_dir)
	stage.size = Vector2i(1280, 720)
	stage.gui_embed_subwindows = true
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	var level := await editor_roundtrip()
	if level != null and failures == 0:
		await camp_result(level, false)
		var second_level = level.duplicate(true)
		second_level.treasure_chests[CHEST].erase("crest_sky")
		second_level.treasure_chests[CHEST]["crest_veteran"] = 1
		await camp_result(second_level, true)
	stage.queue_free()
	await frames(12)
	print("Treasure chest failures=", failures)
	quit(1 if failures else 0)
