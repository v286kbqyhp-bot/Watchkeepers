extends "res://battle/presentation/pixel_world_view.gd"
## 编辑入口复用正式战场组装器，向交互组件注入输入过滤与面板；正式场景不反向依赖这里。
const EditorPanel = preload("res://level_editor/unit_editor_panel.gd")
const Level = preload("res://levels/level_data.gd")
const Files = preload("res://level_editor/level_files.gd")
const BattleScene = preload("res://battle/battle_scene.tscn")
const InterfaceSettings := preload("res://battle/presentation/field_display_settings.gd")
const BookPopup := preload("res://art/ui/book_popup.gd")
const ScreenFade := preload("res://art/ui/screen_fade.gd")
const PlaytestKit := preload("res://level_editor/playtest_loadout.gd")
const Equipment := preload("res://level_editor/playtest_equipment.gd")
var playtest_kit := PlaytestKit.new()
var equipment_panel: Equipment
var editor_panel: PanelContainer
var interaction: Control
var loaded_path := ""
var active_wave := 1
var open_dialog: FileDialog
var save_dialog: FileDialog
var last_file_errors := PackedStringArray()
var playtest_button: Button
var playtest_scene: Control
var return_to_editor_button: Button
var settings_button: Button
var settings_overlay: InterfaceSettings
var preferences_path := InterfaceSettings.DisplayOptions.DEFAULT_PATH
var _draft_nodes: Array[Dictionary] = []
var _draft_view_update_mode: int
var party_config: Array[Dictionary] = []

func _ready() -> void:
	# 旧关卡的玩家坐标只用于迁移属性；编辑地图从不实例化或部署玩家。
	editor_only = true
	if level != null and level.get_script() == Level and level.validation_errors().is_empty():
		if not level.resource_path.is_empty(): loaded_path = level.resource_path
		active_wave = 1
		party_config = level.party_configuration()
		playtest_kit.configure(party_config, level.playtest_inventory)
		level = level.duplicate(true)
		level.format_version = 2
		level.player_party = party_config.duplicate(true)
		level.units.assign(level.units.filter(func(entry): return entry.get("template") not in Level.PLAYER_IDS))
		if not level.initial_units().is_empty(): level.auto_fill_opening = false
	super._ready()
	_build_settings()
	if not load_errors.is_empty(): return
	interaction = get_node("AttackInteraction")
	editor_panel = EditorPanel.new()
	editor_panel.interaction = interaction
	interaction.add_child(editor_panel)
	editor_panel.name = "LevelEditorPanel"
	editor_panel.item_rect_changed.connect(_fit)
	editor_panel.visibility_changed.connect(_fit)
	_fit()
	interaction.blocking_controls.append(editor_panel)
	interaction.input_filter = _filter_editor_input
	interaction.active_unit_changed.connect(editor_panel.inspect)
	interaction.unit_state_changed.connect(editor_panel.sync_from_interaction)
	var row := HBoxContainer.new()
	editor_panel.body_vbox.add_child(row)
	editor_panel.body_vbox.move_child(row,0)
	editor_panel._button(row,"打开关卡",func(): open_dialog.popup_centered_ratio(.75))
	editor_panel._button(row,"保存",func():
		if loaded_path.is_empty(): save_dialog.popup_centered_ratio(.75)
		else: save_level_file(loaded_path)
	)
	editor_panel._button(row,"另存",func(): save_dialog.popup_centered_ratio(.75))
	playtest_button = editor_panel._button(row,"试运行",playtest)
	open_dialog = _file_dialog(FileDialog.FILE_MODE_OPEN_FILE)
	open_dialog.file_selected.connect(func(path: String): call_deferred("load_level_file",path))
	save_dialog = _file_dialog(FileDialog.FILE_MODE_SAVE_FILE)
	save_dialog.current_file = loaded_path.get_file() if not loaded_path.is_empty() else "custom_level.tres"
	save_dialog.file_selected.connect(save_level_file)
	if get_parent() == get_tree().root:
		get_window().title = "关卡编辑器 · " + level.display_name
	editor_panel.message.text = "%s。选择波次，点敌人图标和出生格即可摆放。" % level.display_name

func _build_settings() -> void:
	settings_overlay = InterfaceSettings.new("EditorSettings")
	settings_button = BookPopup.settings_entry("EditorSettingsButton", func(): settings_overlay.open(preferences_path))
	settings_button.position = Vector2(20, 12)
	settings_button.size = settings_button.custom_minimum_size
	settings_button.z_index = 62
	add_child(settings_button)
	settings_overlay.mount(self)

func _fit() -> void:
	super._fit()
	if not is_instance_valid(editor_panel) or not editor_panel.is_visible_in_tree() or editor_panel.collapsed: return
	# 展开的工具栏占用右侧空间。平移编辑视角，让画笔能点到棋盘的外列。
	var factor := display.size.x / float(view.size.x)
	var zoom := _resting_view.get_scale().x
	var half_width := Board.BOUNDS.size.x * zoom * 0.5
	var panel_left := (editor_panel.position.x - display.position.x) / factor
	var center_x := (_resting_view * Board.CENTER).x
	var right_limit := maxf(frame_size.x * zoom * 0.5, panel_left - half_width - EDGE_PADDING)
	_resting_view.origin.x -= maxf(0.0, ceilf(center_x - right_limit))
	set_result_shake(_result_shake)

func _file_dialog(mode: FileDialog.FileMode) -> FileDialog:
	var dialog := FileDialog.new()
	dialog.file_mode = mode
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.filters = PackedStringArray(["*.tres ; Godot 关卡资源"])
	dialog.current_dir = ProjectSettings.globalize_path(loaded_path.get_base_dir() if not loaded_path.is_empty() else "res://levels")
	add_child(dialog)
	return dialog

