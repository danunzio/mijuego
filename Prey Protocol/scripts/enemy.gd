class_name Enemy
extends CharacterBody2D

const TextureUtils = preload("res://scripts/texture_utils.gd")
const COMBAT_BODY_SIZE: float = 52.0

signal died

@export_category("Stats")
@export var move_speed: float = 120.0
@export var max_health: float = 3.0
@export var contact_damage: int = 1
@export var behavior: StringName = &"chase"
@export var body_texture: Texture2D
@export var size_scale: float = 1.0

@export_category("Crowd Movement")
@export_range(20.0, 90.0, 1.0) var separation_radius: float = 56.0
@export_range(0.0, 1.0, 0.05) var separation_weight: float = 0.25

@export_category("Drops")
@export var material_scene: PackedScene
@export var material_amount: int = 1
@export_range(0.0, 1.0, 0.01) var material_drop_chance: float = 1.0
@export var item_scene: PackedScene
@export var item_drop_chance: float = 0.03
@export var burst_scene: PackedScene

@export_category("Elite")
@export var show_health_bar: bool = false
@export var elite: bool = false
@export var health_bar_width: float = 44.0
@export var health_bar_height: float = 4.0

@export_category("Feedback")
@export var flash_time: float = 0.08
## Si es mayor que cero, el objeto muere por cantidad de impactos y no por daño.
## Los árboles usan 8 golpes, como la referencia.
@export var hit_limit: int = 0

@export_category("Shooter")
@export var projectile_scene: PackedScene
@export var shoot_interval: float = 1.8
@export var shoot_windup: float = 0.3
@export var preferred_range: float = 230.0
@export var projectile_damage: int = 1
@export var blood_color: Color = Color("75f05a")

@export_category("Charger")
@export var charge_windup: float = 0.5
@export var charge_duration: float = 0.32
@export var charge_speed: float = 430.0
@export var charge_recover: float = 0.7

@export_category("Boss")
@export var boss_volley_interval: float = 2.6
@export var boss_volley_windup: float = 0.55
@export var boss_projectile_count: int = 8

var health: float
var target: Player
var _hits_taken: int = 0
var _dead: bool = false

var _flash_left: float = 0.0
var _hit_pop: float = 0.0
var _wobble_phase: float = 0.0
var _shoot_cooldown: float = 0.0
var _windup_left: float = 0.0
var _charge_state: StringName = &"chase"
var _state_time: float = 0.0
var _charge_cooldown: float = 0.0
var _dash_direction: Vector2 = Vector2.ZERO
var _volley_cooldown: float = 0.0
var _volley_windup: float = 0.0
var _separation_velocity: Vector2 = Vector2.ZERO
var _separation_slot: int = 0

@onready var sprite: Sprite2D = $Sprite
@onready var _telegraph: TelegraphRing = $Telegraph
var _sprite_base_scale: Vector2

func _ready() -> void:
	health = max_health
	add_to_group("enemies")
	if behavior == &"tree":
		add_to_group("trees")
		sprite.visible = false
		# El tronco es angosto pero la copa ocupa casi todo el sprite dibujado:
		# una forma propia evita que los disparos dirigidos a la copa no cuenten.
		var tree_shape := ($CollisionShape2D.shape as CircleShape2D).duplicate() as CircleShape2D
		tree_shape.radius = 28.0
		$CollisionShape2D.shape = tree_shape
	if body_texture:
		sprite.texture = body_texture
		# Igual que el jugador: escalar por el área opaca, no por el lienzo, para
		# que el arte de referencia conserve el tamaño del rol.
		var used := TextureUtils.used_rect(body_texture)
		var longest_side := maxf(used.size.x, used.size.y)
		sprite.scale = Vector2.ONE * (COMBAT_BODY_SIZE / maxf(longest_side, 1.0))
		sprite.offset = body_texture.get_size() * 0.5 - used.get_center()
	_sprite_base_scale = sprite.scale
	scale = Vector2.ONE * maxf(size_scale, 0.1)
	_wobble_phase = randf() * TAU
	_separation_slot = get_instance_id() % 4
	_telegraph.visible = false
	if behavior == &"boss":
		_telegraph.line_width = 5.0

func _physics_process(delta: float) -> void:
	if not is_instance_valid(target):
		target = get_tree().get_first_node_in_group("player") as Player
	if not is_instance_valid(target):
		return
	var distance := global_position.distance_to(target.global_position)
	match behavior:
		&"tree":
			velocity = Vector2.ZERO
		&"shooter":
			_update_shooter(delta, distance)
		&"charger":
			_update_charger(delta, distance)
		&"boss":
			_update_boss(delta, distance)
		_:
			velocity = global_position.direction_to(target.global_position) * move_speed
	_apply_crowd_separation()
	move_and_slide()

