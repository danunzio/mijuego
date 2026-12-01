class_name HUDIcon
extends Control

## Icono vectorial del HUD. Se dibuja por código para no depender de assets
## externos y para poder recolorearlo desde el Inspector.

@export_enum("heart", "diamond", "star", "crate", "bag") var icon: String = "heart"
@export var color: Color = Color("ff5b6e")
@export var outline_color: Color = Color(0.02, 0.02, 0.03, 0.95)
@export var outline_width: float = 2.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(18.0, 18.0)
	queue_redraw()

func _draw() -> void:
	var side := minf(size.x, size.y)
	match icon:
		"diamond":
			_draw_diamond(side)
		"star":
			_draw_star(side)
		"crate":
			_draw_crate(side)
		"bag":
			_draw_bag(side)
		_:
			_draw_heart(side)

func _draw_heart(side: float) -> void:
	var center := size * 0.5
	var radius := side * 0.26
	var left := center + Vector2(-radius * 0.95, -radius * 0.5)
	var right := center + Vector2(radius * 0.95, -radius * 0.5)
	var tip := center + Vector2(0.0, side * 0.36)
	var wing_left := center + Vector2(-side * 0.37, -side * 0.03)
	var wing_right := center + Vector2(side * 0.37, -side * 0.03)
	var body := PackedVector2Array([wing_left, wing_right, tip])
	var body_outline := PackedVector2Array([
		wing_left + Vector2(-outline_width, 0.0),
		wing_right + Vector2(outline_width, 0.0),
		tip + Vector2(0.0, outline_width),
	])
	draw_colored_polygon(body_outline, outline_color)
	draw_circle(left, radius + outline_width, outline_color)
	draw_circle(right, radius + outline_width, outline_color)
	draw_colored_polygon(body, color)
	draw_circle(left, radius, color)
	draw_circle(right, radius, color)
	# Brillo superior para dar volumen sin degradados.
	draw_circle(left + Vector2(-radius * 0.2, -radius * 0.35), radius * 0.28, color.lightened(0.45))

func _draw_diamond(side: float) -> void:
	var center := size * 0.5
	var radius := side * 0.38
	var points := PackedVector2Array([
		center + Vector2(0.0, -radius),
		center + Vector2(radius, 0.0),
		center + Vector2(0.0, radius),
		center + Vector2(-radius, 0.0),
	])
	var outer := PackedVector2Array([
		center + Vector2(0.0, -radius - outline_width),
		center + Vector2(radius + outline_width, 0.0),
		center + Vector2(0.0, radius + outline_width),
		center + Vector2(-radius - outline_width, 0.0),
	])
	draw_colored_polygon(outer, outline_color)
	draw_colored_polygon(points, color)
	var facet := PackedVector2Array([
		center + Vector2(0.0, -radius),
		center + Vector2(radius * 0.45, 0.0),
		center + Vector2(0.0, radius * 0.45),
		center + Vector2(-radius * 0.45, 0.0),
	])
	draw_colored_polygon(facet, color.lightened(0.35))

func _draw_star(side: float) -> void:
	var center := size * 0.5
	var outer_radius := side * 0.44
	var inner_radius := side * 0.19
	var points := PackedVector2Array()
	var outline := PackedVector2Array()
	for index in 10:
		var radius := outer_radius if index % 2 == 0 else inner_radius
		var angle := -PI * 0.5 + TAU * float(index) / 10.0
		points.append(center + Vector2.from_angle(angle) * radius)
		outline.append(center + Vector2.from_angle(angle) * (radius + outline_width))
	draw_colored_polygon(outline, outline_color)
	draw_colored_polygon(points, color)

func _draw_crate(side: float) -> void:
	var center := size * 0.5
	var half := side * 0.34
	var rect := Rect2(center - Vector2(half, half), Vector2(half, half) * 2.0)
	var big := Rect2(rect.position - Vector2(outline_width, outline_width), rect.size + Vector2(outline_width, outline_width) * 2.0)
	draw_rect(big, outline_color)
	draw_rect(rect, color)
	draw_line(Vector2(rect.position.x, center.y), Vector2(rect.end.x, center.y), outline_color, 1.5)

func _draw_bag(side: float) -> void:
	var center := size * 0.5
	var neck := Rect2(center + Vector2(-side * 0.17, -side * 0.35), Vector2(side * 0.34, side * 0.22))
	var body := PackedVector2Array([
		center + Vector2(-side * 0.18, -side * 0.14),
		center + Vector2(-side * 0.36, side * 0.12),
		center + Vector2(-side * 0.28, side * 0.36),
		center + Vector2(side * 0.28, side * 0.36),
		center + Vector2(side * 0.36, side * 0.12),
		center + Vector2(side * 0.18, -side * 0.14),
	])
	var outer := PackedVector2Array()
	for point in body:
		outer.append(center + (point - center) * 1.12)
	draw_colored_polygon(outer, outline_color)
	draw_rect(neck.grow(outline_width), outline_color)
	draw_colored_polygon(body, color)
	draw_rect(neck, color.lightened(0.12))
	draw_line(center + Vector2(-side * 0.19, -side * 0.13), center + Vector2(side * 0.19, -side * 0.13), outline_color, 2.0, true)
