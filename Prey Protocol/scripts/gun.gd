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
@export var glyph_style: StringName = &"sidearm"
@export var weapon_color: Color = Color("ffe36e")
@export var projectile_color: Color = Color("ffe36e")
@export var projectile_radius: float = 5.0
@export var projectile_speed: float = 720.0
@export var projectile_style: StringName = &"bullet"
@export var weapon_texture: Texture2D

## Ancho en pantalla del arma dibujada con textura, medido sobre el área visible.
const WEAPON_TEXTURE_WIDTH: float = 62.0
var inventory_icon: Texture2D
@export_range(1, 12, 1) var projectiles_per_shot: int = 1
@export_range(0.0, 45.0, 0.5) var spread_degrees: float = 0.0
@export_range(0.5, 2.5, 0.05) var recoil_strength: float = 1.0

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
	if _is_manual_aim():
		# El arma sigue al mouse aunque no haya enemigos y sólo dispara al
		# mantener el click izquierdo. El arsenal oculto hace exactamente lo
		# mismo, así que el modo manual no cambia el DPS del jugador.
		var aim_point := get_global_mouse_position()
		orient_toward(aim_point)
		if _cooldown <= 0.0 and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			if fire_toward(aim_point):
				_cooldown = effective_interval()
		return
	if _cooldown > 0.0:
		return
	var target := _find_nearest_enemy()
	if target:
		orient_toward(target.global_position)
		fire(target)
		_cooldown = effective_interval()

func _is_manual_aim() -> bool:
	return is_instance_valid(owner_player) and owner_player.manual_aim

## Mantiene el cañón apuntando al objetivo sin invertir visualmente la
## empuñadura. Al cruzar el eje izquierdo se refleja sobre Y.
func orient_toward(world_target: Vector2) -> void:
	global_rotation = global_position.direction_to(world_target).angle()
	var magnitude := maxf(absf(scale.y), 0.001)
	scale.y = -magnitude if cos(global_rotation) < 0.0 else magnitude
	# Sólo el arma representada visualmente gobierna la pose del personaje.
	# El arsenal oculto sigue disparando, pero no debe pelear por la orientación.
	if is_instance_valid(owner_player) and visible:
		owner_player.face_weapon_toward(world_target)

func _find_nearest_enemy() -> Enemy:
	# Los árboles son botín opcional: el arma sólo los apunta si no hay ningún
	# enemigo de combate dentro del alcance. Así no se pierde DPS en la horda.
	var nearest: Enemy
	var nearest_tree: Enemy
	var nearest_distance_squared := effective_range() * effective_range()
	var tree_distance_squared := nearest_distance_squared
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Enemy
		if not is_instance_valid(enemy):
			continue
		var distance_squared := global_position.distance_squared_to(enemy.global_position)
		if enemy.behavior == &"tree":
			if distance_squared <= tree_distance_squared:
				tree_distance_squared = distance_squared
				nearest_tree = enemy
		elif distance_squared <= nearest_distance_squared:
			nearest_distance_squared = distance_squared
			nearest = enemy
	return nearest if nearest else nearest_tree

func fire(target: Enemy) -> void:
	fire_toward(target.global_position)

