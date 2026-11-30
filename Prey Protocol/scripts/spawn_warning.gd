class_name SpawnWarning
extends Node2D

signal spawn_ready

@export_range(0.2, 2.0, 0.05) var warning_time: float = 0.7
@export var marker_radius: float = 17.0

var _age: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	add_to_group("spawn_warnings")
	queue_redraw()


func _process(delta: float) -> void:
	_age += delta
	queue_redraw()
	if _age >= warning_time:
		spawn_ready.emit()
		queue_free()


func _draw() -> void:
	var progress := clampf(_age / maxf(warning_time, 0.01), 0.0, 1.0)
	var pulse := 1.0 + sin(_age * 18.0) * 0.12
	var radius := marker_radius * pulse
	var alpha := lerpf(0.48, 1.0, progress)
	var shadow := Color(0.12, 0.02, 0.02, alpha * 0.75)
	var red := Color(0.96, 0.12, 0.10, alpha)
	var bright := Color(1.0, 0.42, 0.24, alpha)
	var arm := Vector2(radius, radius)
	draw_line(-arm + Vector2(2.0, 3.0), arm + Vector2(2.0, 3.0), shadow, 9.0, true)
	draw_line(Vector2(-radius, radius) + Vector2(2.0, 3.0), Vector2(radius, -radius) + Vector2(2.0, 3.0), shadow, 9.0, true)
	draw_line(-arm, arm, red, 7.0, true)
	draw_line(Vector2(-radius, radius), Vector2(radius, -radius), red, 7.0, true)
	draw_line(-arm * 0.72, arm * 0.72, bright, 2.0, true)
	draw_line(Vector2(-radius, radius) * 0.72, Vector2(radius, -radius) * 0.72, bright, 2.0, true)
	draw_arc(Vector2.ZERO, radius * 1.35, 0.0, TAU, 24, Color(red, alpha * 0.45), 2.0, true)
