class_name AutoGun
extends Node2D

@export var projectile_scene: PackedScene
@export var damage: float = 1.0
## Bonificaciones aditivas propias de esta arma, sumadas a las del jugador.
var damage_percent: float = 0.0
var attack_speed_percent: float = 0.0
@export var fire_interval: float = 0.4
@export var attack_range: float = 250.0
@export var display_name: String = "PISTOLA"
@export var sell_value: int = 3
@export_category("Presentation")
@export var weapon_style: StringName = &"sidearm"
@export var weapon_color: Color = Color("ffe36e")
@export var projectile_color: Color = Color("ffe36e")
@export var projectile_radius: float = 5.0
@export var projectile_speed: float = 720.0
@export var projectile_style: StringName = &"bullet"
@export var weapon_texture: Texture2D

## Identidad para la combinación: dos armas del mismo id y tier se fusionan.
var weapon_id: StringName = &""
var tier: int = 1

const TIER_RING_COLORS: Array[Color] = [
	Color(0, 0, 0, 0),
	Color(0.35, 0.8, 1.0),
	Color(0.76, 0.49, 1.0),
	Color(1.0, 0.78, 0.25),
]

var owner_player: Player
var _cooldown: float = 0.0
var _recoil: float = 0.0

func _ready() -> void:
	queue_redraw()

func _process(delta: float) -> void:
	if _recoil <= 0.0:
		return
	_recoil = maxf(_recoil - delta * 9.0, 0.0)
	queue_redraw()

func effective_range() -> float:
	var bonus := owner_player.range_bonus if is_instance_valid(owner_player) else 0.0
	return attack_range + bonus

## Todas las bonificaciones de velocidad se suman como porcentajes: aplicar
## multiplicadores sobre el intervalo final hacía que el DPS creciera de forma
## compuesta y rompía la curva de dificultad.
func effective_interval() -> float:
	var bonus := attack_speed_percent
	if is_instance_valid(owner_player):
		bonus += owner_player.attack_speed_percent
	return maxf(fire_interval / maxf(1.0 + bonus, 0.1), 0.08)

func apply_damage_percent(percent: float) -> void:
	damage_percent += percent

func effective_crit_chance() -> float:
	return clampf(owner_player.crit_chance, 0.0, 1.0) if is_instance_valid(owner_player) else 0.0

func effective_crit_multiplier() -> float:
	return maxf(owner_player.crit_multiplier, 1.0) if is_instance_valid(owner_player) else 1.0

func effective_damage() -> float:
	if not is_instance_valid(owner_player):
		return maxf(damage * (1.0 + damage_percent), 1.0)
	return maxf(damage * (1.0 + owner_player.damage_percent + damage_percent) + owner_player.damage_bonus, 1.0)

func _physics_process(delta: float) -> void:
	_cooldown -= delta
	if _cooldown > 0.0:
		return
	var target := _find_nearest_enemy()
	if target:
		global_rotation = global_position.direction_to(target.global_position).angle()
		fire(target)
		_cooldown = effective_interval()

func _find_nearest_enemy() -> Enemy:
	var nearest: Enemy
	var nearest_distance_squared := effective_range() * effective_range()
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Enemy
		if not is_instance_valid(enemy):
			continue
		var distance_squared := global_position.distance_squared_to(enemy.global_position)
		if distance_squared <= nearest_distance_squared:
			nearest_distance_squared = distance_squared
			nearest = enemy
	return nearest

func fire(target: Enemy) -> void:
	if not projectile_scene:
		return
	var bullet := projectile_scene.instantiate() as Bullet
	bullet.global_position = global_position
	bullet.direction = global_position.direction_to(target.global_position)
	var crit := randf() < effective_crit_chance()
	bullet.damage = effective_damage() * (effective_crit_multiplier() if crit else 1.0)
	bullet.is_crit = crit
	bullet.speed = projectile_speed
	bullet.projectile_color = projectile_color
	bullet.projectile_radius = projectile_radius
	bullet.projectile_style = projectile_style
	bullet.rotation = bullet.direction.angle()
	get_tree().current_scene.add_child(bullet)
	get_tree().call_group("sfx", "play_weapon", weapon_style)
	_recoil = 1.0

func _draw() -> void:
	draw_set_transform(Vector2(-3.5 * _recoil, 0.0))
	if weapon_texture:
		draw_texture_rect(weapon_texture, Rect2(-27, -27, 54, 54), false)
	else:
		match weapon_style:
			&"repeater":
				draw_rect(Rect2(-10, -5, 20, 10), weapon_color)
				draw_rect(Rect2(5, -2, 12, 4), weapon_color.lightened(0.25))
			&"cannon":
				draw_circle(Vector2.ZERO, 10.0, weapon_color.darkened(0.35))
				draw_rect(Rect2(0, -5, 18, 10), weapon_color)
			_:
				draw_rect(Rect2(-7, -5, 16, 10), weapon_color)
				draw_rect(Rect2(5, -2, 10, 4), weapon_color.lightened(0.3))
		draw_circle(Vector2.ZERO, 3.0, Color("eaf8ff"))
	if tier > 1:
		var ring_color: Color = TIER_RING_COLORS[clampi(tier, 1, TIER_RING_COLORS.size() - 1)]
		draw_arc(Vector2.ZERO, 27.0, 0.0, TAU, 32, Color(ring_color.r, ring_color.g, ring_color.b, 0.75), 2.5, true)
	if _recoil > 0.2:
		draw_circle(Vector2(15.0, 0.0), 3.5 + 2.0 * _recoil, Color(projectile_color.r, projectile_color.g, projectile_color.b, _recoil * 0.9))
