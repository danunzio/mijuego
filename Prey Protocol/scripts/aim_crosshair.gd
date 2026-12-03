class_name AimCrosshair
extends Control

## Mira del modo de apuntado manual. Vive en una CanvasLayer propia para
## dibujarse por encima del HUD y sigue al mouse en coordenadas de pantalla.

const RETICLE_SIZE: float = 48.0
const RING_RADIUS: float = 10.0
const TICK_INNER: float = 14.0
const TICK_OUTER: float = 20.0
const ACCENT: Color = Color(0.72, 0.97, 1.0, 0.95)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(RETICLE_SIZE, RETICLE_SIZE)
	follow_mouse()

func _process(_delta: float) -> void:
	if visible:
		follow_mouse()

func follow_mouse() -> void:
	position = get_viewport().get_mouse_position() - size * 0.5

func _draw() -> void:
	var center := size * 0.5
	# Sombra primero: la mira debe leerse sobre arena clara y sobre enemigos oscuros.
	draw_circle(center, 2.4, Color(0.0, 0.0, 0.0, 0.45))
	draw_arc(center, RING_RADIUS, 0.0, TAU, 32, Color(0.0, 0.0, 0.0, 0.35), 3.0, true)
	for index in 4:
		var direction := Vector2.from_angle(index * PI * 0.5)
		draw_line(center + direction * TICK_INNER, center + direction * TICK_OUTER, Color(0.0, 0.0, 0.0, 0.4), 3.2)
	# Trazo claro.
	draw_circle(center, 1.4, ACCENT)
	draw_arc(center, RING_RADIUS, 0.0, TAU, 32, Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.55), 1.2, true)
	for index in 4:
		var direction := Vector2.from_angle(index * PI * 0.5)
		draw_line(center + direction * TICK_INNER, center + direction * TICK_OUTER, ACCENT, 1.6)