## Dispara hacia un punto del mundo, sin exigir un enemigo. Devuelve false si
## no hay escena de proyectil o el punto coincide con la boca del arma.
func fire_toward(world_target: Vector2) -> bool:
	if not projectile_scene:
		return false
	if global_position.distance_squared_to(world_target) <= 0.0001:
		return false
	var crit := randf() < effective_crit_chance()
	var base_direction := global_position.direction_to(world_target)
	var shot_range := effective_range()
	for index in projectiles_per_shot:
		var bullet := projectile_scene.instantiate() as Bullet
		bullet.global_position = global_position
		var spread := 0.0
		if projectiles_per_shot > 1:
			var normalized_index := float(index) / float(projectiles_per_shot - 1) - 0.5
			spread = normalized_index * deg_to_rad(spread_degrees)
		elif spread_degrees > 0.0:
			spread = deg_to_rad(randf_range(-spread_degrees, spread_degrees))
		bullet.direction = base_direction.rotated(spread)
		bullet.damage = effective_damage() * (effective_crit_multiplier() if crit else 1.0)
		bullet.is_crit = crit
		bullet.speed = projectile_speed * randf_range(0.94, 1.03)
		bullet.max_distance = shot_range
		# El tiempo de vida queda como red de seguridad, pero nunca debe impedir
		# que una mejora de alcance se traduzca en distancia real de recorrido.
		bullet.lifetime = maxf(bullet.lifetime, shot_range / maxf(bullet.speed, 1.0) + 0.1)
		bullet.projectile_color = projectile_color
		bullet.projectile_radius = projectile_radius
		bullet.projectile_style = projectile_style
		bullet.rotation = bullet.direction.angle()
		get_tree().current_scene.add_child(bullet)
	get_tree().call_group("sfx", "play_weapon", weapon_style)
	var kick_strength := 0.45
	match weapon_style:
		&"smg": kick_strength = 0.22
		&"shotgun": kick_strength = 4.0
		&"cannon": kick_strength = 3.2
	get_tree().call_group("game", "weapon_kick", kick_strength)
	get_tree().call_group("game", "spawn_weapon_discharge", global_position, base_direction, weapon_style, projectile_color)
	_recoil = recoil_strength
	queue_redraw()
	return true

func _draw() -> void:
	draw_set_transform(Vector2(-3.5 * _recoil, 0.0))
	if weapon_texture:
		# Se dibuja respetando la proporción real del arma y recortando el padding
		# transparente: un rifle horizontal no debe quedar aplastado en un cuadrado.
		var used := TextureUtils.used_rect(weapon_texture)
		var tex_size := weapon_texture.get_size()
		# El nodo del arma lleva su propia escala (WEAPON_VISUAL_SCALE); se
		# compensa para que el arma mida lo mismo en pantalla sin importar eso.
		var node_scale := absf(scale.x)
		if node_scale <= 0.001:
			node_scale = 1.0
		var draw_scale := (WEAPON_TEXTURE_WIDTH / node_scale) / maxf(used.size.x, 1.0)
		var origin := -(used.position + used.size * 0.5) * draw_scale
		draw_texture_rect(weapon_texture, Rect2(origin, tex_size * draw_scale), false)
	else:
		match weapon_style:
			&"smg":
				draw_rect(Rect2(-10, -5, 20, 10), weapon_color)
				draw_rect(Rect2(5, -2, 12, 4), weapon_color.lightened(0.25))
				draw_colored_polygon(PackedVector2Array([Vector2(-5, 4), Vector2(3, 4), Vector2(0, 12), Vector2(-7, 10)]), weapon_color.darkened(0.4))
			&"shotgun":
				draw_rect(Rect2(-13, -7, 23, 5), weapon_color.darkened(0.35))
				draw_rect(Rect2(-13, 2, 23, 5), weapon_color.darkened(0.35))
				draw_rect(Rect2(7, -6, 14, 3), weapon_color.lightened(0.25))
				draw_rect(Rect2(7, 3, 14, 3), weapon_color.lightened(0.25))
				draw_colored_polygon(PackedVector2Array([Vector2(-10, 5), Vector2(-1, 5), Vector2(-7, 15), Vector2(-14, 12)]), Color("8b5b3d"))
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
		if weapon_style == &"shotgun":
			var flash := PackedVector2Array([Vector2(18, -11), Vector2(38, 0), Vector2(18, 11), Vector2(24, 0)])
			draw_colored_polygon(flash, Color(projectile_color.r, projectile_color.g, projectile_color.b, minf(_recoil, 1.0) * 0.75))
			draw_circle(Vector2(24, 0), 7.0, Color(1.0, 0.95, 0.72, minf(_recoil, 1.0)))
		else:
			draw_circle(Vector2(15.0, 0.0), 3.5 + 2.0 * _recoil, Color(projectile_color.r, projectile_color.g, projectile_color.b, minf(_recoil, 1.0) * 0.9))
