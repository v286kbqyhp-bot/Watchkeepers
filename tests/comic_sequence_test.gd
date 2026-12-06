extends SceneTree
## Actual input, phrase timing, recorded audio and new-game → first-mission checks.
const Game := preload("res://title/title_screen.gd")
const Sequence := preload("res://title/comic_sequence.gd")
const Save := preload("res://title/camp_checkpoint.gd")
var game: Game
var sequence: Sequence
var failures := 0
var checks := 0
var spoken: Array = []
var samples: Array = []
var typography: Array = []
var scratch := OS.get_temp_dir().path_join("watchkeepers-comic-%d" % OS.get_process_id())
var out := OS.get_environment("COMIC_CAPTURE_DIR")

func _initialize() -> void:
	if out.is_empty(): out = "res://../docs/reviews/comic-sequence"
	Engine.max_fps = 60
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(label)

func frames(count := 3) -> void:
	for i in count: await process_frame

func click() -> void:
	var at := game.title_menu.poster.board.to_global(Vector2(480, 270))
	var motion := InputEventMouseMotion.new()
	motion.position=at;motion.global_position=at
	root.push_input(motion,true)
	await frames(2)
	for down in [true, false]:
		var input := InputEventMouseButton.new()
		input.button_index = MOUSE_BUTTON_LEFT;input.position = at;input.global_position = at;input.pressed = down
		root.push_input(input, true)
		await frames(5)

func wait_state(target: int, seconds := 12.0) -> void:
	var deadline := Time.get_ticks_msec() + int(seconds * 1000)
	while sequence.state != target and Time.get_ticks_msec() < deadline: await process_frame
	check(sequence.state == target, "Reached reading state %s, actual %s" % [target, sequence.state])

func shot(name_: String) -> void:
	if is_instance_valid(sequence) and is_instance_valid(sequence.panel_root):
		for child in sequence.panel_root.get_children():
			if child is Label and child.has_meta("reading_bounds"):
				var bounds: Rect2 = child.get_meta("screen_bounds", child.get_meta("reading_bounds"))
				var physical_scale: Vector2 = child.get_global_transform_with_canvas().get_scale() * root.get_stretch_transform().get_scale()
				check(physical_scale.is_equal_approx(Vector2.ONE), "Text renders at native screen pixels without fractional resampling")
				check(child.get_minimum_size().y <= bounds.size.y, "Enlarged text fits its original bubble: " + child.text)
				typography.append({"page":sequence.page_index,"panel":sequence.panel_index,"size":child.get_theme_font_size("font_size"),"text":child.text})
	await process_frame
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path(out.path_join(name_ + ".png")))

func count_letters(text: String) -> int:
	var count := 0
	for c in text:
		if not c.strip_edges().is_empty() and not c in Sequence.PUNCTUATION: count += 1
	return count

