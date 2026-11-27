class_name Game
extends Node2D

@export_category("Arena")
@export var arena_size: Vector2 = Vector2(1280.0, 720.0)
@export var spawn_margin: float = 32.0
@export var minimum_spawn_distance: float = 220.0

@export_category("Materials")
@export var maximum_ground_materials: int = 50

@export_category("Wave")
@export var wave_number: int = 1
@export var total_waves: int = 20
@export var wave_duration: float = 30.0
@export var wave_duration_growth: float = 5.0
@export var maximum_wave_duration: float = 60.0
@export var enemy_spawn_interval: float = 1.0
@export var wave_complete_display_time: float = 1.4
@export var enemy_scene: PackedScene
@export_category("Difficulty Progression")
@export var enemy_health_per_wave: int = 1
@export var enemy_damage_step_waves: int = 3
@export var spawn_interval_reduction_per_wave: float = 0.05
@export var minimum_spawn_interval: float = 0.35
@export var maximum_enemies: int = 100
@export var ranged_enemy_start_wave: int = 4
@export var ranged_enemy_base_chance: float = 0.22

@onready var player: Player = $Player
@onready var enemies: Node2D = $Enemies
@onready var hud: GameHUD = $HUD
@onready var camera_shake: CameraShake = $Camera2D

var _time_left: float
var _spawn_cooldown: float = 0.0
var _material_bag: int = 0
enum Phase { COMBAT, PAUSED, WAVE_COMPLETE, ITEMS, UPGRADES, SHOP, VICTORY, DEFEAT }

const UPGRADE_POOL: Array[Dictionary] = [
	{"id": &"max_health", "title": "VIDA REFORZADA", "description": "+2 vida máxima"},
	{"id": &"move_speed", "title": "MOVILIDAD", "description": "+10% velocidad de movimiento"},
	{"id": &"damage", "title": "MUNICIÓN PESADA", "description": "+1 daño de pistola"},
	{"id": &"fire_rate", "title": "MECANISMO RÁPIDO", "description": "+10% velocidad de ataque"},
	{"id": &"range", "title": "SENSORES", "description": "+25 px de alcance"},
]

const GUN_SCENE: PackedScene = preload("res://scenes/gun.tscn")
const DAMAGE_NUMBER_SCENE: PackedScene = preload("res://scenes/damage_number.tscn")
const SHOP_OFFERS: Array[Dictionary] = [
	{"id": &"sidearm", "title": "PISTOLA AUXILIAR", "description": "Equilibrada y fiable", "cost": 6, "damage": 1, "interval": 0.4, "range": 250.0},
	{"id": &"repeater", "title": "REPETIDORA", "description": "Dispara rápido a corta distancia", "cost": 10, "damage": 1, "interval": 0.24, "range": 210.0},
	{"id": &"cannon", "title": "CAÑÓN DE MANO", "description": "Lento, potente y de largo alcance", "cost": 14, "damage": 3, "interval": 0.9, "range": 310.0},
]
const ITEM_POOL: Array[Dictionary] = [
	{"id": &"bio_plate", "title": "PLACA BIOLÓGICA", "description": "+1 vida máxima y recuperas 1 HP"},
	{"id": &"stimulant", "title": "ESTIMULANTE", "description": "+5% velocidad de movimiento"},
	{"id": &"experimental_ammo", "title": "MUNICIÓN EXPERIMENTAL", "description": "+1 daño para todas tus armas"},
]

