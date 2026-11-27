class_name DamageNumber
extends Label

@export var rise_speed: float = 52.0
@export var duration: float = 0.75

func setup(amount: int, world_position: Vector2) -> void:
	text = "-%d" % amount
	position = world_position + Vector2(-14, -42)

func _process(delta: float) -> void:
	position.y -= rise_speed * delta
	duration -= delta
	modulate.a = clampf(duration / 0.35, 0.0, 1.0)
	if duration <= 0.0:
		queue_free()
