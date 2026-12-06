extends SceneTree
var failures := 0
var scene
var ui
var folder := ""
func _initialize() -> void: run.call_deferred()
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
func aim(cell: Vector2i) -> Vector2:
	ui.refresh_attack_range()
	var point: Vector2 = ui._screen_point(ui.Board.to_world(Vector2(cell)))
	var event := InputEventMouseMotion.new()
	event.position = point
	event.global_position = point
	root.push_input(event,true)
	ui.aimed_cell = cell
	ui.aimed_unit = ui.roster.unit_at(cell)
	ui.over_enemy = cell in ui.attack_cells and ui.aimed_unit != null and ui.aimed_unit != ui.actor
	ui.lock_clock = 0.
	ui.update_status_icons()
	ui.queue_redraw()
	return point
func capture(name: String, point: Vector2) -> void:
	# 原生 get_local_mouse_position 读取系统光标；通过实际 draw 信号注入坐标，
	# 验证同一正式绘制函数，避免测试移动作者的系统鼠标。
	var suspended_before: bool = ui.input_suspended
	ui.input_suspended = true # 屏蔽系统光标的原生绘制，避免同时出现两条箭头。
	var draw_at := func():
		ui.input_suspended = suspended_before
		ui._draw_attack_ribbon(point)
		ui.input_suspended = true
	ui.draw.connect(draw_at)
	ui.queue_redraw()
	await process_frame
	RenderingServer.force_draw(false)
	ui.draw.disconnect(draw_at)
	ui.input_suspended = suspended_before
	var image: Image = root.get_texture().get_image()
	var hint: Dictionary = ui.attack_power_hint(point)
	check(hint.position == hint.position.round() and hint.size.y == 7*hint.pixel_size,"Pixel glyphs align to integer pixels without font smoothing")
	var rect := Rect2i(root.get_final_transform() * Rect2(hint.position, hint.size)).grow(1).intersection(Rect2i(Vector2i.ZERO,image.get_size()))
	var red_pixels := 0
	for y in range(rect.position.y,rect.end.y):
		for x in range(rect.position.x,rect.end.x):
			var color := image.get_pixel(x,y)
			if color.r > .7 and color.g < .3 and color.b < .3: red_pixels += 1
	check(red_pixels > 5,"Actual red digits rendered above the arrow: " + name)
	image.save_png(folder+"/"+name+".png")
