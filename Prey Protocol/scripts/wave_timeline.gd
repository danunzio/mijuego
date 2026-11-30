class_name WaveTimeline
extends Control

@export_range(1, 40, 1) var total_waves: int = 20
var current_wave: int = 1

var _font: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font
	queue_redraw()


func configure(wave: int, total: int = 20) -> void:
	current_wave = clampi(wave, 1, maxi(total, 1))
	total_waves = maxi(total, 1)
	queue_redraw()


func _draw() -> void:
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0.015, 0.017, 0.019, 0.94)
	background.set_corner_radius_all(7)
	draw_style_box(background, Rect2(Vector2.ZERO, size))

	var danger := maxi(0, (current_wave - 1) / 4)
	var heading := "PELIGRO %d  ·  OLEADA %d" % [danger, current_wave]
	draw_string(_font, Vector2(0.0, 25.0), heading, HORIZONTAL_ALIGNMENT_CENTER, size.x, 17, Color(0.94, 0.94, 0.94))

	var left := 28.0
	var right := size.x - 30.0
	var line_y := 52.0
	draw_line(Vector2(left, line_y), Vector2(right, line_y), Color(0.22, 0.23, 0.24, 1.0), 2.0, true)
	var spacing := (right - left) / float(maxi(total_waves - 1, 1))
	for wave in range(1, total_waves + 1):
		var position := Vector2(left + float(wave - 1) * spacing, line_y)
		if wave == total_waves:
			_draw_boss_marker(position, wave == current_wave)
		elif wave == current_wave:
			draw_circle(position, 13.0, Color("fff200"))
			draw_circle(position, 9.0, Color(0.08, 0.09, 0.10, 1.0))
			draw_circle(position + Vector2(-3.0, -1.0), 1.6, Color.WHITE)
			draw_circle(position + Vector2(3.0, -1.0), 1.6, Color.WHITE)
			draw_arc(position + Vector2(0.0, 2.0), 4.0, 0.25, PI - 0.25, 10, Color.WHITE, 1.5, true)
		elif wave < current_wave:
			draw_circle(position, 7.0, Color("d6c52f"))
			draw_circle(position, 3.5, Color("fff273"))
		else:
			draw_circle(position, 7.0, Color(0.2, 0.21, 0.22, 1.0))
			draw_circle(position, 4.5, Color(0.78, 0.8, 0.81, 1.0))
		if wave % 5 == 0:
			draw_string(_font, Vector2(position.x - 17.0, 78.0), str(wave), HORIZONTAL_ALIGNMENT_CENTER, 34.0, 14, Color.WHITE)


func _draw_boss_marker(position: Vector2, active: bool) -> void:
	var color := Color("ff2f43") if active else Color("d92539")
	draw_circle(position, 12.0, color)
	draw_circle(position + Vector2(-4.0, -1.0), 2.4, Color(0.05, 0.05, 0.05, 1.0))
	draw_circle(position + Vector2(4.0, -1.0), 2.4, Color(0.05, 0.05, 0.05, 1.0))
	draw_line(position + Vector2(-4.0, 6.0), position + Vector2(4.0, 6.0), Color(0.05, 0.05, 0.05, 1.0), 2.0, true)
	draw_line(position + Vector2(-9.0, -8.0), position + Vector2(-14.0, -15.0), color, 4.0, true)
	draw_line(position + Vector2(9.0, -8.0), position + Vector2(14.0, -15.0), color, 4.0, true)
