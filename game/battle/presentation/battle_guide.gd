extends "res://battle/presentation/spotlight_guide.gd"
## 战场引导只绑定实际控件与现有浮框；一步一条，沿用同一个暂停层。
const Catalog := preload("res://battle/presentation/tutorial_catalog.gd")
const Board := preload("res://battle/board/board_state.gd")
var _hud: Control
var _interaction: Control
var _was_budget_open := false
var _was_round_open := false
var _was_order_open := false
var _chest: Node2D
var _chest_rect := Rect2()

func present(hud: Control, lessons: Array = ["harvest"]) -> void:
	_hud = hud
	_interaction = hud.get_parent().get_parent()
	_was_budget_open = hud.budget.popup.visible
	_was_round_open = hud.round_hovered
	_was_order_open = hud.order_hovered
	var steps: Array[Dictionary] = []
	var subjects := Catalog.subjects(_interaction)
	for id in lessons:
		match id:
			"harvest":
				steps.append({"id": id, "title": "水晶收支", "body": "黄色是本关税收，绿色是净收入，灰色是未采集的水晶。\n\n保护采集器，能带回更多水晶。\n悬停这里可以查看收支明细。", "prepare": _prepare_harvest, "targets": _harvest_targets})
			"round":
				steps.append({"id": id, "title": "回合", "body": "这里显示当前回合和总回合数。\n\n坚持到第 %d 回合结束，即可获得胜利。" % _interaction.goblin_phase.turn_limit, "prepare": _prepare_round, "targets": _round_targets})
			"portrait":
				steps.append({"id": id, "title": "角色资料", "body": "点击左下角头像，可查看生命值、攻击力和移动力。\n\n也可以在这里观看攻击演示，了解当前角色的攻击方式。", "prepare": _prepare_portrait, "targets": _portrait_targets})
			"undo":
				steps.append({"id": id, "title": "撤回行动", "body": "点击这里或按 Z，撤回本回合最近一次移动、攻击或治疗。\n\n可以连续撤回；结束回合后，本回合的行动将无法撤回。", "prepare": _hud.clear_hover, "targets": _undo_targets})
			"restart":
				steps.append({"id": id, "title": "重置本关", "body": "点击这里或按 R，重置本关。\n\n角色、敌人和地形会恢复到开局状态，需要重新部署角色。", "prepare": _hud.clear_hover, "targets": _restart_targets})
			"chest":
				if _find_chest() != null:
					steps.append({"id": id, "title": "宝箱", "body": "不用走到宝箱所在格，回合结束后会自动拾取。\n\n战斗结束后，打开宝箱领取额外奖励。", "prepare": _prepare_chest, "targets": _chest_targets})
			_:
				if subjects.has(id):
					var subject: Dictionary = subjects[id]
					steps.append({"id":id, "title":subject.title, "body":subject.body,
						"prepare":_prepare_subject.bind(subject), "targets":_subject_targets.bind(subject)})
	if steps.is_empty():
		queue_free()
		return
	present_steps(hud, steps, _update_layout, _restore_hovers)

func _prepare_harvest() -> void:
	_hud.clear_hover()
	_hud.budget.popup.show()

func _prepare_round() -> void:
	_hud.clear_hover()
	_hud.set_round_hovered(true)

func _prepare_portrait() -> void:
	_hud.clear_hover()
	# 仅指向现有头像入口，资料和演示仍由玩家读完后自己点击展开。
	_interaction._show_unit_dossier(_interaction._pinned_unit())
	_interaction._place_dossiers()

func _harvest_targets() -> Array[Rect2]:
	if not _hud.budget.is_visible_in_tree(): return []
	return [_hud.budget.get_global_rect(), _hud.budget.popup.get_global_rect()]

func _round_targets() -> Array[Rect2]:
	if not _hud.round_panel.is_visible_in_tree(): return []
	return [_hud.round_panel.get_global_rect(), _hud.round_popup.get_global_rect()]

func _portrait_targets() -> Array[Rect2]:
	var portrait: Button = _interaction.unit_tooltip.portrait_button
	if not portrait.is_visible_in_tree(): return []
	return [portrait.get_global_rect()]

