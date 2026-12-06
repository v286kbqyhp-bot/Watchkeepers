extends "res://camp/camp_scene.gd"
## 新游戏读完两页漫画直接部署第一关；继续仍恢复营地整备。

const Checkpoint := preload("res://title/camp_checkpoint.gd")
const TitleMenu := preload("res://title/title_menu.gd")

var checkpoint_path := "user://watchkeepers-camp.save"
var _initial_camp: Dictionary
var _saved_camp: Dictionary
var _playing := false
var _save_pending := false
@onready var title_menu: TitleMenu = $TitleMenu
@onready var _cover_music: AudioStreamPlayer = $CoverMusic


func _ready() -> void:
	super._ready()
	get_window().title = "守望者 · WATCHKEEPERS"
	_initial_camp = Checkpoint.capture(self)
	title_menu.new_game_requested.connect(_request_new_game)
	title_menu.replace_requested.connect(_new_game)
	title_menu.continue_requested.connect(_continue_game)
	title_menu.prologue_finished.connect(_finish_prologue)
	title_menu.prologue_cancelled.connect(_show_title)
	title_menu.quit_requested.connect(get_tree().quit)
	title_menu.setup(preferences_path)
	title_menu.prologue_settings.navigation_provider = _settings_navigation
	_show_title()


func _show_title() -> void:
	if _playing or title_menu.in_prologue(): ScreenFade.begin(self)
	_playing = false
	ui_stage.hide()
	if title_menu.use_pixel_poster:
		camp_world.hide()
		set_process(false)
	hovered_hero_id = ""
	_sync_hero_modulates()
	title_menu.show()
	_saved_camp = Checkpoint.read_slot(checkpoint_path, _initial_camp)
	var unreadable := _saved_camp.is_empty() and FileAccess.file_exists(checkpoint_path)
	title_menu.show_commands(not _saved_camp.is_empty(), "无法读取营地存档。" if unreadable else "")
	if not _cover_music.playing:
		_cover_music.play()


func _request_new_game() -> void:
	if _playing or title_menu.in_prologue(): return
	if FileAccess.file_exists(checkpoint_path):
		title_menu.confirm_overwrite()
	else:
		_new_game()


func _new_game() -> void:
	if _playing or title_menu.in_prologue(): return
	var fresh := _initial_camp.duplicate(true)
	fresh.reward_rng = RandomNumberGenerator.new().state
	if Checkpoint.write_slot(checkpoint_path, fresh) != OK:
		title_menu.show_commands(not _saved_camp.is_empty(), "未能写入营地存档，请检查磁盘空间和写入权限。")
		return
	_saved_camp = fresh
	if title_menu.begin_prologue():
		_cover_music.stop()
	else:
		_enter_camp(fresh, true)


func _finish_prologue() -> void:
	_enter_camp(_saved_camp, true)


func _continue_game() -> void:
	if _playing or title_menu.in_prologue(): return
	var data := Checkpoint.read_slot(checkpoint_path, _initial_camp)
	if data.is_empty():
		title_menu.show_commands(false, "无法读取营地存档。")
		return
	_enter_camp(data)


func _enter_camp(data: Dictionary, first_battle := false) -> void:
	ScreenFade.begin(self)
	_cover_music.stop()
	Checkpoint.restore(self, data)
	_saved_camp = data
	_battle_receipt.clear()
	toast_timer = 0
	toast_panel.hide()
	title_menu.hide()
	camp_world.visible = not first_battle
	set_process(not first_battle)
	ui_stage.visible = not first_battle
	_refresh_all()
	_playing = true
	if first_battle:
		var result := attempt_depart()
		if result != OK:
			_playing = false
			title_menu.show()
			title_menu.show_commands(true, "第一关暂时无法开始，请检查出战配置。")
	else:
		nav_buttons[0].grab_focus()


func close_subscene() -> void:
	var returning := active_subscene_kind == "battle"
	super.close_subscene()
	if returning and _playing:
		camp_world.show()
		set_process(true)


func _is_overlay_open() -> bool:
	return (is_instance_valid(title_menu) and title_menu.visible) or super._is_overlay_open()


func _refresh_all() -> void:
	super._refresh_all()
	# 一次回营或交易可能连续调整多项装备和余额，在整次操作结束后保存。
	if _playing and not _save_pending:
		_save_pending = true
		_flush_pending.call_deferred()


func _flush_pending() -> void:
	if _save_pending and _playing:
		_save_checkpoint()


func _save_checkpoint() -> bool:
	_save_pending = false
	var data := Checkpoint.capture(self)
	if data == _saved_camp and FileAccess.file_exists(checkpoint_path):
		return true
	if Checkpoint.write_slot(checkpoint_path, data) != OK:
		_show_toast("营地进度未能保存，请检查磁盘空间和写入权限。")
		return false
	_saved_camp = data
	return true


func _unhandled_input(event: InputEvent) -> void:
	if not title_menu.visible:
		super._unhandled_input(event)
	elif event.is_action_pressed(&"ui_cancel"):
		title_menu.cancel()
		get_viewport().set_input_as_handled()


func _settings_navigation() -> Dictionary:
	var actions := super._settings_navigation()
	if not _playing: actions.camp = Callable()
	return actions


func _return_to_main_menu() -> void:
	if _playing and not _save_checkpoint(): return
	ScreenFade.begin(self)
	# 返回标题与关闭窗口一样，只保存营地状态；未回营的战斗不在这里结算。
	_close_modal()
	for child in subscene_host.get_children(): child.queue_free()
	active_subscene = null
	active_subscene_kind = ""
	subscene_host.hide()
	expedition.return_to_camp()
	_battle_receipt.clear()
	_reinforcement_party.clear()
	_show_title()


func _quit_game() -> void:
	if not _playing or _save_checkpoint(): get_tree().quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and _playing and is_node_ready():
		_save_checkpoint()
