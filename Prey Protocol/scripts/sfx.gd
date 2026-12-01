class_name GameSFX
extends Node

@export_category("Mix")
@export_range(0.0, 1.0, 0.05) var master_volume: float = 0.62
@export_range(8, 32, 1) var player_pool_size: int = 18
@export_range(0.0, 1.0, 0.05) var weapon_volume: float = 0.78
@export_range(0.0, 1.0, 0.05) var impact_volume: float = 0.55
@export_range(0.0, 1.0, 0.05) var interface_volume: float = 0.82

var _players: Array[AudioStreamPlayer] = []
var _cursor: int = 0
var _sounds: Dictionary = {}
var _last_played_ms: Dictionary = {}
var _synth_rng := RandomNumberGenerator.new()
var _runtime_rng := RandomNumberGenerator.new()

func _ready() -> void:
	add_to_group("sfx")
	_synth_rng.seed = 0x50524559
	_runtime_rng.randomize()
	for index in player_pool_size:
		var audio_player := AudioStreamPlayer.new()
		add_child(audio_player)
		_players.append(audio_player)
	_build_sound_bank()

func _build_sound_bank() -> void:
	_sounds = {
		&"sidearm": _make_layered([
			_layer(920.0, 430.0, 0.085, 0.42, 0.02, &"square"),
			_layer(210.0, 120.0, 0.10, 0.30, 0.02, &"sine"),
			_layer(1800.0, 700.0, 0.025, 0.22, 0.72, &"noise"),
		], 0.11),
		&"repeater": _make_layered([
			_layer(1450.0, 820.0, 0.042, 0.30, 0.02, &"square"),
			_layer(260.0, 150.0, 0.055, 0.16, 0.05, &"sine"),
			_layer(2200.0, 1100.0, 0.018, 0.18, 0.82, &"noise"),
		], 0.065),
		&"smg": _make_layered([
			_layer(1750.0, 920.0, 0.034, 0.25, 0.04, &"square"),
			_layer(310.0, 175.0, 0.044, 0.14, 0.05, &"sine"),
			_layer(2600.0, 1200.0, 0.015, 0.16, 0.88, &"noise"),
		], 0.052),
		&"shotgun": _make_layered([
			_layer(120.0, 48.0, 0.25, 0.72, 0.02, &"sine"),
			_layer(84.0, 38.0, 0.20, 0.48, 0.04, &"square"),
			_layer(900.0, 100.0, 0.11, 0.62, 0.86, &"noise"),
		], 0.28),
		&"cannon": _make_layered([
			_layer(145.0, 54.0, 0.23, 0.68, 0.02, &"sine"),
			_layer(72.0, 42.0, 0.28, 0.46, 0.01, &"square"),
			_layer(520.0, 90.0, 0.14, 0.55, 0.72, &"noise"),
		], 0.30),
		&"marksman": _make_layered([
			_layer(760.0, 180.0, 0.14, 0.52, 0.03, &"square"),
			_layer(190.0, 92.0, 0.18, 0.42, 0.03, &"sine"),
			_layer(2400.0, 500.0, 0.035, 0.32, 0.76, &"noise"),
		], 0.20),
		&"enemy_shot": _make_layered([
			_layer(330.0, 125.0, 0.16, 0.38, 0.10, &"triangle"),
			_layer(880.0, 260.0, 0.08, 0.22, 0.48, &"noise"),
		], 0.18),
		&"hit": _make_layered([
			_layer(310.0, 170.0, 0.055, 0.24, 0.12, &"triangle"),
			_layer(1200.0, 420.0, 0.035, 0.22, 0.86, &"noise"),
		], 0.075),
		&"kill": _make_layered([
			_layer(240.0, 78.0, 0.13, 0.42, 0.08, &"triangle"),
			_layer(1500.0, 260.0, 0.065, 0.28, 0.78, &"noise"),
		], 0.16),
		&"heal": _make_layered([
			_layer(520.0, 920.0, 0.16, 0.20, 0.01, &"sine"),
			_layer(780.0, 1260.0, 0.18, 0.15, 0.01, &"sine", 0.06),
		], 0.25),
		&"armor": _make_layered([
			_layer(420.0, 210.0, 0.09, 0.28, 0.03, &"square"),
			_layer(1900.0, 800.0, 0.045, 0.16, 0.72, &"noise"),
		], 0.12),
		&"hurt": _make_layered([
			_layer(155.0, 72.0, 0.24, 0.64, 0.08, &"square"),
			_layer(430.0, 115.0, 0.14, 0.34, 0.44, &"noise"),
		], 0.28),
		&"material": _make_layered([
			_layer(1050.0, 1420.0, 0.075, 0.25, 0.01, &"sine"),
			_layer(1580.0, 1940.0, 0.065, 0.14, 0.01, &"sine", 0.022),
		], 0.11),
		&"crate": _make_layered([
			_layer(360.0, 170.0, 0.20, 0.42, 0.16, &"triangle"),
			_layer(980.0, 1360.0, 0.12, 0.18, 0.02, &"sine", 0.08),
		], 0.25),
		&"level": _make_layered([
			_layer(660.0, 760.0, 0.13, 0.24, 0.01, &"sine"),
			_layer(880.0, 1020.0, 0.15, 0.24, 0.01, &"sine", 0.09),
			_layer(1320.0, 1560.0, 0.20, 0.20, 0.01, &"sine", 0.18),
		], 0.42),
		&"wave": _make_layered([
			_layer(260.0, 390.0, 0.36, 0.34, 0.02, &"triangle"),
			_layer(520.0, 780.0, 0.32, 0.22, 0.01, &"sine", 0.12),
			_layer(1040.0, 1170.0, 0.22, 0.14, 0.01, &"sine", 0.25),
		], 0.55),
		&"purchase": _make_layered([
			_layer(620.0, 820.0, 0.10, 0.25, 0.01, &"sine"),
			_layer(920.0, 1180.0, 0.12, 0.22, 0.01, &"sine", 0.075),
		], 0.21),
		&"ui_move": _make_layered([
			_layer(520.0, 680.0, 0.045, 0.13, 0.01, &"sine"),
		], 0.055),
	}

