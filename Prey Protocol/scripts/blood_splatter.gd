class_name BloodSplatter
extends Node2D

@export var lifetime: float = 0.34
@export var fade_time: float = 0.16

var blood_color: Color = Color("75f05a")
var effect_size: float = 1.0
var persistent: bool = false
var _age: float = 0.0
var _blobs: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()

func setup(color: Color, size: float, is_persistent: bool) -> void:
	blood_color = color
	effect_size = clampf(size, 0.55, 2.2)
	persistent = is_persistent

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_rng.seed = hash(Vector3(global_position.x, global_position.y, float(get_instance_id())))
	add_to_group("blood_decals" if persistent else "blood_effects")
	z_index = -4 if persistent else 6
	_build_pattern()
	queue_redraw()

func _build_pattern() -> void:
	var count := 12 if persistent else 8
	for index in count:
		var angle := _rng.randf_range(0.0, TAU)
		var distance := _rng.randf_range(3.0, 25.0 if persistent else 12.0) * effect_size
		var speed := _rng.randf_range(38.0, 115.0) * effect_size
		_blobs.append({
			"position": Vector2.from_angle(angle) * distance,
			"velocity": Vector2.from_angle(angle) * speed + Vector2(0.0, _rng.randf_range(-25.0, 10.0)),
			"radius": _rng.randf_range(1.4, 5.2) * effect_size,
			"stretch": _rng.randf_range(0.45, 1.4),
		})

func _process(delta: float) -> void:
	if persistent:
		return
	_age += delta
	for blob in _blobs:
		blob["velocity"] = (blob["velocity"] as Vector2) + Vector2(0.0, 230.0) * delta
		blob["position"] = (blob["position"] as Vector2) + (blob["velocity"] as Vector2) * delta
	if _age >= lifetime:
		queue_free()
	else:
		queue_redraw()

func _draw() -> void:
	var alpha := 0.72 if persistent else clampf((lifetime - _age) / maxf(fade_time, 0.01), 0.0, 1.0)
	var dark := blood_color.darkened(0.58)
	dark.a = alpha * 0.72
	var bright := blood_color
	bright.a = alpha
	if persistent:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.45, 0.52))
		draw_circle(Vector2.ZERO, 13.0 * effect_size, dark)
		draw_circle(Vector2.ZERO, 10.5 * effect_size, Color(bright, alpha * 0.62))
		draw_set_transform(Vector2.ZERO)
	for blob in _blobs:
		var position := blob["position"] as Vector2
		var radius := float(blob["radius"])
		var stretch := float(blob["stretch"])
		draw_set_transform(position, (blob["velocity"] as Vector2).angle(), Vector2(stretch, 1.0 / maxf(stretch, 0.2)))
		draw_circle(Vector2.ZERO, radius + 1.2, dark)
		draw_circle(Vector2.ZERO, radius, bright)
		draw_set_transform(Vector2.ZERO)
