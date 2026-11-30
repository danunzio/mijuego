class_name ItemPickup
extends Area2D

@export var attraction_range: float = 170.0
@export var attraction_speed: float = 360.0

var _player: Player

func _ready() -> void:
	add_to_group("pickups")
	body_entered.connect(_on_body_entered)
	queue_redraw()

func _physics_process(delta: float) -> void:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Player
	if is_instance_valid(_player) and global_position.distance_to(_player.global_position) <= attraction_range * _player.pickup_range_multiplier:
		global_position = global_position.move_toward(_player.global_position, attraction_speed * delta)

func _on_body_entered(body: Node) -> void:
	if body is Player:
		get_tree().call_group("game", "collect_item_drop")
		get_tree().call_group("sfx", "play_crate")
		queue_free()

func _draw() -> void:
	draw_set_transform(Vector2(0.0, 10.0), 0.0, Vector2(1.0, 0.38))
	draw_circle(Vector2.ZERO, 11.0, Color(0.0, 0.0, 0.0, 0.38))
	draw_set_transform(Vector2.ZERO)
	draw_circle(Vector2.ZERO, 16.0, Color(0.71, 0.43, 1.0, 0.16))
	draw_rect(Rect2(-9, -8, 18, 16), Color("b56dff"))
	draw_rect(Rect2(-7, -6, 14, 12), Color("42255f"))
	draw_line(Vector2(-9, -2), Vector2(9, -2), Color("e5caff"), 2.0)
	draw_circle(Vector2.ZERO, 2.5, Color("ffe77a"))
