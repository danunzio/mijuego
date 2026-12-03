class_name Bullet
extends Area2D

@export var speed: float = 720.0
@export var lifetime: float = 1.2
## Distancia máxima que puede recorrer desde el cañón. Un valor <= 0 conserva
## solamente el límite de tiempo, útil para proyectiles creados fuera de armas.
var max_distance: float = 0.0

var direction: Vector2 = Vector2.RIGHT
var damage: float = 1.0
var is_crit: bool = false
var projectile_color: Color = Color("ffe36e")
var projectile_radius: float = 5.0
var projectile_style: StringName = &"bullet"
var _visual_time: float = 0.0
var _spent: bool = false
var _distance_traveled: float = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	add_to_group("projectiles")
	# La forma de la escena es compartida por todas las balas: cada una necesita
	# la suya para que el hitbox coincida con su radio visual.
	var shape := CircleShape2D.new()
	shape.radius = maxf(projectile_radius, 2.0)
	($CollisionShape2D as CollisionShape2D).shape = shape
	body_entered.connect(_on_body_entered)
	queue_redraw()

func _physics_process(delta: float) -> void:
	_visual_time += delta
	var step_distance := speed * delta
	if max_distance > 0.0:
		step_distance = minf(step_distance, maxf(max_distance - _distance_traveled, 0.0))
	global_position += direction * step_distance
	_distance_traveled += step_distance
	lifetime -= delta
	queue_redraw()
	if lifetime <= 0.0 or (max_distance > 0.0 and _distance_traveled >= max_distance - 0.01):
		queue_free()

func distance_traveled() -> float:
	return _distance_traveled

func _on_body_entered(body: Node) -> void:
	if _spent:
		return
	if body is Enemy:
		_spent = true
		(body as Enemy).take_damage(damage, is_crit)
		queue_free()

func _draw() -> void:
	var pulse := 0.85 + sin(_visual_time * 24.0) * 0.15
	match projectile_style:
		&"smg_tracer":
			draw_line(Vector2(-28.0, 0.0), Vector2(-4.0, 0.0), Color(projectile_color, 0.12), 6.0, true)
			draw_line(Vector2(-20.0, 0.0), Vector2(4.0, 0.0), Color(projectile_color, 0.72), 2.2, true)
			draw_circle(Vector2(4.0, 0.0), 2.2, Color.WHITE)
		&"pellet":
			draw_line(Vector2(-12.0, 0.0), Vector2(2.0, 0.0), Color(projectile_color, 0.28), 5.0, true)
			draw_circle(Vector2(3.0, 0.0), projectile_radius + 1.5, projectile_color.darkened(0.35))
			draw_circle(Vector2(3.0, 0.0), projectile_radius, Color("fff4ad"))
		&"rapid":
			draw_line(Vector2(-22.0, 0.0), Vector2(5.0, 0.0), Color(projectile_color, 0.16), 9.0, true)
			draw_line(Vector2(-17.0, 0.0), Vector2(7.0, 0.0), Color(projectile_color, 0.55), 4.0, true)
			draw_line(Vector2(-7.0, 0.0), Vector2(8.0, 0.0), projectile_color.lightened(0.45), 2.0, true)
		&"heavy":
			draw_line(Vector2(-26.0, 0.0), Vector2(-2.0, 0.0), Color(projectile_color, 0.2), projectile_radius * 1.8, true)
			draw_circle(Vector2.ZERO, projectile_radius + 5.0 * pulse, Color(projectile_color, 0.18))
			draw_circle(Vector2.ZERO, projectile_radius + 2.0, projectile_color.darkened(0.45))
			draw_circle(Vector2.ZERO, projectile_radius, projectile_color)
			draw_circle(Vector2(2.0, -2.0), maxf(projectile_radius * 0.35, 1.5), Color.WHITE)
		_:
			draw_line(Vector2(-18.0, 0.0), Vector2(1.0, 0.0), Color(projectile_color, 0.18), projectile_radius * 2.2, true)
			draw_line(Vector2(-13.0, 0.0), Vector2(3.0, 0.0), Color(projectile_color, 0.55), projectile_radius, true)
			draw_circle(Vector2.ZERO, projectile_radius + 3.0 * pulse, Color(projectile_color, 0.2))
			draw_circle(Vector2.ZERO, projectile_radius, projectile_color)
			draw_circle(Vector2(1.5, -1.5), maxf(projectile_radius * 0.35, 1.2), Color.WHITE)
