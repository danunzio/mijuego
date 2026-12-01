class_name WeaponDischarge
extends Node2D

@export var duration: float = 0.38

var _elapsed: float = 0.0
var _direction: Vector2 = Vector2.RIGHT
var _color: Color = Color("fff2a3")
var _style: StringName = &"sidearm"
var _shell_position: Vector2
var _shell_velocity: Vector2
var _shell_rotation: float = 0.0

func setup(direction: Vector2, style: StringName, color: Color) -> void:
	_direction = direction.normalized()
	_style = style
	_color = color
	rotation = _direction.angle()
	_shell_position = Vector2(-3.0, -5.0)
	_shell_velocity = Vector2(-32.0, -55.0) * (1.35 if style == &"shotgun" else 1.0)
	z_index = 28
	queue_redraw()

func _process(delta: float) -> void:
	_elapsed += delta
	_shell_velocity.y += 190.0 * delta
	_shell_position += _shell_velocity * delta
	_shell_rotation += delta * 15.0
	queue_redraw()
	if _elapsed >= duration:
		queue_free()

func _draw() -> void:
	var progress := clampf(_elapsed / duration, 0.0, 1.0)
	var alpha := 1.0 - progress
	var smoke_size := lerpf(3.0, 13.0, progress)
	draw_circle(Vector2(23.0 + progress * 10.0, -3.0), smoke_size, Color(0.72, 0.76, 0.78, alpha * 0.18))
	draw_circle(Vector2(18.0 + progress * 7.0, 3.0), smoke_size * 0.7, Color(0.92, 0.9, 0.78, alpha * 0.12))
	if _style == &"shotgun" or _style == &"cannon":
		var ring_radius := lerpf(5.0, 28.0 if _style == &"cannon" else 20.0, progress)
		draw_arc(Vector2(23.0, 0.0), ring_radius, -1.25, 1.25, 18, Color(_color.r, _color.g, _color.b, alpha * 0.65), 2.5, true)
	if _style != &"cannon":
		draw_set_transform(_shell_position, _shell_rotation)
		var shell_scale := 1.45 if _style == &"shotgun" else 1.0
		draw_rect(Rect2(-3.0 * shell_scale, -1.2, 6.0 * shell_scale, 2.4), Color(0.95, 0.7, 0.2, alpha))
		draw_set_transform(Vector2.ZERO)