func _apply_crowd_separation() -> void:
	if behavior == &"tree" or behavior == &"boss" or (behavior == &"charger" and _charge_state == &"dash"):
		return
	# Repartir la consulta O(n) entre cuatro fotogramas mantiene estable el
	# movimiento y reduce mucho el coste cuando se alcanza el límite de enemigos.
	if Engine.get_physics_frames() % 4 != _separation_slot:
		velocity += _separation_velocity
		return
	var repulsion := Vector2.ZERO
	var neighbor_count := 0
	var radius := separation_radius * maxf(size_scale, 0.7)
	var radius_squared := radius * radius
	for node in get_tree().get_nodes_in_group("enemies"):
		var other := node as Enemy
		if other == null or other == self or other.behavior == &"tree" or other._dead:
			continue
		var offset := global_position - other.global_position
		var distance_squared := offset.length_squared()
		if distance_squared <= 0.001 or distance_squared >= radius_squared:
			continue
		var distance := sqrt(distance_squared)
		repulsion += offset / distance * (1.0 - distance / radius)
		neighbor_count += 1
	if neighbor_count == 0:
		_separation_velocity = Vector2.ZERO
		return
	repulsion /= float(neighbor_count)
	var separation_speed := maxf(move_speed, 100.0) * separation_weight
	_separation_velocity = repulsion.limit_length(1.0) * separation_speed
	velocity += _separation_velocity

func _update_shooter(delta: float, distance: float) -> void:
	if distance > preferred_range:
		velocity = global_position.direction_to(target.global_position) * move_speed
		return
	velocity = Vector2.ZERO
	if _windup_left > 0.0:
		_windup_left -= delta
		if _windup_left <= 0.0:
			_shoot_at_player()
			_shoot_cooldown = shoot_interval
		return
	_shoot_cooldown -= delta
	if _shoot_cooldown <= 0.0:
		_windup_left = shoot_windup

func _update_charger(delta: float, distance: float) -> void:
	_charge_cooldown = maxf(_charge_cooldown - delta, 0.0)
	match _charge_state:
		&"windup":
			velocity = Vector2.ZERO
			_state_time -= delta
			if _state_time <= 0.0:
				_charge_state = &"dash"
				_state_time = charge_duration
				_dash_direction = global_position.direction_to(target.global_position)
				_telegraph.visible = false
		&"dash":
			velocity = _dash_direction * charge_speed
			_state_time -= delta
			if _state_time <= 0.0:
				_charge_state = &"recover"
				_state_time = charge_recover
		&"recover":
			velocity = velocity.move_toward(Vector2.ZERO, 900.0 * delta)
			_state_time -= delta
			if _state_time <= 0.0:
				_charge_state = &"chase"
				_charge_cooldown = 1.4
		_:
			velocity = global_position.direction_to(target.global_position) * move_speed
			if distance <= 300.0 and _charge_cooldown <= 0.0:
				_charge_state = &"windup"
				_state_time = charge_windup
				_telegraph.visible = true

func _update_boss(delta: float, distance: float) -> void:
	velocity = global_position.direction_to(target.global_position) * move_speed
	_volley_cooldown -= delta
	if _volley_windup > 0.0:
		_volley_windup -= delta
		velocity = Vector2.ZERO
		_telegraph.visible = true
		if _volley_windup <= 0.0:
			_fire_volley()
			_volley_cooldown = boss_volley_interval
			_telegraph.visible = false
	elif _volley_cooldown <= 0.0 and distance < 460.0:
		_volley_windup = boss_volley_windup
		_telegraph.radius = 90.0
		_telegraph.ring_color = Color("c17dff")
		_telegraph.visible = true