func play_weapon(style: StringName) -> void:
	var sound_id := style if _sounds.has(style) else &"sidearm"
	play_sound(sound_id, _runtime_rng.randf_range(0.965, 1.035), weapon_volume)

func play_enemy_shot() -> void:
	play_sound(&"enemy_shot", _runtime_rng.randf_range(0.94, 1.06), weapon_volume * 0.72, 55)

func play_hit() -> void:
	play_sound(&"hit", _runtime_rng.randf_range(0.9, 1.1), impact_volume, 24)

func play_kill() -> void:
	play_sound(&"kill", _runtime_rng.randf_range(0.94, 1.06), impact_volume * 0.9, 45)

func play_heal() -> void:
	play_sound(&"heal", 1.0, interface_volume * 0.75, 80)

func play_armor() -> void:
	play_sound(&"armor", _runtime_rng.randf_range(0.97, 1.03), impact_volume * 0.75, 70)

func play_hurt() -> void:
	play_sound(&"hurt", _runtime_rng.randf_range(0.97, 1.03), 1.0, 90)

func play_material() -> void:
	play_sound(&"material", _runtime_rng.randf_range(0.96, 1.08), interface_volume * 0.72, 28)

func play_crate() -> void:
	play_sound(&"crate", 1.0, interface_volume, 80)

func play_level() -> void:
	play_sound(&"level", 1.0, interface_volume, 120)

func play_wave() -> void:
	play_sound(&"wave", 1.0, interface_volume, 180)

func play_purchase() -> void:
	play_sound(&"purchase", _runtime_rng.randf_range(0.98, 1.02), interface_volume, 70)

func play_ui_move() -> void:
	play_sound(&"ui_move", 1.0, interface_volume * 0.38, 45)

func play_sound(sound_id: StringName, pitch: float = 1.0, gain: float = 1.0, cooldown_ms: int = 0) -> void:
	if _players.is_empty() or not _sounds.has(sound_id):
		return
	var now := Time.get_ticks_msec()
	var last := int(_last_played_ms.get(sound_id, -1000000))
	if now - last < cooldown_ms:
		return
	_last_played_ms[sound_id] = now
	var audio_player := _next_player()
	audio_player.stop()
	audio_player.stream = _sounds[sound_id]
	audio_player.pitch_scale = pitch
	audio_player.volume_db = linear_to_db(maxf(master_volume * gain, 0.001))
	audio_player.play()

func _next_player() -> AudioStreamPlayer:
	for player in _players:
		if not player.playing:
			return player
	var player := _players[_cursor]
	_cursor = (_cursor + 1) % _players.size()
	return player

func _layer(start_frequency: float, end_frequency: float, duration: float, amplitude: float, noise: float, waveform: StringName, delay: float = 0.0) -> Dictionary:
	return {
		"start": start_frequency, "end": end_frequency, "duration": duration,
		"amplitude": amplitude, "noise": noise, "waveform": waveform, "delay": delay,
	}

func _make_layered(layers: Array[Dictionary], total_duration: float) -> AudioStreamWAV:
	const MIX_RATE := 32000
	var frame_count := maxi(1, int(total_duration * MIX_RATE))
	var bytes := PackedByteArray()
	bytes.resize(frame_count * 2)
	for frame in frame_count:
		var time := float(frame) / float(MIX_RATE)
		var mixed := 0.0
		for layer in layers:
			var local_time := time - float(layer["delay"])
			var duration := float(layer["duration"])
			if local_time < 0.0 or local_time >= duration:
				continue
			var progress := local_time / maxf(duration, 0.001)
			var attack := minf(local_time / 0.004, 1.0)
			var envelope := attack * pow(1.0 - progress, 2.2)
			var start_frequency := float(layer["start"])
			var frequency_delta := float(layer["end"]) - start_frequency
			var phase := TAU * (start_frequency * local_time + 0.5 * frequency_delta * local_time * local_time / duration)
			var sine := sin(phase)
			var wave := sine
			match StringName(layer["waveform"]):
				&"square": wave = 1.0 if sine >= 0.0 else -1.0
				&"triangle": wave = asin(sine) * 2.0 / PI
				&"noise": wave = _synth_rng.randf_range(-1.0, 1.0)
			var noise_amount := float(layer["noise"])
			if StringName(layer["waveform"]) != &"noise" and noise_amount > 0.0:
				wave = lerpf(wave, _synth_rng.randf_range(-1.0, 1.0), noise_amount)
			mixed += wave * float(layer["amplitude"]) * envelope
		var saturated := tanh(mixed * 1.35) * 0.86
		bytes.encode_s16(frame * 2, clampi(int(saturated * 32767.0), -32768, 32767))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = bytes
	return stream
