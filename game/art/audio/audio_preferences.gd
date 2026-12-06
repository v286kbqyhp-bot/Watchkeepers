extends Node
## 音乐和未来的音效分别接入各自的混音总线。

const PATH := "user://watchkeepers-display.cfg"
const MUSIC := &"Music"
const SFX := &"SFX"
const SECTION := "audio"
const MUSIC_KEY := "music_percent"
const SFX_KEY := "sfx_percent"


func _ready() -> void:
	var config := ConfigFile.new()
	if config.load(PATH) == OK:
		apply(config)


static func apply(config: ConfigFile) -> void:
	set_percent(MUSIC, _read_percent(config, MUSIC_KEY))
	set_percent(SFX, _read_percent(config, SFX_KEY))


static func percent(bus: StringName) -> int:
	var index := AudioServer.get_bus_index(bus)
	return 0 if AudioServer.is_bus_mute(index) else roundi(AudioServer.get_bus_volume_linear(index) * 100.0)


static func set_percent(bus: StringName, value: int) -> void:
	var index := AudioServer.get_bus_index(bus)
	var bounded := clampi(value, 0, 100)
	AudioServer.set_bus_volume_linear(index, maxf(0.001, bounded / 100.0))
	AudioServer.set_bus_mute(index, bounded == 0)


static func _read_percent(config: ConfigFile, key: String) -> int:
	var value: Variant = config.get_value(SECTION, key, 100)
	return clampi(int(value), 0, 100) if value is int else 100
