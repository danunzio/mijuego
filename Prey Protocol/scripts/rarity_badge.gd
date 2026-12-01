class_name RarityBadge
extends Control

## Forma de rareza independiente del color: círculo, rombo y estrella. Así la
## tienda sigue siendo legible para daltonismo o sobre fondos tintados.

@export var rarity: int = 0:
	set(value):
		rarity = clampi(value, 0, 2)
		queue_redraw()

const COLORS: Array[Color] = [Color("9fe08a"), Color("62b6ff"), Color("c17dff")]

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(14.0, 14.0)
	queue_redraw()

func setup(value: int) -> RarityBadge:
	rarity = value
	return self

func _draw() -> void:
	var side := minf(size.x, size.y)
	if side <= 0.0:
		return
	var center := size * 0.5
	var color := COLORS[rarity]
	var outline := Color(0.02, 0.03, 0.04, 0.9)
	var radius := side * 0.42
	var points := PackedVector2Array()
	match rarity:
		0:
			draw_circle(center, radius + 1.2, outline)
			draw_circle(center, radius, color)
			draw_circle(center - Vector2(radius * 0.22, radius * 0.22), radius * 0.3, color.lightened(0.4))
		1:
			points = _polygon(center, radius, 4)
			draw_colored_polygon(_expand(points, 1.16), outline)
			draw_colored_polygon(points, color)
			draw_colored_polygon(_polygon(center, radius * 0.45, 4), color.lightened(0.35))
		_:
			points = _star(center, radius, radius * 0.42, 6)
			draw_colored_polygon(_expand(points, 1.12), outline)
			draw_colored_polygon(points, color)
			draw_circle(center, radius * 0.24, color.lightened(0.4))

func _polygon(center: Vector2, radius: float, count: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index in count:
		var angle := -PI * 0.5 + TAU * float(index) / float(count)
		points.append(center + Vector2.from_angle(angle) * radius)
	return points

func _star(center: Vector2, outer: float, inner: float, count: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index in count * 2:
		var radius := outer if index % 2 == 0 else inner
		var angle := -PI * 0.5 + PI * float(index) / float(count)
		points.append(center + Vector2.from_angle(angle) * radius)
	return points

func _expand(points: PackedVector2Array, factor: float) -> PackedVector2Array:
	var centroid := Vector2.ZERO
	for point in points:
		centroid += point
	centroid /= float(points.size())
	var result := PackedVector2Array()
	for point in points:
		result.append(centroid + (point - centroid) * factor)
	return result
