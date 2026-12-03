class_name Player
extends CharacterBody2D

const TextureUtils = preload("res://scripts/texture_utils.gd")

signal stats_changed
signal damaged(amount: int, world_position: Vector2)
signal leveled_up(new_level: int, levels_gained: int, world_position: Vector2)
signal healed(amount: int, world_position: Vector2)
signal armor_blocked(amount: int, world_position: Vector2)
signal dodged(world_position: Vector2)

const MAX_DODGE: float = 0.60
const MAX_LIFE_STEAL: float = 0.30
const COMBAT_BODY_SIZE: float = 50.0
const VANGUARD_COMBAT_BODY_SIZE: float = 72.0
const WEAPON_WAIST_MOUNT: Vector2 = Vector2(11.0, -9.0)
const WEAPON_VISUAL_SCALE: float = 0.48
const MAX_VISIBLE_WEAPONS: int = 1
## Orden horario desde el frente: S, SO, O, NO, N, NE, E, SE.
## RESERVADO: arte direccional del comando en ocho direcciones (reposo y caminata).
## El Vanguardia usa hoy el soldado chibi de una sola vista, así que estas hojas
## no se aplican; se conservan para cuando exista arte direccional del nuevo
## personaje. No borrar sin decidir antes si se retoma ese camino.
const VANGUARD_DIRECTION_FRAMES: Array[Texture2D] = [
	preload("res://assets/generated/vanguard_commando_directional/south.png"),
	preload("res://assets/generated/vanguard_commando_directional/southwest.png"),
	preload("res://assets/generated/vanguard_commando_directional/west.png"),
	preload("res://assets/generated/vanguard_commando_directional/northwest.png"),
	preload("res://assets/generated/vanguard_commando_directional/north.png"),
	preload("res://assets/generated/vanguard_commando_directional/northeast.png"),
	preload("res://assets/generated/vanguard_commando_directional/east.png"),
	preload("res://assets/generated/vanguard_commando_directional/southeast.png"),
]
const VANGUARD_DIRECTION_WALK_FRAMES: Array[Texture2D] = [
	preload("res://assets/generated/vanguard_commando_directional_walk/south.png"),
	preload("res://assets/generated/vanguard_commando_directional_walk/southwest.png"),
	preload("res://assets/generated/vanguard_commando_directional_walk/west.png"),
	preload("res://assets/generated/vanguard_commando_directional_walk/northwest.png"),
	preload("res://assets/generated/vanguard_commando_directional_walk/north.png"),
	preload("res://assets/generated/vanguard_commando_directional_walk/northeast.png"),
	preload("res://assets/generated/vanguard_commando_directional_walk/east.png"),
	preload("res://assets/generated/vanguard_commando_directional_walk/southeast.png"),
]

@export_category("Movement")
@export var move_speed: float = 300.0
@export var arena_size: Vector2 = Vector2(1344.0, 1024.0)
@export var arena_margin: float = 22.0
@export var arena_top_margin: float = 22.0

@export_category("Procedural Animation")
@export var idle_bob_height: float = 2.2
@export var idle_bob_speed: float = 2.4
@export var idle_sway: float = 0.025
@export var idle_breath_amount: float = 0.018
@export var move_bob_height: float = 5.0
@export var move_bob_speed: float = 10.0
@export var move_lean: float = 0.14
@export var move_squash_amount: float = 0.07
@export var animation_smoothing: float = 14.0
@export_range(0.0, 1.0, 0.05) var weapon_bob_follow: float = 0.65

@export_category("Debug")
@export var bot_controlled: bool = false

var bot_direction: Vector2 = Vector2.ZERO

@export_category("Survival")
@export var starting_max_health: int = 10
@export var contact_invulnerability: float = 0.78
@export var dodge_grace: float = 0.18
@export var experience_base: int = 5
@export var experience_growth: int = 5
@export var wave_recovery_ratio: float = 0.22

var max_health: int
var health: int
var level: int = 1
var experience: int = 0
var materials: int = 0
var pending_upgrades: int = 0
var pickup_range_multiplier: float = 1.0
var character_name: String = "RECLUTA"
var damage_bonus: int = 0
var damage_percent: float = 0.0
var attack_speed_percent: float = 0.0
var range_bonus: float = 0.0
var crit_chance: float = 0.0
var crit_multiplier: float = 2.0
var armor: float = 0.0
var luck: float = 0.0
var tree_bonus: int = 0
var harvest_bonus: int = 0
var dodge_chance: float = 0.0
var health_regen: float = 0.0
var life_steal_chance: float = 0.0
var wave_regen_bonus: float = 0.0
var _invulnerability_left: float = 0.0
var _flash_left: float = 0.0
var _hit_pop: float = 0.0
var _regen_accumulator: float = 0.0
var _life_steal_cooldown: float = 0.0
var _base_move_speed: float = 300.0

