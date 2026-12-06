extends "res://battle/presentation/spotlight_guide.gd"
## 战场引导只绑定实际控件与现有浮框；一步一条，沿用同一个暂停层。
var _hud: Control
var _interaction: Control
var _was_budget_open := false
var _was_round_open := false
var _was_order_open := false

func present(hud: Control, lessons: Array = ["harvest"]) -> void:
	_hud = hud
	_interaction = hud.get_parent().get_parent()
	_was_budget_open = hud.budget.popup.visible
	_was_round_open = hud.round_hovered
	_was_order_open = hud.order_hovered
	var steps: Array[Dictionary] = []
	for id in lessons:
		match id:
			"harvest":
				steps.append({"id": id, "title": "水晶收支", "body": "黄色是本关税收，绿色是净收入，灰色是未采集的水晶。\n\n保护采集器，能带回更多水晶。\n悬停这里可以查看收支明细。", "prepare": _prepare_harvest, "targets": _harvest_targets})
			"round":
				steps.append({"id": id, "title": "回合", "body": "这里显示当前回合和总回合数。\n\n坚持到第 %d 回合结束，即可获得胜利。" % _interaction.goblin_phase.turn_limit, "prepare": _prepare_round, "targets": _round_targets})
			"portrait":
				steps.append({"id": id, "title": "角色资料", "body": "点击左下角头像，可查看生命值、攻击力和移动力。\n\n也可以在这里观看攻击演示，了解当前角色的攻击方式。", "prepare": _prepare_portrait, "targets": _portrait_targets})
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

func _update_layout() -> void:
	_interaction._fit_hud_canvas()
	_hud.place(_interaction._available_right_edge(24.0, true))
	if current_id() == "portrait": _interaction._place_dossiers()

func _restore_hovers() -> void:
	if not is_instance_valid(_hud): return
	_hud.budget.popup.visible = _was_budget_open
	_hud.set_round_hovered(_was_round_open)
	_hud.set_order_hovered(_was_order_open)