var _phase: Phase = Phase.COMBAT
var _endless_mode: bool = false
var _shop_purchased: Dictionary = {}
var _pending_item_count: int = 0
var _pending_items: Array[Dictionary] = []
var _current_item: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("game")
	_time_left = _wave_duration_for(wave_number)
	player.arena_size = arena_size
	player.stats_changed.connect(_on_player_stats_changed)
	player.damaged.connect(_on_player_damaged)
	hud.upgrade_selected.connect(_on_upgrade_selected)
	hud.resume_requested.connect(_resume_game)
	hud.restart_requested.connect(_restart_game)
	hud.shop_purchase_requested.connect(_on_shop_purchase_requested)
	hud.next_wave_requested.connect(_start_next_wave)
	hud.victory_continue_requested.connect(_continue_after_victory)
	hud.item_take_requested.connect(_on_item_take_requested)
	_on_player_stats_changed()
	hud.update_wave(wave_number, _time_left)
	queue_redraw()

func _process(delta: float) -> void:
	if Input.is_action_just_pressed("ui_cancel"):
		if _phase == Phase.COMBAT:
			_pause_game()
		elif _phase == Phase.PAUSED:
			_resume_game()
		return
	if _phase == Phase.DEFEAT:
		if Input.is_action_just_pressed("ui_accept") or Input.is_key_pressed(KEY_R):
			_restart_game()
		return
	if _phase != Phase.COMBAT:
		return
	_time_left -= delta
	_spawn_cooldown -= delta
	if _spawn_cooldown <= 0.0:
		spawn_enemy()
		_spawn_cooldown = _current_spawn_interval()
	hud.update_wave(wave_number, _time_left)
	if _time_left <= 0.0:
		complete_wave()

func spawn_enemy() -> void:
	if not enemy_scene or get_tree().get_nodes_in_group("enemies").size() >= maximum_enemies:
		return
	var enemy := enemy_scene.instantiate() as Enemy
	enemy.target = player
	enemy.max_health += (wave_number - 1) * enemy_health_per_wave
	enemy.contact_damage += floori(float(wave_number - 1) / float(maxi(enemy_damage_step_waves, 1)))
	enemy.projectile_damage = enemy.contact_damage
	if wave_number >= ranged_enemy_start_wave:
		var ranged_chance := minf(ranged_enemy_base_chance + float(wave_number - ranged_enemy_start_wave) * 0.025, 0.5)
		enemy.is_ranged = randf() <= ranged_chance
	enemy.position = _random_spawn_position()
	enemies.add_child(enemy)

func _current_spawn_interval() -> float:
	return maxf(enemy_spawn_interval - float(wave_number - 1) * spawn_interval_reduction_per_wave, minimum_spawn_interval)

func _wave_duration_for(wave: int) -> float:
	return minf(wave_duration + float(wave - 1) * wave_duration_growth, maximum_wave_duration)

func _random_spawn_position() -> Vector2:
	var farthest := Vector2.ZERO
	var farthest_distance := -1.0
	for attempt in 6:
		var candidate := _random_edge_position()
		var distance := candidate.distance_to(player.global_position)
		if distance >= minimum_spawn_distance:
			return candidate
		if distance > farthest_distance:
			farthest_distance = distance
			farthest = candidate
	return farthest

func _random_edge_position() -> Vector2:
	match randi() % 4:
		0: return Vector2(randf_range(spawn_margin, arena_size.x - spawn_margin), spawn_margin)
		1: return Vector2(arena_size.x - spawn_margin, randf_range(spawn_margin, arena_size.y - spawn_margin))
		2: return Vector2(randf_range(spawn_margin, arena_size.x - spawn_margin), arena_size.y - spawn_margin)
		_: return Vector2(spawn_margin, randf_range(spawn_margin, arena_size.y - spawn_margin))

func finish_game(victory: bool) -> void:
	if victory:
		complete_wave()
		return
	if _phase == Phase.DEFEAT or _phase == Phase.VICTORY:
		return
	_phase = Phase.DEFEAT
	hud.show_result(false, _build_run_summary())
	get_tree().paused = true

func complete_wave() -> void:
	if _phase != Phase.COMBAT:
		return
	_phase = Phase.WAVE_COMPLETE
	get_tree().paused = true
	_bag_uncollected_materials()
	_clear_combat_nodes()
	hud.update_stats(player)
	hud.show_wave_completed(wave_number)
	await get_tree().create_timer(wave_complete_display_time, true).timeout
	if _phase != Phase.WAVE_COMPLETE:
		return
	if wave_number >= total_waves and not _endless_mode:
		_show_victory()
		return
	_advance_after_wave()