@onready var sprite: Sprite2D = $Sprite
@onready var weapons_visual: Node2D = $Weapons
@onready var _hurtbox: Area2D = $Hurtbox
var _sprite_base_scale: Vector2
var _sprite_base_position: Vector2
var _weapons_base_position: Vector2
var _animation_time: float = 0.0
var _move_cycle: float = 0.0
var _movement_blend: float = 0.0
var _character_animation_frames: Array[Texture2D] = []
var _direction_walk_frames: Array[Texture2D] = []
var _character_animation_frame: int = -1
var _uses_directional_frames: bool = false
var _facing_direction: Vector2 = Vector2.DOWN
var _direction_walk_phase: bool = false

func _ready() -> void:
	# Main procesa siempre para recibir Esc; el jugador debe cortar física y
	# animación cuando SceneTree está pausado en lugar de heredar ese modo.
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_sprite_base_scale = sprite.scale
	_sprite_base_position = sprite.position
	_weapons_base_position = weapons_visual.position
	_base_move_speed = move_speed
	max_health = starting_max_health
	health = max_health
	stats_changed.emit()
	refresh_weapon_layout()

func _physics_process(delta: float) -> void:
	_invulnerability_left = maxf(_invulnerability_left - delta, 0.0)
	_flash_left = maxf(_flash_left - delta, 0.0)
	_hit_pop = maxf(_hit_pop - delta * 6.0, 0.0)
	_life_steal_cooldown = maxf(_life_steal_cooldown - delta, 0.0)
	_apply_health_regen(delta)
	var input_direction := bot_direction if bot_controlled else Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	velocity = input_direction * move_speed
	move_and_slide()
	if _invulnerability_left <= 0.0 and health > 0:
		_apply_contact_damage()
	position.x = clampf(position.x, arena_margin, arena_size.x - arena_margin)
	position.y = clampf(position.y, arena_top_margin, arena_size.y - arena_margin)
	_update_visual(delta, input_direction)

func _update_visual(delta: float, input_direction: Vector2) -> void:
	var speed_ratio := clampf(velocity.length() / maxf(move_speed, 1.0), 0.0, 1.0)
	_animation_time += delta
	_move_cycle += delta * move_bob_speed * speed_ratio
	_update_character_animation(speed_ratio, input_direction)
	var smoothing := 1.0 - exp(-animation_smoothing * delta)
	_movement_blend = lerpf(_movement_blend, speed_ratio, smoothing)

	var idle_wave := sin(_animation_time * idle_bob_speed)
	var move_wave := sin(_move_cycle)
	var footfall := absf(move_wave)
	var idle_offset := idle_wave * idle_bob_height
	var move_offset := -footfall * move_bob_height
	var vertical_offset := lerpf(idle_offset, move_offset, _movement_blend)
	sprite.position = sprite.position.lerp(_sprite_base_position + Vector2(0.0, vertical_offset), smoothing)
	weapons_visual.position = weapons_visual.position.lerp(
		_weapons_base_position + Vector2(0.0, vertical_offset * weapon_bob_follow), smoothing
	)

	var direction_lean := clampf(velocity.x / maxf(move_speed, 1.0), -1.0, 1.0) * move_lean
	var idle_rotation := idle_wave * idle_sway
	var target_rotation := lerpf(idle_rotation, direction_lean, _movement_blend)
	sprite.rotation = lerp_angle(sprite.rotation, target_rotation, smoothing)

	var idle_breath := idle_wave * idle_breath_amount * (1.0 - _movement_blend)
	var move_squash := footfall * move_squash_amount * _movement_blend
	var target_scale := Vector2(
		_sprite_base_scale.x * (1.0 - idle_breath + move_squash + 0.1 * _hit_pop),
		_sprite_base_scale.y * (1.0 + idle_breath - move_squash + 0.1 * _hit_pop),
	)
	sprite.scale = sprite.scale.lerp(target_scale, smoothing)
	# La orientación la decide el arma (face_weapon_toward), no el movimiento.
	var flicker := _invulnerability_left > 0.0 and int(_invulnerability_left * 12.0) % 2 == 0
	sprite.self_modulate.a = 0.35 if flicker else 1.0
	if sprite.material:
		sprite.material.set_shader_parameter("flash", clampf(_flash_left / 0.12, 0.0, 1.0))

