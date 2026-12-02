class_name EnemyProjectile
extends Area2D

@export var speed: float = 260.0
@export var lifetime: float = 4.0

var direction: Vector2 = Vector2.RIGHT
var damage: int = 1
var _visual_time: float = 0.0
var _spent: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	add_to_group("projectiles")
	body_entered.connect(_on_body_entered)
	queue_redraw()

func _physics_process(delta: float) -> void:
	_visual_time += delta
	global_position += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
	queue_redraw()

func _on_body_entered(body: Node) -> void:
	if _spent:
		return
	if body is Player:
		_spent = true
		(body as Player).take_contact_damage(damage)
		queue_free()

func _draw() -> void:
	var pulse := 1.0 + sin(_visual_time * 18.0) * 0.15
	draw_line(Vector2(-24.0, 0.0), Vector2(-3.0, 0.0), Color(1.0, 0.08, 0.2, 0.16), 8.0, true)
	draw_line(Vector2(-17.0, 0.0), Vector2(1.0, 0.0), Color(1.0, 0.18, 0.28, 0.5), 3.0, true)
	draw_circle(Vector2.ZERO, 8.0 * pulse, Color(0.5, 0.05, 0.12, 0.35))
	# Contorno oscuro: el rojo del proyectil se perdía sobre el piso marrón.
	draw_circle(Vector2.ZERO, 6.4, Color(0.05, 0.015, 0.025, 0.95))
	draw_circle(Vector2.ZERO, 5.0, Color("ff365f"))
	draw_circle(Vector2.ZERO, 2.0, Color("fff1f4"))
