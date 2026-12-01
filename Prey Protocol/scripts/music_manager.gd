extends Node

## Música procedural original. Dos bucles cortos y sobrios, generados una sola
## vez al iniciar, evitan dependencias y archivos de audio externos.

const MIX_RATE := 16000
const TRACK_SECONDS := 8.0

var _player: AudioStreamPlayer
var _tracks: Dictionary = {}
var _current_mode: StringName = &""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player = AudioStreamPlayer.new()
	add_child(_player)
	_tracks[&"menu"] = _build_track(false)
	_tracks[&"combat"] = _build_track(true)
	var save := get_node_or_null("/root/SaveData")
	set_volume(float(save.music_volume) if save else 0.45)
	set_mode(&"menu")

func set_mode(mode: StringName) -> void:
	if mode == _current_mode or not _tracks.has(mode):
		return
	_current_mode = mode
	_player.stop()
	_player.stream = _tracks[mode]
	_player.play()

func set_volume(value: float) -> void:
	if _player:
		_player.volume_db = linear_to_db(maxf(clampf(value, 0.0, 1.0), 0.001))

func _build_track(combat: bool) -> AudioStreamWAV:
	var frame_count := int(TRACK_SECONDS * MIX_RATE)
	var bytes := PackedByteArray()
	bytes.resize(frame_count * 2)
	var tempo := 126.0 if combat else 82.0
	var beat_length := 60.0 / tempo
	var bass_notes := [55.0, 65.41, 73.42, 49.0] if combat else [55.0, 61.74, 65.41, 49.0]
	var lead_notes := [220.0, 261.63, 293.66, 196.0, 246.94, 293.66, 329.63, 220.0]
	for frame in frame_count:
		var time := float(frame) / MIX_RATE
		var beat := int(time / beat_length)
		var beat_phase := fmod(time, beat_length) / beat_length
		var bass_frequency: float = bass_notes[(beat / 2) % bass_notes.size()]
		var bass := sin(TAU * bass_frequency * time) * 0.18
		bass += sin(TAU * bass_frequency * 2.0 * time) * 0.045
		var pulse_env := pow(1.0 - beat_phase, 2.4)
		var pulse := sin(TAU * lead_notes[beat % lead_notes.size()] * time) * pulse_env * (0.10 if combat else 0.055)
		var sub_pulse := sin(TAU * 46.25 * time) * pow(1.0 - fmod(time, beat_length * 2.0) / (beat_length * 2.0), 4.0) * (0.12 if combat else 0.04)
		var pad := (sin(TAU * 110.0 * time) + sin(TAU * 164.81 * time)) * (0.025 if combat else 0.045)
		var fade := minf(time / 0.18, 1.0) * minf((TRACK_SECONDS - time) / 0.18, 1.0)
		var sample := tanh((bass + pulse + sub_pulse + pad) * fade * 1.15) * 0.72
		bytes.encode_s16(frame * 2, clampi(int(sample * 32767.0), -32768, 32767))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = frame_count
	stream.data = bytes
	return stream
