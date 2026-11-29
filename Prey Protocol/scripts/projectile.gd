class_name Bullet
extends Area2D

@export var speed: float = 720.0
@export var lifetime: float = 1.2

var direction: Vector2 = Vector2.RIGHT
var damage: float = 1.0
var projectile_color: Color = Color("ffe36e")
var projectile_radius: float = 5.0
var projectile_style: StringName = &"bullet"

func _ready() -> void:
	add_to_group("projectiles")
	body_entered.connect(_on_body_entered)
	queue_redraw()

func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()

func _on_body_entered(body: Node) -> void:
	if body is Enemy:
		(body as Enemy).take_damage(damage)
		queue_free()

func _draw() -> void:
	match projectile_style:
		&"rapid":
			draw_rect(Rect2(-7.0, -2.0, 14.0, 4.0), projectile_color)
		&"heavy":
			draw_circle(Vector2.ZERO, projectile_radius + 2.0, projectile_color.darkened(0.45))
			draw_circle(Vector2.ZERO, projectile_radius, projectile_color)
		_:
			draw_circle(Vector2.ZERO, projectile_radius, projectile_color)
