class_name Player
extends CharacterBody2D

signal stats_changed
signal damaged(amount: int, world_position: Vector2)

@export_category("Movement")
@export var move_speed: float = 300.0
@export var arena_size: Vector2 = Vector2(1280.0, 720.0)
@export var arena_margin: float = 22.0

@export_category("Debug")
@export var bot_controlled: bool = false

var bot_direction: Vector2 = Vector2.ZERO

@export_category("Survival")
@export var starting_max_health: int = 10
@export var contact_invulnerability: float = 0.65
@export var experience_base: int = 5

var max_health: int
var health: int
var level: int = 1
var experience: int = 0
var materials: int = 0
var pickup_range_multiplier: float = 1.0
var _invulnerability_left: float = 0.0
var _flash_left: float = 0.0

@onready var sprite: Sprite2D = $Sprite
var _sprite_base_scale: Vector2

func _ready() -> void:
	_sprite_base_scale = sprite.scale
	max_health = starting_max_health
	health = max_health
	stats_changed.emit()
	refresh_weapon_layout()

func _physics_process(delta: float) -> void:
	_invulnerability_left = maxf(_invulnerability_left - delta, 0.0)
	_flash_left = maxf(_flash_left - delta, 0.0)
	var input_direction := bot_direction if bot_controlled else Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	velocity = input_direction * move_speed
	move_and_slide()
	position.x = clampf(position.x, arena_margin, arena_size.x - arena_margin)
	position.y = clampf(position.y, arena_margin, arena_size.y - arena_margin)
	_update_visual(delta, input_direction)

func _update_visual(delta: float, input_direction: Vector2) -> void:
	var speed_ratio := clampf(velocity.length() / maxf(move_speed, 1.0), 0.0, 1.0)
	var lean := clampf(velocity.x / maxf(move_speed, 1.0), -1.0, 1.0) * 0.16
	sprite.rotation = lerpf(sprite.rotation, lean, minf(delta * 12.0, 1.0))
	var target_scale := Vector2(
		_sprite_base_scale.x * (1.0 + 0.07 * speed_ratio),
		_sprite_base_scale.y * (1.0 - 0.07 * speed_ratio),
	)
	sprite.scale = sprite.scale.lerp(target_scale, minf(delta * 12.0, 1.0))
	if absf(input_direction.x) > 0.05:
		sprite.flip_h = input_direction.x < 0.0
	var flicker := _invulnerability_left > 0.0 and int(_invulnerability_left * 12.0) % 2 == 0
	sprite.self_modulate.a = 0.35 if flicker else 1.0
	if sprite.material:
		sprite.material.set_shader_parameter("flash", clampf(_flash_left / 0.12, 0.0, 1.0))

func take_contact_damage(amount: int) -> void:
	if _invulnerability_left > 0.0 or health <= 0:
		return
	health = maxi(health - amount, 0)
	_invulnerability_left = contact_invulnerability
	_flash_left = 0.12
	damaged.emit(amount, global_position)
	stats_changed.emit()
	if health == 0:
		get_tree().call_group("game", "finish_game", false)

func collect_material(value: int) -> void:
	materials += value
	experience += value
	while experience >= experience_needed():
		experience -= experience_needed()
		level += 1
		max_health += 1
		health += 1
	stats_changed.emit()

func experience_needed() -> int:
	return experience_base * level

func weapon_count() -> int:
	return $Weapons.get_child_count()

func primary_weapon() -> AutoGun:
	for child in $Weapons.get_children():
		var gun := child as AutoGun
		if gun:
			return gun
	return null

func refresh_weapon_layout() -> void:
	var weapons := $Weapons.get_children()
	for index in weapons.size():
		var angle := -PI * 0.5 + TAU * float(index) / float(maxi(weapons.size(), 1))
		var weapon := weapons[index] as Node2D
		weapon.position = Vector2.from_angle(angle) * 31.0
		weapon.rotation = angle

func apply_found_item(item_id: StringName) -> void:
	match item_id:
		&"bio_plate":
			max_health += 1
			health += 1
		&"armor_plate":
			max_health += 3
			health += 3
		&"stimulant":
			move_speed *= 1.08
		&"adrenal":
			scale_fire_interval(0.9)
		&"scope":
			add_weapon_range(30.0)
		&"experimental_ammo":
			add_weapon_damage(1)
		&"overcharger":
			add_weapon_damage(1)
			scale_fire_interval(0.9)
		&"magnetizer":
			pickup_range_multiplier = minf(pickup_range_multiplier + 0.4, 2.5)
	stats_changed.emit()

func add_weapon_damage(amount: int) -> void:
	for weapon in $Weapons.get_children():
		(weapon as AutoGun).damage += amount

func add_weapon_range(amount: float) -> void:
	for weapon in $Weapons.get_children():
		(weapon as AutoGun).attack_range += amount

func scale_fire_interval(factor: float) -> void:
	for weapon in $Weapons.get_children():
		var gun := weapon as AutoGun
		gun.fire_interval = maxf(gun.fire_interval * factor, 0.08)
