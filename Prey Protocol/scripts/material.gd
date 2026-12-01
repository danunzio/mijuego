class_name MaterialPickup
extends Area2D

@export var value: int = 1
@export var attraction_range: float = 70.0
@export var attraction_speed: float = 620.0
@export_range(0.0, 0.5, 0.05) var settle_time: float = 0.20

var _player: Player
var _settle_left: float
var _visual_time: float = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	add_to_group("pickups")
	body_entered.connect(_on_body_entered)
	_settle_left = settle_time
	scale = Vector2.ONE * 0.45
	rotation = randf_range(-0.45, 0.45)
	queue_redraw()

func _physics_process(delta: float) -> void:
	_visual_time += delta
	_settle_left = maxf(_settle_left - delta, 0.0)
	scale = scale.lerp(Vector2.ONE, minf(delta * 15.0, 1.0))
	rotation = lerp_angle(rotation, 0.0, minf(delta * 12.0, 1.0))
	queue_redraw()
	if _settle_left > 0.0:
		return
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Player
	if is_instance_valid(_player) and global_position.distance_to(_player.global_position) <= attraction_range * _player.pickup_range_multiplier:
		global_position = global_position.move_toward(_player.global_position, attraction_speed * delta)

func _on_body_entered(body: Node) -> void:
	if body is Player:
		(body as Player).collect_material(value)
		get_tree().call_group("game", "notify_material_collected", value, global_position)
		get_tree().call_group("sfx", "play_material")
		queue_free()

func _draw() -> void:
	var pulse := 1.0 + sin(_visual_time * 4.5) * 0.07
	draw_set_transform(Vector2(0.0, 8.0), 0.0, Vector2(1.0, 0.38))
	draw_circle(Vector2.ZERO, 8.0, Color(0.0, 0.0, 0.0, 0.34))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * pulse)
	draw_circle(Vector2.ZERO, 13.0, Color(0.45, 0.94, 0.54, 0.15 + 0.04 * pulse))
	var points := PackedVector2Array([Vector2(0, -7), Vector2(7, 0), Vector2(0, 7), Vector2(-7, 0)])
	draw_colored_polygon(points, Color("74f08a"))
	draw_polyline(PackedVector2Array([Vector2(0, -7), Vector2(7, 0), Vector2(0, 7), Vector2(-7, 0), Vector2(0, -7)]), Color("ddffe2"), 2.0)
