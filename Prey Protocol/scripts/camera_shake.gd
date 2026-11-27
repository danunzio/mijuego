class_name CameraShake
extends Camera2D

@export var maximum_offset: float = 18.0

var _strength: float = 0.0
var _duration: float = 0.2
var _time_left: float = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func shake(strength: float, duration: float = 0.18) -> void:
	_strength = minf(maxf(_strength, strength), maximum_offset)
	_duration = maxf(duration, 0.01)
	_time_left = _duration

func _process(delta: float) -> void:
	if _time_left <= 0.0:
		offset = Vector2.ZERO
		return
	_time_left = maxf(_time_left - delta, 0.0)
	var falloff := _time_left / _duration
	offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _strength * falloff
	if _time_left <= 0.0:
		offset = Vector2.ZERO
