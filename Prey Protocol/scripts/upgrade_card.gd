class_name UpgradeCard
extends Button

var upgrade_id: StringName = &"max_health"
var upgrade_title: String = "VIDA REFORZADA"
var upgrade_description: String = "+2 vida máxima"

var _font: Font


func _ready() -> void:
	text = ""
	clip_text = true
	_font = ThemeDB.fallback_font
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	queue_redraw()


func configure(data: Dictionary) -> void:
	upgrade_id = StringName(data.get("id", &"max_health"))
	upgrade_title = String(data.get("title", "MEJORA"))
	upgrade_description = String(data.get("description", ""))
	set_meta("upgrade_id", upgrade_id)
	queue_redraw()


func _draw() -> void:
	var width := size.x
	var height := size.y
	var active := is_hovered() or has_focus()
	var accent := _accent_color()
	var icon_rect := Rect2(16.0, 16.0, 58.0, 58.0)
	var icon_bg := Color(0.14, 0.15, 0.16, 1.0) if not active else Color(0.18, 0.21, 0.22, 1.0)
	draw_style_box(_flat_box(icon_bg, Color(0.24, 0.26, 0.28, 1.0), 6), icon_rect)
	_draw_icon(icon_rect.get_center(), accent)
	draw_string(_font, Vector2(86.0, 39.0), upgrade_title, HORIZONTAL_ALIGNMENT_LEFT, width - 96.0, 14, Color.WHITE)
	draw_string(_font, Vector2(86.0, 64.0), "MEJORA", HORIZONTAL_ALIGNMENT_LEFT, width - 100.0, 15, Color("e8df9a"))
	var description_lines := _wrap_description(upgrade_description, 22)
	for index in description_lines.size():
		draw_string(_font, Vector2(17.0, 116.0 + float(index) * 23.0), description_lines[index], HORIZONTAL_ALIGNMENT_LEFT, width - 34.0, 16, accent)

	var action_rect := Rect2(14.0, height - 58.0, width - 28.0, 44.0)
	var action_color := Color(0.82, 0.82, 0.82, 1.0) if active else Color(0.12, 0.12, 0.12, 1.0)
	draw_style_box(_flat_box(action_color, Color(0.16, 0.16, 0.16, 1.0), 5), action_rect)
	var text_color := Color(0.04, 0.04, 0.04, 1.0) if active else Color(0.92, 0.92, 0.92, 1.0)
	draw_string(_font, Vector2(action_rect.position.x, action_rect.position.y + 30.0), "ELEGIR", HORIZONTAL_ALIGNMENT_CENTER, action_rect.size.x, 23, text_color)


func _flat_box(background: Color, border: Color, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = background
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(radius)
	return box


func _wrap_description(value: String, maximum_characters: int) -> Array[String]:
	var lines: Array[String] = []
	var current := ""
	for word in value.split(" "):
		var candidate := word if current.is_empty() else current + " " + word
		if candidate.length() > maximum_characters and not current.is_empty():
			lines.append(current)
			current = word
		else:
			current = candidate
	if not current.is_empty():
		lines.append(current)
	return lines


func _accent_color() -> Color:
	match upgrade_id:
		&"max_health": return Color("70e57c")
		&"move_speed": return Color("66dff2")
		&"damage": return Color("ff6b6b")
		&"fire_rate": return Color("e7e7e7")
		&"range": return Color("be7cff")
		&"crit": return Color("ff525d")
		&"armor": return Color("f1dc53")
		&"luck": return Color("b6ef7a")
		_: return Color("66e6ff")


func _draw_icon(center: Vector2, color: Color) -> void:
	match upgrade_id:
		&"max_health":
			draw_circle(center + Vector2(-8, -4), 9.0, color)
			draw_circle(center + Vector2(8, -4), 9.0, color)
			draw_colored_polygon(PackedVector2Array([center + Vector2(-17, 0), center + Vector2(17, 0), center + Vector2(0, 20)]), color)
		&"move_speed":
			for offset in [-9.0, 1.0, 11.0]:
				draw_line(center + Vector2(offset - 8, 10), center + Vector2(offset + 5, -10), color, 4.0, true)
		&"damage":
			draw_circle(center, 14.0, color)
			for angle in range(0, 360, 45):
				draw_line(center + Vector2.from_angle(deg_to_rad(angle)) * 15.0, center + Vector2.from_angle(deg_to_rad(angle)) * 22.0, color, 4.0, true)
		&"fire_rate":
			draw_arc(center, 17.0, 0.0, TAU, 24, color, 4.0, true)
			draw_line(center, center + Vector2(8, -11), color, 4.0, true)
		&"range":
			for radius in [6.0, 13.0, 20.0]:
				draw_arc(center, radius, 0.0, TAU, 24, color, 3.0, true)
			draw_circle(center, 3.0, color)
		&"crit":
			var points := PackedVector2Array()
			for index in 12:
				var radius := 21.0 if index % 2 == 0 else 8.0
				points.append(center + Vector2.from_angle(float(index) * TAU / 12.0) * radius)
			draw_colored_polygon(points, color)
		&"armor":
			draw_colored_polygon(PackedVector2Array([center + Vector2(-18, -16), center + Vector2(18, -16), center + Vector2(14, 9), center + Vector2(0, 21), center + Vector2(-14, 9)]), color)
		&"luck":
			for offset in [Vector2(-8, -8), Vector2(8, -8), Vector2(-8, 8), Vector2(8, 8)]:
				draw_circle(center + offset, 8.0, color)
			draw_line(center, center + Vector2(14, 20), color, 4.0, true)
		_:
			draw_circle(center, 16.0, color)
