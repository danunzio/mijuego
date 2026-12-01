class_name ItemGlyph
extends Control

## Icono vectorial de objeto pasivo. Sustituye los PNG de referencia ausentes
## para que la tienda y el panel de objetos nunca queden con huecos.

@export var item_id: StringName = &"field_seed"
@export var accent: Color = Color("8ef0a8")
@export var line_color: Color = Color(0.02, 0.035, 0.05, 0.95)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()

func setup(id: StringName) -> ItemGlyph:
	item_id = id
	accent = _color_for(id)
	queue_redraw()
	return self

func _color_for(id: StringName) -> Color:
	match id:
		&"iron_heart", &"crit_lens": return Color("ff5c68")
		&"bio_plate", &"regen_core": return Color("70e57c")
		&"armor_plate", &"ceramic_armor", &"tactical_vest": return Color("f1dc53")
		&"combat_boots", &"magnetizer": return Color("66dff2")
		&"adrenal", &"overcharger": return Color("ffb02e")
		&"scope", &"quick_hands": return Color("c2a8ff")
		&"clover", &"field_seed": return Color("b6ef7a")
		&"experimental_ammo", &"incendiary_ammo": return Color("ff8a5c")
		_: return Color("8ef0a8")

func _draw() -> void:
	var side := minf(size.x, size.y)
	if side <= 0.0:
		return
	draw_set_transform(size * 0.5, 0.0, Vector2.ONE * (side / 64.0))
	match item_id:
		&"iron_heart", &"bio_plate":
			_heart(Vector2(0, -2), 18.0)
		&"regen_core":
			_heart(Vector2(0, -2), 16.0)
			_pulse(Vector2(0, -2))
		&"stimulant":
			_syringe()
		&"armor_plate", &"ceramic_armor", &"tactical_vest":
			_shield(item_id == &"tactical_vest")
		&"combat_boots":
			_boot()
		&"adrenal":
			_bolt(Vector2(0, 0), 1.0)
		&"overcharger":
			_bolt(Vector2(0, 0), 1.15)
			_arc(Vector2.ZERO, 25.0, -1.2, 1.2, Color(accent, 0.5))
		&"crit_lens", &"scope":
			_scope(item_id == &"scope")
		&"experimental_ammo", &"incendiary_ammo":
			_ammo()
		&"clover":
			_clover()
		&"magnetizer":
			_magnet()
		&"field_seed":
			_tree()
		&"quick_hands":
			_glove()
		_:
			_circle(Vector2.ZERO, 14.0, accent)
	draw_set_transform(Vector2.ZERO)

func _heart(center: Vector2, radius: float) -> void:
	var left := center + Vector2(-radius * 0.55, -radius * 0.3)
	var right := center + Vector2(radius * 0.55, -radius * 0.3)
	var tip := center + Vector2(0, radius * 1.15)
	var body := PackedVector2Array([left + Vector2(-radius * 0.5, 0), right + Vector2(radius * 0.5, 0), tip])
	_poly(body, accent)
	_circle(left, radius * 0.55, accent)
	_circle(right, radius * 0.55, accent)
	_circle(left + Vector2(-radius * 0.16, -radius * 0.2), radius * 0.16, Color(1, 1, 1, 0.55))

func _pulse(center: Vector2) -> void:
	var points := PackedVector2Array([
		Vector2(-16, 0), Vector2(-8, 0), Vector2(-4, -9), Vector2(2, 10), Vector2(7, 0), Vector2(17, 0),
	])
	for index in points.size() - 1:
		draw_line(center + points[index], center + points[index + 1], Color(1, 1, 1, 0.9), 2.2, true)

func _syringe() -> void:
	_rect(Rect2(-16, -6, 24, 12), Color(0.9, 0.95, 1.0))
	_rect(Rect2(8, -2, 12, 4), Color(0.75, 0.8, 0.86))
	_rect(Rect2(20, -4, 4, 8), accent)
	_rect(Rect2(-20, -9, 5, 18), accent)
	_rect(Rect2(-12, -3, 12, 6), accent)
	_rect(Rect2(-6, -12, 3, 24), Color(0.8, 0.86, 0.9))

func _shield(vest: bool) -> void:
	var points := PackedVector2Array([
		Vector2(0, -22), Vector2(18, -14), Vector2(15, 6), Vector2(0, 22), Vector2(-15, 6), Vector2(-18, -14),
	])
	_poly(points, accent)
	if vest:
		_rect(Rect2(-9, -9, 18, 20), accent.darkened(0.35))
		draw_line(Vector2(0, -9), Vector2(0, 11), line_color, 2.0, true)
	else:
		_poly(PackedVector2Array([Vector2(0, -14), Vector2(10, -9), Vector2(8, 2), Vector2(0, 12), Vector2(-8, 2), Vector2(-10, -9)]), accent.lightened(0.25))

