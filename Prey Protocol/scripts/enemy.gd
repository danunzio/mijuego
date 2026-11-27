class_name Enemy
extends CharacterBody2D

@export var move_speed: float = 120.0
@export var max_health: int = 3
@export var contact_damage: int = 1
@export var material_scene: PackedScene
@export var material_amount: int = 1
@export var item_scene: PackedScene
@export var item_drop_chance: float = 0.03
@export var burst_scene: PackedScene
@export_category("Feedback")
@export var flash_time: float = 0.08
@export_category("Ranged Variant")
@export var is_ranged: bool = false
@export var projectile_scene: PackedScene
@export var shoot_interval: float = 1.8
@export var preferred_range: float = 230.0
@export var projectile_damage: int = 1

var _shoot_cooldown: float = 0.0
var _flash_left: float = 0.0

var health: int
var target: Player

func _ready() -> void:
	health = max_health
	add_to_group("enemies")
	queue_redraw()

func _physics_process(delta: float) -> void:
	if not is_instance_valid(target):
		target = get_tree().get_first_node_in_group("player") as Player
	if is_instance_valid(target):
		var distance := global_position.distance_to(target.global_position)
		if is_ranged and distance <= preferred_range:
			velocity = Vector2.ZERO
			_shoot_cooldown -= delta
			if _shoot_cooldown <= 0.0:
				_shoot_at_player()
				_shoot_cooldown = shoot_interval
		else:
			velocity = global_position.direction_to(target.global_position) * move_speed
		move_and_slide()
		for index in get_slide_collision_count():
			var collision := get_slide_collision(index)
			if collision.get_collider() is Player:
				(collision.get_collider() as Player).take_contact_damage(contact_damage)

func _process(delta: float) -> void:
	if _flash_left <= 0.0:
		return
	_flash_left = maxf(_flash_left - delta, 0.0)
	queue_redraw()

func take_damage(amount: int) -> void:
	health -= amount
	_flash_left = flash_time
	queue_redraw()
	if health <= 0:
		die()

func die() -> void:
	var game := get_tree().get_first_node_in_group("game") as Game
	for index in material_amount:
		if not material_scene:
			break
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
		get_parent().call_deferred("add_child", burst)
	queue_free()

func _shoot_at_player() -> void:
	if not projectile_scene or not is_instance_valid(target):
		return
	var projectile := projectile_scene.instantiate() as EnemyProjectile
	projectile.global_position = global_position
	projectile.direction = global_position.direction_to(target.global_position)
	projectile.damage = projectile_damage
	get_tree().current_scene.add_child(projectile)

func _draw() -> void:
	var enemy_color := Color("a66cff") if is_ranged else Color("f05454")
	if _flash_left > 0.0:
		enemy_color = Color("ffffff")
	draw_circle(Vector2.ZERO, 16.0, enemy_color)
	draw_circle(Vector2.ZERO, 16.0, Color("ffd0d0"), false, 2.0)
	draw_circle(Vector2(-5.0, -3.0), 2.5, Color("380c12"))
	draw_circle(Vector2(5.0, -3.0), 2.5, Color("380c12"))
	if is_ranged:
		draw_arc(Vector2.ZERO, 22.0, 0.0, TAU, 24, Color("d9c2ff"), 2.0)