func run() -> void:
	root.size = Vector2i(1280,720)
	folder = OS.get_environment("ATTACK_POWER_CAPTURE_DIR")
	if folder.is_empty(): folder = ProjectSettings.globalize_path("res://../docs/art/battle/attack-power-hint")
	DirAccess.make_dir_recursive_absolute(folder)
	scene = load("res://battle/battle_scene.tscn").instantiate()
	root.add_child(scene)
	for i in range(4): await process_frame
	ui = scene.get_node("AttackInteraction")
	ui.set_process(false)
	ui.selected = true
	ui.unit_hover_mouse_inside = true
	ui.set_weapon("weapon_bow")
	ui.begin_attack()
	var point := aim(Vector2i(4,4))
	check(ui.attack_power_hint(point).text == "1","Unit target uses attacker's power even on wet terrain")
	await capture("unit-target",point)
	ui.roster.edit(ui.actor, "attack_power", 3)
	var shooter: Dictionary = ui.roster.records[ui.actor]
	shooter.forge_modifiers = {"sharp_full_hp_bonus":1}
	var victim: Node2D = ui.roster.unit_at(Vector2i(4,4))
	var full_hp: int = ui.roster.records[victim].max_health
	ui.roster.edit(victim, "health", full_hp)
	check(ui.attack_power_hint(point).text == "3（+1）", "Full-health target earns the rune's bonus after the base value")
	await capture("full-health-bonus", point)
	ui.roster.edit(victim, "health", full_hp - 1)
	check(ui.attack_power_hint(point).text == "3", "Wounded target displays only the base value")
	check(ui.attack_power_hint(aim(Vector2i(2,4))).text == "3", "Empty target cell does not qualify for a conditional bonus")
	ui.roster.edit(victim, "health", full_hp)
	shooter.forge_modifiers = {}
	point = aim(Vector2i(4,4))
	for cell: Vector2i in [Vector2i(0,4), Vector2i(1,3), Vector2i(1,5), Vector2i(4,4)]:
		var cursor := aim(cell)
		var path: PackedVector2Array = ui._attack_curve_points(cursor)
		var lane: Vector2 = cursor - ui._screen_point(ui.actor.position)
		check(path.size() == 3, "Aiming the longbow at %s produces a ribbon" % cell)
		if path.size() != 3: continue
		check(path[1].is_equal_approx(path[0].lerp(path[2], .5)), "Longbow ribbon is straight")
		check((path[2] - path[0]).is_equal_approx(lane), "Longbow aim follows the projected firing lane to %s" % cell)
		check(ui.Board.from_world(ui._world_point(path[2])) == cell, "Longbow arrowhead lies inside the aimed tile")
	ui.roster.edit(ui.actor,"attack_power",12)
	check(ui.attack_power_hint(point).text == "12" and ui.attack_description().contains("12"),"Live instance edit updates both arrow and description")
	await capture("power-12",point)
	point = aim(Vector2i(2,4))
	check(ui.attack_power_hint(point).text == "12","Legal empty cell also shows power")
	await capture("empty-cell",point)
	point = aim(Vector2i(7,7))
	check(ui.attack_power_hint(point).is_empty(),"Out of range clears digits")
	check(ui.attack_power_hint(ui.panel.position+Vector2(20,20)).is_empty(),"HUD excludes digits")
	for weapon in ui.WeaponTargeting.IDS:
		ui.set_weapon(weapon)
		point = aim(Vector2i(3,4) if weapon == "weapon_staff" else Vector2i(2,4))
		check(not ui.attack_power_hint(point).is_empty(),"All four weapons use the existing valid selection rules")
		check(ui.attack_power_hint(point).text == str(ui.current_attack_power()),"Weapon changes update power")
		if weapon != "weapon_bow":
			var path: PackedVector2Array = ui._attack_curve_points(point)
			check(path[1].y < path[0].lerp(path[2], .5).y, "Switching to %s restores its arched ribbon" % weapon)
	ui.set_weapon("weapon_bow")
	point = aim(Vector2i(4,4))
	ui.lock_clock = .65
	check(ui.attack_power_hint(point).color.a < 1.,"Number fades with locked arrow")
	ui.lock_clock = .8
	check(ui.attack_power_hint(point).is_empty(),"Hidden arrow has no floating number")
	ui.lock_clock = 0.
	ui.unit_hover_mouse_inside = false
	check(ui.attack_power_hint(point).is_empty(),"Leaving window hides number")
	ui.unit_hover_mouse_inside = true
	ui.input_suspended = true
	check(ui.attack_power_hint(point).is_empty(),"Editor suspension hides number")
	ui.input_suspended = false
	ui.cancel_attack()
	check(ui.attack_power_hint(point).is_empty(),"Cancel clears number")
	ui.begin_skill()
	check(ui.attack_power_hint(point).is_empty(),"Skill placeholder has no attack power")
	ui.begin_attack()
	for dimensions in [Vector2i(800,600),Vector2i(1600,1000)]:
		root.size = dimensions
		for i in range(3): await process_frame
		point = aim(Vector2i(4,4))
		var hint: Dictionary = ui.attack_power_hint(point)
		var curve: PackedVector2Array = ui._attack_curve_points(point)
		var midpoint: Vector2 = ui._curve(curve[0],curve[1],curve[2],.5)
		check(absf(hint.position.x+hint.size.x*.5-midpoint.x)<=.5 and hint.position.y+hint.size.y<midpoint.y,"Digits stay centred above arrow at every zoom")
		await capture("viewport-%d" % dimensions.x,point)
	var click := InputEventMouseButton.new()
	click.position = point
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	ui._input(click)
	check(not ui.targeting and ui.attack_power_hint(point).is_empty(),"Confirmation clears number without intercepting clicks")
	print("Attack power hint failures=",failures)
	quit(1 if failures else 0)