func _update_character_animation(speed_ratio: float, input_direction: Vector2 = Vector2.ZERO) -> void:
	if _character_animation_frames.size() < 8:
		return
	if _uses_directional_frames:
		var next_direction := _direction_frame_index(_facing_direction)
		var next_walk_phase := speed_ratio > 0.12 and sin(_move_cycle) >= 0.0
		if next_direction != _character_animation_frame or next_walk_phase != _direction_walk_phase:
			_character_animation_frame = next_direction
			_direction_walk_phase = next_walk_phase
			sprite.texture = _direction_texture(next_direction)
		_update_weapon_depth(next_direction)
		return
	var next_frame := 0
	if _hit_pop > 0.22:
		next_frame = 3
	elif speed_ratio > 0.12:
		next_frame = 4 + floori(_move_cycle / (TAU / 4.0)) % 4
	else:
		next_frame = floori(_animation_time * 2.0) % 3
	if next_frame == _character_animation_frame:
		return
	_character_animation_frame = next_frame
	sprite.texture = _character_animation_frames[next_frame]

func _direction_frame_index(direction: Vector2) -> int:
	var angle := wrapf(direction.angle(), 0.0, TAU)
	# Godot mide desde el este. Este desplazamiento traduce a la secuencia de
	# arte S, SO, O, NO, N, NE, E, SE.
	return posmod(roundi(angle / (PI * 0.25)) + 6, 8)

func face_weapon_toward(world_target: Vector2) -> void:
	var aim_direction := global_position.direction_to(world_target)
	if aim_direction.length_squared() <= 0.0001:
		return
	if not _uses_directional_frames:
		# Con una sola vista, el personaje se refleja hacia el lado al que apunta
		# el arma; es lo único que puede hacer un sprite de frente.
		if absf(aim_direction.x) > 0.06:
			sprite.flip_h = aim_direction.x < 0.0
		return
	_facing_direction = aim_direction
	var direction_index := _direction_frame_index(_facing_direction)
	if direction_index != _character_animation_frame:
		_character_animation_frame = direction_index
		sprite.texture = _direction_texture(direction_index)
	_update_weapon_depth(direction_index)

func _direction_texture(direction_index: int) -> Texture2D:
	if _direction_walk_phase and _direction_walk_frames.size() == 8:
		return _direction_walk_frames[direction_index]
	return _character_animation_frames[direction_index]

func _update_weapon_depth(direction_index: int) -> void:
	# Al mirar hacia el norte el arma se sostiene delante del torso: el cuerpo
	# tapa empuñadura y manos, mientras el cañón todavía puede sobresalir.
	var behind_body := direction_index >= 3 and direction_index <= 5
	weapons_visual.z_index = -1 if behind_body else 1

func character_animation_frame() -> int:
	return _character_animation_frame

func _draw() -> void:
	# Halo y anillo de selección: el jugador conserva una lectura propia incluso
	# dentro de grupos densos y sobre biomas claros.
	draw_circle(Vector2(0.0, 4.0), 19.0, Color(0.32, 0.88, 1.0, 0.055))
	draw_circle(Vector2(0.0, 4.0), 15.0, Color(0.32, 0.88, 1.0, 0.05))
	draw_set_transform(Vector2(0.0, 13.0), 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 17.0, Color(0.0, 0.0, 0.0, 0.42))
	draw_set_transform(Vector2(0.0, 14.0), 0.0, Vector2(1.0, 0.45))
	draw_arc(Vector2.ZERO, 24.0, 0.0, TAU, 40, Color(0.42, 0.92, 1.0, 0.42), 1.4, true)
	draw_arc(Vector2.ZERO, 35.0, -0.55, 0.55, 16, Color(0.85, 0.99, 1.0, 0.8), 2.4, true)
	draw_set_transform(Vector2.ZERO)

## La armadura reduce con rendimientos decrecientes: 15 puntos equivalen a la
## mitad del daño recibido y nunca se llega a la inmunidad.
func damage_after_armor(amount: int) -> int:
	if amount <= 0:
		return 0
	if armor <= 0.0:
		return amount
	return maxi(1, roundi(float(amount) * 15.0 / (15.0 + armor)))

