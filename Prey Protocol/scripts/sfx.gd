class_name GameSFX
extends Node

@export_range(0.0, 1.0, 0.05) var master_volume: float = 0.55
@export var player_pool_size: int = 12

var _players: Array[AudioStreamPlayer] = []
var _cursor: int = 0
var _sounds: Dictionary = {}

func _ready() -> void:
	add_to_group("sfx")
	for index in player_pool_size:
		var audio_player := AudioStreamPlayer.new()
		add_child(audio_player)
		_players.append(audio_player)
	_sounds = {
		&"sidearm": _make_tone(720.0, 0.045, 0.34, 0.25),
		&"repeater": _make_tone(980.0, 0.028, 0.25, 0.18),
		&"cannon": _make_tone(150.0, 0.12, 0.65, 0.55),
		&"marksman": _make_tone(420.0, 0.09, 0.55, 0.35),
		&"hit": _make_tone(240.0, 0.035, 0.2, 0.8),
		&"hurt": _make_tone(105.0, 0.18, 0.7, 0.7),
		&"material": _make_tone(1180.0, 0.055, 0.2, 0.05),
		&"crate": _make_tone(620.0, 0.13, 0.35, 0.15),
		&"level": _make_tone(880.0, 0.22, 0.35, 0.05),
		&"wave": _make_tone(520.0, 0.3, 0.45, 0.08),
		&"purchase": _make_tone(760.0, 0.12, 0.3, 0.1),
	}

func play_weapon(style: StringName) -> void:
	play_sound(style if _sounds.has(style) else &"sidearm", randf_range(0.96, 1.04))

func play_hit() -> void:
	play_sound(&"hit", randf_range(0.9, 1.1))

func play_hurt() -> void:
	play_sound(&"hurt")

func play_material() -> void:
	play_sound(&"material", randf_range(0.96, 1.08))

func play_crate() -> void:
	play_sound(&"crate")

func play_level() -> void:
	play_sound(&"level")

func play_wave() -> void:
	play_sound(&"wave")

func play_purchase() -> void:
	play_sound(&"purchase")

func play_sound(sound_id: StringName, pitch: float = 1.0) -> void:
	if _players.is_empty() or not _sounds.has(sound_id):
		return
	var audio_player := _players[_cursor]
	_cursor = (_cursor + 1) % _players.size()
	audio_player.stop()
	audio_player.stream = _sounds[sound_id]
	audio_player.pitch_scale = pitch
	audio_player.volume_db = linear_to_db(maxf(master_volume, 0.001))
	audio_player.play()

func _make_tone(frequency: float, duration: float, amplitude: float, noise: float) -> AudioStreamWAV:
	const MIX_RATE := 22050
	var frame_count := maxi(1, int(duration * MIX_RATE))
	var bytes := PackedByteArray()
	bytes.resize(frame_count * 2)
	for frame in frame_count:
		var progress := float(frame) / float(frame_count)
		var envelope := pow(1.0 - progress, 2.0)
		var sine := sin(TAU * frequency * float(frame) / float(MIX_RATE))
		var noisy := randf_range(-1.0, 1.0) * noise
		var sample := clampi(int((sine * (1.0 - noise) + noisy) * amplitude * envelope * 32767.0), -32768, 32767)
		bytes.encode_s16(frame * 2, sample)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = bytes
	return stream