func run() -> void:
	DirAccess.make_dir_recursive_absolute(scratch)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280, 720)
	game = load("res://title/title_screen.tscn").instantiate()
	game.checkpoint_path = scratch.path_join("camp.save")
	game.preferences_path = scratch.path_join("display.cfg")
	root.add_child(game)
	await frames(5)
	sequence = game.title_menu.poster.sequence
	sequence.syllable_spoken.connect(func(speaker: String, kind: String, voice: int): spoken.append([speaker, kind, voice, Time.get_ticks_msec()]))
	sequence.speech.syllable_played.connect(func(voice: int, kind: String, resource: String): samples.append([voice, kind, resource]))
	game._new_game()
	if "--review" in OS.get_cmdline_user_args():
		print("Interactive comic review uses isolated checkpoint: ",scratch)
		return
	var deadline := Time.get_ticks_msec() + 8000
	while sequence.state == Sequence.State.CLOSED and Time.get_ticks_msec() < deadline: await process_frame
	check(sequence.state != Sequence.State.CLOSED, "Cover transition opens the real comic player")
	check(not game.camp_world.visible and not game.ui_stage.visible, "Camp stays hidden during the prologue")
	check(sequence.pages.size() == 2, "Both approved pages are present")
	for page: Dictionary in sequence.pages:
		var values: Array = page.voices.values()
		var seen := {}
		for value in values: seen[value] = true
		check(seen.size() == values.size(), "Every speaker within a page has a distinct voice")
	check(sequence.pages[0].voices.baron == 0 and sequence.pages[0].voices.king == 1 and sequence.pages[1].voices.hiel == 2, "Approved king, baron and third voices are reused")
	var recorder := AudioEffectRecord.new()
	AudioServer.add_bus_effect(0, recorder)
	var record_slot := AudioServer.get_bus_effect_count(0) - 1
	recorder.set_recording_active(true)
	await wait_state(Sequence.State.TYPING)
	await create_timer(0.6).timeout
	check(sequence.lines[0].visible_characters > 0 and sequence.lines[0].visible_characters < sequence.lines[0].text.length(), "Actual dialogue appears progressively")
	check(sequence.sound_count > 0 and sequence.sound_count <= count_letters(sequence.lines[0].text.left(sequence.lines[0].visible_characters)), "Speech sounds are sparse; no caption or punctuation sounds")
	await shot("01-typing")
	# Complete the first sentence at normal speed to record the real approved sound.
	await wait_state(Sequence.State.READY)
	var intervals := {}
	for i in range(1, spoken.size()):
		intervals[int((spoken[i][3]-spoken[i-1][3])/10)] = true
	check(intervals.size() >= 3, "Speech timing varies by syllable and sentence, rather than a fixed beat")
	sequence.character_interval = 0.015
	var visited := [[0, 0]]
	for step in range(1, 9):
		await create_timer(0.3).timeout
		var before := sequence.sound_count
		await click()
		visited.append([sequence.page_index, sequence.panel_index])
		check(sequence.state in [Sequence.State.ENTERING, Sequence.State.TYPING, Sequence.State.ENDING], "Click opens the next panel")
		check(sequence.page_root.get_child_count() == sequence.panel_index + 1, "Earlier panels remain until the original page changes")
		if sequence.page_index == 1 and sequence.panel_index == 1:
			var static_names: Array[String] = []
			for node in sequence.panel_root.get_children():
				if node.has_meta("authored_name"): static_names.append(str(node.get_meta("authored_name")))
			check("最上层文字／②姓名" in static_names and "最上层文字／②身份" in static_names, "Hiel name and introduction are immediate static layers")
		if step == 8:
			await wait_state(Sequence.State.ENDING)
			check(sequence.lines.is_empty() and sequence.sound_count == before, "Departure caption is immediate and silent")
			await shot("09-departure")
			break
		await wait_state(Sequence.State.READY)
		var expected := 0
		for label in sequence.lines: expected += count_letters(label.text)
		check(sequence.sound_count - before > 0 and sequence.sound_count - before <= expected + 2, "Phrase playback, panel %d" % step)
		await shot("%02d-panel" % (step + 1))
		if step == 4:
			for extent in [Vector2i(800,600),Vector2i(640,360),Vector2i(1280,720)]:
				root.size = extent;await frames(5)
				var bounds := root.get_visible_rect()
				check(bounds.encloses(sequence.panel_root.get_global_rect()), "Panel fits %s" % extent)
				if extent == Vector2i(640,360): await shot("compact-640")
	for i in range(1, spoken.size()):
		check(spoken[i][3] - spoken[i - 1][3] >= 70, "Syllables are not retriggered on each frame")
	check(visited == [[0,0],[0,1],[0,2],[0,3],[1,0],[1,1],[1,2],[1,3],[1,4]], "Exact two-page panel order")
	for i in range(1, samples.size()):
		check(samples[i][2] != samples[i-1][2], "Adjacent syllables do not repeat the same sample")
	check(samples.any(func(s): return s[1] == "ending"), "Sentence endings use authored ending syllables")
	var by_speaker := {}
	for event in spoken:
		by_speaker[event[0]] = event[2]
	check(by_speaker == {"baron":0,"king":1,"hiel":2,"erin":3}, "Actual playback uses all four characters and four distinct streams, with the selected bright Erin voice")
	var thought_events := spoken.filter(func(e): return e[0] == "erin")
	check(not thought_events.is_empty(), "Erin's dialogue and inner monologue use her voice")
	recorder.set_recording_active(false)
	var recording := recorder.get_recording()
	check(recording != null and recording.data.size() > 48000, "Audio bus captured runtime dialogue data")
	if recording:
		recording.save_to_wav(ProjectSettings.globalize_path(out.path_join("dialogue-runtime.wav")))
	AudioServer.remove_bus_effect(0, record_slot)
	deadline = Time.get_ticks_msec() + 15000
	while game.active_subscene_kind != "battle" and Time.get_ticks_msec() < deadline: await process_frame
	check(game.active_subscene_kind == "battle" and not game.title_menu.visible and not game.ui_stage.visible and not game.camp_world.visible, "Departure enters battle without displaying camp")
	if game.active_subscene_kind == "battle":
		var battle = game.active_subscene
		check(battle.level.level_number == 1 and game.campaign.index == 0, "The actual first mission is loaded")
		var ui = battle.get_node("AttackInteraction")
		check(ui.deployment != null and ui.is_deploying(), "First mission starts in deployment")
		check(game.expedition.party_snapshot().size() == 1 and game.expedition.party_snapshot()[0].id == "ranger_1", "First expedition contains only Erin")
		await frames(20);await shot("10-first-mission")
		game.close_subscene();await frames(5)
		check(game.camp_world.visible and game.ui_stage.visible, "Returning from battle restores the existing camp")
	# Replay + click-to-complete: no skipped-text audio burst, no accidental double advance.
	sequence.character_interval = 0.079
	game._show_title();game._new_game();await frames(120)
	await wait_state(Sequence.State.TYPING)
	var old_index := sequence.panel_index
	await click()
	check(sequence.state == Sequence.State.READY and sequence.panel_index == old_index, "Click during typing completes only this panel")
	var count_after_skip := sequence.sound_count
	await frames(10)
	check(sequence.sound_count == count_after_skip, "Skipped characters do not flood the audio channel")
	game.title_menu.cancel();await frames(15)
	check(game.title_menu.commands.is_visible_in_tree() and game.active_subscene_kind.is_empty(), "Returning from a comic restores the main menu")
	var summary := {"checks": checks, "failures": failures, "spoken_syllables": spoken.size(), "voices": by_speaker, "visited": visited, "typography": typography}
	FileAccess.open(out.path_join("results.json"), FileAccess.WRITE).store_string(JSON.stringify(summary,"  "))
	print("Comic sequence checks=",checks," failures=",failures)
	game.free()
	for f in ["camp.save","display.cfg"]: DirAccess.remove_absolute(scratch.path_join(f))
	DirAccess.remove_absolute(scratch)
	quit(1 if failures else 0)
