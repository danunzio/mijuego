class_name WeaponGlyph
extends Control

## Icono vectorial de arma. Reproduce la silueta que el arma usa en combate
## para que tienda, arsenal y HUD compartan el mismo lenguaje visual.

@export var glyph_style: StringName = &"sidearm"
@export var tier: int = 1
@export var accent: Color = Color("ffe36e")
@export var show_tier: bool = false
@export var line_color: Color = Color(0.02, 0.035, 0.05, 0.95)

const TIER_COLORS: Array[Color] = [
	Color(0, 0, 0, 0),
	Color(0.35, 0.8, 1.0),
	Color(0.76, 0.49, 1.0),
	Color(1.0, 0.78, 0.25),
]

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()

func setup(style: StringName, weapon_tier: int = 1) -> WeaponGlyph:
	glyph_style = style
	tier = weapon_tier
	var look := _look_for(style)
	accent = look["color"]
	queue_redraw()
	return self

func _look_for(style: StringName) -> Dictionary:
	match style:
		&"smg": return {"style": &"smg", "color": Color("54d9ff")}
		&"minigun": return {"style": &"minigun", "color": Color("9ef0ff")}
		&"marksman": return {"style": &"marksman", "color": Color("c2a8ff")}
		&"shotgun": return {"style": &"shotgun", "color": Color("d7d0bc")}
		&"cannon": return {"style": &"cannon", "color": Color("ff7b3d")}
		&"launcher": return {"style": &"launcher", "color": Color("ff8a5c")}
		_: return {"style": &"sidearm", "color": Color("ffe36e")}

func _draw() -> void:
	var side := minf(size.x, size.y)
	if side <= 0.0:
		return
	var look := _look_for(glyph_style)
	draw_set_transform(size * 0.5, 0.0, Vector2.ONE * (side / 64.0))
	_draw_weapon(look["style"] as StringName, accent)
	if show_tier and tier > 1:
		var ring: Color = TIER_COLORS[clampi(tier, 1, TIER_COLORS.size() - 1)]
		draw_arc(Vector2.ZERO, 29.0, 0.0, TAU, 40, Color(ring.r, ring.g, ring.b, 0.9), 2.5, true)
	draw_set_transform(Vector2.ZERO)

func _draw_weapon(style: StringName, color: Color) -> void:
	var dark := color.darkened(0.45)
	var light := color.lightened(0.28)
	match style:
		&"smg":
			_rect(Rect2(-18, -5, 30, 12), color)
			_rect(Rect2(8, -3, 16, 6), dark)
			_rect(Rect2(-10, 7, 8, 15), dark)
			_rect(Rect2(-22, -2, 8, 5), dark)
			_rect(Rect2(2, -9, 6, 5), light)
			_rect(Rect2(-4, -4, 14, 3), light)
		&"minigun":
			_rect(Rect2(-20, -8, 26, 16), color)
			for offset in [-5.0, 0.0, 5.0]:
				_rect(Rect2(4, offset - 2.0, 22, 4), dark)
			_circle(Vector2(-6, 14), 8.0, dark)
			_rect(Rect2(-24, -4, 6, 8), dark)
			_rect(Rect2(16, -2, 6, 4), light)
		&"marksman":
			_rect(Rect2(-26, -2, 52, 5), color)
			_rect(Rect2(-30, -7, 14, 15), dark)
			_rect(Rect2(-8, -10, 16, 6), dark)
			_rect(Rect2(-6, -9, 12, 3), light)
			_rect(Rect2(-4, 3, 6, 9), dark)
			_rect(Rect2(14, -4, 8, 9), color)
		&"shotgun":
			_rect(Rect2(-22, -7, 42, 6), color)
			_rect(Rect2(-22, 1, 42, 6), color)
			_rect(Rect2(-30, -8, 14, 18), dark)
			_rect(Rect2(-2, 7, 16, 6), dark)
			_rect(Rect2(16, -6, 5, 13), light)
		&"cannon":
			_circle(Vector2(-14, 0), 13.0, color)
			_circle(Vector2(-14, 0), 6.0, dark)
			_rect(Rect2(-4, -8, 28, 16), color)
			_rect(Rect2(18, -10, 7, 20), dark)
			_rect(Rect2(-6, -5, 20, 4), light)
		&"launcher":
			_rect(Rect2(-20, -8, 38, 16), color)
			_rect(Rect2(-24, -9, 6, 18), dark)
			_circle(Vector2(18, 0), 10.0, dark)
			_circle(Vector2(18, 0), 6.0, color.lightened(0.35))
			_rect(Rect2(-12, 8, 8, 12), dark)
			_rect(Rect2(-14, -5, 24, 3), light)
		_:
			_rect(Rect2(-18, -5, 30, 10), color)
			_rect(Rect2(8, -3, 14, 6), dark)
			_poly(PackedVector2Array([Vector2(-8, 5), Vector2(2, 5), Vector2(-2, 20), Vector2(-14, 16)]), dark)
			_rect(Rect2(-6, -4, 16, 3), light)
			_arc(Vector2(-1, 5), 5.0, 0.0, PI, dark)

func _rect(rect: Rect2, color: Color) -> void:
	draw_rect(rect.grow(1.4), line_color)
	draw_rect(rect, color)

func _circle(center: Vector2, radius: float, color: Color) -> void:
	draw_circle(center, radius + 1.4, line_color)
	draw_circle(center, radius, color)

func _poly(points: PackedVector2Array, color: Color) -> void:
	var centroid := Vector2.ZERO
	for point in points:
		centroid += point
	centroid /= float(points.size())
	var outline := PackedVector2Array()
	for point in points:
		outline.append(centroid + (point - centroid) * 1.14)
	draw_colored_polygon(outline, line_color)
	draw_colored_polygon(points, color)

func _arc(center: Vector2, radius: float, from: float, to: float, color: Color) -> void:
	draw_arc(center, radius, from, to, 16, color, 2.0, true)
