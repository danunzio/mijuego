class_name EnemyProjectile
extends Area2D

@export var speed: float = 260.0
@export var lifetime: float = 4.0

var direction: Vector2 = Vector2.RIGHT
var damage: int = 1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	add_to_group("projectiles")
	body_entered.connect(_on_body_entered)
	queue_redraw()

func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()

func _on_body_entered(body: Node) -> void:
	if body is Player:
		(body as Player).take_contact_damage(damage)
		queue_free()

func _draw() -> void:
	draw_circle(Vector2.ZERO, 8.0, Color(0.5, 0.05, 0.12, 0.35))
	draw_circle(Vector2.ZERO, 5.0, Color("ff365f"))
	draw_circle(Vector2.ZERO, 2.0, Color("fff1f4"))
