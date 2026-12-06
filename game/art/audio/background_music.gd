extends Node
## 非战斗界面共用同一条主菜单曲；跨场景、转场和引导均不断播。
const MENU_TRACK := preload("res://art/audio/title/stories_of_long_ago.ogg")
var menu_player := AudioStreamPlayer.new()
var _battles: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	menu_player.name = "MenuMusic"
	menu_player.stream = MENU_TRACK
	menu_player.bus = &"Music"
	add_child(menu_player)
	menu_player.play()

func enter_battle(player: AudioStreamPlayer) -> void:
	var id := player.get_instance_id()
	if _battles.has(id): return
	_battles[id] = true
	player.tree_exiting.connect(_leave_battle.bind(id), CONNECT_ONE_SHOT)
	# 保留主菜单曲进度，战斗结束回营时从这里继续，不重头播放。
	menu_player.stream_paused = true

func _leave_battle(id: int) -> void:
	_battles.erase(id)
	menu_player.stream_paused = not _battles.is_empty()
