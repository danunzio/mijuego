class_name TelegraphRing
extends Node2D

@export var ring_color: Color = Color("ff5d73")
@export var radius: float = 34.0
@export var segments: int = 28

var _time: float = 0.0

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func _draw() -> void:
	var pulse := 0.55 + 0.45 * absf(sin(_time * 10.0))
	draw_circle(Vector2.ZERO, radius, Color(ring_color.r, ring_color.g, ring_color.b, 0.12))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, segments, Color(ring_color.r, ring_color.g, ring_color.b, 0.8 * pulse), 3.0)
	draw_arc(Vector2.ZERO, radius * 0.55, 0.0, TAU, segments, Color(ring_color.r, ring_color.g, ring_color.b, 0.45), 2.0)