## El daño por contacto se resuelve con la hurtbox y no con el movimiento del
## enemigo: un tirador quieto o un jefe cargando la volea también deben herir.
## Los árboles tienen contacto 0 y los muertos salen del grupo "enemies".
func _apply_contact_damage() -> void:
	for body in _hurtbox.get_overlapping_bodies():
		if not body.is_in_group("enemies"):
			continue
		var amount = body.get("contact_damage")
		if amount == null:
			continue
		take_contact_damage(int(amount))
		if _invulnerability_left > 0.0:
			return

## La esquiva se limita a 60 % y nunca baja de 0: una stat negativa no suma
## probabilidad de golpe.
func effective_dodge() -> float:
	return clampf(dodge_chance, 0.0, MAX_DODGE)

func add_dodge(amount: float) -> void:
	dodge_chance = clampf(effective_dodge() + amount, 0.0, MAX_DODGE)

func take_contact_damage(amount: int) -> void:
	# Golpe sin daño (árboles, decoración): no debe sonar, destellar ni marcar
	# invulnerabilidad. La armadura convertía 0 en 1 por el mínimo de daño.
	if amount <= 0 or _invulnerability_left > 0.0 or health <= 0:
		return
	var dodge := effective_dodge()
	if dodge > 0.0 and randf() < dodge:
		# Gracia corta para no repetir rolls y popups en cada frame de contacto.
		_invulnerability_left = dodge_grace
		dodged.emit(global_position)
		return
	var received := damage_after_armor(amount)
	var blocked := maxi(amount - received, 0)
	health = maxi(health - received, 0)
	_invulnerability_left = contact_invulnerability
	_flash_left = 0.12
	_hit_pop = 1.0
	get_tree().call_group("sfx", "play_hurt")
	damaged.emit(received, global_position)
	if blocked > 0:
		armor_blocked.emit(blocked, global_position)
	stats_changed.emit()
	if health == 0:
		get_tree().call_group("game", "finish_game", false)

func collect_material(value: int) -> void:
	materials += value
	experience += value
	var levels_gained: int = 0
	while experience >= experience_needed():
		experience -= experience_needed()
		level += 1
		pending_upgrades += 1
		max_health += 1
		health += 1
		levels_gained += 1
	if levels_gained > 0:
		get_tree().call_group("sfx", "play_level")
		leveled_up.emit(level, levels_gained, global_position)
	stats_changed.emit()

func experience_needed() -> int:
	return experience_base + experience_growth * (level - 1)

## Robo de vida: probabilidad de curar 1 HP al acertar. El tope y el cooldown
## evitan que las armas de alta cadencia conviertan el juego en inmortalidad.
func effective_life_steal() -> float:
	return clampf(life_steal_chance, 0.0, MAX_LIFE_STEAL)

func add_life_steal(amount: float) -> void:
	life_steal_chance = clampf(effective_life_steal() + amount, 0.0, MAX_LIFE_STEAL)

func try_life_steal() -> void:
	# Sin la stat no se consume RNG: conserva la secuencia de la partida.
	if effective_life_steal() <= 0.0:
		return
	if _life_steal_cooldown > 0.0 or health <= 0 or health >= max_health:
		return
	if randf() >= effective_life_steal():
		return
	_life_steal_cooldown = 0.25
	health = mini(health + 1, max_health)
	stats_changed.emit()

## Regeneración continua: acumula fracciones y cura HP enteros. No emite
## "healed" para no generar un popup por segundo; el HUD se actualiza solo.
func _apply_health_regen(delta: float) -> void:
	if health_regen <= 0.0 or health <= 0 or health >= max_health:
		_regen_accumulator = 0.0
		return
	_regen_accumulator += health_regen * delta
	var whole := floori(_regen_accumulator)
	if whole <= 0:
		return
	_regen_accumulator -= float(whole)
	health = mini(health + whole, max_health)
	stats_changed.emit()

## Cosecha: materiales extra al cerrar la oleada. Entrega oro, no experiencia,
## para que no altere el ritmo de niveles.
func apply_wave_harvest() -> int:
	var gained := maxi(harvest_bonus, 0)
	if gained <= 0:
		return 0
	materials += gained
	stats_changed.emit()
	return gained

func recover_between_waves() -> void:
	if health >= max_health:
		return
	var amount := maxi(1, ceili(max_health * wave_recovery_ratio) + roundi(wave_regen_bonus))
	var previous_health := health
	health = mini(health + amount, max_health)
	healed.emit(health - previous_health, global_position)
	stats_changed.emit()

func weapon_count() -> int:
	return $Weapons.get_child_count()

func primary_weapon() -> AutoGun:
	for child in $Weapons.get_children():
		var gun := child as AutoGun
		if gun:
			return gun
	return null

