extends SceneTree
## 在正式 BattleWorld 的空地上录制。FFMPEG 指向支持 libtheora 的可执行文件。
## HAMMER_DEMO_SHEETS 只用于录制尚未接入战斗的原版锤击动作。
const Board = preload("res://battle/board/board_state.gd")
const Battle = preload("res://battle/battle_scene.tscn")
const Level = preload("res://levels/level_data.gd")
const Rules = preload("res://battle/ai/goblin_rules.gd")
const Unit = preload("res://battle/presentation/animated_battle_unit.gd")
const Weapons = preload("res://battle/targeting/weapon_targeting.gd")
const OUTPUT := "res://battle/art/attack_demos"
const FRAME := Vector2i(176, 152)
const FPS := 30
var stage := SubViewport.new()
var scratch: String
var sequence := 0

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	scratch = OS.get_environment("ATTACK_DEMO_TEMP")
	if scratch.is_empty():
		push_error("Set ATTACK_DEMO_TEMP to a temporary output directory.")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(scratch)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	stage.size = Vector2i(640, 360)
	stage.disable_3d = true
	root.add_child(stage)
	var selection := OS.get_cmdline_user_args()
	for id: String in ["elf", "eirvanna", "druid", "goblin", "goblin_archer", "dragon"]:
		var player := id in ["elf", "eirvanna", "druid"]
		var weapons: Array = Weapons.IDS if player else [{"goblin":"weapon_sword", "goblin_archer":"weapon_bow", "dragon":"weapon_roar"}[id]]
		for weapon: String in weapons:
			if not selection.is_empty() and weapon not in selection: continue
			for air: bool in ([false, true] if player else [id == "dragon"]):
				for pull: bool in ([false, true] if player else [false]):
					if not await record(id, weapon, air, pull):
						quit(1)
						return
	print("Recorded ", sequence, " attack demonstrations.")
	quit()

