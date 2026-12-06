extends SceneTree
## 从正式资料窗逐个解码实录，并确认演示不占用战场行动。
const Level = preload("res://levels/level_data.gd")
const Battle = preload("res://battle/battle_scene.tscn")
const Rules = preload("res://battle/ai/goblin_rules.gd")
const Weapons = preload("res://battle/targeting/weapon_targeting.gd")
var failures := 0
var played := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func run() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(800,600)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var level := Level.new()
	for id: String in ["elf","eirvanna","druid","goblin_raider","goblin_archer","dragon"]:
		level.units.append({"template":id, "cell":Vector2i(level.units.size()+1,3)})
	var scene = Battle.instantiate()
	scene.level = level
	scene.get_node("BattleMusic").free()
	viewport.add_child(scene)
	await process_frame
	var ui = scene.get_node("AttackInteraction")
	ui.set_process(false)
	for unit: Node2D in ui.roster.records:
		var data: Dictionary = ui.roster.records[unit]
		var ally: bool = data.kind == "player"
		if ally:
			ui.roster.activate(unit)
			ui.selected = true
		else:
			ui.show_enemy_movement_range(unit)
		ui._show_unit_dossier(unit)
		ui.unit_tooltip.set_expanded(true)
		var weapons: Array = Weapons.IDS if ally else [Rules.profile(data).animation]
		for weapon: String in weapons:
			if ally: ui.set_weapon(weapon)
			for air: bool in ([false, true] if ally else [unit.airborne]):
				ui.roster.edit(unit, "unit_type", "空中" if air else "陆地")
				for pull: bool in ([false, true] if ally else [false]):
					data.forge_modifiers = {"pull_instead_of_push":pull}
					ui.update_info_panel(Vector2.ZERO)
					ui._place_dossiers()
					var player: VideoStreamPlayer = ui.info_panel.preview_content
					var clip := "%s-%s-%s%s.ogv" % [unit.character_id, "air" if air else "ground", weapon.trim_prefix("weapon_"), "-pull" if pull else ""]
					if player == null or player.stream == null:
						check(false, "Missing " + clip)
						continue
					check(player.stream.resource_path.get_file() == clip and player.is_playing() and player.loop, clip)
					await process_frame
					await RenderingServer.frame_post_draw
					var first: Image = player.get_video_texture().get_image()
					var changed := false
					for sample in 24:
						for tick in 9: await process_frame
						await RenderingServer.frame_post_draw
						var next := player.get_video_texture().get_image()
						if next == null or next.is_empty(): continue
						if first == null or first.is_empty():
							first = next
						elif first.get_data() != next.get_data():
							changed = true
							break
					check(changed, "Decoded picture must move in %s (playhead %.2fs)" % [clip, player.stream_position])
					var native_size := player.get_video_texture().get_size()
					check(native_size == Vector2(176,152) and player.size == native_size,
						"%s video %s and panel %s must be 176 x 152" % [clip, native_size, player.size])
					check(not ui.combat.busy and data.health == data.max_health and not ui.combat.has_acted_this_round(unit), "Recording leaves battle intact: " + clip)
					played += 1
		ui._close_unit_dossier()
		check(not ui.info_panel.preview_content.is_playing(), "Closing the portrait stops the decoder")
	check(played == 51, "All 24 outward, 24 reversed and three enemy attacks play")
	viewport.free()
	print("Attack recordings played=", played, " failures=", failures)
	quit(1 if failures else 0)