func _advance_after_wave() -> void:
	if _pending_item_count > 0:
		_prepare_pending_items()
		_show_next_item()
	else:
		_begin_upgrades()

func _show_victory() -> void:
	_phase = Phase.VICTORY
	hud.show_victory(_build_run_summary(), wave_number)

func _continue_after_victory() -> void:
	if _phase != Phase.VICTORY:
		return
	_endless_mode = true
	hud.hide_transition()
	_advance_after_wave()

func _build_run_summary() -> String:
	return "NIVEL   %d\n\nARMAS   %d / 6\n\nMATERIALES   %d" % [
		player.level,
		player.weapon_count(),
		player.materials,
	]

func _bag_uncollected_materials() -> void:
	for node in get_tree().get_nodes_in_group("pickups"):
		var pickup := node as MaterialPickup
		if pickup:
			_material_bag += pickup.value
	hud.update_player(player, _material_bag)

func claim_bagged_material() -> int:
	if _material_bag <= 0:
		return 0
	_material_bag -= 1
	hud.update_player(player, _material_bag)
	return 1

func register_material_drop(drop: MaterialPickup, at: Vector2) -> void:
	drop.value += claim_bagged_material()
	var ground: Array[MaterialPickup] = []
	for node in get_tree().get_nodes_in_group("pickups"):
		var pickup := node as MaterialPickup
		if pickup and is_instance_valid(pickup):
			ground.append(pickup)
	if ground.size() >= maximum_ground_materials:
		ground.pick_random().value += drop.value
		drop.free()
		return
	drop.position = at
	enemies.call_deferred("add_child", drop)

func collect_item_drop() -> void:
	if _phase == Phase.COMBAT:
		_pending_item_count += 1

func _prepare_pending_items() -> void:
	_pending_items.clear()
	for index in _pending_item_count:
		var found_item: Dictionary = ITEM_POOL.pick_random()
		_pending_items.append(found_item)
	_pending_item_count = 0

func _show_next_item() -> void:
	if _pending_items.is_empty():
		_begin_upgrades()
		return
	_phase = Phase.ITEMS
	_current_item = _pending_items.pop_front()
	hud.show_found_item(_current_item, _pending_items.size(), player)

func _on_item_take_requested() -> void:
	if _phase != Phase.ITEMS or _current_item.is_empty():
		return
	player.apply_found_item(StringName(_current_item["id"]))
	_current_item.clear()
	_show_next_item()

func _begin_upgrades() -> void:
	_phase = Phase.UPGRADES
	hud.update_stats(player)
	hud.show_upgrades(_build_upgrade_options())

func _build_upgrade_options() -> Array[Dictionary]:
	var pool := UPGRADE_POOL.duplicate()
	pool.shuffle()
	var options: Array[Dictionary] = []
	for index in 3:
		options.append(pool[index])
	return options

func _on_upgrade_selected(upgrade_id: StringName) -> void:
	if _phase != Phase.UPGRADES:
		return
	var gun := player.primary_weapon()
	match upgrade_id:
		&"max_health":
			player.max_health += 2
			player.health += 2
		&"move_speed":
			player.move_speed *= 1.1
		&"damage":
			if gun:
				gun.damage += 1
		&"fire_rate":
			if gun:
				gun.fire_interval = maxf(gun.fire_interval * 0.9, 0.08)
		&"range":
			if gun:
				gun.attack_range += 25.0
	player.stats_changed.emit()
	_phase = Phase.SHOP
	_shop_purchased.clear()
	hud.show_shop(wave_number, SHOP_OFFERS, player, _shop_purchased)

