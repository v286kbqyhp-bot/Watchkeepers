extends "res://battle/presentation/spotlight_guide.gd"
## 营地本层的真实入口；各页已读沿用战役存档，内部界面另在首次打开时说明。
const FACILITY_STEPS := {
	"camp_prep": [2, "战备与背包", "点击「战备」，查看背包、装备或拆卸武器与纹章。\n\n出征前可以在这里调整装备。"],
	"camp_forge": [0, "锻造", "点击「锻造」，强化武器、镶嵌或更换符文。\n\n强化需要花费硬币，已投入的强化可以撤回。"],
	"camp_shop": [1, "商店", "点击「商店」，购买纹章和符文，也可以出售或赎回物品。\n\n出征结算回营后，商店会更换商品。"],
}
var _camp: Control
var _party_rects: Dictionary = {}

func present(camp: Control, ids: Array) -> void:
	_camp = camp
	var steps: Array[Dictionary] = []
	for id: String in ids:
		var heading := ""
		var copy := ""
		if FACILITY_STEPS.has(id):
			heading = FACILITY_STEPS[id][1]
			copy = FACILITY_STEPS[id][2]
		elif id == "camp_party":
			heading = "三人队伍"
			copy = "凯尔和布兰已经加入队伍。\n\n点击「战备」，在三个头像间切换，为每名队员调整装备。也可以直接点击营地里的角色。"
		elif id == "camp_depart":
			heading = "继续出征"
			var destination: Resource = camp._destination()
			if destination == null: continue
			copy = "准备好后，点击右下角「开始」，出征%s。\n\n按钮下方会显示下一关的编号。" % camp.LevelData.numbered_title(destination.level_number)
			if camp.unpaid_tax_g > 0:
				copy = "出征前需要先补缴税款，可以在商店出售物品筹集水晶。\n\n补缴后，右下角「开始」可出征%s。" % camp.LevelData.numbered_title(destination.level_number)
		else: continue
		steps.append({"id":id, "title":heading, "body":copy, "prepare":_prepare.bind(id), "targets":_targets.bind(id)})
	if steps.is_empty():
		queue_free()
		return
	present_steps(camp, steps, camp._fit_viewport, Callable())

func _prepare(id: String) -> void:
	if id != "camp_party": return
	_party_rects.clear()
	for cid: String in _camp.recruited_party():
		var sprite: Sprite2D = _camp.hero_sprites.get(cid)
		if not is_instance_valid(sprite) or not sprite.is_visible_in_tree(): continue
		var frame_size := Vector2i(sprite.texture.get_size()) / Vector2i(sprite.hframes, sprite.vframes)
		var region := Rect2i(sprite.frame_coords * frame_size, frame_size)
		var used := Rect2(sprite.texture.get_image().get_region(region).get_used_rect())
		used.position += sprite.get_rect().position
		_party_rects[cid] = used

func _targets(id: String) -> Array[Rect2]:
	if not is_instance_valid(_camp) or not _camp.ui_stage.is_visible_in_tree(): return []
	if FACILITY_STEPS.has(id):
		var button: Control = _camp.nav_buttons[FACILITY_STEPS[id][0]]
		return [button.get_global_transform_with_canvas() * button.facility_rect()]
	if id == "camp_depart": return [_camp.deploy_btn.get_global_rect()]
	var group := Rect2()
	for cid: String in _party_rects:
		var sprite: Sprite2D = _camp.hero_sprites.get(cid)
		if not is_instance_valid(sprite) or not sprite.is_visible_in_tree(): continue
		var area: Rect2 = sprite.get_global_transform_with_canvas() * _party_rects[cid]
		group = area if not group.has_area() else group.merge(area)
	# 窄窗口中原菜单会遮住部分人物，指向现有战备入口，避免高亮被遮挡的角色。
	if _camp.facility_backplate.get_global_rect().intersects(group):
		var button: Control = _camp.nav_buttons[FACILITY_STEPS.camp_prep[0]]
		return [button.get_global_transform_with_canvas() * button.facility_rect()]
	return [group] if group.has_area() else []
