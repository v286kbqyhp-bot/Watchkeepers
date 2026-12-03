extends "res://battle/presentation/pixel_world_view.gd"
## 编辑入口复用正式战场组装器，向交互组件注入输入过滤与面板；正式场景不反向依赖这里。
const EditorPanel = preload("res://level_editor/unit_editor_panel.gd")
const Level = preload("res://levels/level_data.gd")
const Files = preload("res://level_editor/level_files.gd")
const BattleScene = preload("res://battle/battle_scene.tscn")
var editor_panel: PanelContainer
var interaction: Control
var loaded_path := "res://levels/default_level.tres"
var open_dialog: FileDialog
var save_dialog: FileDialog
var last_file_errors := PackedStringArray()
var enemy_plan_button: Button
var enemy_resolve_button: Button
var playtest_button: Button
var playtest_scene: Control
var return_to_editor_button: Button
var _draft_nodes: Array[Dictionary] = []
var _draft_view_update_mode: int

func _ready() -> void:
	super._ready()
	if not load_errors.is_empty(): return
	interaction = get_node("AttackInteraction")
	editor_panel = EditorPanel.new()
	editor_panel.interaction = interaction
	interaction.add_child(editor_panel)
	editor_panel.name = "LevelEditorPanel"
	interaction.blocking_controls.append(editor_panel)
	interaction.input_filter = _filter_editor_input
	interaction.active_unit_changed.connect(editor_panel.inspect)
	interaction.unit_state_changed.connect(editor_panel.sync_from_interaction)
	var row := HBoxContainer.new()
	editor_panel.body_vbox.add_child(row)
	editor_panel.body_vbox.move_child(row,0)
	editor_panel._button(row,"打开关卡",func(): open_dialog.popup_centered_ratio(.75))
	editor_panel._button(row,"另存关卡",func(): save_dialog.popup_centered_ratio(.75))
	playtest_button = editor_panel._button(row,"试运行",playtest)
	var enemy_row := HBoxContainer.new()
	editor_panel.body_vbox.add_child(enemy_row)
	editor_panel.body_vbox.move_child(enemy_row,2)
	enemy_plan_button = editor_panel._button(enemy_row,"敌方行动预告",_preview_enemies)
	enemy_resolve_button = editor_panel._button(enemy_row,"结算敌方攻击",_resolve_enemies)
	enemy_plan_button.tooltip_text = "按地精评分表移动并锁定方向、距离；随后可操作角色干预。试算回合会恢复玩家移动机会，不重置位置。"
	interaction.goblin_phase.changed.connect(_sync_enemy_buttons)
	interaction.unit_state_changed.connect(_sync_enemy_buttons)
	_sync_enemy_buttons()
	open_dialog = _file_dialog(FileDialog.FILE_MODE_OPEN_FILE)
	open_dialog.file_selected.connect(func(path: String): call_deferred("load_level_file",path))
	save_dialog = _file_dialog(FileDialog.FILE_MODE_SAVE_FILE)
	save_dialog.current_file = "custom_level.tres"
	save_dialog.file_selected.connect(save_level_file)
	editor_panel.message.text = "关卡：%s；编辑后可另存，试运行使用独立副本。" % level.display_name

func _sync_enemy_buttons() -> void:
	if not is_instance_valid(enemy_plan_button): return
	var controller = interaction.goblin_phase
	enemy_plan_button.disabled = controller.busy or controller.advancing or interaction.combat.busy or controller.phase not in ["ready","round_complete"]
	enemy_resolve_button.disabled = controller.busy or controller.advancing or interaction.combat.busy or controller.phase != "telegraph"

func _preview_enemies() -> void:
	editor_panel.set_editing(false)
	await interaction.goblin_phase.start_next_round()
	editor_panel.message.text = "第 %d 次试跑：敌方已移动并预告。可操作角色干预，再结算敌方攻击。" % interaction.goblin_phase.round_index

func _resolve_enemies() -> void:
	editor_panel.set_editing(false)
	await interaction.goblin_phase.resolve_attacks()
	editor_panel.message.text = "本回合攻击已结算；可用敌方行动预告单步调试。正式试玩结束回合后会自动推进。"

func _file_dialog(mode: FileDialog.FileMode) -> FileDialog:
	var dialog := FileDialog.new()
	dialog.file_mode = mode
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.filters = PackedStringArray(["*.tres ; Godot 关卡资源"])
	dialog.current_dir = ProjectSettings.globalize_path("res://levels")
	add_child(dialog)
	return dialog

