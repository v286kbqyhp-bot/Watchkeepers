extends Node
## 仅新游戏开启。完成一页才记已读；暂停、编辑器和旧存档不会补弹。
const Catalog := preload("res://battle/presentation/tutorial_catalog.gd")
const SurfaceGuide := preload("res://camp/tutorial_surface_guide.gd")
const CampGuide := preload("res://camp/tutorial_camp_guide.gd")
const ScreenFade := preload("res://art/ui/screen_fade.gd")
const GUIDE_META := &"spotlight_guide"
var camp: Control
var _quiet_frames := 0
var _surface_id := 0

func _process(_delta: float) -> void:
	if not camp.tutorial_enabled or get_tree().paused or get_viewport().has_meta(GUIDE_META): return
	var title := camp.get_node_or_null("TitleMenu") as Control
	if (title != null and title.visible) or ScreenFade.is_active(camp) or camp.camp_settings.visible:
		_quiet_frames = 0
		return
	var in_camp: bool = camp.current_modal_id.is_empty() and not is_instance_valid(camp.active_subscene) and camp.ui_stage.is_visible_in_tree()
	var surface: Node = camp if in_camp else (camp.battle_prep if camp.current_modal_id == "squad" else camp.active_subscene)
	if not is_instance_valid(surface):
		_quiet_frames = 0
		_surface_id = 0
		return
	if surface.get_instance_id() != _surface_id:
		_surface_id = surface.get_instance_id()
		_quiet_frames = 0
	_quiet_frames += 1
	if _quiet_frames < 3: return
	if in_camp:
		_show_camp()
	elif camp.current_modal_id == "squad":
		_show_surface("prep")
	elif not camp.current_modal_id.is_empty():
		return
	elif camp.active_subscene_kind == "battle":
		var ui: Control = surface.get_node("AttackInteraction")
		if ui.editor_only or ui.is_deploying() or ui.input_suspended or ui.targeting or ui.combat.busy or ui.goblin_phase.busy or ui.goblin_phase.advancing: return
		if ui.goblin_phase.phase != "telegraph" or ui.goblin_phase.is_finished() or ui.turn_hud.settings_overlay.visible: return
		for unit: Node2D in ui.roster.records:
			if unit.anim_state in ["walk", "emerging"] or unit.reaction_remaining() > 0.0: return
		_show_battle(ui, Catalog.available(ui))
	elif camp.active_subscene_kind == "forge":
		if surface.active_modal.is_empty() and not surface.settings_overlay.visible: _show_surface("forge")
	elif camp.active_subscene_kind == "shop":
		if not surface.settings.visible: _show_surface("shop")

func _unread(ids: Array) -> Array:
	return ids.filter(func(id): return not camp.tutorial_seen.has(id))

func _complete(id: String) -> void:
	if not camp.tutorial_enabled: return
	camp.tutorial_seen[id] = true
	camp.tutorial_progress_changed.emit()

func _show_battle(ui: Control, ids: Array) -> CanvasLayer:
	var pending := _unread(ids)
	if pending.is_empty(): return null
	var guide: CanvasLayer = ui.turn_hud.show_battle_guides(pending)
	guide.step_completed.connect(_complete)
	return guide

func _show_surface(kind: String) -> void:
	if camp.tutorial_seen.has(kind): return
	var guide := SurfaceGuide.new()
	camp.add_child(guide)
	guide.step_completed.connect(_complete)
	guide.present(camp, kind)

func _show_camp() -> void:
	var ids: Array = ["camp_prep", "camp_forge", "camp_shop"]
	if camp.recruited_party().size() == 3: ids.append("camp_party")
	if camp._destination() != null: ids.append("camp_depart")
	var pending := _unread(ids)
	if pending.is_empty(): return
	var guide := CampGuide.new()
	camp.add_child(guide)
	guide.step_completed.connect(_complete)
	guide.present(camp, pending)

func before_battle_result(ui: Control) -> void:
	if not camp.tutorial_enabled or camp.tutorial_seen.has("dying"): return
	# 全队濒死会直接结算；等受击播完，在撤离前讲解，避免永远错过首次濒死。
	while is_instance_valid(ui):
		var reacting: bool = ui.combat.busy
		for unit: Node2D in ui.roster.records:
			reacting = reacting or unit.reaction_remaining() > 0.0
		if not reacting: break
		await get_tree().process_frame
	if not is_instance_valid(ui) or not Catalog.subjects(ui).has("dying"): return
	var guide := _show_battle(ui, ["dying"])
	if is_instance_valid(guide): await guide.finished
