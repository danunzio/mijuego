class_name CombatPopup
extends Label

@export var duration: float = 0.72
@export var rise_distance: float = 34.0

var _elapsed: float = 0.0
var _origin: Vector2

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	add_to_group("combat_feedback")

func setup(message: String, color: Color, world_position: Vector2, strong: bool = false) -> void:
	text = message
	_origin = world_position + Vector2(-60.0, -52.0)
	position = _origin
	size = Vector2(120.0, 32.0)
	pivot_offset = size * 0.5
	add_theme_color_override("font_color", color)
	add_theme_font_size_override("font_size", 21 if strong else 16)
	add_theme_constant_override("outline_size", 6)
	add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	scale = Vector2.ONE * (1.35 if strong else 1.0)
	z_index = 70
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	_elapsed += delta
	var progress := clampf(_elapsed / duration, 0.0, 1.0)
	position = _origin + Vector2(0.0, -rise_distance * ease(progress, 2.0))
	scale = scale.lerp(Vector2.ONE, minf(delta * 14.0, 1.0))
	modulate.a = clampf((1.0 - progress) / 0.3, 0.0, 1.0)
	if progress >= 1.0:
		queue_free()
