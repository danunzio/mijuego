class_name HudMeter
extends Control

## Capa de lectura sobre una ProgressBar: estela de daño, segmentos y brillo.
## La barra sigue siendo el nodo que guarda valor y tamaño; esto solo dibuja.

@export var ratio: float = 1.0:
	set(value):
		ratio = clampf(value, 0.0, 1.0)
		queue_redraw()

@export var ghost: float = 1.0:
	set(value):
		ghost = clampf(value, 0.0, 1.0)
		queue_redraw()

@export var accent: Color = Color("ff5c68"):
	set(value):
		accent = value
		queue_redraw()

@export var segments: int = 0:
	set(value):
		segments = value
		queue_redraw()

@export var show_ghost: bool = true

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var width := size.x
	var height := size.y
	if width <= 0.0 or height <= 0.0:
		return
	if show_ghost and ghost > ratio:
		var ghost_color := Color(1.0, 0.9, 0.72, 0.38)
		draw_rect(Rect2(width * ratio + 1.0, 2.0, width * (ghost - ratio) - 2.0, height - 4.0), ghost_color)
	if segments > 1:
		for index in range(1, segments):
			var x := width * float(index) / float(segments)
			draw_line(Vector2(x, 1.5), Vector2(x, height - 1.5), Color(0.02, 0.03, 0.04, 0.45), 1.0)
		draw_line(Vector2(1.5, 1.5), Vector2(1.5, height - 1.5), Color(0.0, 0.0, 0.0, 0.35), 1.5)
	# Brillo superior sutil: da volumen sin depender de degradados.
	if width > 6.0:
		draw_rect(Rect2(2.0, 2.0, width - 4.0, maxf(height * 0.34, 2.0)), Color(1.0, 1.0, 1.0, 0.14))
		draw_rect(Rect2(0.5, 0.5, width - 1.0, height - 1.0), Color(0.01, 0.015, 0.02, 0.55), false, 1.5)
		draw_rect(Rect2(1.5, 1.5, width - 3.0, height - 3.0), Color(0.92, 0.98, 1.0, 0.42), false, 1.0)