func _process(delta: float) -> void:
	if behavior == &"tree":
		# Los árboles también se destruyen: el golpe debe sacudir la copa.
		_flash_left = maxf(_flash_left - delta, 0.0)
		_hit_pop = maxf(_hit_pop - delta * 6.0, 0.0)
		queue_redraw()
		return
	_flash_left = maxf(_flash_left - delta, 0.0)
	_hit_pop = maxf(_hit_pop - delta * 6.0, 0.0)
	var wobble := sin(Time.get_ticks_msec() * 0.012 + _wobble_phase) * 0.07
	var lean := clampf(velocity.x / maxf(move_speed, 1.0), -1.0, 1.0) * 0.1
	sprite.rotation = lerpf(sprite.rotation, wobble + lean, minf(delta * 10.0, 1.0))
	var speed_ratio := clampf(velocity.length() / maxf(move_speed, 1.0), 0.0, 1.0)
	var warning := _windup_left > 0.0 or _volley_windup > 0.0
	var pulse := 0.0
	if warning:
		pulse = 0.06 + 0.03 * absf(sin(Time.get_ticks_msec() * 0.04))
	var target_scale := Vector2(
		_sprite_base_scale.x * (1.0 + 0.05 * speed_ratio + pulse + 0.1 * _hit_pop),
		_sprite_base_scale.y * (1.0 - 0.05 * speed_ratio + pulse + 0.1 * _hit_pop),
	)
	sprite.scale = sprite.scale.lerp(target_scale, minf(delta * 10.0, 1.0))
	if absf(velocity.x) > 1.0:
		sprite.flip_h = velocity.x < 0.0
	if sprite.material:
		var glow := 0.0
		if warning:
			# El jefe ya tiene anillo y pulso de escala: no necesita blanquearse.
			if behavior == &"boss":
				glow = 0.2 + 0.14 * absf(sin(Time.get_ticks_msec() * 0.02))
			else:
				glow = 0.42 + 0.3 * absf(sin(Time.get_ticks_msec() * 0.02))
		var flash := maxf(_flash_left / maxf(flash_time, 0.01), glow)
		sprite.material.set_shader_parameter("flash", clampf(flash, 0.0, 1.0))

func _draw() -> void:
	if behavior == &"tree":
		_draw_tree()
		return
	# Sombra de contacto; se escala con el tamaño del rol por la escala del nodo.
	draw_set_transform(Vector2(0.0, 11.0), 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 17.0, Color(0.0, 0.0, 0.0, 0.45))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if elite:
		# Aura dorada para distinguir al élite de un bruto común.
		draw_arc(Vector2.ZERO, 30.0, 0.0, TAU, 40, Color(1.0, 0.78, 0.25, 0.55), 3.0, true)
	if show_health_bar and max_health > 0.0:
		_draw_health_bar()

func _draw_tree() -> void:
	var seconds := float(Time.get_ticks_msec()) * 0.001
	var sway := sin(seconds * 1.6 + _wobble_phase) * 1.6
	var shake := sin(seconds * 42.0) * 6.0 * _hit_pop
	var flash := clampf(_flash_left / maxf(flash_time, 0.01), 0.0, 1.0)
	var trunk := Color("6f4630").lerp(Color.WHITE, flash * 0.5)
	var trunk_edge := Color("2b211d").lerp(Color.WHITE, flash * 0.45)
	var crown_dark := Color("233a2b").lerp(Color.WHITE, flash * 0.35)
	var canopy := Color("517f4d").lerp(Color.WHITE, flash * 0.4)
	var highlight := Color("79a95f").lerp(Color.WHITE, flash * 0.35)
	draw_set_transform(Vector2(0.0, 18.0), 0.0, Vector2(1.0, 0.36))
	draw_circle(Vector2.ZERO, 24.0, Color(0.0, 0.0, 0.0, 0.34))
	draw_set_transform(Vector2(shake * 0.35, 0.0))
	draw_rect(Rect2(-7.0, -5.0, 14.0, 35.0), trunk)
	draw_polyline(PackedVector2Array([Vector2(-7, 30), Vector2(-7, -5), Vector2(7, -5), Vector2(7, 30)]), trunk_edge, 3.0)
	draw_set_transform(Vector2.ZERO)
	var offset := Vector2(sway + shake, 0.0)
	for crown in [Vector2(-16, -18), Vector2(15, -20), Vector2(0, -34), Vector2(0, -12)]:
		draw_circle(crown + offset, 18.0, crown_dark)
		draw_circle(crown + offset, 14.5, canopy)
	draw_circle(Vector2(-5, -37) + offset, 5.0, highlight)
	# Hojas que caen: comunican que el árbol es un objeto vivo y destructible.
	for index in 3:
		var phase := fmod(seconds * 0.24 + float(index) * 0.31 + _wobble_phase, 1.0)
		var leaf := Vector2(-20.0 + float(index) * 18.0 + sin(seconds * 1.3 + float(index)) * 4.0, -26.0 + phase * 52.0)
		draw_circle(leaf, 2.0, Color(0.56, 0.74, 0.46, (1.0 - phase) * 0.55))
	if _hit_pop > 0.05:
		draw_circle(offset + Vector2(0.0, -20.0), 26.0 + (1.0 - _hit_pop) * 10.0, Color(0.85, 1.0, 0.75, _hit_pop * 0.12))