func _filter_editor_input(event: InputEvent) -> bool:
	if is_instance_valid(equipment_panel): return true
	if open_dialog.visible or save_dialog.visible or settings_overlay.visible: return true
	if event is InputEventMouse and settings_button.get_global_rect().has_point(event.position): return true
	editor_panel.handle_input(event)
	return true

func open_playtest_equipment() -> void:
	if is_instance_valid(equipment_panel) or is_instance_valid(playtest_scene): return
	var character := PlaytestKit.character_id_for(editor_panel.inspected_party)
	editor_panel.set_editing(false)
	playtest_kit.sync_draft_weapons()
	equipment_panel = Equipment.new()
	equipment_panel.expedition = playtest_kit
	equipment_panel.preferred_character = character
	equipment_panel.preferences_path = preferences_path
	equipment_panel.closed.connect(_close_playtest_equipment)
	add_child(equipment_panel)

func _close_playtest_equipment() -> void:
	remove_child(equipment_panel)
	equipment_panel.queue_free()
	equipment_panel = null
	editor_panel.sync_from_interaction()

func _store_wave() -> void:
	if active_wave == 1:
		level.units = interaction.roster.serialize_entries()
	elif level.reinforcement_waves.has(active_wave) or not interaction.roster.records.is_empty():
		level.reinforcement_waves[active_wave] = interaction.roster.serialize_entries()

func select_wave(wave: int, keep_focus := false) -> void:
	if wave == active_wave or wave < 1 or is_instance_valid(playtest_scene): return
	if editor_panel.wave_picker.get_item_index(wave) < 0: return
	editor_panel.set_editing(false, keep_focus)
	_store_wave()
	editor_panel.inspected = null
	editor_panel.inspected_party = ""
	for unit: Node2D in interaction.roster.records.keys():
		unit.hide()
		interaction.roster.remove(unit)
	active_wave = wave
	var entries: Array[Dictionary] = []
	entries.assign(level.units if wave == 1 else level.reinforcement_waves.get(wave, []))
	interaction.roster.load_entries(entries)
	editor_panel._refresh_wave_choices(editor_panel.turn_limit_spin.value)
	editor_panel.sync_from_interaction()

func capture_level() -> Resource:
	# 保存或试玩时，先提交正在输入的值。用步进按钮修改的数值已经生效。
	var focus := get_viewport().gui_get_focus_owner()
	if focus != null and editor_panel.is_ancestor_of(focus):
		if focus is LineEdit and focus.get_parent() is SpinBox:
			(focus.get_parent() as SpinBox).apply()
		focus.release_focus()
	_store_wave()
	var snapshot: Resource = level.duplicate(true)
	snapshot.format_version = 2
	snapshot.level_id = level.level_id
	snapshot.turn_limit = int(editor_panel.turn_limit_spin.value)
	snapshot.cells = view.get_child(0).state.cells.duplicate(true)
	snapshot.treasure_chests = view.get_child(0).state.chests.duplicate(true)
	for wave: int in snapshot.reinforcement_waves.keys():
		if wave > snapshot.turn_limit and snapshot.reinforcement_waves[wave].is_empty():
			snapshot.reinforcement_waves.erase(wave)
	snapshot.player_party = party_config.duplicate(true)
	snapshot.playtest_inventory = playtest_kit.saved_configuration()
	return snapshot

func save_level_file(path: String) -> bool:
	var snapshot := capture_level()
	last_file_errors = Files.write(snapshot,path)
	if last_file_errors.is_empty():
		loaded_path = path
		save_dialog.current_path = ProjectSettings.globalize_path(path)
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
	if snapshot.enabled_party().is_empty(): last_file_errors.append("请至少勾选一名出战角色，再开始试运行。")
	if not last_file_errors.is_empty():
		editor_panel.message.text = "\n".join(last_file_errors)
		return null
	var battle: Control = BattleScene.instantiate()
	battle.level = snapshot
	battle.preview_setup = playtest_kit.battle_setup()
	return battle

func playtest() -> void:
	if is_instance_valid(playtest_scene) or is_instance_valid(equipment_panel) or _battle_is_animating(interaction): return
	var battle := create_playtest()
	if battle == null: return
	ScreenFade.begin(self)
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
	# 试玩副本自行播放光幕升起；部署标记只由部署控制器切换。
	battle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	battle.battle_ui_created.connect(_bind_playtest_hud)
	_bind_playtest_hud(battle.get_node("AttackInteraction"))
	battle.start_deployment(true)

func _bind_playtest_hud(play_ui: Control) -> void:
	play_ui.turn_hud.preferences_path = preferences_path
	return_to_editor_button = play_ui.add_return_button("ReturnToEditorButton", "返回编辑", func(): call_deferred("stop_playtest"))
	play_ui.goblin_phase.changed.connect(_refresh_return_button)

func _battle_is_animating(ui: Control) -> bool:
	if ui.combat.busy or ui.goblin_phase.busy or ui.goblin_phase.advancing: return true
	if ui.host.transfer_fx != null and ui.host.transfer_fx.running: return true
	for unit in ui.roster.records:
		if unit.anim_state == "walk": return true
	return false

func _refresh_return_button() -> void:
	return_to_editor_button.disabled = _battle_is_animating(playtest_scene.get_node("AttackInteraction"))

func _process(delta: float) -> void:
	if is_instance_valid(playtest_scene):
		_refresh_return_button()
		return
	super._process(delta)
	if is_instance_valid(playtest_button): playtest_button.disabled = _battle_is_animating(interaction)

func stop_playtest() -> void:
	if not is_instance_valid(playtest_scene) or _battle_is_animating(playtest_scene.get_node("AttackInteraction")): return
	ScreenFade.begin(self)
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
