class_name BloodSplatter
extends Node2D

@export var lifetime: float = 0.52
@export var fade_time: float = 0.18

var blood_color: Color = Color("75f05a")
var effect_size: float = 1.0
var persistent: bool = false
var _age: float = 0.0
var _shapes: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


func setup(color: Color, size: float, is_persistent: bool) -> void:
	blood_color = color
	effect_size = clampf(size, 0.55, 2.2)
	persistent = is_persistent


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_rng.seed = hash(Vector3(global_position.x, global_position.y, float(get_instance_id())))
	add_to_group("blood_decals" if persistent else "blood_effects")
	z_index = 0
	_build_pattern()
	queue_redraw()


func _build_pattern() -> void:
	_shapes.append({
		"points": _make_irregular_blob(17.0 if persistent else 9.0, 16),
		"position": Vector2.ZERO,
		"velocity": Vector2.ZERO,
		"rotation": _rng.randf_range(0.0, TAU),
		"kind": 0,
	})

	var arm_count := _rng.randi_range(4, 7) if persistent else _rng.randi_range(3, 5)
	for index in arm_count:
		var angle := TAU * float(index) / float(arm_count) + _rng.randf_range(-0.42, 0.42)
		var direction := Vector2.from_angle(angle)
		_shapes.append({
			"points": _make_streak(direction, _rng.randf_range(15.0, 35.0) * effect_size, _rng.randf_range(2.0, 5.2) * effect_size),
			"position": direction * _rng.randf_range(2.0, 8.0) * effect_size,
			"velocity": Vector2.ZERO if persistent else direction * _rng.randf_range(38.0, 82.0) * effect_size,
			"rotation": 0.0,
			"kind": 1,
		})

	var droplet_count := _rng.randi_range(3, 7) if persistent else _rng.randi_range(4, 8)
	for index in droplet_count:
		var direction := Vector2.from_angle(_rng.randf_range(0.0, TAU))
		var distance := _rng.randf_range(20.0, 46.0 if persistent else 25.0) * effect_size
		_shapes.append({
			"points": _make_irregular_blob(_rng.randf_range(1.2, 3.5), _rng.randi_range(5, 8)),
			"position": direction * distance,
			"velocity": Vector2.ZERO if persistent else direction * _rng.randf_range(45.0, 105.0) * effect_size,
			"rotation": _rng.randf_range(0.0, TAU),
			"kind": 2,
		})


func _make_irregular_blob(radius: float, point_count: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index in point_count:
		var angle := TAU * float(index) / float(point_count)
		var alternating := 0.72 if index % 3 == 0 else 1.0
		var local_radius := radius * alternating * _rng.randf_range(0.72, 1.28) * effect_size
		points.append(Vector2.from_angle(angle) * local_radius)
	return points


func _make_streak(direction: Vector2, length: float, width: float) -> PackedVector2Array:
	var normal := Vector2(-direction.y, direction.x)
	var base := direction * -2.0
	return PackedVector2Array([
		base - normal * width,
		base + normal * width * 0.8,
		direction * length * 0.55 + normal * width * 0.38,
		direction * length,
		direction * length * 0.48 - normal * width * 0.25,
	])


func _process(delta: float) -> void:
	if persistent:
		return
	_age += delta
	for shape in _shapes:
		var velocity := shape["velocity"] as Vector2
		if velocity != Vector2.ZERO:
			velocity += Vector2(0.0, 210.0) * delta
			shape["velocity"] = velocity
			shape["position"] = (shape["position"] as Vector2) + velocity * delta
	if _age >= lifetime:
		queue_free()
	else:
		queue_redraw()


func _draw() -> void:
	var alpha := 0.76 if persistent else clampf((lifetime - _age) / maxf(fade_time, 0.01), 0.0, 1.0)
	var dark := blood_color.darkened(0.48)
	dark.a = alpha * 0.76
	var fill := blood_color
	fill.a = alpha
	var highlight := blood_color.lightened(0.18)
	highlight.a = alpha * 0.42
	var motion_scale := 1.0 if persistent else 1.0 + minf(_age * 0.9, 0.28)

	for shape in _shapes:
		var points := shape["points"] as PackedVector2Array
		var position := shape["position"] as Vector2
		var rotation := float(shape["rotation"])
		var kind := int(shape["kind"])
		var flatten := 0.62 if persistent else 1.0
		draw_set_transform(position, rotation, Vector2(motion_scale, flatten))
		var outline := PackedVector2Array()
		for point in points:
			outline.append(point * 1.13)
		draw_colored_polygon(outline, dark)
		draw_colored_polygon(points, fill)
		if kind == 0:
			var shine := PackedVector2Array()
			for point in points:
				shine.append(point * 0.46 + Vector2(-2.0, -2.0))
			draw_colored_polygon(shine, highlight)
		draw_set_transform(Vector2.ZERO)