## Barra sobre el enemigo para roles de élite: leer la amenaza sin apartar la
## vista del combate. El color cambia con el porcentaje restante.
func _draw_health_bar() -> void:
	var ratio := clampf(health / max_health, 0.0, 1.0)
	var top_left := Vector2(-health_bar_width * 0.5, -46.0)
	var back := Rect2(top_left, Vector2(health_bar_width, health_bar_height))
	draw_rect(Rect2(back.position - Vector2(2.0, 2.0), back.size + Vector2(4.0, 4.0)), Color(0.0, 0.0, 0.0, 0.85))
	draw_rect(back, Color(0.09, 0.10, 0.12, 0.95))
	if ratio > 0.0:
		draw_rect(Rect2(back.position, Vector2(back.size.x * ratio, back.size.y)), _health_bar_color(ratio))

func _health_bar_color(ratio: float) -> Color:
	if elite:
		return Color(1.0, 0.78, 0.25)
	if ratio > 0.6:
		return Color(0.42, 0.9, 0.45)
	if ratio > 0.3:
		return Color(0.95, 0.78, 0.3)
	return Color(0.92, 0.32, 0.34)

func take_damage(amount: float, crit: bool = false) -> void:
	if _dead:
		return
	var applied_damage := minf(amount, maxf(health, 0.0))
	var lethal := false
	if hit_limit > 0:
		# Árboles: ocho impactos sin importar el daño del arma, como en la
		# referencia. La vida restante sólo alimenta la lectura visual.
		_hits_taken += 1
		health = maxf(max_health * (1.0 - float(_hits_taken) / float(hit_limit)), 0.0)
		lethal = _hits_taken >= hit_limit
	else:
		health -= amount
		lethal = health <= 0.0
	_flash_left = flash_time
	_hit_pop = 1.0
	if show_health_bar:
		queue_redraw()
	if applied_damage > 0:
		get_tree().call_group("game", "notify_enemy_damage", maxi(roundi(applied_damage), 1), global_position, get_instance_id(), crit, blood_color, lethal, lethal and (elite or behavior == &"boss"))
		get_tree().call_group("game", "spawn_blood", global_position, blood_color, applied_damage, lethal)
		get_tree().call_group("sfx", "play_hit")
	if lethal:
		get_tree().call_group("sfx", "play_kill")
		die()

func die() -> void:
	if _dead:
		return
	_dead = true
	remove_from_group("enemies")
	add_to_group("dying_enemies")
	set_physics_process(false)
	collision_layer = 0
	collision_mask = 0
	died.emit()
	var game := get_tree().get_first_node_in_group("game") as Game
	if game:
		game.notify_enemy_died(behavior)
	for index in material_amount:
		if not material_scene:
			break
		if randf() > material_drop_chance:
			continue
		var drop := material_scene.instantiate() as MaterialPickup
		var drop_position := position + Vector2.from_angle(TAU * float(index) / maxf(material_amount, 1.0)) * 7.0
		if game:
			game.register_material_drop(drop, drop_position)
		else:
			drop.position = drop_position
			get_parent().call_deferred("add_child", drop)
	if item_scene and randf() <= item_drop_chance:
		var item := item_scene.instantiate() as Area2D
		get_parent().call_deferred("add_child", item)
		item.position = position
	if burst_scene:
		var burst := burst_scene.instantiate() as Node2D
		burst.position = position
		if burst is DeathBurst:
			(burst as DeathBurst).burst_color = blood_color
		get_parent().call_deferred("add_child", burst)
	var death_tween := create_tween().set_parallel(true)
	death_tween.tween_property(sprite, "scale", _sprite_base_scale * Vector2(1.45, 0.22), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	death_tween.tween_property(sprite, "rotation", sprite.rotation + randf_range(-0.42, 0.42), 0.16)
	death_tween.tween_property(sprite, "modulate:a", 0.0, 0.16)
	death_tween.chain().tween_callback(queue_free)

func _shoot_at_player() -> void:
	if not projectile_scene or not is_instance_valid(target):
		return
	var projectile := projectile_scene.instantiate() as EnemyProjectile
	projectile.global_position = global_position
	projectile.direction = global_position.direction_to(target.global_position)
	projectile.rotation = projectile.direction.angle()
	projectile.damage = projectile_damage
	get_tree().current_scene.add_child(projectile)
	get_tree().call_group("sfx", "play_enemy_shot")

func _fire_volley() -> void:
	if not projectile_scene:
		return
	for index in boss_projectile_count:
		var projectile := projectile_scene.instantiate() as EnemyProjectile
		projectile.global_position = global_position
		projectile.direction = Vector2.from_angle(TAU * float(index) / float(boss_projectile_count))
		projectile.rotation = projectile.direction.angle()
		projectile.damage = projectile_damage
		projectile.speed = 230.0
		get_tree().current_scene.add_child(projectile)
	get_tree().call_group("sfx", "play_enemy_shot")