func _undo_targets() -> Array[Rect2]:
	if not _interaction.undo_move_button.is_visible_in_tree(): return []
	return [_interaction.undo_move_button.get_global_rect()]

func _restart_targets() -> Array[Rect2]:
	if not _interaction.restart_button.is_visible_in_tree(): return []
	return [_interaction.restart_button.get_global_rect()]

func _find_chest() -> Node2D:
	if not _interaction.has_unclaimed_chest(): return null
	var world = _interaction.host.view.get_child(0)
	for chest: Node2D in world.chest_views.values():
		if is_instance_valid(chest) and chest.is_visible_in_tree(): return chest
	return null

func _prepare_chest() -> void:
	_hud.clear_hover()
	_chest = _find_chest()
	if _chest == null: return
	# 框住原图的实际可见箱体，排除导出画布透明边；不另画或复制宝箱。
	_chest_rect = Rect2(_chest.sprite.texture.get_image().get_used_rect())
	_chest_rect.position += _chest.sprite.get_rect().position

func _chest_targets() -> Array[Rect2]:
	if not is_instance_valid(_chest) or not _chest.is_visible_in_tree(): return []
	# 宝箱在战场 SubViewport 内；先走原像素投影，再转为引导层的屏幕坐标。
	var canvas: Transform2D = _interaction.get_global_transform_with_canvas()
	var first: Vector2 = canvas * _interaction._screen_point(_chest.sprite.to_global(_chest_rect.position))
	var last: Vector2 = canvas * _interaction._screen_point(_chest.sprite.to_global(_chest_rect.end))
	return [Rect2(first, last - first).abs()]

func _prepare_subject(subject: Dictionary) -> void:
	_hud.clear_hover()
	var sprite: Sprite2D
	if subject.has("unit") and is_instance_valid(subject.unit):
		sprite = subject.unit.sprite
	elif subject.has("cell"):
		var rocks: Dictionary = _interaction.host.view.get_child(0).rocks
		if rocks.has(subject.cell): sprite = rocks[subject.cell].get_node("RockSprite")
	if sprite != null:
		var image: Image = sprite.texture.get_image()
		var frame_size := image.get_size() / Vector2i(sprite.hframes, sprite.vframes)
		var used := image.get_region(Rect2i(sprite.frame_coords * frame_size, frame_size)).get_used_rect()
		subject["sprite"] = sprite
		subject["rect"] = Rect2(Vector2(used.position) + sprite.get_rect().position, Vector2(used.size))

func _subject_targets(subject: Dictionary) -> Array[Rect2]:
	var world_rect: Rect2
	if subject.has("sprite"):
		if not is_instance_valid(subject.sprite) or not subject.sprite.is_visible_in_tree(): return []
		world_rect = subject.sprite.get_global_transform() * subject.rect
	else:
		var center := Board.to_world(subject.cell)
		world_rect = Rect2(center - Board.HALF_TILE - Vector2(0,12), Board.HALF_TILE * 2 + Vector2(0,12))
	var canvas: Transform2D = _interaction.get_global_transform_with_canvas()
	var first: Vector2 = canvas * _interaction._screen_point(world_rect.position)
	var last: Vector2 = canvas * _interaction._screen_point(world_rect.end)
	return [Rect2(first,last-first).abs()]

func _update_layout() -> void:
	_interaction._fit_hud_canvas()
	_interaction._place_dossiers()
	_interaction._layout_footer()
	# 原生窗口缩放会派发 mouse_exited，即使战斗已暂停。
	# 讲解期间由引导保持被说明的原浮框打开，避免其位置停止更新。
	if current_id() == "harvest": _hud.budget.popup.show()
	if current_id() == "round":
		_hud.round_hovered = true
		_hud.round_popup.show()
	_hud.place(_interaction._available_right_edge(24.0, true))
	_interaction._layout_action_balls()
	_interaction._layout_status_rows()

func _restore_hovers() -> void:
	if not is_instance_valid(_hud): return
	_hud.budget.popup.visible = _was_budget_open
	_hud.set_round_hovered(_was_round_open)
	_hud.set_order_hovered(_was_order_open)
