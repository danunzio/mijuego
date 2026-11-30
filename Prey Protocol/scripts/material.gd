class_name MaterialPickup
extends Area2D

@export var value: int = 1
@export var attraction_range: float = 260.0
@export var attraction_speed: float = 460.0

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
		(body as Player).collect_material(value)
		get_tree().call_group("sfx", "play_material")
		queue_free()

func _draw() -> void:
	draw_set_transform(Vector2(0.0, 8.0), 0.0, Vector2(1.0, 0.38))
	draw_circle(Vector2.ZERO, 8.0, Color(0.0, 0.0, 0.0, 0.34))
	draw_set_transform(Vector2.ZERO)
	draw_circle(Vector2.ZERO, 13.0, Color(0.45, 0.94, 0.54, 0.15))
	var points := PackedVector2Array([Vector2(0, -7), Vector2(7, 0), Vector2(0, 7), Vector2(-7, 0)])
	draw_colored_polygon(points, Color("74f08a"))
	draw_polyline(PackedVector2Array([Vector2(0, -7), Vector2(7, 0), Vector2(0, 7), Vector2(-7, 0), Vector2(0, -7)]), Color("ddffe2"), 2.0)
