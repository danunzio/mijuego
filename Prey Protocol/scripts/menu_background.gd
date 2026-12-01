class_name MenuBackground
extends Control

var _time: float = 0.0
var _motes: Array[Dictionary] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41337
	for index in 42:
		_motes.append({
			"pos": Vector2(rng.randf_range(0.0, 1600.0), rng.randf_range(0.0, 900.0)),
			"speed": rng.randf_range(3.0, 11.0),
			"radius": rng.randf_range(0.7, 2.1),
			"alpha": rng.randf_range(0.05, 0.17),
		})

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func _draw() -> void:
	var spacing := 64.0
	var drift := fmod(_time * 5.0, spacing)
	for x in range(-64, int(size.x) + 65, int(spacing)):
		draw_line(Vector2(float(x) + drift, 0.0), Vector2(float(x) + drift, size.y), Color(0.24, 0.66, 0.76, 0.055), 1.0)
	for y in range(-64, int(size.y) + 65, int(spacing)):
		draw_line(Vector2(0.0, float(y) + drift * 0.45), Vector2(size.x, float(y) + drift * 0.45), Color(0.24, 0.66, 0.76, 0.04), 1.0)
	var center := size * 0.5
	# Halo central: separa el bloque de título del fondo sin agregar un panel.
	for layer in 9:
		var glow_radius := 340.0 - float(layer) * 26.0
		draw_circle(center, glow_radius, Color(0.02, 0.09, 0.11, 0.028))
	var pulse := 0.5 + 0.5 * sin(_time * 1.1)
	for ring in 3:
		var radius := 230.0 + float(ring) * 78.0 + pulse * (4.0 + float(ring) * 2.0)
		draw_arc(center, radius, 0.0, TAU, 96, Color(0.22, 0.7, 0.82, 0.11 - float(ring) * 0.02), 1.5, true)
	var tick_radius := 316.0
	for tick in 72:
		var angle := TAU * float(tick) / 72.0 + _time * 0.035
		var length := 9.0 if tick % 6 == 0 else 4.0
		var color := Color(0.3, 0.85, 0.95, 0.18 if tick % 6 == 0 else 0.08)
		draw_line(center + Vector2.from_angle(angle) * tick_radius, center + Vector2.from_angle(angle) * (tick_radius + length), color, 1.0, true)
	for mote in _motes:
		var position: Vector2 = mote["pos"]
		var travel := fmod(position.y - _time * float(mote["speed"]), size.y + 60.0) - 30.0
		var sway := sin(_time * 0.35 + position.x * 0.02) * 12.0
		draw_circle(Vector2(position.x + sway, travel), float(mote["radius"]), Color(0.62, 0.9, 1.0, float(mote["alpha"])))
	# Barrido vertical lento: da vida al fondo sin competir con los botones.
	var sweep := fmod(_time * 46.0, size.y + 240.0) - 120.0
	for line in 3:
		draw_line(Vector2(0.0, sweep + float(line) * 4.0), Vector2(size.x, sweep - 30.0 + float(line) * 4.0), Color(0.4, 0.9, 1.0, 0.018), 1.0)
	# Marcas de esquina: refuerzan la lectura de "pantalla de sistema".
	var bracket := 42.0
	var bracket_color := Color(0.3, 0.8, 0.9, 0.2)
	for corner in [Vector2(28.0, 28.0), Vector2(size.x - 28.0, 28.0), Vector2(28.0, size.y - 28.0), Vector2(size.x - 28.0, size.y - 28.0)]:
		var dx := -1.0 if corner.x > size.x * 0.5 else 1.0
		var dy := -1.0 if corner.y > size.y * 0.5 else 1.0
		draw_line(corner, corner + Vector2(dx * bracket, 0.0), bracket_color, 1.5, true)
		draw_line(corner, corner + Vector2(0.0, dy * bracket), bracket_color, 1.5, true)
