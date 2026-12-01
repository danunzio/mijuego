class_name CameraShake
extends Camera2D

@export var maximum_offset: float = 10.0
@export var shake_enabled: bool = true
@export_range(0.0, 2.0, 0.05) var maximum_rotation_degrees: float = 0.35
@export_range(20.0, 80.0, 1.0) var vibration_frequency: float = 48.0

var _strength: float = 0.0
var _duration: float = 0.2
var _time_left: float = 0.0
var _vibration_time: float = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func shake(strength: float, duration: float = 0.18) -> void:
	if not shake_enabled:
		return
	_strength = minf(maxf(_strength, strength), maximum_offset)
	_duration = maxf(duration, 0.01)
	_time_left = _duration

func _process(delta: float) -> void:
	if not shake_enabled:
		offset = Vector2.ZERO
		rotation = 0.0
		return
	if _time_left <= 0.0:
		offset = Vector2.ZERO
		rotation = 0.0
		return
	_vibration_time += delta
	_time_left = maxf(_time_left - delta, 0.0)
	var falloff := pow(_time_left / _duration, 1.6)
	var phase := _vibration_time * vibration_frequency
	offset = Vector2(sin(phase * 1.13), sin(phase * 1.71 + 1.4)) * _strength * falloff
	rotation = deg_to_rad(maximum_rotation_degrees) * sin(phase * 0.83 + 0.7) * minf(_strength / maximum_offset, 1.0) * falloff
	if _time_left <= 0.0:
		offset = Vector2.ZERO
		rotation = 0.0