func _boot() -> void:
	_poly(PackedVector2Array([
		Vector2(-10, -20), Vector2(2, -20), Vector2(2, 4), Vector2(16, 10), Vector2(16, 20), Vector2(-12, 20), Vector2(-12, 8),
	]), accent)
	_rect(Rect2(-13, 14, 30, 5), accent.darkened(0.45))
	_rect(Rect2(-8, -14, 6, 12), accent.lightened(0.3))

func _bolt(center: Vector2, scale: float) -> void:
	var points := PackedVector2Array([
		center + Vector2(6, -24) * scale, center + Vector2(-14, 2) * scale,
		center + Vector2(-2, 2) * scale, center + Vector2(-8, 24) * scale,
		center + Vector2(15, -6) * scale, center + Vector2(2, -6) * scale,
	])
	_poly(points, accent)

func _scope(scope: bool) -> void:
	_circle(Vector2.ZERO, 19.0, Color(0.08, 0.11, 0.14))
	_circle(Vector2.ZERO, 19.0, accent)
	_circle(Vector2.ZERO, 12.0, Color(0.05, 0.07, 0.09))
	_circle(Vector2.ZERO, 12.0, accent.darkened(0.55))
	draw_line(Vector2(-30, 0), Vector2(-20, 0), accent, 3.0)
	draw_line(Vector2(20, 0), Vector2(30, 0), accent, 3.0)
	draw_line(Vector2(0, -30), Vector2(0, -20), accent, 3.0)
	draw_line(Vector2(0, 20), Vector2(0, 30), accent, 3.0)
	if scope:
		_rect(Rect2(-8, -26, 16, 6), accent)

func _ammo() -> void:
	_rect(Rect2(-20, -14, 40, 28), accent.darkened(0.35))
	for index in 3:
		_rect(Rect2(-16 + index * 11, -9, 7, 18), accent)
		draw_colored_polygon(PackedVector2Array([
			Vector2(-16 + index * 11, -9), Vector2(-9 + index * 11, -9), Vector2(-12.5 + index * 11, -16),
		]), accent.lightened(0.25))
	_rect(Rect2(-22, 14, 44, 5), accent.darkened(0.5))

func _clover() -> void:
	for offset in [Vector2(-8, -8), Vector2(8, -8), Vector2(-8, 8), Vector2(8, 8)]:
		_circle(offset, 7.0, accent)
	draw_line(Vector2(0, 4), Vector2(9, 23), accent.darkened(0.4), 3.0, true)

func _magnet() -> void:
	draw_arc(Vector2(0, 2), 14.0, PI, TAU, 24, line_color, 12.0, true)
	draw_arc(Vector2(0, 2), 14.0, PI, TAU, 24, accent, 8.0, true)
	_rect(Rect2(-19, 2, 10, 12), accent)
	_rect(Rect2(9, 2, 10, 12), accent)
	_rect(Rect2(-19, 11, 10, 6), Color(0.9, 0.95, 1.0))
	_rect(Rect2(9, 11, 10, 6), Color(0.9, 0.95, 1.0))

func _tree() -> void:
	_rect(Rect2(-4, 2, 8, 20), Color("6f4630"))
	_circle(Vector2(0, -8), 14.0, Color("2f4a35"))
	_circle(Vector2(0, -10), 11.0, accent)
	_circle(Vector2(-3, -14), 3.0, accent.lightened(0.45))
	_rect(Rect2(-9, 20, 18, 3), Color(0.1, 0.14, 0.12))

func _glove() -> void:
	_poly(PackedVector2Array([
		Vector2(-12, 4), Vector2(-12, -14), Vector2(-6, -14), Vector2(-6, -4),
		Vector2(-2, -4), Vector2(-2, -18), Vector2(4, -18), Vector2(4, -4),
		Vector2(8, -4), Vector2(8, -12), Vector2(13, -12), Vector2(13, 6),
		Vector2(6, 16), Vector2(-8, 16),
	]), accent)
	_rect(Rect2(-14, 12, 28, 7), accent.darkened(0.45))

func _rect(rect: Rect2, color: Color) -> void:
	draw_rect(rect.grow(1.2), line_color)
	draw_rect(rect, color)

func _circle(center: Vector2, radius: float, color: Color) -> void:
	draw_circle(center, radius + 1.2, line_color)
	draw_circle(center, radius, color)

func _poly(points: PackedVector2Array, color: Color) -> void:
	var centroid := Vector2.ZERO
	for point in points:
		centroid += point
	centroid /= float(points.size())
	var outline := PackedVector2Array()
	for point in points:
		outline.append(centroid + (point - centroid) * 1.12)
	draw_colored_polygon(outline, line_color)
	draw_colored_polygon(points, color)

func _arc(center: Vector2, radius: float, from: float, to: float, color: Color) -> void:
	draw_arc(center, radius, from, to, 20, color, 2.0, true)
