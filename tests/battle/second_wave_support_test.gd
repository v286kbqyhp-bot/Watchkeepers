extends SceneTree
## 真实试玩输入：第二波完全出土、左右对白、手动部署、仅援军传送、第二回合恢复。
const Editor := preload("res://level_editor/level_editor.tscn")
const Second := preload("res://levels/first_island/02.tres")
const Board := preload("res://battle/board/board_state.gd")
const Dialogue := preload("res://battle/presentation/support_dialogue.gd")
const Camp := preload("res://camp/camp_scene.tscn")
var stage := SubViewport.new()
var ui: Control
var failures := 0
var capture_dir := OS.get_environment("SUPPORT_CAPTURE_DIR")
var film_dir := OS.get_environment("SUPPORT_FILM_DIR")
var film_frame := -1

func _initialize() -> void: run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func frames(count := 4) -> void:
	for i in count: await process_frame

func until(condition: Callable, message: String, max_frames := 1500) -> bool:
	for frame in max_frames:
		if condition.call(): return true
		await process_frame
	check(false, message)
	return false

func click(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	stage.push_input(motion, true)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		stage.push_input(event, true)
		if pressed: await frames(5)
	await frames(1)

func click_cell(cell: Vector2i) -> void:
	await click(ui._screen_point(Board.to_world(cell)))

func check_waiting_for_transfer(expected_round: int, step: String) -> void:
	var phase = ui.goblin_phase
	var positions := {}
	for enemy: Node2D in phase._goblins():
		positions[enemy] = enemy.position
	await frames(300)
	check(ui.is_deploying() and phase.round_index == expected_round and not phase.can_end_turn() and phase.intentions.is_empty(), step + "：等待传送期间不推进回合或生成攻击预告")
	var enemies: Array = phase._goblins()
	check(enemies.size() == positions.size() and enemies.all(func(enemy): return positions.get(enemy) == enemy.position), step + "：地精保持原位")

func picture(filename: String) -> void:
	if capture_dir.is_empty(): return
	RenderingServer.force_draw(false)
	var pixels := stage.get_texture().get_image()
	check(pixels.save_png(capture_dir.path_join(filename + ".png")) == OK, "保存实机画面 " + filename)

func record_frame() -> void:
	if film_frame < 0: return
	if film_frame % 4 == 0:
		var pixels := stage.get_texture().get_image()
		pixels.resize(640, 360, Image.INTERPOLATE_LANCZOS)
		pixels.save_png(film_dir.path_join("%04d.png" % (film_frame / 4)))
	film_frame += 1

func verify_reference_layout(dialogue: Dialogue) -> void:
	var screen := dialogue.veil.size
	var box := dialogue.box
	var body := box.get_global_rect()
	check(body.position.x == 0 and body.end.is_equal_approx(screen) and body.position.y > screen.y * 0.72, "宽对白栏贴在底边，中间的战场可见")
	check(dialogue.elf.visible and dialogue.druid.visible, "两人从第一句到第二句都在画面里")
	var left := dialogue.elf.get_global_rect()
	var right := dialogue.druid.get_global_rect()
	check(left.end.y == screen.y and right.end.y == screen.y and left.size.y == right.size.y, "两张腰部裁图在同一底线等高显示")
	check(left.position.y >= screen.y * 0.37 and left.position.y < screen.y * 0.54, "半身像位于画面下半部")
	var left_eye := left.position.x + 0.51 * left.size.x
	var right_eye := right.position.x + 0.43 * right.size.x
	check(absf(left_eye + right_eye - screen.x) < 2 and left_eye < screen.x * 0.22, "双眼分居左右并以画面中轴对称")
	var margin := roundi(screen.x * 0.075)
	var tag := box.nameplate.get_global_rect()
	check(absf((screen.x - tag.end.x if dialogue.druid_speaking else tag.position.x) - margin) <= 1, "姓名框贴发言侧的边距")
	check(box.nameplate.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT and box.line.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT and box.line.get_global_rect().position.x == margin, "姓名和正文各自在框内左对齐，两句正文起点相同")
	var font := box.line.get_theme_font("normal_font")
	check(font is SystemFont and box.line.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR and box.scale == Vector2.ONE, "中文黑体直接按显示字号绘制")
	check(box.line.get_theme_font_size("normal_font_size") >= 16 and font.has_char("躲".unicode_at(0)) and font.has_char("凯".unicode_at(0)), "对白字号可读且实际字体有需要的汉字")

func verify_portrait_pixels(pixels: Image, portrait: TextureRect, active: bool) -> void:
	var texture := portrait.texture.get_image()
	var rect := portrait.get_global_rect()
	var checked := 0
	var matching := 0
	# 从头发和衣饰的实色像素取样，避开透明边和对白栏。
	for y in range(3, roundi(texture.get_height() * 0.52), 3):
		for x in range(3, texture.get_width() - 3, 3):
			var source := texture.get_pixel(x, y)
			if source.a < 0.99 or source.r - source.b < 0.14: continue
			var at := Vector2i(rect.position + (Vector2(x, y) + Vector2(0.5, 0.5)) * rect.size / Vector2(texture.get_size()))
			if not Rect2i(Vector2i.ZERO, pixels.get_size()).has_point(at): continue
			var actual := pixels.get_pixelv(at)
			checked += 1
			if active:
				if actual.r - actual.b > 0.09: matching += 1
			elif actual.v - minf(actual.r, minf(actual.g, actual.b)) < 0.03 and actual.get_luminance() < source.get_luminance() * 0.65:
				matching += 1
	check(checked > 30 and matching > checked * 0.90, "实机像素验证说话者保留原色、听者压灰 " + portrait.name)

func first_glyph_ink(dialogue: Dialogue) -> Vector2:
	RenderingServer.force_draw(false)
	var pixels := stage.get_texture().get_image()
	var label := dialogue.box.line
	var area := Rect2i(label.get_global_rect())
	var font := label.get_theme_font("normal_font")
	area.size.x = ceili(font.get_string_size(label.words.substr(0, 1), HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("normal_font_size")).x)
	var weight := 0.0
	var height_sum := 0.0
	var brightest := 0.0
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var light := pixels.get_pixel(x, y).get_luminance()
			if light <= 0.25: continue
			weight += light
			height_sum += y * light
			brightest = maxf(brightest, light)
	return Vector2(height_sum / maxf(weight, 0.01), brightest)

func check_letter_rise(early: Vector2, settled: Vector2) -> void:
	if DisplayServer.get_name() == "headless" or DisplayServer.accessibility_should_reduce_animation(): return
	check(early.x > settled.x + 2 and early.x < settled.x + 18, "新字的实际笔画先低后高")
	check(early.y > 0.26 and early.y < settled.y - 0.07, "新字在上升时渐显")

func verify_reading_frame(dialogue: Dialogue, shot: String) -> void:
	verify_reference_layout(dialogue)
	if DisplayServer.get_name() == "headless": return
	RenderingServer.force_draw(false)
	var pixels := stage.get_texture().get_image()
	verify_portrait_pixels(pixels, dialogue.elf, not dialogue.druid_speaking)
	verify_portrait_pixels(pixels, dialogue.druid, dialogue.druid_speaking)
	var box := dialogue.box
	for label: RichTextLabel in [box.nameplate, box.line]:
		var area := Rect2i(label.get_global_rect())
		var left := 0
		var right := 0
		for y in range(area.position.y, area.end.y):
			for x in range(area.position.x, area.end.x):
				if pixels.get_pixel(x, y).get_luminance() < 0.72: continue
				if x < pixels.get_width() / 2: left += 1
				else: right += 1
		var name_on_right := label == box.nameplate and dialogue.druid_speaking
		check((right > 8 and left == 0) if name_on_right else (left > 8 and right == 0), "只有布兰的姓名落在右侧，正文像素始终靠左")
	picture(shot)

func verify_backdrop(dialogue: Dialogue) -> void:
	if DisplayServer.get_name() == "headless": return
	dialogue.figures.hide()
	dialogue.box.hide()
	RenderingServer.force_draw(false)
	var covered := stage.get_texture().get_image()
	dialogue.veil.hide()
	RenderingServer.force_draw(false)
	var uncovered := stage.get_texture().get_image()
	dialogue.veil.show()
	dialogue.figures.show()
	dialogue.box.show()
	for control: Control in [ui.turn_hud.settings_button, ui.turn_hud.order_panel, ui.end_turn_button]:
		var rect := Rect2i(control.get_global_rect())
		var bright := 0
		var gray := 0
		for y in range(rect.position.y, rect.end.y):
			for x in range(rect.position.x, rect.end.x):
				var before := uncovered.get_pixel(x, y).get_luminance()
				if before < 0.45: continue
				bright += 1
				var after := covered.get_pixel(x, y)
				if after.get_luminance() < before - 0.08 and after.v - minf(after.r, minf(after.g, after.b)) < 0.02: gray += 1
		check(bright > 8 and gray >= bright * 0.96, "灰色蒙版覆盖底层控件 " + control.name)

func official_editor() -> void:
	var editor := Editor.instantiate()
	stage.add_child(editor)
	check(editor.load_level_file(Second.resource_path), "从原工程编辑器打开第二关")
	var draft: Resource = editor.capture_level()
	await frames()
	await click(editor.playtest_button.get_global_rect().get_center())
	if not await until(func(): return is_instance_valid(editor.playtest_scene), "试运行按钮可用"): return
	if not await until(func(): return not stage.is_input_disabled(), "试玩转场结束后恢复战场输入"): return
	ui = editor.playtest_scene.get_node("AttackInteraction")
	var phase = ui.goblin_phase
	var deploy = ui.deployment
	phase.rng.seed = 5032
	check(deploy.units.size() == 1 and deploy.units[0].character_id == "eirvanna" and deploy.reserves.size() == 2, "开局只有艾琳，两个援军不占格")
	var white: Node2D = deploy.units[0]
	var elf: Node2D = deploy.reserves.elf.unit
	var druid: Node2D = deploy.reserves.druid.unit
	check(deploy.reserves.elf.data.name == "凯尔" and deploy.reserves.druid.data.name == "布兰", "试玩直接使用与营地相同的正式姓名")
	check(not ui.roster.records.has(elf) and not ui.roster.records.has(druid), "预备队不会成为敌方目标")
	var settings_button: Button = ui.turn_hud.settings_button
	check(settings_button.is_visible_in_tree() and settings_button.accessibility_name == "设置", "左上角显示共用的设置入口")
	await click(settings_button.get_global_rect().get_center())
	check(ui.turn_hud.settings_overlay.visible, "点击左上角打开设置")
	await click(ui.turn_hud.display_options.close_button.get_global_rect().get_center())
	check(not ui.turn_hud.settings_overlay.visible, "关闭设置后返回部署")
	await click(ui.end_turn_button.get_global_rect().get_center())
	await check_waiting_for_transfer(0, "艾琳尚未落位")
	await click_cell(Vector2i(3,2))
	check(deploy.ready_to_finish() and not ui.end_turn_button.disabled, "艾琳落位后可以确认传送")
	await check_waiting_for_transfer(0, "艾琳已落位，未点传送")
	await click(ui.end_turn_button.get_global_rect().get_center())
	if not await until(func(): return phase.phase == "telegraph" and not phase.advancing, "首回合正常开放"): return
	var enemies: int = phase._goblins().size()
	var sites: Array = phase.reinforcements.pending.keys()
	check(not sites.is_empty(), "第一回合显示作者配置的第二波裂缝")
	await click(ui.end_turn_button.get_global_rect().get_center())
	if not film_dir.is_empty():
		if not await until(func(): return phase._goblins().any(func(unit): return unit.anim_state == "emerging"), "录制第二波出土"): return
		film_frame = 0
	if not await until(func(): return ui.has_node("SupportDialogue"), "第二波后出现援军对白"): return
	var dialogue: Dialogue = ui.get_node("SupportDialogue")
	if Engine.get_write_movie_path() != "":
		print("MOVIE dialogue at ", Engine.get_process_frames())
	check(phase.round_index == 1 and phase.busy and not deploy.active, "对白之前敌方结算已发生，玩家暂不能提前放援军")
	check(phase._goblins().size() > enemies and phase._goblins().all(func(unit): return unit.anim_state != "emerging"), "真实地精全部钻出后才出现对白")
	var voices: Array = []
	dialogue.speech.syllable_played.connect(func(voice: int, _kind: String, sample: String):
		voices.append([dialogue.box.line.visible_characters, dialogue.speech.banks[voice].speaker, sample]))
	check(not dialogue.druid_speaking and dialogue.box.nameplate.words == "凯尔" and dialogue.box.line.words == "躲在我身后", "左边凯尔先说")
	var early := Vector2.ZERO
	for n in range(1, 6):
		if not await until(func(): return dialogue.box.line.visible_characters == n, "凯尔逐个显示第 %d 字" % n): return
		if n == 1 and DisplayServer.get_name() != "headless":
			await until(func(): return dialogue.elapsed >= dialogue.interval + 0.07, "捕捉凯尔第一个字的上浮")
			early = first_glyph_ink(dialogue)
	await until(func(): return dialogue.elapsed >= 5 * dialogue.interval + 0.28, "五个字全部落定")
	if DisplayServer.get_name() != "headless": check_letter_rise(early, first_glyph_ink(dialogue))
	verify_reading_frame(dialogue, "dialogue")
	verify_backdrop(dialogue)
	if not await until(func(): return dialogue.druid_speaking, "换到右边布兰说话"): return
	check(dialogue.box.nameplate.words == "布兰" and dialogue.box.line.words == "...", "右侧显示布兰自己的名字和三个点")
	for n in range(1, 4):
		if not await until(func(): return dialogue.box.line.visible_characters == n, "布兰逐个显示第 %d 个点" % n): return
		if n == 1 and DisplayServer.get_name() != "headless":
			await until(func(): return dialogue.elapsed >= dialogue.interval + 0.07, "捕捉布兰第一个点的上浮")
			early = first_glyph_ink(dialogue)
	await until(func(): return dialogue.elapsed >= 3 * dialogue.interval + 0.28, "三个点都落定")
	if DisplayServer.get_name() != "headless": check_letter_rise(early, first_glyph_ink(dialogue))
	verify_reading_frame(dialogue, "druid")
	var expected := [["elf", 5], ["druid", 3]]
	var sound := 0
	for part: Array in expected:
		for n in range(1, part[1] + 1):
			if voices.size() > sound:
				check(voices[sound][0] == n and voices[sound][1] == part[0] and part[0] in voices[sound][2], "出现一个字时只响该人物的一个音节")
			sound += 1
	check(voices.size() == sound and dialogue.speech.player.bus == &"SFX", "五个字和三个点分别匹配八个配音，受音效音量控制")
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	stage.push_input(escape, true)
	check(ui.turn_hud.settings_overlay.visible, "对白期间 Esc 打开设置")
	picture("dialogue-settings")
	escape.pressed = false
	stage.push_input(escape, true)
	escape.pressed = true
	stage.push_input(escape, true)
	check(not ui.turn_hud.settings_overlay.visible, "关闭设置后回到对白")
	if not await until(func(): return dialogue.elapsed > 2.4, "留足时间读布兰的回应"): return
	await click(settings_button.get_global_rect().get_center())
	check(not ui.turn_hud.settings_overlay.visible, "点击对白区域不会穿透按下设置按钮")
	if not await until(func(): return deploy.support_deployment and not phase.advancing, "自动进入玩家部署"): return
	check(voices.size() == 8, "收起对白后停止播放音节")
	if Engine.get_write_movie_path() != "":
		print("MOVIE deployment at ", Engine.get_process_frames())
	await frames(100)
	check(phase.round_index == 1 and deploy.active and not elf.visible and not druid.visible and ui.end_turn_button.disabled, "等待玩家，自行选格以前不推进回合")
	check(deploy.units == [elf, druid] and not deploy.legal(Board.from_world(white.position), elf), "仅选择两位援军，不能挤走艾琳")
	picture("deployment")
	var elf_cell := Vector2i(2,3)
	await click_cell(elf_cell)
	check(elf.visible and not druid.visible and ui.end_turn_button.disabled, "第一位放下后等待第二位")
	await click(ui.end_turn_button.get_global_rect().get_center())
	await check_waiting_for_transfer(1, "只放下凯尔")
	await click(ui.redeploy_button.get_global_rect().get_center())
	check(not elf.visible and not druid.visible and white.visible, "重新部署只收回两位援军")
	await click_cell(elf_cell)
	var choices: Array = ui.host.view.get_child(0).deployment.valid_cells
	var empty := choices.filter(func(cell: Vector2i): return ui.roster.unit_at(cell) == null)
	if empty.is_empty():
		check(false, "当前阵型有布兰的独立部署格")
		return
	var druid_cell: Vector2i = empty.back()
	await click_cell(druid_cell)
	check(deploy.ready_to_finish() and not ui.end_turn_button.disabled, "两位落定后才能传送")
	await check_waiting_for_transfer(1, "两名援军已落位，未点传送")
	await click(ui.end_turn_button.get_global_rect().get_center())
	var fx = ui.host.transfer_fx
	if not DisplayServer.accessibility_should_reduce_animation():
		check(fx.is_playing(elf) and fx.is_playing(druid) and not fx.is_playing(white) and ui.host.intact_collectors().all(func(c): return not fx.is_playing(c)), "光束只传送两位新援军")
	if not await until(func(): return phase.round_index == 2 and phase.phase == "telegraph" and not phase.advancing, "第二回合开放操作"): return
	check(ui.roster.unit_at(elf_cell) == elf and ui.roster.unit_at(druid_cell) == druid and not ui.combat.has_acted_this_round(elf) and not ui.combat.has_acted_this_round(druid), "玩家的两处落点和当回合行动生效")
	picture("round-two")
	film_frame = -1
	await click(ui.end_turn_button.get_global_rect().get_center())
	if not await until(func(): return not phase.advancing and (phase.round_index == 3 or phase.is_finished()), "第三波正常进行", 2400): return
	check(deploy.reserves.is_empty() and not deploy.active and not ui.has_node("SupportDialogue"), "后续波不会重复发援军")
	editor.stop_playtest()
	if not await until(func(): return not stage.is_input_disabled(), "返回编辑后恢复输入"): return
	check(editor.capture_level().cells == draft.cells and editor.capture_level().reinforcement_waves == draft.reinforcement_waves, "试玩不改地形或波次")
	editor.free()
	await frames()

func camp_and_blocked_wave() -> void:
	var camp := Camp.instantiate()
	var level: Resource = Second.duplicate(true)
	level.turn_limit = 4
	# 保持正常出征、装备和堵洞逻辑，隔离与堵洞无关的随机攻击。
	level.cells.erase(Vector2i(7, 7)) # 固定哨兵在测试副本上需要一块空地。
	level.reinforcement_waves.clear()
	level.units.assign([{"template":"goblin_raider", "cell":Vector2i(7,7), "movement_power":0, "attack_power":0}])
	level.reinforcement_waves[2] = [{"template":"goblin_raider", "cell":Vector2i(3,2)}]
	level.reinforcement_waves[3] = []
	camp.expedition_level = level
	stage.add_child(camp)
	check(camp.recruited_party() == ["ranger_1"], "第二关出发前营地只有艾琳")
	camp.crest_progress["crest_sky_1"] = {"experience":9, "upgrades":[]}
	check(camp.attempt_depart() == OK, "正式营地可进入第二关")
	ui = camp.active_subscene.get_node("AttackInteraction")
	var deploy = ui.deployment
	var phase = ui.goblin_phase
	check(deploy.reserves.elf.data.name == "凯尔" and deploy.reserves.druid.data.name == "布兰", "正式出征也使用同一对角色姓名")
	check(deploy.reserves.elf.data.starting_crest_experience == 9, "中途进场保留出征快照中的经验")
	deploy.place(Vector2i(3,2))
	await deploy.finish()
	await phase.end_turn()
	check(phase.round_index == 2 and phase.reinforcements.pending.has(Vector2i(3,2)) and not deploy.support_due and not deploy.active, "第二波被堵时未出土，保持正常回合")
	var white: Node2D = deploy.units[0]
	await click_cell(Board.from_world(white.position))
	await click_cell(Vector2i(2,3))
	if not await until(func(): return white.anim_state != "walk" and Board.from_world(white.position) == Vector2i(2,3), "艾琳离开堵住的裂缝"): return
	await phase.end_turn()
	check(deploy.support_deployment and phase.round_index == 2, "原第二波延期钻出时触发一次")
	check(ui.roster.records[deploy.units[0]].starting_crest_experience == 9 and ui.roster.records[deploy.units[0]].weapon == "weapon_sword"
		and ui.roster.records[deploy.units[1]].weapon == "weapon_bow", "第二波入场沿用纹章经验，凯尔持长剑、布兰持长弓")
	camp.queue_free()
	await frames()

func run() -> void:
	if not capture_dir.is_empty(): DirAccess.make_dir_recursive_absolute(capture_dir)
	if not film_dir.is_empty():
		DirAccess.make_dir_recursive_absolute(film_dir)
		RenderingServer.frame_post_draw.connect(record_frame)
	stage.size = Vector2i(1280,720)
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	if Engine.get_write_movie_path() != "":
		var monitor := TextureRect.new()
		monitor.texture = stage.get_texture()
		monitor.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		monitor.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(monitor)
		monitor.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.notify_mouse_entered()
	if OS.get_environment("SUPPORT_CAMP_ONLY") != "1":
		await official_editor()
	if failures == 0: await camp_and_blocked_wave()
	film_frame = -1
	var old_level: Resource = Second.duplicate(true)
	old_level.player_party[1].name = "守望者·精灵"
	old_level.player_party[2].name = "德鲁伊"
	var party: Array = old_level.party_configuration()
	check(party[1].name == "凯尔" and party[2].name == "布兰", "旧关卡的种族标签还原为正式人名")
	old_level.player_party[1].name = "游侠伊芙"
	check(old_level.party_configuration()[1].name == "游侠伊芙", "作者给副本设置的个人名字可继续使用")
	var dialogue := Dialogue.new()
	stage.add_child(dialogue)
	dialogue.set_process(false)
	dialogue.box.set_time(2.0)
	for resolution: Vector2i in [Vector2i(640, 360), Vector2i(800, 600), Vector2i(2700, 1519)]:
		stage.size = resolution
		await frames()
		verify_reference_layout(dialogue)
		picture("dialogue-%dx%d" % [resolution.x, resolution.y])
	dialogue.free()
	for on_right: bool in [false, true]:
		var solo := Dialogue.new()
		solo.show_elf = not on_right
		solo.show_druid = on_right
		solo.elf_name = "左侧自定义姓名"
		solo.druid_name = "右侧自定义姓名"
		stage.add_child(solo)
		check(solo.druid_speaking == on_right and solo.elf.visible != on_right and solo.druid.visible == on_right, "单人援军只出现自己的半身像")
		check(solo.box.nameplate.words == (solo.druid_name if on_right else solo.elf_name), "单人援军使用作者配置的姓名")
		solo._advance()
		check(solo.box.line.visible_characters == solo.box.line.words.length(), "首次点按只补全当前一句")
		await solo.finished
		await process_frame
	stage.free()
	await frames()
	print("Second wave support failures=", failures)
	quit(1 if failures else 0)
