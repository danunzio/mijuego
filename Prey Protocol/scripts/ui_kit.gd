class_name UIKit
extends RefCounted

## Fuentes y cajas compartidas por HUD, menú y paneles. Centralizar los
## recursos evita que cada pantalla invente su propia jerarquía visual.

const DISPLAY: FontFile = preload("res://assets/fonts/ChakraPetch-SemiBold.ttf")
const DISPLAY_BOLD: FontFile = preload("res://assets/fonts/ChakraPetch-Bold.ttf")
const BODY: FontFile = preload("res://assets/fonts/Barlow-Regular.ttf")
const BODY_MEDIUM: FontFile = preload("res://assets/fonts/Barlow-Medium.ttf")
const BODY_BOLD: FontFile = preload("res://assets/fonts/Barlow-SemiBold.ttf")

const ACCENT := Color("5ce1f2")
const ACCENT_DIM := Color("2b6f80")
const INK := Color("f1f6fa")
const MUTED := Color("93a3ae")
const GOLD := Color("6fe38a")
const DANGER := Color("ff5c68")

static func display_font(control: Control, font_size: int) -> void:
	control.add_theme_font_override("font", DISPLAY)
	control.add_theme_font_size_override("font_size", font_size)

static func body_font(control: Control, font_size: int, bold: bool = false) -> void:
	control.add_theme_font_override("font", BODY_MEDIUM if bold else BODY)
	control.add_theme_font_size_override("font_size", font_size)

static func flat_box(background: Color, border: Color = Color.TRANSPARENT, width: int = 1, radius: int = 6) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = background
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(radius)
	return box

static func bordered_box(background: Color, border: Color, width: int = 2, radius: int = 8) -> StyleBoxFlat:
	var box := flat_box(background, border, width, radius)
	box.anti_aliasing = true
	return box

static func text_style(control: Control, color: Color, outline: int = 0, outline_color: Color = Color(0.0, 0.0, 0.0, 0.85)) -> void:
	control.add_theme_color_override("font_color", color)
	if outline > 0:
		control.add_theme_constant_override("outline_size", outline)
		control.add_theme_color_override("font_outline_color", outline_color)