func record(id: String, weapon: String, air: bool, pull: bool) -> bool:
	var long_range := weapon in ["weapon_bow", "weapon_staff"]
	var aim := Vector2i(4, 3)
	var origin := aim - Vector2i.RIGHT * (3 if long_range else 1)
	var level := Level.new()
	var template := "goblin_raider" if id == "goblin" else id
	level.units.append({"template":template, "cell":origin, "unit_type":"空中" if air else "陆地"})
	var victims: Array[Vector2i] = [aim]
	if weapon == "weapon_staff":
		for direction: Vector2i in Weapons.DIRECTIONS: victims.append(aim + direction)
	elif weapon == "weapon_hammer":
		victims.append_array([aim + Vector2i.UP, aim + Vector2i.DOWN])
	for cell in victims:
		level.units.append({"template":"goblin_raider", "cell":cell})
	var scene = Battle.instantiate()
	scene.level = level
	scene.show_boundary_on_start = false
	scene.get_node("BattleMusic").free()
	stage.add_child(scene)
	var ui = scene.get_node("AttackInteraction")
	ui.set_process(false)
	var attacker: Unit = ui.roster.unit_at(origin)
	for unit: Node2D in ui.roster.records:
		unit.set_process(false)
		unit.set_facing_dir(Vector2i.RIGHT if unit == attacker else Vector2i.LEFT)
	var data: Dictionary = ui.roster.records[attacker]
	var enemy_attack := Rules.profile(data)
	if enemy_attack.is_empty():
		ui.roster.edit(attacker, "weapon", weapon)
		data.forge_modifiers = {"pull_instead_of_push": pull}
	if weapon == "weapon_hammer" and not attacker.clips.has(attacker._variant_clip("hammer")):
		if not load_hammer(attacker): return false
	# 扩大取景，保持棋盘和角色的每个源像素占一个录像像素。
	var bounds := Rect2(attacker.position, Vector2.ZERO)
	for cell in victims:
		bounds = bounds.expand(Board.to_world(cell))
		var direction := (cell - aim).sign() if weapon == "weapon_staff" else Vector2i.RIGHT
		if not enemy_attack.is_empty(): direction = Vector2i.ZERO
		bounds = bounds.expand(Board.to_world(cell + direction))
	var center := bounds.get_center() + Vector2(0, -22)
	var view: SubViewport = scene.view
	view.size = FRAME
	view.canvas_transform = Transform2D(0.0, (Vector2(FRAME) * 0.5 - center).round())
	var name_on_disk := "%s-%s-%s" % [id, "air" if air else "ground", weapon.trim_prefix("weapon_")]
	if pull: name_on_disk += "-pull"
	var raw_path := scratch.path_join(name_on_disk + ".rgb")
	var raw := FileAccess.open(raw_path, FileAccess.WRITE)
	if raw == null: return false
	var recovery_frames := 0
	var frame_count := 0
	var started := false
	for tick in FPS * 15:
		if tick == 10:
			if enemy_attack.is_empty(): started = ui.combat.start(attacker, aim)
			else: started = ui.combat.start_enemy(attacker, Vector2i.RIGHT, aim.x-origin.x, enemy_attack)
			if not started:
				push_error("Could not start " + name_on_disk)
				return false
		for half_frame in 2:
			for unit: Node2D in ui.roster.records.keys():
				unit._process(0.5 / FPS)
		await RenderingServer.frame_post_draw
		var pixels := view.get_texture().get_image()
		pixels.convert(Image.FORMAT_RGB8)
		raw.store_buffer(pixels.get_data())
		frame_count += 1
		if started and not ui.combat.busy:
			recovery_frames += 1
			if recovery_frames == 18: break
	raw.close()
	var hit: Dictionary = ui.combat.last_result
	var expected_moves := victims.size() if weapon != "weapon_staff" else 4
	if not enemy_attack.is_empty(): expected_moves = 0
	var valid := not hit.is_empty() and recovery_frames == 18
	if valid:
		valid = hit.damage.values().any(func(amount): return amount > 0)
		if pull: valid = valid and hit.moves.size() + hit.collisions.size() == expected_moves
		else: valid = valid and hit.moves.size() == expected_moves and hit.collisions.is_empty()
		for movement: Dictionary in hit.moves:
			var outward: Vector2i = (movement.cell - aim).sign() if weapon == "weapon_staff" else Vector2i.RIGHT
			valid = valid and movement.destination == movement.cell + outward * (-1 if pull else 1)
	scene.free()
	if not valid:
		push_error("Incomplete hit or displacement in " + name_on_disk)
		return false
	var output := ProjectSettings.globalize_path(OUTPUT.path_join(name_on_disk + ".ogv"))
	var ffmpeg := OS.get_environment("FFMPEG")
	var log_output: Array = []
	var result := OS.execute("ffmpeg" if ffmpeg.is_empty() else ffmpeg,
		["-v", "error", "-y", "-f", "rawvideo", "-pixel_format", "rgb24", "-video_size", "%dx%d" % [FRAME.x, FRAME.y],
		"-framerate", str(FPS), "-i", raw_path, "-an", "-c:v", "libtheora", "-q:v", "10", "-pix_fmt", "yuv420p", output], log_output, true)
	if result != 0:
		push_error("Could not encode %s: %s" % [name_on_disk, log_output])
		return false
	DirAccess.remove_absolute(raw_path)
	print(name_on_disk, " ", frame_count, " frames")
	sequence += 1
	return true

func load_hammer(unit: Node2D) -> bool:
	var folder := OS.get_environment("HAMMER_DEMO_SHEETS")
	if not FileAccess.file_exists(folder.path_join("clips.json")):
		push_error("Bake hammer-clips.json with bake_combat_sprites.py, then set HAMMER_DEMO_SHEETS.")
		return false
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("clips.json")))
	var key := "air_hammer" if unit.airborne else "hammer"
	var clip: Dictionary = manifest.characters[unit.character_id][key]
	var front: Dictionary = clip.views.front
	var sheet := Image.load_from_file(folder.path_join(front.texture))
	if sheet == null or sheet.is_empty(): return false
	front.resource = ImageTexture.create_from_image(sheet)
	clip.finish_time = clip.frames.size() / float(clip.fps)
	unit.clips[key] = clip
	return true
