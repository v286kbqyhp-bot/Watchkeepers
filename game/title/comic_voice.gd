extends Node
## Connected syllables, independent of letter count; punctuation supplies phrase endings.
## Method reference and authored sound sources: art/prologue/SOURCES.md.
signal syllable_played(voice: int, kind: String, resource: String)
const BANK_PATH := "res://title/art/prologue/syllables/banks.json"
var banks: Array = []
var player: AudioStreamPlayer
var current_voice := -1
var speaking := false
var ending_pending := false
var cooldown := 0.0
var last_sample := ""
var quick_count := 0
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	banks = JSON.parse_string(FileAccess.get_file_as_string(BANK_PATH))
	player = AudioStreamPlayer.new()
	player.volume_db = -3.0
	add_child(player)
	rng.randomize()

func speak(voice: int) -> void:
	if voice != current_voice:
		stop()
		current_voice = voice
		quick_count = 0
	speaking = true
	ending_pending = false

func conclude() -> void:
	if speaking:
		ending_pending = true
		speaking = false

func stop() -> void:
	speaking = false
	ending_pending = false
	cooldown = 0.0
	last_sample = ""
	current_voice = -1
	if player: player.stop()

func _process(delta: float) -> void:
	cooldown -= delta
	if cooldown > 0.0 or current_voice < 0: return
	if not speaking and not ending_pending: return
	var kind := "quick"
	if ending_pending:
		kind = "ending"
		ending_pending = false
	elif quick_count >= 3 and rng.randf() < 0.23:
		kind = "emphasis"
		quick_count = 0
	else:
		quick_count += 1
	var candidates: Array = banks[current_voice][kind].duplicate()
	candidates.erase(last_sample)
	var sample: String = candidates[rng.randi_range(0, candidates.size()-1)]
	last_sample = sample
	player.stream = load(sample)
	player.pitch_scale = 1.0
	player.play()
	# A short connected gap, rather than the previous fixed 270 ms metronome.
	cooldown = player.stream.get_length() + rng.randf_range(0.014, 0.033)
	syllable_played.emit(current_voice, kind, sample)