func _filter_editor_input(event: InputEvent) -> bool:
	if open_dialog.visible or save_dialog.visible: return true
	if editor_panel.handle_input(event): return true
	if not event is InputEventKey or not event.pressed or event.echo: return false
	if event.keycode == KEY_R: interaction.reset_actions()
	elif event.keycode in [KEY_1,KEY_2,KEY_3,KEY_4]:
		var status: String = interaction.StatusRow.ORDER[event.keycode-KEY_1]
		if status in interaction.actor_statuses: interaction.actor_statuses.erase(status)
		else: interaction.actor_statuses.append(status)
		interaction.update_status_icons()
		editor_panel.sync_from_interaction()
	elif event.keycode == KEY_C: view.get_child(0).play_ground_crack(view.get_child(0).deployment.hovered)
	elif event.keycode == KEY_S: view.get_child(0).trigger_sand_dust(view.get_child(0).deployment.hovered)
	else: return false
	get_viewport().set_input_as_handled()
	return true

func capture_level() -> Resource:
	var snapshot := Level.new()
	snapshot.level_id = level.level_id
	snapshot.display_name = level.display_name
	snapshot.cells = view.get_child(0).state.cells.duplicate(true)
	snapshot.units = interaction.roster.serialize_entries()
	return snapshot

func save_level_file(path: String) -> bool:
	var snapshot := capture_level()
	last_file_errors = Files.write(snapshot,path)
	if last_file_errors.is_empty():
		loaded_path = path
		editor_panel.message.text = "已保存关卡："+path.get_file()
		return true
	editor_panel.message.text = "\n".join(last_file_errors)
	return false

func load_level_file(path: String) -> bool:
	if is_instance_valid(playtest_scene): return false
	var result := Files.read(path)
	last_file_errors = result.errors
	if not last_file_errors.is_empty():
		editor_panel.message.text = "\n".join(last_file_errors)
		return false
	# 先验证，再替换；失败时保留当前尚未保存的编辑内容。
	interaction.free()
	for child in get_children(): child.free()
	level = result.level.duplicate(true)
	loaded_path = path
	board = null
	_ready()
	return true

func create_playtest() -> Control:
	var snapshot := capture_level()
	last_file_errors = snapshot.validation_errors()
	if not last_file_errors.is_empty():
		editor_panel.message.text = "\n".join(last_file_errors)
		return null
	var battle: Control = BattleScene.instantiate()
	battle.level = snapshot
	return battle

func playtest() -> void:
	if is_instance_valid(playtest_scene) or _battle_is_animating(interaction): return
	var battle := create_playtest()
	if battle == null: return
	var focus := get_viewport().gui_get_focus_owner()
	if focus != null: focus.release_focus()
	# 保留整个编辑草稿和选中/画笔状态，暂停其输入、动画和离屏渲染。
	_draft_nodes.clear()
	for child in get_children():
		_draft_nodes.append({"node":child,"process_mode":child.process_mode,"visible":child.visible if child is CanvasItem else false})
		child.process_mode = Node.PROCESS_MODE_DISABLED
		if child is CanvasItem: child.hide()
	_draft_view_update_mode = view.render_target_update_mode
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	playtest_scene = battle
	battle.name = "PlaytestBattle"
	add_child(battle)
	# 草稿属于部署状态；试玩副本进入战斗，复用现有边界光幕。
	battle.view.get_child(0).state.deploying = false
	battle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var play_ui = battle.get_node("AttackInteraction")
	return_to_editor_button = Button.new()
	return_to_editor_button.name = "ReturnToEditorButton"
	return_to_editor_button.text = "返回编辑"
	return_to_editor_button.custom_minimum_size = Vector2(144,48)
	return_to_editor_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return_to_editor_button.add_theme_font_size_override("font_size",20)
	return_to_editor_button.pressed.connect(func(): call_deferred("stop_playtest"))
	var footer: HBoxContainer = play_ui.end_turn_button.get_parent()
	footer.add_child(return_to_editor_button)
	footer.move_child(return_to_editor_button,play_ui.end_turn_button.get_index())
	battle.start_deployment()

func _battle_is_animating(ui: Control) -> bool:
	if ui.combat.busy or ui.goblin_phase.busy or ui.goblin_phase.advancing: return true
	for unit in ui.roster.records:
		if unit.anim_state == "walk": return true
	return false

func _process(delta: float) -> void:
	if is_instance_valid(playtest_scene):
		return_to_editor_button.disabled = _battle_is_animating(playtest_scene.get_node("AttackInteraction"))
		return
	super._process(delta)
	if is_instance_valid(playtest_button): playtest_button.disabled = _battle_is_animating(interaction)

func stop_playtest() -> void:
	if not is_instance_valid(playtest_scene) or _battle_is_animating(playtest_scene.get_node("AttackInteraction")): return
	playtest_scene.free()
	playtest_scene = null
	return_to_editor_button = null
	for saved in _draft_nodes:
		var child: Node = saved.node
		child.process_mode = saved.process_mode
		if child is CanvasItem: child.visible = saved.visible
	_draft_nodes.clear()
	view.render_target_update_mode = _draft_view_update_mode
	_fit()
