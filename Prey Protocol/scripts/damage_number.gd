class_name DamageNumber
extends Label

@export var rise_speed: float = 52.0
@export var duration: float = 0.75

var target_instance_id: int = 0
var received_by_player: bool = true
var total_damage: int = 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	add_to_group("damage_numbers")
	add_theme_constant_override("outline_size", 6)
	add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))

func setup(amount: int, world_position: Vector2, player_damage: bool = true, target_id: int = 0) -> void:
	received_by_player = player_damage
	target_instance_id = target_id
	total_damage = amount
	_refresh_text()
	position = world_position + Vector2(-14, -42 if player_damage else -28)
	if player_damage:
		add_theme_color_override("font_color", Color("ff365f"))
		add_theme_font_size_override("font_size", 24)
	else:
		add_theme_color_override("font_color", Color("fff09a"))
		add_theme_font_size_override("font_size", 18)

func add_damage(amount: int, world_position: Vector2) -> void:
	total_damage += amount
	duration = 0.75
	position = world_position + Vector2(-14, -28)
	scale = Vector2.ONE * 1.2
	_refresh_text()

func _refresh_text() -> void:
	text = "-%d" % total_damage if received_by_player else "%d" % total_damage

func _process(delta: float) -> void:
	scale = scale.lerp(Vector2.ONE, minf(delta * 12.0, 1.0))
	position.y -= rise_speed * delta
	duration -= delta
	modulate.a = clampf(duration / 0.35, 0.0, 1.0)
	if duration <= 0.0:
		queue_free()
