class_name DamageNumber
extends Label

@export var rise_speed: float = 52.0
@export var duration: float = 0.75

var target_instance_id: int = 0
var received_by_player: bool = true
var total_damage: int = 0
var is_crit: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	add_to_group("damage_numbers")
	add_theme_constant_override("outline_size", 6)
	add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))

func setup(amount: int, world_position: Vector2, player_damage: bool = true, target_id: int = 0, crit: bool = false) -> void:
	received_by_player = player_damage
	target_instance_id = target_id
	total_damage = amount
	is_crit = crit
	_refresh_text()
	position = world_position + Vector2(-14, -42 if player_damage else -28)
	_apply_style()
	if is_crit:
		scale = Vector2(1.4, 1.4)

func add_damage(amount: int, world_position: Vector2, crit: bool = false) -> void:
	total_damage += amount
	is_crit = is_crit or crit
	duration = 0.75
	position = world_position + Vector2(-14, -28)
	scale = Vector2.ONE * (1.35 if crit else 1.2)
	_refresh_text()
	_apply_style()

## El crítico se lee por color y tamaño; el daño recibido por el jugador siempre
## va en rojo, sin importar cómo se calculó.
func _apply_style() -> void:
	if received_by_player:
		add_theme_color_override("font_color", Color("ff365f"))
		add_theme_font_size_override("font_size", 24)
	elif is_crit:
		add_theme_color_override("font_color", Color("ffc94a"))
		add_theme_font_size_override("font_size", 31)
	else:
		add_theme_color_override("font_color", Color("fff09a"))
		add_theme_font_size_override("font_size", 18)

func _refresh_text() -> void:
	if received_by_player:
		text = "-%d" % total_damage
	elif is_crit:
		text = "%d!" % total_damage
	else:
		text = "%d" % total_damage

func _process(delta: float) -> void:
	scale = scale.lerp(Vector2.ONE, minf(delta * 12.0, 1.0))
	position.y -= rise_speed * delta
	duration -= delta
	modulate.a = clampf(duration / 0.35, 0.0, 1.0)
	if duration <= 0.0:
		queue_free()