## Devuelve el arma que puede fusionarse con otra del mismo id y tier.
## El tier máximo no fusiona: ya está en el tope.
func find_mergeable(weapon_id: StringName, tier: int) -> AutoGun:
	if tier >= WeaponData.MAX_TIER:
		return null
	for child in $Weapons.get_children():
		var gun := child as AutoGun
		if gun and gun.weapon_id == weapon_id and gun.tier == tier:
			return gun
	return null

func refresh_weapon_layout() -> void:
	var weapons := $Weapons.get_children()
	for index in weapons.size():
		var weapon := weapons[index] as AutoGun
		weapon.owner_player = self
		weapon.visible = index < MAX_VISIBLE_WEAPONS
		if index == 0:
			# Única representación visual, centrada sobre las manos de la nueva
			# pose direccional. La profundidad cambia según mire al frente o atrás.
			weapon.position = WEAPON_WAIST_MOUNT
		else:
			# Las armas adicionales conservan disparo, alcance, daño y cooldown,
			# pero nacen desde el centro y no ensucian la lectura del personaje.
			weapon.position = Vector2.ZERO
		weapon.rotation = 0.0
		weapon.scale = Vector2.ONE * WEAPON_VISUAL_SCALE

func apply_character(character: Resource, character_texture: Texture2D = null, weapon_texture: Texture2D = null) -> void:
	character_name = character.title
	max_health = starting_max_health + character.health_bonus
	health = max_health
	move_speed = _base_move_speed * character.speed_mult
	damage_bonus = character.damage_bonus
	damage_percent = 0.0
	attack_speed_percent = character.attack_speed_bonus
	range_bonus = character.range_bonus
	crit_chance = character.crit_bonus
	crit_multiplier = character.crit_multiplier
	armor = character.armor_bonus
	luck = character.luck_bonus
	pickup_range_multiplier = character.pickup_mult
	_character_animation_frames.clear()
	_direction_walk_frames.clear()
	_character_animation_frame = -1
	_uses_directional_frames = false
	_facing_direction = Vector2.DOWN
	_direction_walk_phase = false
	var texture: Texture2D = character.texture as Texture2D
	if character_texture:
		texture = character_texture
	if texture:
		sprite.texture = texture
		# El arte de referencia tiene padding: se mide sólo el área visible. El
		# cuerpo en combate ronda 50 px internos (75 px a 1080p), como Brotato.
		var used := TextureUtils.used_rect(texture)
		var longest_side := maxf(used.size.x, used.size.y)
		var body_size := VANGUARD_COMBAT_BODY_SIZE if character.id == &"vanguard" else COMBAT_BODY_SIZE
		sprite.scale = Vector2.ONE * (body_size / maxf(longest_side, 1.0))
		sprite.offset = Vector2.ZERO if not _character_animation_frames.is_empty() else texture.get_size() * 0.5 - used.get_center()
		_sprite_base_scale = sprite.scale
	var gun := primary_weapon()
	if gun and character.weapon:
		# El arma inicial es su propio recurso: conserva stats y presentación
		# aunque comparta id con la versión de tienda para poder fusionarse.
		character.weapon.apply_to(gun, 1)
		gun.weapon_texture = weapon_texture
		gun.inventory_icon = weapon_texture
		gun.queue_redraw()
	refresh_weapon_layout()
	stats_changed.emit()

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
			attack_speed_percent += 0.10
		&"scope":
			add_weapon_range(30.0)
		&"experimental_ammo":
			add_weapon_damage(0.15)
		&"overcharger":
			add_weapon_damage(0.15)
			attack_speed_percent += 0.10
		&"magnetizer":
			pickup_range_multiplier = minf(pickup_range_multiplier + 0.4, 2.5)
		&"crit_lens":
			crit_chance = minf(crit_chance + 0.12, 1.0)
		&"ceramic_armor":
			armor += 3.0
		&"clover":
			luck += 8.0
		&"field_seed":
			tree_bonus += 1
		&"regen_core":
			wave_regen_bonus += 1.0
		&"combat_boots":
			move_speed *= 1.12
		&"incendiary_ammo":
			add_weapon_damage(0.25)
		&"tactical_vest":
			armor += 2.0
			max_health += 3
			health += 3
		&"iron_heart":
			max_health += 6
			health += 6
			wave_regen_bonus += 1.0
		&"quick_hands":
			attack_speed_percent += 0.08
	stats_changed.emit()

func add_weapon_damage(percent: float) -> void:
	damage_percent += percent

func add_weapon_range(amount: float) -> void:
	range_bonus += amount
