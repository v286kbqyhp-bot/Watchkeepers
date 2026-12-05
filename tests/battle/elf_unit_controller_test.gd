extends SceneTree
## 正式战斗场景 (game/battle/battle_scene.tscn) 专项验收：
## 验证 4 朝向切换（含后向视角）、平行格移动路径、双小腿涉水波纹、角色数值控制器（移动力/血量）及法杖奥术特效。

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		push_error("FAIL: " + msg)


func settle(frames := 4) -> void:
	for _i in range(frames):
		await process_frame


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://../docs/art/weapons/unified-battle-review")
	DirAccess.make_dir_recursive_absolute(out_dir)

	root.size = Vector2i(1280, 720)
	var scene = load("res://battle/battle_scene.tscn").instantiate()
	root.add_child(scene)
	root.grab_focus()
	await create_timer(.3).timeout
	await settle(6)

	var ui = scene.get_node("AttackInteraction")
	check(not ui.has_node("LevelEditorPanel"), "Formal battle has no editor controls")
	check(ui.actor.has_method("set_facing_dir"), "Player actor is 4-direction ElfStaffUnit")

	# 待机持续数秒、四朝向都不进入举手蓄力段。
	await create_timer(1.3).timeout
	check(ui.actor.anim_state == "idle" and ui.actor.anim_frame == 0, "Idle stays in existing lowered-arm pose")
	for direction in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
		ui.actor.set_facing_dir(direction)
		await settle()
		check(ui.actor._active_clip_name().ends_with("idle") and not ui.actor.clip_playing and not ui.actor.spell_active, "Facing change stays in existing breathing idle, never attack charge")
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out_dir.path_join("idle-%d-%d.png" % [direction.x, direction.y]))
	ui.actor.set_facing_dir(Vector2i.RIGHT)

	# 1. 验证数值控制器：改移动力 3 -> 5、最大血量 3 -> 5、当前血量 -> 2
	ui.selected = true
	ui.actor.selected = true
	ui.refresh_moves()
	var reach_before: int = ui.reachable.size()
	ui.roster.edit(ui.actor,"movement_power",5)
	ui.roster.edit(ui.actor,"max_health",5)
	ui.roster.edit(ui.actor,"health",2)
	await settle()
	check(ui.movement_power == 5, "Controller updated movement_power to 5")
	check(ui.reachable.size() > reach_before, "Increasing movement_power expands reachable range")
	check(ui.actor_max_health == 5 and ui.actor_health == 2, "Controller updated actor health to 2/5")
	root.get_texture().get_image().save_png(out_dir.path_join("01_unified_controller_move5_hp2.png"))

	# 2. 验证 4 朝向切换与水中双小腿涉水波纹
	ui.move_actor_to_cell(Vector2i(3, 3))
	ui.actor.set_facing_dir(Vector2i(0, -1)) # 右上后向视角 (-Y)
	ui.actor.water_immersion = 1.0
	ui.actor.water_clock = 0.72
	ui.actor.mat_atk.set_shader_parameter("water_immersion", 1.0)
	ui.actor.water_ripple_node.queue_redraw()
	await settle(6)
	check(ui.actor.view_mode == "back" and not ui.actor.flip_x, "Facing NE (-Y) uses back view unflipped")
	root.get_texture().get_image().save_png(out_dir.path_join("02_unified_water_back_ne.png"))

	# 3. 验证法杖攻击演出（朝向右下 +X，抛射与目标格爆发）
	ui.set_weapon("weapon_staff")
	ui.deselect_actor()
	ui.actor.play_cast_toward(Vector2i(5, 3), Vector2i(3, 3))
	check(ui.actor.anim_frame == 0 and not ui.actor.spell_active, "Attack starts at raise, before release")
	await create_timer(.8).timeout
	check(ui.actor.anim_state == "cast" and ui.actor.anim_frame >= 6 and not ui.actor.spell_active, "Charge occurs only during attack")
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir.path_join("attack-charge.png"))
	await create_timer(.85).timeout
	check(ui.actor.spell_active, "Projectile begins at release frame")
	ui.actor.spell_t = 0.66
	ui.actor.spell_fx.queue_redraw()
	await settle(4)
	check(ui.actor.view_mode == "front" and not ui.actor.flip_x, "Cast toward (+X) faces front SE")
	root.get_texture().get_image().save_png(out_dir.path_join("03_unified_staff_cast_water.png"))

	await create_timer(1.5).timeout
	check(ui.actor.anim_state == "idle" and ui.actor.anim_frame == 0 and not ui.actor.spell_active, "Attack finishes in lowered-arm idle")
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir.path_join("after-attack-idle.png"))
	var cells: Array[Vector2i] = [Vector2i(3,3), Vector2i(3,4)]
	ui.actor.position = ui.Board.to_world(Vector2(3,4))
	ui.actor.walk_along_cells(cells)
	await create_timer(1.0).timeout
	check(ui.actor.anim_state == "idle" and ui.actor.anim_frame == 0, "Walk finishes in lowered-arm idle")
	print("Elf unit controller test failures=", failures)
	quit(failures)