func _on_shop_purchase_requested(offer_id: StringName) -> void:
	if _phase != Phase.SHOP or _shop_purchased.has(offer_id) or player.weapon_count() >= 6:
		return
	var offer := _find_shop_offer(offer_id)
	if offer.is_empty() or player.materials < int(offer["cost"]):
		return
	player.materials -= int(offer["cost"])
	var gun := GUN_SCENE.instantiate() as AutoGun
	gun.name = String(offer["title"]).to_pascal_case()
	gun.damage = int(offer["damage"])
	gun.fire_interval = float(offer["interval"])
	gun.attack_range = float(offer["range"])
	_configure_weapon_presentation(gun, offer_id)
	player.get_node("Weapons").add_child(gun)
	player.refresh_weapon_layout()
	_shop_purchased[offer_id] = true
	player.stats_changed.emit()
	hud.show_shop(wave_number, SHOP_OFFERS, player, _shop_purchased)

func _find_shop_offer(offer_id: StringName) -> Dictionary:
	for offer in SHOP_OFFERS:
		if offer["id"] == offer_id:
			return offer
	return {}

func _configure_weapon_presentation(gun: AutoGun, offer_id: StringName) -> void:
	match offer_id:
		&"repeater":
			gun.weapon_style = &"repeater"
			gun.weapon_color = Color("54d9ff")
			gun.projectile_color = Color("54d9ff")
			gun.projectile_style = &"rapid"
			gun.projectile_speed = 920.0
			gun.projectile_radius = 3.0
		&"cannon":
			gun.weapon_style = &"cannon"
			gun.weapon_color = Color("ff7b3d")
			gun.projectile_color = Color("ff9a4d")
			gun.projectile_style = &"heavy"
			gun.projectile_speed = 520.0
			gun.projectile_radius = 7.0
		_:
			gun.weapon_style = &"sidearm"
			gun.weapon_color = Color("ffe36e")
			gun.projectile_color = Color("ffe36e")
			gun.projectile_style = &"bullet"
			gun.projectile_speed = 720.0
			gun.projectile_radius = 5.0
	gun.queue_redraw()

func _start_next_wave() -> void:
	if _phase != Phase.SHOP:
		return
	wave_number += 1
	_time_left = _wave_duration_for(wave_number)
	_spawn_cooldown = 0.0
	player.position = arena_size * 0.5
	hud.hide_transition()
	hud.update_wave(wave_number, _time_left)
	_phase = Phase.COMBAT
	get_tree().paused = false

func _pause_game() -> void:
	if _phase != Phase.COMBAT:
		return
	_phase = Phase.PAUSED
	get_tree().paused = true
	hud.show_pause(player)

func _resume_game() -> void:
	if _phase != Phase.PAUSED:
		return
	hud.hide_transition()
	_phase = Phase.COMBAT
	get_tree().paused = false

func _restart_game() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _clear_combat_nodes() -> void:
	for group_name in [&"enemies", &"projectiles", &"pickups"]:
		for node in get_tree().get_nodes_in_group(group_name):
			node.queue_free()

func _on_player_stats_changed() -> void:
	hud.update_player(player, _material_bag)

func _on_player_damaged(amount: int, world_position: Vector2) -> void:
	camera_shake.shake(7.0, 0.2)
	var number := DAMAGE_NUMBER_SCENE.instantiate() as DamageNumber
	add_child(number)
	number.setup(amount, world_position)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, arena_size), Color("111820"))
	for x in range(0, int(arena_size.x), 64):
		draw_line(Vector2(x, 0), Vector2(x, arena_size.y), Color(0.12, 0.17, 0.21, 0.45), 1.0)
	for y in range(0, int(arena_size.y), 64):
		draw_line(Vector2(0, y), Vector2(arena_size.x, y), Color(0.12, 0.17, 0.21, 0.45), 1.0)
	draw_rect(Rect2(Vector2(2, 2), arena_size - Vector2(4, 4)), Color("52606d"), false, 4.0)
