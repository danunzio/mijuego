class_name ImpactFlash
extends Node2D

@export var duration: float = 0.14

var _elapsed: float = 0.0
var _color: Color = Color("fff4b0")
var _strength: float = 1.0
var _rotation_offset: float = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	z_index = 35
	_rotation_offset = randf_range(0.0, TAU)
	queue_redraw()

func setup(color: Color, strength: float = 1.0) -> void:
	_color = color
	_strength = clampf(strength, 0.65, 2.2)
	queue_redraw()

func _process(delta: float) -> void:
	_elapsed += delta
	queue_redraw()
	if _elapsed >= duration:
		queue_free()

func _draw() -> void:
	var progress := clampf(_elapsed / duration, 0.0, 1.0)
	var alpha := 1.0 - progress
	var radius := lerpf(6.0, 18.0, progress) * _strength
	var inner := radius * 0.34
	var points := PackedVector2Array()
	for index in 16:
		var point_radius := radius if index % 2 == 0 else inner
		var angle := _rotation_offset + TAU * float(index) / 16.0
		points.append(Vector2.from_angle(angle) * point_radius)
	draw_colored_polygon(points, Color(1.0, 1.0, 1.0, alpha * 0.78))
	draw_polyline(points + PackedVector2Array([points[0]]), Color(_color.r, _color.g, _color.b, alpha), 2.5, true)
	for index in 5:
		var angle := _rotation_offset + TAU * float(index) / 5.0 + 0.22
		var start := Vector2.from_angle(angle) * radius * 0.75
		var finish := Vector2.from_angle(angle) * radius * 1.55
		draw_line(start, finish, Color(_color.r, _color.g, _color.b, alpha * 0.8), 2.0, true)
