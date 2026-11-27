class_name DeathBurst
extends Node2D

@export var radius_start: float = 8.0
@export var radius_end: float = 36.0
@export var duration: float = 0.28
@export var burst_color: Color = Color("ff6b6b")

var _time: float = 0.0

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if _time >= duration:
		queue_free()

func _draw() -> void:
	var progress := clampf(_time / duration, 0.0, 1.0)
	var radius := lerpf(radius_start, radius_end, progress)
	var alpha := 1.0 - progress
	draw_circle(Vector2.ZERO, radius, Color(burst_color.r, burst_color.g, burst_color.b, alpha * 0.22))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, Color(burst_color.r, burst_color.g, burst_color.b, alpha), 3.0)
