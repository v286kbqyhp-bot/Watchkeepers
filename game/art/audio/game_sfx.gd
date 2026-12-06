extends RefCounted
## 作者选定的宣传片音效；由真实游戏事件触发，统一走已有 SFX 音量。

const STREAMS := {
	&"emergence": preload("res://art/audio/promo_sfx/emergence.wav"),
	&"staff_release": preload("res://art/audio/promo_sfx/staff_release.wav"),
	&"staff_impact": preload("res://art/audio/promo_sfx/staff_impact.wav"),
	&"spell_contact": preload("res://art/audio/promo_sfx/spell_contact.wav"),
	&"arrow": preload("res://art/audio/promo_sfx/arrow.wav"),
	&"weapon_hit": preload("res://art/audio/promo_sfx/weapon_hit.wav"),
	&"forge": preload("res://art/audio/promo_sfx/forge.wav"),
	&"purchase": preload("res://art/audio/promo_sfx/purchase.wav"),
	&"heavy_land": preload("res://art/audio/promo_sfx/heavy_land.wav"),
}
const BUS := &"SFX"
const GROUP := &"game_sfx_players"


static func play(host: Node, cue: StringName) -> AudioStreamPlayer:
	if not is_instance_valid(host) or not host.is_inside_tree() or not STREAMS.has(cue):
		return null
	_ensure_bus()
	var player := AudioStreamPlayer.new()
	player.name = "Sfx_" + String(cue)
	player.stream = STREAMS[cue]
	player.bus = BUS
	player.set_meta(&"cue", cue)
	host.add_child(player)
	player.add_to_group(GROUP)
	player.finished.connect(player.queue_free)
	player.play()
	return player


static func _ensure_bus() -> void:
	var index := AudioServer.get_bus_index(BUS)
	if index < 0:
		AudioServer.add_bus()
		index = AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, BUS)
		AudioServer.set_bus_send(index, &"Master")
	# Several holes may open together. Preserve the user's volume/mute while
	# limiting the combined effects before they reach the master bus.
	for i in AudioServer.get_bus_effect_count(index):
		if AudioServer.get_bus_effect(index, i).resource_name == "GameSfxLimiter":
			return
	var limiter := AudioEffectLimiter.new()
	limiter.resource_name = "GameSfxLimiter"
	limiter.ceiling_db = -1.0
	AudioServer.add_bus_effect(index, limiter)
