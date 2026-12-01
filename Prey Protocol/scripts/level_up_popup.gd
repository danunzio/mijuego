class_name LevelUpPopup
extends Label

@export var duration: float = 1.15
@export var rise_distance: float = 42.0

var _elapsed: float = 0.0
var _origin: Vector2

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	add_to_group("combat_feedback")
	add_theme_font_size_override("font_size", 25)
	add_theme_constant_override("outline_size", 7)
	add_theme_color_override("font_color", Color("7dff65"))
	add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.01, 0.95))
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pivot_offset = size * 0.5

func setup(new_level: int, levels_gained: int, world_position: Vector2) -> void:
	text = "LEVEL UP!" if levels_gained == 1 else "LEVEL UP!  ×%d" % levels_gained
	tooltip_text = "Nivel %d" % new_level
	_origin = world_position + Vector2(-82.0, -76.0)
	position = _origin
	size = Vector2(164.0, 42.0)
	pivot_offset = size * 0.5
	scale = Vector2(0.45, 0.45)
	modulate.a = 0.0

func _process(delta: float) -> void:
	_elapsed += delta
	var progress := clampf(_elapsed / duration, 0.0, 1.0)
	var intro := clampf(progress / 0.18, 0.0, 1.0)
	var bounce := 1.0 + sin(intro * PI) * 0.28
	scale = Vector2.ONE * lerpf(0.45, bounce, intro)
	position = _origin + Vector2(0.0, -rise_distance * ease(progress, 2.0))
	modulate.a = minf(intro * 5.0, clampf((1.0 - progress) / 0.28, 0.0, 1.0))
	if progress >= 1.0:
		queue_free()
