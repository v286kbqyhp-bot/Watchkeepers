extends SceneTree
## 首关从编辑器进入，以白袍女收完杖的第一帧为起点，将真实的按下／松开事件发给结束回合。
const Editor = preload("res://level_editor/level_editor.tscn")
var failures := 0

func _initialize() -> void: run.call_deferred()

func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)

func frames(count: int) -> void:
	for i in count: await process_frame

func press_and_release(button: Button) -> void:
	var point := button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = point
	root.push_input(motion, true)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.global_position = point
		event.pressed = pressed
		root.push_input(event, true)
		if pressed: await frames(4)

func run_attack(lethal: bool) -> void:
	var editor := Editor.instantiate()
	# 固定收招测试的靶位，作者在第一关编辑出生点时，仍能覆盖击退和击倒两种时序。
	editor.level = editor.level.duplicate(true)
	editor.level.units.assign([{"template":"goblin_raider", "cell":Vector2i(2,3), "movement_power":0, "health":3, "max_health":3}])
	root.add_child(editor)
	await frames(5)
	editor.playtest()
	await frames(4)
	var ui = editor.playtest_scene.get_node("AttackInteraction")
	var phase = ui.goblin_phase
	phase.rng.seed = 5032
	check(ui.deployment.place(Vector2i(3,3)), "Deploy on D4")
	await ui.deployment.finish()
	var hero: Node2D = ui.deployment.units[0]
	ui.roster.activate(hero)
	ui.move_actor_to_cell(Vector2i(4,3))
	while hero.anim_state == "walk": await process_frame
	var victim: Node2D = ui.roster.unit_at(Vector2i(2,3))
	check(is_instance_valid(victim), "The first-level timing target is at C4")
	if lethal: ui.roster.edit(victim, "health", 1)
	var signals: Array[int] = []
	ui.end_turn_button.pressed.connect(func(): signals.append(phase.round_index))
	var target := Vector2i(2,3) if lethal else Vector2i(1,3)
	check(ui.combat.start(hero, target), "Commit staff to its target")
	await process_frame
	check(ui.end_turn_button.disabled, "The end button locks for the actual attack")
	await press_and_release(ui.end_turn_button)
	check(signals.is_empty() and not phase.advancing, "Clicking during windup has no effect")
	var recovered := -1
	var ready := -1
	for frame in 600:
		await process_frame
		# 第 129 源帧是宝石回到持杖位置的首帧，图集每三帧采一个样。
		if recovered < 0 and (hero.anim_state == "idle" or (hero.clip_name == "staff" and hero.sprite.frame >= 43)):
			recovered = frame
		if not ui.end_turn_button.disabled:
			ready = frame
			break
	check(ready >= 0 and recovered == ready, "The first recovered staff frame accepts the end button")
	if lethal:
		check(ui.combat.busy and is_instance_valid(victim) and victim.clip_name == "defeat", "The goblin is still playing its full fall at button unlock")
	await press_and_release(ui.end_turn_button)
	check(signals == [1] and phase.advancing and ui.end_turn_button.disabled, "A held native GUI click commits the round exactly once")
	await press_and_release(ui.end_turn_button)
	for frame in 2400:
		if not phase.advancing: break
		await process_frame
	check(signals == [1] and phase.round_index == 2 and phase.phase == "telegraph", "A second click during resolution cannot skip a round")
	if lethal: check(not is_instance_valid(victim), "The defeated goblin is removed after falling")
	print("End-turn GUI lethal=", lethal, " recovered=", recovered, " ready=", ready, " clicks=", signals, " next=", phase.round_index)
	editor.free()
	await process_frame

func run() -> void:
	root.size = Vector2i(1280,720)
	await run_attack(false)
	await run_attack(true)
	print("Player attack end turn failures=", failures)
	quit(1 if failures else 0)
