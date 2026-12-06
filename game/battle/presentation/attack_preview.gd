extends PanelContainer
## 战斗与战备共用实录播放。尺寸和布局由宿主决定。

var content: Node
var _effect: PackedScene
var _recording := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	visibility_changed.connect(_sync_playback)
	hide()


func set_source(effect: PackedScene, recording: String) -> void:
	if _effect == effect and _recording == recording:
		return
	_effect = effect
	_recording = recording
	if is_instance_valid(content):
		remove_child(content)
		content.queue_free()
		content = null
	if effect != null:
		content = effect.instantiate()
	elif not recording.is_empty():
		var player := VideoStreamPlayer.new()
		player.expand = true
		player.loop = true
		player.mouse_filter = Control.MOUSE_FILTER_IGNORE
		player.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		player.stream = load(recording)
		content = player
	if content != null:
		add_child(content)
	visible = is_instance_valid(content)
	_sync_playback()


func _sync_playback() -> void:
	var player := content as VideoStreamPlayer
	if player == null:
		return
	if is_visible_in_tree() and player.stream != null:
		if not player.is_playing():
			player.play()
	elif player.is_playing():
		player.stop()
