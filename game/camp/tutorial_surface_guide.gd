extends "res://battle/presentation/spotlight_guide.gd"
## 每个营地主界面一次，复用实际装备册、锻造纸页和商店入口。
var _camp: Control
var _surface: Control
var _kind := ""

func present(camp: Control, kind: String) -> void:
	_camp = camp
	_kind = kind
	_surface = camp.battle_prep if kind == "prep" else camp.active_subscene
	var copy := {
		"prep":["战备与背包", "将武器或纹章拖到对应装备槽，再确认装备。\n\n右键点击已装备武器、点击已装备纹章可拆卸。点击武器可进入锻造。"],
		"forge":["锻造", "点击右侧硬币可强化，强化后原位可撤回。\n\n点击武器的符文槽，可镶嵌、拆卸或更换符文。"],
		"shop":["商店与赎回", "获得的新纹章、符文会加入商品池；首次通关没有新增时，再随机解锁一种。\n\n出征结算回营换货，优先新品、尽量不重复。重新开店不刷新。\n\n点击价格购买；右侧可出售或赎回。"],
	}
	var steps: Array[Dictionary] = [{"id":kind, "title":copy[kind][0], "body":copy[kind][1], "prepare":_prepare, "targets":_targets}]
	present_steps(_surface, steps, _update_layout, Callable())

func _prepare() -> void:
	match _kind:
		"prep": _surface._hide_item_info()
		"forge": _surface.item_hint.hide()
		"shop": _surface.tooltip_card.modulate.a = 0.0

func _targets() -> Array[Rect2]:
	if not is_instance_valid(_surface) or not _surface.is_visible_in_tree(): return []
	match _kind:
		"prep": return [_surface.inventory.get_global_rect().intersection(_surface._scroll.get_global_rect())]
		"forge": return [_surface.recipe_cover.get_global_rect()]
		"shop": return [_surface.mode_btn.get_global_rect(), _surface.redeem_btn.get_global_rect()]
	return []

func _update_layout() -> void:
	if not is_instance_valid(_surface): return
	if _kind == "prep":
		_camp._fit_viewport()
		_camp._layout_modal()
	else:
		_surface._fit_ui()
