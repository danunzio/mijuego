class_name MenuBackground
extends Control

var _time: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func _draw() -> void:
	var spacing := 64.0
	var drift := fmod(_time * 7.0, spacing)
	for x in range(-64, int(size.x) + 65, int(spacing)):
		draw_line(Vector2(float(x) + drift, 0.0), Vector2(float(x) + drift, size.y), Color(0.24, 0.66, 0.76, 0.065), 1.0)
	for y in range(-64, int(size.y) + 65, int(spacing)):
		draw_line(Vector2(0.0, float(y) + drift * 0.45), Vector2(size.x, float(y) + drift * 0.45), Color(0.24, 0.66, 0.76, 0.05), 1.0)
	var center := size * 0.5
	var pulse := 0.5 + 0.5 * sin(_time * 1.3)
	draw_circle(center, 245.0 + pulse * 8.0, Color(0.04, 0.18, 0.22, 0.20), false, 3.0)
	draw_circle(center, 330.0 + pulse * 12.0, Color(0.1, 0.55, 0.65, 0.07), false, 2.0)
