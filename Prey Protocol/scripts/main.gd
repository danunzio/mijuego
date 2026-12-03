class_name Game
extends Node2D

@export_category("Arena")
@export var arena_size: Vector2 = Vector2(1448.0, 1018.0)
@export var spawn_margin: float = 46.0
@export var minimum_spawn_distance: float = 220.0
## Ancho del terreno decorativo que se ve más allá del área jugable. La cámara
## puede entrar en esta banda, pero el jugador no: así el borde se lee como un
## mundo que continúa, no como el final de un rectángulo.
@export_range(0.0, 600.0, 10.0) var outer_band: float = 90.0
@export_range(0.2, 1.5, 0.05) var spawn_warning_time: float = 0.7

@export_category("Materials")
@export var maximum_ground_materials: int = 50

@export_category("Wave")
@export var wave_number: int = 1
@export var total_waves: int = 20
@export var wave_duration: float = 20.0
@export var final_wave_duration: float = 90.0
@export var wave_duration_growth: float = 5.0
@export var maximum_wave_duration: float = 60.0
@export var enemy_spawn_interval: float = 1.15
@export var spawn_interval_reduction_per_wave: float = 0.045
@export var minimum_spawn_interval: float = 0.40
@export_range(1, 12, 1) var first_wave_group_min: int = 4
@export_range(1, 12, 1) var first_wave_group_max: int = 5
@export_range(0.5, 6.0, 0.1) var first_wave_group_interval: float = 3.0
@export_range(0.0, 5.0, 0.1) var first_wave_first_spawn_delay: float = 1.0
@export var maximum_enemies: int = 100
@export_range(0.2, 1.5, 0.05) var batch_scale: float = 1.0
@export_range(1.0, 3.0, 0.05) var opening_spawn_interval_multiplier: float = 1.65
@export_range(0.5, 1.0, 0.05) var closing_spawn_interval_multiplier: float = 0.80
@export_range(0.5, 3.0, 0.1) var wave_pressure_curve: float = 1.35
@export var maximum_ranged_enemies: int = 6
@export var maximum_charging_enemies: int = 5
@export_range(1.0, 1.5, 0.01) var enemy_health_growth: float = 1.10
@export_range(0.5, 8.0, 0.5) var enemy_damage_growth_scale: float = 1.0
@export var wave_complete_display_time: float = 1.4
@export var enemy_scene: PackedScene

@export_category("Shop")
@export var shop_reroll_base_cost: int = 2
@export var shop_reroll_step: int = 2
@export var weapon_upgrade_cost: int = 8
@export var upgrade_reroll_base_cost: int = 1
@export_range(0.0, 1.5, 0.05) var weapon_slot_cost_growth: float = 0.55
@export_range(0.0, 0.2, 0.01) var shop_wave_cost_growth: float = 0.08

@export_category("Feedback")
@export var maximum_damage_numbers: int = 24
@export var maximum_blood_decals: int = 48
@export var maximum_blood_effects: int = 20
@export_range(4, 30, 1) var maximum_impact_effects: int = 14
@export_range(0, 40, 1) var maximum_weapon_effects: int = 24
@export var enable_hit_stop: bool = true

@export_category("Reference art")
@export_global_dir var reference_root: String = "C:/Users/Matias/Desktop/Juego/BrotatoAssetsOriginales"
@export var use_reference_art: bool = true

@onready var player: Player = $Player
@onready var enemies: Node2D = $Enemies
@onready var blood_decals: Node2D = $BloodDecals
@onready var combat_effects: Node2D = $CombatEffects
@onready var spawn_warnings: Node2D = $SpawnWarnings
@onready var hud: GameHUD = $HUD
@onready var camera_shake: CameraShake = $Camera2D

var _time_left: float
var _spawn_cooldown: float = 0.0
var _wave_elapsed: float = 0.0
var _wave_director: Variant
var _next_tree_check: float = 10.0
var wave_enemies_spawned: int = 0
var wave_enemies_defeated: int = 0
var wave_trees_spawned: int = 0
var wave_crates_collected: int = 0
var _material_bag: int = 0
var _boss: Enemy
enum Phase { CHARACTER_SELECT, COMBAT, PAUSED, WAVE_COMPLETE, ITEMS, UPGRADES, SHOP, VICTORY, DEFEAT }
var _phase_before_pause: Phase = Phase.COMBAT

const UPGRADE_POOL: Array[Dictionary] = [
	{"id": &"max_health", "title": "VIDA REFORZADA", "description": "+2 vida máxima"},
	{"id": &"move_speed", "title": "MOVILIDAD", "description": "+10% velocidad de movimiento"},
	{"id": &"damage", "title": "MUNICIÓN PESADA", "description": "+15% daño"},
	{"id": &"fire_rate", "title": "MECANISMO RÁPIDO", "description": "+10% velocidad de ataque"},
	{"id": &"range", "title": "SENSORES", "description": "+25 px de alcance"},
	{"id": &"crit", "title": "PUNTERÍA FINA", "description": "+10% crítico"},
	{"id": &"armor", "title": "BLINDAJE", "description": "+3 armadura"},
	{"id": &"luck", "title": "OLFATO", "description": "+10 suerte"},
	{"id": &"dodge", "title": "REFLEJOS", "description": "+8% esquiva (máx. 60%)"},
	{"id": &"harvest", "title": "RECOLECCIÓN", "description": "+1 material por oleada"},
	{"id": &"regen", "title": "REGENERACIÓN", "description": "+0.5 HP por segundo"},
	{"id": &"life_steal", "title": "SIFÓN", "description": "+3% robo de vida (máx. 30%)"},
]

const GUN_SCENE: PackedScene = preload("res://scenes/gun.tscn")
const DAMAGE_NUMBER_SCENE: PackedScene = preload("res://scenes/damage_number.tscn")
const LEVEL_UP_POPUP_SCENE: PackedScene = preload("res://scenes/level_up_popup.tscn")
const IMPACT_FLASH_SCENE: PackedScene = preload("res://scenes/impact_flash.tscn")
const COMBAT_POPUP_SCENE: PackedScene = preload("res://scenes/combat_popup.tscn")
const WEAPON_DISCHARGE_SCENE: PackedScene = preload("res://scenes/weapon_discharge.tscn")
const BLOOD_SPLATTER_SCENE: PackedScene = preload("res://scenes/blood_splatter.tscn")
const SPAWN_WARNING_SCENE: PackedScene = preload("res://scenes/spawn_warning.tscn")
const WAVE_DIRECTOR_SCRIPT: Script = preload("res://scripts/wave_director.gd")
const REFERENCE_MIRROR: String = "res://assets/reference_brotato/"

const RARITIES: Array[Dictionary] = [
	{"name": "COMÚN", "color": Color("9fe08a")},
	{"name": "RARA", "color": Color("62b6ff")},
	{"name": "ÉPICA", "color": Color("c17dff")},
]

## Biomas de arena. Cambia cada cinco oleadas para que la partida muestre
## progresión visual además de progresión mecánica. Todos los pisos mantienen
## un valor medio: si se oscurecen, las siluetas dejan de leerse.
const ARENA_THEMES: Array[Dictionary] = [
	{"name": "COTO DE CAZA", "floor": Color("d8bd91"), "patch": Color("b98f70"), "prop": Color("745f4f"), "grid": Color("9d7d67"), "grid_alpha": 0.05, "border": Color("8f3f35"), "prop_style": &"hunt", "ambient": Color(0.95, 0.82, 0.58, 0.16)},
	{"name": "ÓXIDO", "floor": Color("6b5145"), "patch": Color("3f2b25"), "prop": Color("2f2420"), "grid": Color("9c7865"), "grid_alpha": 0.075, "border": Color("b34f39"), "prop_style": &"scrap", "ambient": Color(0.95, 0.5, 0.28, 0.18)},
	{"name": "VEGETACIÓN", "floor": Color("526354"), "patch": Color("304638"), "prop": Color("253b2d"), "grid": Color("7d967f"), "grid_alpha": 0.06, "border": Color("81513d"), "prop_style": &"bush", "ambient": Color(0.7, 0.95, 0.65, 0.14)},
	{"name": "CRIO", "floor": Color("69788a"), "patch": Color("42566c"), "prop": Color("34485b"), "grid": Color("a7c2d8"), "grid_alpha": 0.07, "border": Color("526f8a"), "prop_style": &"shard", "ambient": Color(0.8, 0.92, 1.0, 0.2)},
]
const ENEMY_TYPES: Array[Dictionary] = [
	{
		"id": &"chaser", "base_health": 3, "health_per_wave": 1.5,
		"base_damage": 1, "damage_per_wave": 0.10, "speed": 168.0,
		"size": 1.0, "behavior": &"chase", "first_wave": 1, "weight": 55,
		"texture": preload("res://assets/sprites/enemy.png"),
		"reference_path": "enemies/baby_alien.png",
		"blood_color": Color("7658d6"),
	},
	{
		"id": &"swarm", "base_health": 1, "health_per_wave": 1.0,
		"base_damage": 1, "damage_per_wave": 0.06, "speed": 160.0,
		"size": 0.72, "behavior": &"chase", "first_wave": 3, "weight": 25,
		"group_size": 3, "texture": preload("res://assets/sprites/enemy_swarm.png"),
		"reference_path": "enemies/fly.png",
		"blood_color": Color("43d4c5"),
	},
	{
		"id": &"charger", "base_health": 6, "health_per_wave": 2.5,
		"base_damage": 1, "damage_per_wave": 0.14, "speed": 125.0,
		"size": 1.12, "behavior": &"charger", "first_wave": 4, "weight": 12,
		"texture": preload("res://assets/sprites/enemy_charger.png"),
		"reference_path": "enemies/charger.png",
		"blood_color": Color("d84f78"),
	},
	{
		"id": &"shooter", "base_health": 8, "health_per_wave": 1.0,
		"base_damage": 1, "damage_per_wave": 0.10, "speed": 100.0,
		"size": 1.0, "behavior": &"shooter", "first_wave": 4, "weight": 15,
		"texture": preload("res://assets/sprites/enemy_ranged.png"),
		"reference_path": "enemies/spitter.png",
		"blood_color": Color("74d35b"),
	},
	{
		"id": &"brute", "base_health": 14, "health_per_wave": 5.0,
		"base_damage": 2, "damage_per_wave": 0.20, "speed": 85.0,
		"size": 1.4, "behavior": &"chase", "first_wave": 7, "weight": 8, "elite": true,
		"texture": preload("res://assets/sprites/enemy_brute.png"),
		"reference_path": "enemies/bruiser.png",
		"blood_color": Color("a93f55"),
	},
]
const BOSS_TYPE: Dictionary = {
	"id": &"boss", "base_health": 320, "health_per_wave": 0.0,
	"base_damage": 4, "damage_per_wave": 0.0, "speed": 72.0,
	"size": 2.4, "behavior": &"boss", "elite": true, "texture": preload("res://assets/sprites/boss.png"),
	"reference_path": "enemies/colossus.png",
	"blood_color": Color("9c54d8"),
}
const SHOP_SLOTS: int = 4
const TOP_FACADE_DEPTH: float = 96.0
const TOP_GATE_COUNT: int = 3
const TOP_GATE_WIDTH: float = 146.0

## Combinación de armas: dos del mismo id y tier se fusionan en la siguiente.
## El daño y los nombres de tier viven en WeaponData.
## Los catálogos viven en recursos tipados: agregar un arma, un objeto o un
## personaje es crear un .tres y sumarlo a la lista correspondiente.
const WEAPON_PATHS: Array[String] = [
	"res://resources/weapons/sidearm.tres",
	"res://resources/weapons/smg.tres",
	"res://resources/weapons/shotgun.tres",
	"res://resources/weapons/cannon.tres",
	"res://resources/weapons/marksman.tres",
	"res://resources/weapons/machinegun.tres",
	"res://resources/weapons/heavy_launcher.tres",
]
const ITEM_PATHS: Array[String] = [
	"res://resources/items/bio_plate.tres",
	"res://resources/items/armor_plate.tres",
	"res://resources/items/stimulant.tres",
	"res://resources/items/adrenal.tres",
	"res://resources/items/scope.tres",
	"res://resources/items/experimental_ammo.tres",
	"res://resources/items/overcharger.tres",
	"res://resources/items/magnetizer.tres",
	"res://resources/items/crit_lens.tres",
	"res://resources/items/ceramic_armor.tres",
	"res://resources/items/clover.tres",
	"res://resources/items/field_seed.tres",
	"res://resources/items/regen_core.tres",
	"res://resources/items/combat_boots.tres",
	"res://resources/items/incendiary_ammo.tres",
	"res://resources/items/tactical_vest.tres",
	"res://resources/items/iron_heart.tres",
	"res://resources/items/quick_hands.tres",
]
const CHARACTER_PATHS: Array[String] = [
	"res://resources/characters/vanguard.tres",
	"res://resources/characters/scout.tres",
	"res://resources/characters/marksman.tres",
]

var _phase: Phase = Phase.CHARACTER_SELECT
var _endless_mode: bool = false
var _active_character: StringName = &"vanguard"
var _shop_purchased: Dictionary = {}
var _shop_offers: Array[Dictionary] = []
var _shop_reroll_cost: int = 2
var _upgrade_reroll_cost: int = 1
var _pending_item_count: int = 0
var _pending_items: Array[Dictionary] = []
var _current_item: Dictionary = {}
var _texture_cache: Dictionary = {}
var _arena_props: Array[Dictionary] = []
var _arena_landmarks: Array[Dictionary] = []
var _arena_patches: Array[Dictionary] = []
var _arena_border_strokes: Array[Dictionary] = []
var _arena_wall: PackedVector2Array = []
var _outer_props: Array[Dictionary] = []
var _arena_theme: Dictionary = {}
var _arena_theme_index: int = -1
var _ambient: CPUParticles2D
var _run_recorded: bool = false
var _showcase: bool = false
var _crosshair: AimCrosshair
var _elite_enemy: Enemy
var _elite_waves: Array[int] = []
var _hit_stop_token: int = 0
var weapon_catalog: Array[WeaponData] = []
var item_pool: Array[ItemData] = []
var character_catalog: Array[Resource] = []

func _ready() -> void:
	_wave_director = WAVE_DIRECTOR_SCRIPT.new()
	var music := get_node_or_null("/root/MusicManager")
	if music:
		music.set_mode(&"combat")
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("game")
	_load_catalogs()
	_roll_elite_calendar()
	_time_left = _wave_duration_for(wave_number)
	player.arena_size = arena_size
	player.arena_top_margin = TOP_FACADE_DEPTH + player.arena_margin
	_apply_arena_bounds()
	_refresh_arena_theme()
	_update_camera(1.0)
	# Orden por profundidad: el jugador y los enemigos se dibujan según su Y,
	# así una silueta grande no tapa al jugador cuando está detrás.
	y_sort_enabled = true
	enemies.y_sort_enabled = true
	player.stats_changed.connect(_on_player_stats_changed)
	player.damaged.connect(_on_player_damaged)
	player.leveled_up.connect(_on_player_leveled_up)
	player.healed.connect(_on_player_healed)
	player.armor_blocked.connect(_on_player_armor_blocked)
	player.dodged.connect(_on_player_dodged)
	var save_settings := get_node_or_null("/root/SaveData")
	if save_settings:
		camera_shake.shake_enabled = bool(save_settings.screen_shake)
		player.manual_aim = bool(save_settings.manual_aim)
	hud.upgrade_selected.connect(_on_upgrade_selected)
	hud.upgrade_reroll_requested.connect(_on_upgrade_reroll_requested)
	hud.resume_requested.connect(_resume_game)
	hud.restart_requested.connect(_restart_game)
	hud.menu_requested.connect(_on_menu_requested)
	hud.shop_purchase_requested.connect(_on_shop_purchase_requested)
	hud.shop_reroll_requested.connect(_on_shop_reroll_requested)
	hud.next_wave_requested.connect(_start_next_wave)
	hud.victory_continue_requested.connect(_continue_after_victory)
	hud.item_take_requested.connect(_on_item_take_requested)
	hud.character_selected.connect(_on_character_selected)
	_setup_aim_layer()
	_on_player_stats_changed()
	hud.update_crates(_pending_item_count)
	hud.update_wave(wave_number, _time_left, _biome_name(), _is_elite_wave())
	# Sección ARENA del menú: la arena real, el personaje y ningún enemigo.
	_showcase = bool(Engine.get_meta("prey_arena_showcase", false))
	if _showcase:
		Engine.set_meta("prey_arena_showcase", false)
		_start_showcase()
		queue_redraw()
		return
	_phase = Phase.CHARACTER_SELECT
	get_tree().paused = true
	hud.show_character_select(_resolved_characters())
	if save_settings and bool(save_settings.resume_requested) and save_settings.has_active_run():
		call_deferred("_restore_active_run", save_settings.active_run.duplicate(true))
	queue_redraw()

func _process(delta: float) -> void:
	_update_aim_state()
	_update_camera(delta)
	if _showcase:
		return
	if _phase == Phase.DEFEAT:
		if Input.is_action_just_pressed("ui_accept") or Input.is_key_pressed(KEY_R):
			_restart_game()
		return
	if _phase != Phase.COMBAT:
		return
	if is_instance_valid(_boss):
		hud.update_boss(_boss.health, _boss.max_health)
	_time_left -= delta
	_wave_elapsed += delta
	for event in _wave_director.poll(_wave_elapsed):
		spawn_enemy_group(StringName(event["enemy_id"]), int(event["count"]))
	_update_tree_spawns()
	hud.update_wave(wave_number, _time_left, _biome_name(), _is_elite_wave())
	if _time_left <= 0.0:
		complete_wave()

## La primera oleada usa el patrón legible de la referencia: grupos pequeños y
## espaciados, en vez de un goteo de enemigos individuales. Esto genera entre
## 28 y 35 perseguidores durante 20 segundos antes de modificadores.
func _batch_size() -> int:
	if wave_number == 1:
		var lower := mini(first_wave_group_min, first_wave_group_max)
		var upper := maxi(first_wave_group_min, first_wave_group_max)
		return maxi(1, roundi(float(randi_range(lower, upper)) * batch_scale))
	# Tandas dobles de la 2 a la 4. Desde la quinta la frecuencia y los nuevos
	# roles sostienen la dificultad sin duplicar de golpe todas las amenazas.
	var base := 2 if wave_number >= 2 and wave_number <= 4 else 1
	return maxi(1, roundi(float(base) * batch_scale))

func spawn_enemy() -> void:
	if _showcase or not enemy_scene:
		return
	var type := _pick_enemy_type()
	if not _enemy_type_has_capacity(type):
		type = ENEMY_TYPES[0]
	var batch := _batch_size()
	var count := batch + int(type.get("group_size", 1)) - 1
	var origin := _random_spawn_position()
	var spread := 42.0 + 10.0 * float(count)
	for index in count:
		if get_tree().get_nodes_in_group("enemies").size() >= maximum_enemies:
			return
		var offset := Vector2.ZERO
		if count > 1:
			offset = Vector2.from_angle(TAU * float(index) / float(count)) * spread
		var limit_high := arena_size - Vector2(spawn_margin, spawn_margin)
		var limit_low := Vector2(spawn_margin, TOP_FACADE_DEPTH + spawn_margin)
		var spawn_position := (origin + offset).clamp(limit_low, limit_high)
		_queue_enemy_spawn(type, spawn_position, float(index) * 0.08)

func spawn_enemy_group(enemy_id: StringName, count: int) -> void:
	if not enemy_scene or count <= 0:
		return
	var type := _enemy_type_by_id(enemy_id)
	if type.is_empty():
		return
	if not _enemy_type_has_capacity(type):
		return
	var chosen_positions: Array[Vector2] = []
	for index in count:
		if get_tree().get_nodes_in_group("enemies").size() + get_tree().get_nodes_in_group("spawn_warnings").size() >= maximum_enemies:
			return
		if not _enemy_type_has_capacity(type):
			return
		var spawn_position := _random_spawn_position()
		# Una tanda sigue perteneciendo al mismo evento temporal, pero sus miembros
		# se reparten por el perímetro para no aparecer como una bola de 3–5 sprites.
		for attempt in 8:
			var separated := true
			for existing in chosen_positions:
				if spawn_position.distance_to(existing) < 150.0:
					separated = false
					break
			if separated:
				break
			spawn_position = _random_spawn_position()
		chosen_positions.append(spawn_position)
		_queue_enemy_spawn(type, spawn_position, float(index) * 0.12)


func _queue_enemy_spawn(type: Dictionary, spawn_position: Vector2, stagger: float = 0.0) -> void:
	var warning := SPAWN_WARNING_SCENE.instantiate()
	warning.position = spawn_position
	warning.set("warning_time", spawn_warning_time + stagger)
	warning.connect("spawn_ready", _materialize_enemy.bind(type, spawn_position))
	spawn_warnings.add_child(warning)


func _materialize_enemy(type: Dictionary, spawn_position: Vector2) -> void:
	if _phase != Phase.COMBAT:
		return
	if get_tree().get_nodes_in_group("enemies").size() >= maximum_enemies:
		return
	if not _enemy_type_has_capacity(type):
		return
	var enemy := _build_enemy(type)
	enemy.position = spawn_position
	enemies.add_child(enemy)
	wave_enemies_spawned += 1

## Carga los catálogos desde recursos. Si un .tres falta o está roto, avisa y
## sigue: el juego no debe romperse por un archivo de datos.
func _load_catalogs() -> void:
	weapon_catalog.clear()
	item_pool.clear()
	for path in WEAPON_PATHS:
		var weapon := load(path) as WeaponData
		if weapon:
			weapon_catalog.append(weapon)
		else:
			push_warning("No se pudo cargar el arma: %s" % path)
	for path in ITEM_PATHS:
		var item := load(path) as ItemData
		if item:
			item_pool.append(item)
		else:
			push_warning("No se pudo cargar el objeto: %s" % path)
	character_catalog.clear()
	for path in CHARACTER_PATHS:
		var character := load(path) as Resource
		if character:
			character_catalog.append(character)
		else:
			push_warning("No se pudo cargar el personaje: %s" % path)

func _pick_enemy_type() -> Dictionary:
	var candidates: Array[Dictionary] = []
	var total_weight := 0
	for type in ENEMY_TYPES:
		if wave_number >= int(type["first_wave"]):
			candidates.append(type)
			total_weight += int(type["weight"])
	if candidates.is_empty():
		return ENEMY_TYPES[0]
	var roll := randi() % maxi(total_weight, 1)
	for type in candidates:
		roll -= int(type["weight"])
		if roll < 0:
			return type
	return candidates[0]

func _enemy_type_by_id(enemy_id: StringName) -> Dictionary:
	for type in ENEMY_TYPES:
		if StringName(type["id"]) == enemy_id:
			return type
	return {}

func _enemy_type_has_capacity(type: Dictionary) -> bool:
	var behavior := StringName(type.get("behavior", &"chase"))
	var limit := -1
	if behavior == &"shooter":
		limit = maximum_ranged_enemies
	elif behavior == &"charger":
		limit = maximum_charging_enemies
	if limit < 0:
		return true
	var active := 0
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Enemy
		if enemy and enemy.behavior == behavior:
			active += 1
	return active < limit

func _build_enemy(type: Dictionary) -> Enemy:
	var enemy := enemy_scene.instantiate() as Enemy
	enemy.target = player
	enemy.behavior = type["behavior"]
	enemy.body_texture = _reference_texture(String(type.get("reference_path", "")), type["texture"] as Texture2D)
	enemy.size_scale = float(type["size"])
	enemy.show_health_bar = bool(type.get("elite", false))
	enemy.max_health = _scaled_health(type)
	enemy.contact_damage = _scaled_damage(type)
	enemy.projectile_damage = enemy.contact_damage
	enemy.move_speed = float(type["speed"])
	# Con un mapa más grande el jugador mata menos por oleada y la economía
	# temprana se corta. El refuerzo se aplica sólo al arranque: en la segunda
	# mitad el ingreso ya alcanza y duplicarlo inflaría la experiencia.
	enemy.material_amount = 2 if wave_number <= 8 else 1
	# La economía empieza siendo completamente legible y baja de forma gradual
	# hasta 70 % en la oleada 20, como la curva general de la referencia.
	enemy.material_drop_chance = lerpf(1.0, 0.70, clampf(float(wave_number - 1) / 19.0, 0.0, 1.0))
	enemy.blood_color = type.get("blood_color", Color("75f05a"))
	return enemy

func _update_tree_spawns() -> void:
	while _wave_elapsed >= _next_tree_check:
		var expected := tree_spawn_expectation()
		var guaranteed := int(floorf(expected))
		for index in guaranteed:
			_spawn_tree()
		if randf() < expected - float(guaranteed):
			_spawn_tree()
		_next_tree_check += 10.0

func tree_spawn_expectation() -> float:
	# Cada punto de Árbol suma 0,33 apariciones esperadas por comprobación.
	# La base 0,50 conserva el ritmo anterior cuando no hay objetos.
	return 0.50 + 0.33 * float(player.tree_bonus if player else 0)

func _spawn_tree() -> void:
	if not enemy_scene:
		return
	var tree := enemy_scene.instantiate() as Enemy
	tree.target = player
	tree.behavior = &"tree"
	tree.move_speed = 0.0
	tree.contact_damage = 0
	tree.max_health = 8.0
	tree.hit_limit = 8
	tree.material_amount = 3
	tree.material_drop_chance = 1.0
	tree.item_drop_chance = clampf(0.20 * (1.0 + player.luck / 100.0), 0.0, 0.75)
	tree.blood_color = Color("79a95f")
	tree.size_scale = 1.0
	var margin := 90.0
	for attempt in 8:
		var candidate := Vector2(randf_range(margin, arena_size.x - margin), randf_range(TOP_FACADE_DEPTH + margin, arena_size.y - margin))
		if candidate.distance_to(player.global_position) >= 180.0:
			tree.position = candidate
			break
	enemies.add_child(tree)
	wave_trees_spawned += 1

func _scaled_health(type: Dictionary) -> int:
	return Game.scaled_enemy_health(type, wave_number, enemy_health_growth)

## Vida enemiga para una oleada: componente lineal por rol, potenciada por un
## crecimiento multiplicativo común. El tramo lineal sostiene las primeras
## oleadas y el multiplicativo alcanza la escalada del jugador.
static func scaled_enemy_health(type: Dictionary, wave: int, growth: float) -> int:
	var steps := maxi(wave - 1, 0)
	var linear := float(type.get("base_health", 1.0)) + float(type.get("health_per_wave", 0.0)) * float(steps)
	return maxi(1, roundi(linear * pow(maxf(growth, 1.0), float(steps))))

func _scaled_damage(type: Dictionary) -> int:
	# floor evita saltos prematuros de daño: la densidad y los nuevos roles
	# aumentan primero la presión, y cada punto de daño llega en una oleada clara.
	# La escala global permite llevar la curva al nivel de la referencia sin
	# tocar los datos de cada rol.
	return maxi(1, floori(
		float(type["base_damage"])
		+ float(type["damage_per_wave"]) * enemy_damage_growth_scale * float(wave_number - 1)
	))

## Calendario de élites al estilo de la referencia: la primera cae en la 11 o
## 12, la segunda en la 14 o 15 y la tercera en la 17 o 18. Se sortea al iniciar
## la partida para que cada run tenga un ritmo distinto.
func _roll_elite_calendar() -> void:
	_elite_waves.clear()
	_elite_waves.append(11 if randi() % 2 == 0 else 12)
	_elite_waves.append(14 if randi() % 2 == 0 else 15)
	_elite_waves.append(17 if randi() % 2 == 0 else 18)

func _is_elite_wave() -> bool:
	return _elite_waves.has(wave_number) and wave_number != total_waves

func _spawn_elite() -> void:
	if not enemy_scene:
		return
	var elite := _build_enemy(ENEMY_TYPES[4])
	elite.max_health = roundi(float(elite.max_health) * 2.0)
	elite.contact_damage += 1
	elite.projectile_damage = elite.contact_damage
	elite.size_scale *= 1.25
	elite.elite = true
	elite.item_drop_chance = 1.0
	elite.position = Vector2(arena_size.x * 0.5, arena_size.y * 0.3)
	enemies.add_child(elite)
	_elite_enemy = elite
	elite.died.connect(_on_elite_died)

func _on_elite_died() -> void:
	_elite_enemy = null

func _spawn_boss() -> void:
	if not enemy_scene:
		return
	var boss := _build_enemy(BOSS_TYPE)
	# Dentro del encuadre inicial: el jefe se presenta completo, no asomando
	# desde el borde superior del mapa.
	boss.position = Vector2(arena_size.x * 0.5, arena_size.y * 0.2)
	enemies.add_child(boss)
	boss.died.connect(_on_boss_died)
	_boss = boss
	hud.show_boss("EL COLOSO", boss.max_health)

func _on_boss_died() -> void:
	_boss = null
	hud.hide_boss()
	if _phase == Phase.COMBAT:
		complete_wave()

func _current_spawn_interval() -> float:
	if wave_number == 1:
		return first_wave_group_interval
	var base_interval := enemy_spawn_interval - float(wave_number - 1) * spawn_interval_reduction_per_wave
	var duration := _wave_duration_for(wave_number)
	var progress := clampf(1.0 - (_time_left / maxf(duration, 0.01)), 0.0, 1.0)
	var pressure := pow(progress, wave_pressure_curve)
	var pressure_multiplier := lerpf(opening_spawn_interval_multiplier, closing_spawn_interval_multiplier, pressure)
	return maxf(base_interval * pressure_multiplier, minimum_spawn_interval)

func _wave_duration_for(wave: int) -> float:
	if wave == total_waves:
		return final_wave_duration
	return minf(wave_duration + float(wave - 1) * wave_duration_growth, maximum_wave_duration)

## Ajusta las paredes de la escena al tamaño de arena configurado, para que
## arena_size sea la única fuente de verdad.
func _apply_arena_bounds() -> void:
	var walls := $ArenaWalls
	var horizontal := walls.get_node("Top") as CollisionShape2D
	var vertical := walls.get_node("Left") as CollisionShape2D
	(horizontal.shape as RectangleShape2D).size = Vector2(arena_size.x + 20.0, 20.0)
	(vertical.shape as RectangleShape2D).size = Vector2(20.0, arena_size.y + 20.0)
	horizontal.position = Vector2(arena_size.x * 0.5, TOP_FACADE_DEPTH)
	(walls.get_node("Bottom") as CollisionShape2D).position = Vector2(arena_size.x * 0.5, arena_size.y + 10.0)
	vertical.position = Vector2(-10.0, arena_size.y * 0.5)
	(walls.get_node("Right") as CollisionShape2D).position = Vector2(arena_size.x + 10.0, arena_size.y * 0.5)

## La cámara sigue al jugador suavemente y queda limitada al interior de la arena,
## de modo que nunca se vea el vacío fuera de los límites.
func _update_camera(delta: float) -> void:
	var half := get_viewport_rect().size * 0.5
	var unit := Vector2.ONE * outer_band
	var lowest := half - unit
	var highest := arena_size + unit - half
	var target := player.global_position
	var clamped := Vector2(
		clampf(target.x, lowest.x, maxf(highest.x, lowest.x)),
		clampf(target.y, lowest.y, maxf(highest.y, lowest.y))
	)
	camera_shake.position = camera_shake.position.lerp(clamped, minf(delta * 8.0, 1.0))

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
	var top_edge := TOP_FACADE_DEPTH + spawn_margin
	match randi() % 4:
		0: return Vector2(randf_range(spawn_margin, arena_size.x - spawn_margin), top_edge)
		1: return Vector2(arena_size.x - spawn_margin, randf_range(top_edge, arena_size.y - spawn_margin))
		2: return Vector2(randf_range(spawn_margin, arena_size.x - spawn_margin), arena_size.y - spawn_margin)
		_: return Vector2(spawn_margin, randf_range(top_edge, arena_size.y - spawn_margin))

func finish_game(victory: bool) -> void:
	if victory:
		complete_wave()
		return
	if _phase == Phase.DEFEAT or _phase == Phase.VICTORY:
		return
	_phase = Phase.DEFEAT
	_boss = null
	hud.hide_boss()
	_record_run(false)
	hud.show_result(false, _build_run_summary())
	get_tree().paused = true

func complete_wave() -> void:
	if _phase != Phase.COMBAT:
		return
	_phase = Phase.WAVE_COMPLETE
	get_tree().call_group("sfx", "play_wave")
	get_tree().paused = true
	_boss = null
	hud.hide_boss()
	_bag_uncollected_materials()
	_collect_remaining_crates()
	player.apply_wave_harvest()
	_save_character_progress()
	_clear_combat_nodes()
	hud.update_stats(player)
	hud.show_wave_completed(wave_number)
	await get_tree().create_timer(wave_complete_display_time, true).timeout
	# Si Escape se pulsa durante el cartel, la transición espera a que la pausa
	# termine en lugar de abandonar el flujo y dejar la partida bloqueada.
	while _phase == Phase.PAUSED and _phase_before_pause == Phase.WAVE_COMPLETE:
		await get_tree().process_frame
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
	_record_run(true)
	hud.show_victory(_build_run_summary(), wave_number)

func _continue_after_victory() -> void:
	if _phase != Phase.VICTORY:
		return
	_endless_mode = true
	hud.hide_transition()
	_advance_after_wave()

func _build_run_summary() -> String:
	return "PERSONAJE   %s\n\nNIVEL   %d\n\nARMAS   %d / 6\n\nORO   %d" % [
		player.character_name,
		player.level,
		player.weapon_count(),
		player.materials,
	]

func _find_character(character_id: StringName) -> Resource:
	for character in character_catalog:
		if character.id == character_id:
			return character
	return null

## El HUD de selección trabaja con diccionarios: este adaptador resuelve el arte
## de referencia y conserva el nombre del arma inicial para la tarjeta.
func _resolved_characters() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var save := get_node_or_null("/root/SaveData")
	for character in character_catalog:
		# El retrato sale del mismo recurso que el cuerpo en combate, así la
		# selección y la partida nunca muestran personajes distintos.
		var portrait := _reference_texture(character.reference_path, character.texture)
		result.append({
			"id": character.id,
			"name": character.title,
			"description": character.description,
			"color": character.color,
			"texture": portrait,
			"weapon": {
				"name": character.weapon.title if character.weapon else "",
				"description": character.weapon.description if character.weapon else "",
			},
			"health": player.starting_max_health + character.health_bonus,
			"speed": roundi(300.0 * character.speed_mult),
			"damage": (character.weapon.damage if character.weapon else 0.0) + character.damage_bonus,
			"cadence": (character.weapon.interval / maxf(1.0 + character.attack_speed_bonus, 0.1)) if character.weapon else 0.0,
			"range": (character.weapon.attack_range if character.weapon else 0.0) + character.range_bonus,
			"best_wave": save.best_wave_for(character.id) if save else 0,
			"best_level": save.best_level_for(character.id) if save else 0,
		})
	return result

func _reference_texture(relative_path: String, fallback: Texture2D) -> Texture2D:
	if relative_path.is_empty():
		return fallback
	var cached: Texture2D = _texture_cache.get(relative_path)
	if cached:
		return cached
	var texture := _load_reference_texture(relative_path)
	if texture == null:
		return fallback
	_texture_cache[relative_path] = texture
	return texture

## Resuelve una textura de referencia en tres niveles: biblioteca externa de
## desarrollo, espejo interno del proyecto y, si no hay nada, el sprite original.
## El resultado se cachea porque las armas consultan por cada aparición de enemigo.
func _load_reference_texture(relative_path: String) -> Texture2D:
	if use_reference_art and not reference_root.is_empty():
		var absolute := reference_root.path_join(relative_path)
		if FileAccess.file_exists(absolute):
			var image := Image.load_from_file(absolute)
			if image and not image.is_empty():
				return ImageTexture.create_from_image(image)
			push_warning("No se pudo decodificar la textura de referencia: %s" % absolute)
	var mirror := REFERENCE_MIRROR + relative_path
	if ResourceLoader.exists(mirror):
		return load(mirror) as Texture2D
	return null

func _on_character_selected(character_id: StringName) -> void:
	if _phase != Phase.CHARACTER_SELECT:
		return
	var character := _find_character(character_id)
	if character == null:
		return
	var character_texture := _reference_texture(character.reference_path, character.texture)
	var weapon_texture := _reference_texture(character.weapon.reference_path, character.weapon.texture) if character.weapon else null
	player.apply_character(character, character_texture, weapon_texture)
	_active_character = character_id
	hud.hide_transition()
	_time_left = _wave_duration_for(wave_number)
	_begin_wave_schedule()
	hud.update_wave(wave_number, _time_left, _biome_name(), _is_elite_wave())
	_phase = Phase.COMBAT
	get_tree().paused = false
	hud.show_wave_intro(wave_number, _is_elite_wave(), _biome_name(), true, _arena_theme.get("border", Color.WHITE), wave_number == total_waves)

func _bag_uncollected_materials() -> void:
	for node in get_tree().get_nodes_in_group("pickups"):
		var pickup := node as MaterialPickup
		if pickup:
			_material_bag += pickup.value
	hud.update_player(player, _material_bag)

func _collect_remaining_crates() -> void:
	for node in get_tree().get_nodes_in_group("pickups"):
		if node is ItemPickup:
			_pending_item_count += 1
			wave_crates_collected += 1
			node.queue_free()
	hud.update_crates(_pending_item_count)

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
		wave_crates_collected += 1
		hud.update_crates(_pending_item_count)

func notify_enemy_died(behavior: StringName) -> void:
	if behavior != &"tree":
		wave_enemies_defeated += 1

func _prepare_pending_items() -> void:
	_pending_items.clear()
	for index in _pending_item_count:
		var found_item := _roll_weighted_item()
		_pending_items.append(found_item)
	_pending_item_count = 0
	hud.update_crates(0)

func _roll_weighted_item(excluded_ids: Array[StringName] = []) -> Dictionary:
	# La suerte corre las probabilidades hacia arriba: con 0 puntos queda el
	# 25 % raro y 5 % épico original, y con mucha suerte el común casi desaparece.
	var epic_chance := clampf(0.05 + player.luck * 0.008, 0.05, 0.35)
	var rare_chance := clampf(0.25 + player.luck * 0.012, 0.25, 0.55)
	var rarity_roll := randf()
	var target_rarity := 0
	if rarity_roll < epic_chance:
		target_rarity = 2
	elif rarity_roll < epic_chance + rare_chance:
		target_rarity = 1
	var candidates: Array[ItemData] = []
	for item in item_pool:
		if item.rarity == target_rarity and not excluded_ids.has(item.id):
			candidates.append(item)
	if candidates.is_empty():
		for item in item_pool:
			if not excluded_ids.has(item.id):
				candidates.append(item)
	var chosen: ItemData = item_pool[0] if candidates.is_empty() else candidates.pick_random()
	return {
		"id": chosen.id,
		"title": chosen.title,
		"description": chosen.description,
		"rarity": chosen.rarity,
		"cost": chosen.cost,
		"icon": _reference_texture(chosen.icon_path, null),
	}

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
	_current_item = {}
	_show_next_item()

func _begin_upgrades() -> void:
	if player.pending_upgrades <= 0:
		_open_shop()
		return
	_phase = Phase.UPGRADES
	_upgrade_reroll_cost = upgrade_reroll_base_cost
	hud.update_stats(player)
	hud.show_upgrades(_build_upgrade_options(), player.pending_upgrades, player.materials, _upgrade_reroll_cost)

func _build_upgrade_options() -> Array[Dictionary]:
	var pool := UPGRADE_POOL.duplicate()
	pool.shuffle()
	var options: Array[Dictionary] = []
	for upgrade in pool:
		if options.size() >= 4:
			break
		# No ofrecer esquiva cuando ya está en el tope: sería una carta muerta.
		if upgrade["id"] == &"dodge" and player.effective_dodge() >= Player.MAX_DODGE:
			continue
		if upgrade["id"] == &"life_steal" and player.effective_life_steal() >= Player.MAX_LIFE_STEAL:
			continue
		options.append(upgrade)
	return options

func _on_upgrade_reroll_requested() -> void:
	if _phase != Phase.UPGRADES or player.materials < _upgrade_reroll_cost:
		return
	player.materials -= _upgrade_reroll_cost
	_upgrade_reroll_cost += 1
	player.stats_changed.emit()
	hud.show_upgrades(_build_upgrade_options(), player.pending_upgrades, player.materials, _upgrade_reroll_cost)

func _on_upgrade_selected(upgrade_id: StringName) -> void:
	if _phase != Phase.UPGRADES:
		return
	match upgrade_id:
		&"max_health":
			player.max_health += 2
			player.health += 2
		&"move_speed":
			player.move_speed *= 1.1
		&"damage":
			player.damage_percent += 0.15
		&"fire_rate":
			player.attack_speed_percent += 0.10
		&"range":
			player.range_bonus += 25.0
		&"crit":
			player.crit_chance = minf(player.crit_chance + 0.10, 1.0)
		&"armor":
			player.armor += 3.0
		&"luck":
			player.luck += 10.0
		&"dodge":
			player.add_dodge(0.08)
		&"harvest":
			player.harvest_bonus += 1
		&"regen":
			player.health_regen += 0.5
		&"life_steal":
			player.add_life_steal(0.03)
	player.pending_upgrades = maxi(player.pending_upgrades - 1, 0)
	player.stats_changed.emit()
	if player.pending_upgrades > 0:
		hud.update_stats(player)
		hud.show_upgrades(_build_upgrade_options(), player.pending_upgrades, player.materials, _upgrade_reroll_cost)
	else:
		_open_shop()

func _open_shop() -> void:
	_phase = Phase.SHOP
	_shop_purchased.clear()
	_shop_reroll_cost = shop_reroll_base_cost
	_shop_offers = _roll_shop_offers()
	_refresh_shop()

func _refresh_shop() -> void:
	hud.show_shop(wave_number, _shop_offers, player, _shop_purchased, _shop_reroll_cost)

## Con espacio libre ofrece un arma al azar; con las seis ocupadas sólo ofrece
## una que el jugador pueda fusionar, para que el tier IV sea alcanzable.
func _try_weapon_offer() -> Dictionary:
	if player.weapon_count() >= 6:
		for weapon in weapon_catalog:
			if player.find_mergeable(weapon.id, 1) != null:
				return _make_weapon_offer(weapon)
		return {}
	# Con espacio libre conviene sumar armas, no fusionarlas: ofrecer un duplicado
	# tienta a fusionar y deja slots vacíos. Se prefieren armas que no tengas.
	var fresh: Array[WeaponData] = []
	for weapon in weapon_catalog:
		if player.find_mergeable(weapon.id, 1) == null:
			fresh.append(weapon)
	if not fresh.is_empty():
		return _make_weapon_offer(fresh.pick_random())
	return _make_weapon_offer(weapon_catalog.pick_random())

func _roll_shop_offers() -> Array[Dictionary]:
	var offers: Array[Dictionary] = []
	var weapon_offer := _try_weapon_offer()
	if not weapon_offer.is_empty():
		offers.append(weapon_offer)
	var used_item_ids: Array[StringName] = []
	for index in 2:
		var passive := _roll_weighted_item(used_item_ids)
		used_item_ids.append(StringName(passive["id"]))
		offers.append(_make_item_offer(passive))
	while offers.size() < SHOP_SLOTS:
		var roll := randf()
		if player.weapon_count() < 6 and roll < 0.4:
			offers.append(_make_weapon_offer(weapon_catalog.pick_random()))
		elif player.weapon_count() >= 2 and player.weapon_count() < 6 and roll < 0.6:
			offers.append(_make_sell_offer())
		elif player.weapon_count() > 0:
			offers.append(_make_upgrade_offer())
		elif used_item_ids.size() < item_pool.size():
			var passive := _roll_weighted_item(used_item_ids)
			used_item_ids.append(StringName(passive["id"]))
			offers.append(_make_item_offer(passive))
		else:
			offers.append(_make_weapon_offer(weapon_catalog.pick_random()))
	offers.shuffle()
	return offers

func _make_weapon_offer(weapon: WeaponData) -> Dictionary:
	var occupied_slots := maxi(player.weapon_count() - 1, 0)
	var slot_multiplier := 1.0 + float(occupied_slots) * weapon_slot_cost_growth
	var wave_multiplier := 1.0 + float(maxi(wave_number - 1, 0)) * shop_wave_cost_growth
	var offer := {
		"kind": &"weapon",
		"title": weapon.title,
		"description": "%s\nDAÑO %d · CAD %.2f s\nALCANCE %d px" % [
			weapon.description, roundi(weapon.damage), weapon.interval, roundi(weapon.attack_range),
		],
		"cost": maxi(1, ceili(float(weapon.cost) * slot_multiplier * wave_multiplier)),
		"weapon": weapon,
		"tier": 1,
		"glyph_style": weapon.glyph_style,
		"icon": _reference_texture(weapon.icon_path, null),
	}
	return _with_rarity(offer, 0)

func _make_item_offer(item: Dictionary) -> Dictionary:
	var fallback_icon := item.get("icon") as Texture2D
	var offer := {
		"kind": &"item",
		"title": item["title"],
		"description": item["description"],
		"cost": _scaled_shop_cost(int(item["cost"])),
		"item_id": item["id"],
		"icon": _reference_texture(String(item.get("icon_path", "")), fallback_icon),
	}
	return _with_rarity(offer, int(item["rarity"]))

func _make_upgrade_offer() -> Dictionary:
	var weapon := _random_weapon()
	if weapon == null:
		return _make_item_offer(_roll_weighted_item())
	var damage_route := randf() < 0.5
	var offer := {
		"kind": &"upgrade",
		"title": "MEJORA · %s" % weapon.display_name,
		"description": "+15% daño" if damage_route else "−10% de cadencia",
		"cost": _scaled_shop_cost(weapon_upgrade_cost),
		"weapon_path": weapon.get_path(),
		"weapon_id": weapon.weapon_id,
		"glyph_style": weapon.glyph_style,
		"stat": &"damage" if damage_route else &"speed",
	}
	return _with_rarity(offer, 1)

func _scaled_shop_cost(base_cost: int) -> int:
	var wave_multiplier := 1.0 + float(maxi(wave_number - 1, 0)) * shop_wave_cost_growth
	return maxi(1, ceili(float(base_cost) * wave_multiplier))

func _make_sell_offer() -> Dictionary:
	var weapon := _random_weapon()
	if weapon == null:
		return _make_item_offer(_roll_weighted_item())
	var offer := {
		"kind": &"sell",
		"title": "VENDER · %s" % weapon.display_name,
		"description": "Recuperas %d de oro" % weapon.sell_value,
		"cost": 0,
		"payout": weapon.sell_value,
		"weapon_path": weapon.get_path(),
		"weapon_id": weapon.weapon_id,
		"glyph_style": weapon.glyph_style,
	}
	return _with_rarity(offer, 0)

func _with_rarity(offer: Dictionary, rarity: int) -> Dictionary:
	var tier: Dictionary = RARITIES[clampi(rarity, 0, RARITIES.size() - 1)]
	offer["rarity"] = clampi(rarity, 0, RARITIES.size() - 1)
	offer["rarity_name"] = tier["name"]
	offer["rarity_color"] = tier["color"]
	return offer

func _random_weapon() -> AutoGun:
	var weapons := player.get_node("Weapons").get_children()
	if weapons.is_empty():
		return null
	return weapons.pick_random() as AutoGun

func _on_shop_purchase_requested(slot: int) -> void:
	if _phase != Phase.SHOP or slot < 0 or slot >= _shop_offers.size() or _shop_purchased.has(slot):
		return
	var offer := _shop_offers[slot]
	var kind: StringName = offer["kind"]
	if kind == &"sell":
		if _sell_weapon(offer["weapon_path"], int(offer["payout"])):
			_shop_purchased[slot] = true
			get_tree().call_group("sfx", "play_purchase")
			_refresh_shop()
		return
	var cost := int(offer["cost"])
	if player.materials < cost:
		return
	match kind:
		&"weapon":
			var offer_weapon: WeaponData = offer["weapon"]
			var merging := player.find_mergeable(offer_weapon.id, 1) != null
			# Con las seis armas ocupadas, comprar sólo tiene sentido si fusiona.
			if player.weapon_count() >= 6 and not merging:
				return
			_buy_weapon(offer_weapon, cost)
		&"item":
			player.materials -= cost
			player.apply_found_item(StringName(offer["item_id"]))
		&"upgrade":
			if not _upgrade_weapon(offer["weapon_path"], StringName(offer["stat"]), cost):
				return
	_shop_purchased[slot] = true
	get_tree().call_group("sfx", "play_purchase")
	player.stats_changed.emit()
	_refresh_shop()

func _on_shop_reroll_requested() -> void:
	if _phase != Phase.SHOP or player.materials < _shop_reroll_cost:
		return
	player.materials -= _shop_reroll_cost
	get_tree().call_group("sfx", "play_purchase")
	_shop_reroll_cost += shop_reroll_step
	_shop_purchased.clear()
	_shop_offers = _roll_shop_offers()
	player.stats_changed.emit()
	_refresh_shop()

## Si hay otra arma del mismo id y tier, se fusionan: la nueva sube un tier y
## hereda las mejoras que tenía la anterior, para no castigar la inversión.
func _buy_weapon(weapon: WeaponData, cost: int) -> void:
	player.materials -= cost
	var final_tier := 1
	var carried_damage := 0.0
	var carried_speed := 0.0
	var merge_target := player.find_mergeable(weapon.id, final_tier)
	if merge_target:
		carried_damage = merge_target.damage_percent
		carried_speed = merge_target.attack_speed_percent
		merge_target.free()
		final_tier = mini(final_tier + 1, WeaponData.MAX_TIER)
	var gun := GUN_SCENE.instantiate() as AutoGun
	weapon.apply_to(gun, final_tier)
	gun.damage_percent = carried_damage
	gun.attack_speed_percent = carried_speed
	gun.sell_value = maxi(cost / 2, 1)
	gun.weapon_texture = _reference_texture(weapon.reference_path, null)
	gun.inventory_icon = _reference_texture(weapon.icon_path, gun.weapon_texture)
	player.get_node("Weapons").add_child(gun)
	player.refresh_weapon_layout()

func _upgrade_weapon(weapon_path: NodePath, stat: StringName, cost: int) -> bool:
	var gun := player.get_node_or_null(weapon_path) as AutoGun
	if gun == null:
		return false
	player.materials -= cost
	if stat == &"damage":
		gun.apply_damage_percent(0.15)
	else:
		gun.attack_speed_percent += 0.10
	return true

func _sell_weapon(weapon_path: NodePath, payout: int) -> bool:
	var gun := player.get_node_or_null(weapon_path) as AutoGun
	if gun == null or player.weapon_count() <= 1:
		return false
	gun.free()
	player.materials += payout
	player.refresh_weapon_layout()
	player.stats_changed.emit()
	return true

func weapon_kick(strength: float = 3.0) -> void:
	camera_shake.shake(strength * 0.65, 0.08)

func spawn_weapon_discharge(world_position: Vector2, direction: Vector2, style: StringName, color: Color) -> void:
	if get_tree().get_nodes_in_group("weapon_effects").size() >= maximum_weapon_effects:
		return
	var discharge := WEAPON_DISCHARGE_SCENE.instantiate() as Node2D
	discharge.add_to_group("weapon_effects")
	discharge.position = world_position
	combat_effects.add_child(discharge)
	discharge.call("setup", direction, style, color)

func _start_next_wave() -> void:
	if _phase != Phase.SHOP:
		return
	wave_number += 1
	var biome_changed := _refresh_arena_theme()
	player.recover_between_waves()
	_time_left = _wave_duration_for(wave_number)
	_begin_wave_schedule()
	player.position = arena_size * 0.5
	hud.hide_transition()
	hud.update_wave(wave_number, _time_left, _biome_name(), _is_elite_wave())
	_phase = Phase.COMBAT
	get_tree().paused = false
	hud.show_wave_intro(wave_number, _is_elite_wave(), _biome_name(), biome_changed, _arena_theme.get("border", Color.WHITE), wave_number == total_waves)
	if wave_number == total_waves:
		_spawn_boss()
	elif _is_elite_wave():
		_spawn_elite()

func _begin_wave_schedule() -> void:
	_wave_elapsed = 0.0
	_next_tree_check = 10.0
	wave_enemies_spawned = 0
	wave_enemies_defeated = 0
	wave_trees_spawned = 0
	wave_crates_collected = 0
	_wave_director.begin_wave(
		wave_number,
		_time_left,
		first_wave_group_min,
		first_wave_group_max,
		first_wave_first_spawn_delay,
		first_wave_group_interval
	)

## La mira sólo existe en el modo de apuntado manual. En el resto de las
## fases (pausa, tienda, mejoras, derrota) el cursor vuelve a verse para poder
## usar la interfaz.
func _setup_aim_layer() -> void:
	var layer := CanvasLayer.new()
	layer.name = "AimLayer"
	layer.layer = 100
	add_child(layer)
	_crosshair = AimCrosshair.new()
	_crosshair.visible = false
	layer.add_child(_crosshair)

func _update_aim_state() -> void:
	var active := player.manual_aim and _phase == Phase.COMBAT and not get_tree().paused and player.health > 0
	if _crosshair:
		_crosshair.visible = active
		if active:
			_crosshair.follow_mouse()
	if DisplayServer.get_name() == "headless":
		return
	if active:
		if Input.mouse_mode != Input.MOUSE_MODE_HIDDEN:
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	elif Input.mouse_mode == Input.MOUSE_MODE_HIDDEN:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _exit_tree() -> void:
	# Nunca dejar el cursor oculto al cambiar de escena o cerrar el juego.
	if DisplayServer.get_name() != "headless" and Input.mouse_mode == Input.MOUSE_MODE_HIDDEN:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

## Vitrina de la sección ARENA: se elige el personaje activo, se apaga el HUD y
## se sale del menú sin iniciar oleadas ni generar enemigos.
func _start_showcase() -> void:
	var character := _find_character(_active_character)
	if character:
		var character_texture := _reference_texture(character.reference_path, character.texture)
		var weapon_texture := _reference_texture(character.weapon.reference_path, character.weapon.texture) if character.weapon else null
		player.apply_character(character, character_texture, weapon_texture)
	player.position = arena_size * 0.5
	hud.visible = false
	_phase = Phase.COMBAT
	get_tree().paused = false
	_update_camera(1.0)
	# Sin HUD no hay forma de adivinar cómo salir: una pista mínima lo resuelve.
	var layer := CanvasLayer.new()
	layer.name = "ShowcaseHint"
	add_child(layer)
	var hint := Label.new()
	hint.text = "ARENA · Esc para volver"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	hint.offset_top = 16.0
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.add_theme_font_size_override("font_size", 16)
	hint.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.55))
	layer.add_child(hint)

## Se usa _input y no polling en _process: el evento llega aunque un Control
## tenga el foco y funciona con el árbol pausado por PROCESS_MODE_ALWAYS.
## Escape se comprueba también por código físico porque ui_cancel puede no estar
## serializada en project.godot en proyectos creados con distintas plantillas.
func _input(event: InputEvent) -> void:
	if _showcase:
		if event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			get_tree().paused = false
			get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
		return
	var escape_pressed := false
	if event is InputEventKey:
		var key_event := event as InputEventKey
		escape_pressed = key_event.pressed and not key_event.echo and (
			key_event.keycode == KEY_ESCAPE or key_event.physical_keycode == KEY_ESCAPE
		)
	if not escape_pressed and not event.is_action_pressed("ui_cancel", false):
		return
	if _phase == Phase.PAUSED:
		_resume_game()
	else:
		_pause_game()
	get_viewport().set_input_as_handled()

func _pause_game() -> void:
	if _phase == Phase.PAUSED:
		return
	_phase_before_pause = _phase
	_phase = Phase.PAUSED
	get_tree().paused = true
	hud.show_pause(player)

func _resume_game() -> void:
	if _phase != Phase.PAUSED:
		return
	hud.hide_pause()
	_phase = _phase_before_pause
	# Las pantallas de selección, transición, mejoras, tienda y resultado deben
	# seguir pausadas; únicamente el combate vuelve a procesar el mundo.
	get_tree().paused = _phase != Phase.COMBAT

func _restart_game() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	var save := get_node_or_null("/root/SaveData")
	if save:
		save.clear_active_run()
	get_tree().reload_current_scene()

func _on_menu_requested() -> void:
	var save := get_node_or_null("/root/SaveData")
	if save and _phase != Phase.DEFEAT:
		save.save_active_run(_build_active_run_state())
	Engine.time_scale = 1.0
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func _build_active_run_state() -> Dictionary:
	var logical_phase: int = _phase_before_pause if _phase == Phase.PAUSED else _phase
	var weapon_states: Array[Dictionary] = []
	for child in player.get_node("Weapons").get_children():
		var gun := child as AutoGun
		if gun == null:
			continue
		weapon_states.append({
			"id": String(gun.weapon_id), "tier": gun.tier, "name": gun.display_name,
			"damage": gun.damage, "damage_percent": gun.damage_percent,
			"attack_speed_percent": gun.attack_speed_percent, "interval": gun.fire_interval,
			"range": gun.attack_range, "sell_value": gun.sell_value,
			"weapon_style": String(gun.weapon_style), "glyph_style": String(gun.glyph_style),
			"weapon_color": gun.weapon_color,
			"projectile_color": gun.projectile_color, "projectile_radius": gun.projectile_radius,
			"projectile_speed": gun.projectile_speed, "projectile_style": String(gun.projectile_style),
			"projectiles": gun.projectiles_per_shot, "spread": gun.spread_degrees,
			"recoil": gun.recoil_strength,
		})
	var transition_crates := _pending_item_count
	if logical_phase == Phase.ITEMS:
		transition_crates += _pending_items.size() + (0 if _current_item.is_empty() else 1)
	return {
		"version": 1, "phase": logical_phase, "wave": wave_number,
		"time_left": _time_left, "wave_elapsed": _wave_elapsed,
		"character": String(_active_character), "position": player.position,
		"elite_waves": _elite_waves.duplicate(), "endless": _endless_mode,
		"material_bag": _material_bag, "pending_items": transition_crates,
		"player": {
			"health": player.health, "max_health": player.max_health, "level": player.level,
			"experience": player.experience, "materials": player.materials,
			"pending_upgrades": player.pending_upgrades, "move_speed": player.move_speed,
			"damage_bonus": player.damage_bonus, "damage_percent": player.damage_percent,
			"attack_speed_percent": player.attack_speed_percent, "range_bonus": player.range_bonus,
			"crit_chance": player.crit_chance, "crit_multiplier": player.crit_multiplier,
			"armor": player.armor, "luck": player.luck, "tree_bonus": player.tree_bonus,
			"harvest_bonus": player.harvest_bonus, "dodge_chance": player.dodge_chance,
			"health_regen": player.health_regen, "life_steal_chance": player.life_steal_chance,
			"pickup_range_multiplier": player.pickup_range_multiplier,
			"wave_regen_bonus": player.wave_regen_bonus,
		},
		"weapons": weapon_states,
	}

func _restore_active_run(state: Dictionary) -> void:
	var save := get_node_or_null("/root/SaveData")
	if save:
		save.resume_requested = false
	var character_id := StringName(state.get("character", "vanguard"))
	var character := _find_character(character_id)
	if character == null:
		return
	player.apply_character(character, _reference_texture(character.reference_path, character.texture))
	_active_character = character_id
	wave_number = maxi(int(state.get("wave", 1)), 1)
	var saved_elites: Array = state.get("elite_waves", [])
	_elite_waves.clear()
	for elite_wave in saved_elites:
		_elite_waves.append(int(elite_wave))
	if _elite_waves.is_empty():
		_roll_elite_calendar()
	_endless_mode = bool(state.get("endless", false))
	_material_bag = int(state.get("material_bag", 0))
	_pending_item_count = int(state.get("pending_items", 0))
	var player_state: Dictionary = state.get("player", {})
	for property_name in ["health", "max_health", "level", "experience", "materials", "pending_upgrades", "move_speed", "damage_bonus", "damage_percent", "attack_speed_percent", "range_bonus", "crit_chance", "crit_multiplier", "armor", "luck", "tree_bonus", "harvest_bonus", "dodge_chance", "health_regen", "life_steal_chance", "pickup_range_multiplier", "wave_regen_bonus"]:
		if player_state.has(property_name):
			player.set(property_name, player_state[property_name])
	_restore_weapons(state.get("weapons", []))
	player.position = state.get("position", arena_size * 0.5)
	_refresh_arena_theme()
	hud.hide_transition()
	hud.update_player(player, _material_bag)
	hud.update_crates(_pending_item_count)
	var saved_phase := int(state.get("phase", Phase.COMBAT))
	if saved_phase == Phase.COMBAT:
		_time_left = maxf(float(state.get("time_left", _wave_duration_for(wave_number))), 1.0)
		_begin_wave_schedule()
		_wave_elapsed = clampf(float(state.get("wave_elapsed", 0.0)), 0.0, _wave_duration_for(wave_number))
		_next_tree_check = (floorf(_wave_elapsed / 10.0) + 1.0) * 10.0
		_phase = Phase.COMBAT
		get_tree().paused = false
		hud.update_wave(wave_number, _time_left, _biome_name(), _is_elite_wave())
		if wave_number == total_waves:
			_spawn_boss()
		elif _is_elite_wave():
			_spawn_elite()
	else:
		get_tree().paused = true
		if saved_phase == Phase.SHOP:
			_open_shop()
		elif saved_phase == Phase.ITEMS and _pending_item_count > 0:
			_prepare_pending_items()
			_show_next_item()
		else:
			_begin_upgrades()
	player.stats_changed.emit()

func _restore_weapons(states: Array) -> void:
	for child in player.get_node("Weapons").get_children():
		child.free()
	for raw_state in states:
		var state: Dictionary = raw_state
		var gun := GUN_SCENE.instantiate() as AutoGun
		gun.weapon_id = WeaponData.normalize_id(StringName(state.get("id", "sidearm")))
		gun.tier = int(state.get("tier", 1))
		gun.display_name = String(state.get("name", "ARMA"))
		gun.damage = float(state.get("damage", 1.0))
		gun.damage_percent = float(state.get("damage_percent", 0.0))
		gun.attack_speed_percent = float(state.get("attack_speed_percent", 0.0))
		gun.fire_interval = float(state.get("interval", 0.4))
		gun.attack_range = float(state.get("range", 250.0))
		gun.sell_value = int(state.get("sell_value", 1))
		gun.weapon_style = StringName(state.get("weapon_style", "sidearm"))
		gun.glyph_style = StringName(state.get("glyph_style", gun.weapon_style))
		gun.weapon_color = state.get("weapon_color", Color("ffe36e"))
		gun.projectile_color = state.get("projectile_color", Color("ffe36e"))
		gun.projectile_radius = float(state.get("projectile_radius", 5.0))
		gun.projectile_speed = float(state.get("projectile_speed", 720.0))
		gun.projectile_style = StringName(state.get("projectile_style", "bullet"))
		gun.projectiles_per_shot = int(state.get("projectiles", 1))
		gun.spread_degrees = float(state.get("spread", 0.0))
		gun.recoil_strength = float(state.get("recoil", 1.0))
		for weapon in weapon_catalog:
			if weapon.id == gun.weapon_id:
				gun.weapon_texture = _reference_texture(weapon.reference_path, null)
				gun.inventory_icon = _reference_texture(weapon.icon_path, gun.weapon_texture)
				break
		player.get_node("Weapons").add_child(gun)
	player.refresh_weapon_layout()

## Registra la partida una sola vez: en modo sin fin se gana y después se puede
## perder, y no corresponde contarla dos veces.
func _record_run(victory: bool) -> void:
	if _run_recorded:
		return
	_run_recorded = true
	var save := get_node_or_null("/root/SaveData")
	if save:
		save.record_run(wave_number, victory, _active_character, player.level)

func _save_character_progress() -> void:
	if _active_character.is_empty() or player == null:
		return
	var save := get_node_or_null("/root/SaveData")
	if save:
		save.update_character_progress(_active_character, wave_number, player.level)

func _clear_combat_nodes() -> void:
	for group_name in [&"enemies", &"dying_enemies", &"projectiles", &"pickups", &"blood_effects", &"blood_decals", &"spawn_warnings", &"weapon_effects", &"impact_effects", &"combat_feedback"]:
		for node in get_tree().get_nodes_in_group(group_name):
			node.queue_free()

func _on_player_stats_changed() -> void:
	hud.update_player(player, _material_bag)

func _on_player_damaged(amount: int, world_position: Vector2) -> void:
	camera_shake.shake(4.5, 0.16)
	spawn_blood(world_position, Color("e32636"), float(amount) * 0.7, false)
	if get_tree().get_nodes_in_group("damage_numbers").size() >= maximum_damage_numbers:
		return
	var number := DAMAGE_NUMBER_SCENE.instantiate() as DamageNumber
	add_child(number)
	number.setup(amount, world_position, true)

func _on_player_leveled_up(new_level: int, levels_gained: int, world_position: Vector2) -> void:
	_save_character_progress()
	var popup := LEVEL_UP_POPUP_SCENE.instantiate() as Label
	add_child(popup)
	popup.call("setup", new_level, levels_gained, world_position)

func _on_player_healed(amount: int, world_position: Vector2) -> void:
	if amount > 0:
		_spawn_combat_popup("+%d HP" % amount, Color("6dff83"), world_position, false)
		get_tree().call_group("sfx", "play_heal")

func _on_player_armor_blocked(amount: int, world_position: Vector2) -> void:
	_spawn_combat_popup("ARMADURA  -%d" % amount, Color("8fc8ff"), world_position + Vector2(0.0, 18.0), false)
	get_tree().call_group("sfx", "play_armor")

func _on_player_dodged(world_position: Vector2) -> void:
	_spawn_combat_popup("ESQUIVA", Color("7ce0ff"), world_position + Vector2(0.0, -18.0), false)

func notify_material_collected(value: int, world_position: Vector2) -> void:
	if value > 1:
		_spawn_combat_popup("DOBLE  +%d ORO" % value, Color("75f58b"), world_position, true)
	hud.pulse_materials(value)

func _spawn_combat_popup(message: String, color: Color, world_position: Vector2, strong: bool) -> void:
	if get_tree().get_nodes_in_group("combat_feedback").size() >= 24:
		return
	var popup := COMBAT_POPUP_SCENE.instantiate() as Label
	add_child(popup)
	popup.call("setup", message, color, world_position, strong)

func _request_hit_stop(duration: float) -> void:
	if not enable_hit_stop or get_tree().paused:
		return
	_hit_stop_token += 1
	var token := _hit_stop_token
	Engine.time_scale = 0.12
	await get_tree().create_timer(duration, true, false, true).timeout
	if token == _hit_stop_token:
		Engine.time_scale = 1.0

func spawn_blood(world_position: Vector2, color: Color, amount: float = 1.0, lethal: bool = false) -> void:
	if get_tree().get_nodes_in_group("blood_effects").size() < maximum_blood_effects:
		var burst: Variant = BLOOD_SPLATTER_SCENE.instantiate()
		burst.setup(color, 0.8 + minf(amount * 0.14, 0.8), false)
		burst.position = world_position
		combat_effects.add_child(burst)
	if not lethal:
		return
	var decals := get_tree().get_nodes_in_group("blood_decals")
	if decals.size() >= maximum_blood_decals:
		var oldest := decals.front() as Node
		if is_instance_valid(oldest):
			oldest.queue_free()
	var decal: Variant = BLOOD_SPLATTER_SCENE.instantiate()
	decal.setup(color.darkened(0.06), 1.15 + minf(amount * 0.06, 0.9), true)
	decal.position = world_position
	blood_decals.add_child(decal)

func notify_enemy_damage(amount: int, world_position: Vector2, target_id: int, crit: bool = false, impact_color: Color = Color("fff4b0"), lethal: bool = false, elite_kill: bool = false) -> void:
	# Robo de vida: los árboles son botín, no una fuente gratis de curación.
	if amount > 0 and player:
		var target := instance_from_id(target_id) as Enemy
		if target and target.behavior != &"tree":
			player.try_life_steal()
	if get_tree().get_nodes_in_group("impact_effects").size() < maximum_impact_effects:
		var impact := IMPACT_FLASH_SCENE.instantiate() as Node2D
		impact.add_to_group("impact_effects")
		impact.position = world_position
		combat_effects.add_child(impact)
		impact.call("setup", impact_color.lightened(0.35), 1.25 if crit or lethal else 0.75)
	var shake_strength := 0.65 + minf(float(amount) * 0.08, 0.75)
	if crit:
		shake_strength += 0.9
	if lethal:
		shake_strength += 1.2
	if elite_kill:
		shake_strength += 1.8
	camera_shake.shake(shake_strength * 0.65, 0.08 if not lethal else 0.12)
	if crit or lethal:
		_request_hit_stop(0.09 if elite_kill else (0.025 if crit and not lethal else 0.045))
	for node in get_tree().get_nodes_in_group("damage_numbers"):
		var existing := node as DamageNumber
		if existing and not existing.received_by_player and existing.target_instance_id == target_id:
			existing.add_damage(amount, world_position, crit)
			return
	if get_tree().get_nodes_in_group("damage_numbers").size() >= maximum_damage_numbers:
		return
	var number := DAMAGE_NUMBER_SCENE.instantiate() as DamageNumber
	add_child(number)
	number.setup(amount, world_position, false, target_id, crit)


func _biome_name() -> String:
	return String(_arena_theme.get("name", ""))

## Cambia de bioma cada cinco oleadas: recolorea el piso y regenera los
## escombros con otra semilla, así también cambia la forma del terreno.
func _refresh_arena_theme() -> bool:
	var index := ((wave_number - 1) / 5) % ARENA_THEMES.size()
	if index == _arena_theme_index:
		return false
	_arena_theme_index = index
	_arena_theme = ARENA_THEMES[index]
	_build_arena_decor()
	queue_redraw()
	return true

## Genera una sola vez las manchas de terreno y los escombros del piso. Usa
## semilla fija por bioma para que la arena se vea igual en cada partida.
func _build_arena_decor() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77123 + _arena_theme_index * 977
	var patch_base: Color = _arena_theme.get("patch", Color(0.11, 0.13, 0.16))
	var prop_base: Color = _arena_theme.get("prop", Color(0.16, 0.19, 0.22))
	_arena_patches.clear()
	_arena_props.clear()
	_arena_landmarks.clear()
	_arena_border_strokes.clear()
	for index in int(arena_size.x * arena_size.y / 52000.0):
		_arena_patches.append({
			"pos": Vector2(rng.randf_range(0.0, arena_size.x), rng.randf_range(0.0, arena_size.y)),
			"radius": rng.randf_range(46.0, 138.0),
			"scale": Vector2(rng.randf_range(1.0, 2.6), rng.randf_range(0.3, 0.9)),
			"rotation": rng.randf_range(0.0, TAU),
			"color": Color(patch_base.r, patch_base.g, patch_base.b, rng.randf_range(0.09, 0.17)),
		})
	for index in int(arena_size.x * arena_size.y / 7200.0):
		_arena_props.append({
			"pos": Vector2(rng.randf_range(24.0, arena_size.x - 24.0), rng.randf_range(TOP_FACADE_DEPTH + 28.0, arena_size.y - 24.0)),
			"size": rng.randf_range(2.6, 6.4),
			"kind": rng.randi_range(0, 4),
			"rotation": rng.randf_range(0.0, TAU),
			"color": Color(prop_base.r, prop_base.g, prop_base.b, rng.randf_range(0.5, 0.82)),
		})
	# Hitos de gran tamaño: un árbol muerto, un barril volcado o un cristal
	# ayudan a orientarse dentro de la arena y diferencian cada bioma.
	var placed: Array[Vector2] = []
	var attempts := 0
	while placed.size() < 9 and attempts < 240:
		attempts += 1
		var candidate := Vector2(rng.randf_range(170.0, arena_size.x - 170.0), rng.randf_range(170.0, arena_size.y - 170.0))
		if candidate.distance_to(arena_size * 0.5) < 150.0:
			continue
		var too_close := false
		for point in placed:
			if candidate.distance_to(point) < 165.0:
				too_close = true
				break
		if too_close:
			continue
		placed.append(candidate)
		_arena_landmarks.append({
			"pos": candidate,
			"kind": rng.randi_range(0, 2),
			"scale": rng.randf_range(0.95, 1.6),
			"rotation": rng.randf_range(-0.18, 0.18),
		})
	# Trazos irregulares alrededor del rectángulo: comunican el límite físico sin
	# convertir la arena en un círculo ni usar una textura gigante.
	for pass_index in 3:
		var inset := 8.0 + float(pass_index) * 5.0
		var width := 3.5 - float(pass_index) * 0.7
		var alpha := 0.78 - float(pass_index) * 0.2
		for side in 4:
			var points := PackedVector2Array()
			var length := arena_size.x if side < 2 else arena_size.y
			var steps := ceili(length / 52.0)
			for step in steps + 1:
				var along := minf(float(step) * length / float(steps), length)
				var jitter := rng.randf_range(-5.0, 5.0)
				match side:
					0: points.append(Vector2(along, inset + jitter))
					1: points.append(Vector2(along, arena_size.y - inset + jitter))
					2: points.append(Vector2(inset + jitter, along))
					_: points.append(Vector2(arena_size.x - inset + jitter, along))
			_arena_border_strokes.append({"points": points, "width": width, "alpha": alpha})
	# Terreno exterior: lo que se ve más allá del muro. Rocas sueltas y una
	# silueta irregular para que el límite se lea como el borde de un mundo.
	var outer := outer_band + 40.0
	_outer_props.clear()
	for index in int((arena_size.x + arena_size.y) * 2.0 * outer / 14000.0):
		var pos := Vector2.ZERO
		match rng.randi_range(0, 3):
			0:
				pos = Vector2(rng.randf_range(-outer, arena_size.x + outer), rng.randf_range(-outer, -12.0))
			1:
				pos = Vector2(rng.randf_range(-outer, arena_size.x + outer), rng.randf_range(arena_size.y + 12.0, arena_size.y + outer))
			2:
				pos = Vector2(rng.randf_range(-outer, -12.0), rng.randf_range(-outer, arena_size.y + outer))
			_:
				pos = Vector2(rng.randf_range(arena_size.x + 12.0, arena_size.x + outer), rng.randf_range(-outer, arena_size.y + outer))
		_outer_props.append({
			"pos": pos,
			"size": rng.randf_range(4.0, 11.0),
			"color": Color(prop_base.r, prop_base.g, prop_base.b, rng.randf_range(0.22, 0.45)),
		})
	_arena_wall.clear()
	var steps_x := maxi(12, int(arena_size.x / 26.0))
	var steps_y := maxi(12, int(arena_size.y / 26.0))
	for index in steps_x:
		_arena_wall.append(Vector2(float(index) * arena_size.x / float(steps_x), rng.randf_range(-8.0, 2.0)))
	for index in steps_y:
		_arena_wall.append(Vector2(arena_size.x + rng.randf_range(-2.0, 8.0), float(index) * arena_size.y / float(steps_y)))
	for index in steps_x:
		_arena_wall.append(Vector2(arena_size.x - float(index) * arena_size.x / float(steps_x), arena_size.y + rng.randf_range(-2.0, 8.0)))
	for index in steps_y:
		_arena_wall.append(Vector2(rng.randf_range(-8.0, 2.0), arena_size.y - float(index) * arena_size.y / float(steps_y)))
	if not _arena_wall.is_empty():
		_arena_wall.append(_arena_wall[0])
	_update_ambient_particles()

func _draw() -> void:
	var floor_color: Color = _arena_theme.get("floor", Color("2b343d"))
	var grid_color: Color = _arena_theme.get("grid", Color(0.36, 0.42, 0.48))
	var border_color: Color = _arena_theme.get("border", floor_color.darkened(0.45))
	var prop_style: StringName = _arena_theme.get("prop_style", &"hunt")
	# Terreno exterior: mismo bioma, más oscuro, para que el mundo continúe más
	# allá del muro en lugar de terminar en un rectángulo.
	draw_rect(
		Rect2(Vector2(-outer_band, -outer_band), arena_size + Vector2(outer_band, outer_band) * 2.0),
		floor_color.darkened(0.58)
	)
	for rock in _outer_props:
		draw_circle(rock["pos"], float(rock["size"]), rock["color"])
	# Banda exterior: separa la arena del vacío y da un borde legible al mapa.
	draw_rect(Rect2(Vector2(-26.0, -26.0), arena_size + Vector2(52.0, 52.0)), Color(0.02, 0.03, 0.04, 0.9))
	draw_rect(Rect2(Vector2(-7.0, -7.0), arena_size + Vector2(14.0, 14.0)), Color(border_color, 0.55))
	draw_rect(Rect2(Vector2.ZERO, arena_size), floor_color)
	for patch in _arena_patches:
		draw_set_transform(patch["pos"], float(patch["rotation"]), patch["scale"])
		draw_circle(Vector2.ZERO, float(patch["radius"]), patch["color"])
		draw_set_transform(Vector2.ZERO)
	var grid_alpha := float(_arena_theme.get("grid_alpha", 0.08))
	for x in range(0, int(arena_size.x), 64):
		var major := x % 256 == 0
		draw_line(Vector2(x, 0), Vector2(x, arena_size.y), Color(grid_color.r, grid_color.g, grid_color.b, grid_alpha * (2.1 if major else 1.0)), 1.4 if major else 1.0)
	for y in range(0, int(arena_size.y), 64):
		var major := y % 256 == 0
		draw_line(Vector2(0, y), Vector2(arena_size.x, y), Color(grid_color.r, grid_color.g, grid_color.b, grid_alpha * (2.1 if major else 1.0)), 1.4 if major else 1.0)
	_draw_top_facade(floor_color, border_color, prop_style)
	for prop in _arena_props:
		_draw_arena_prop(prop_style, prop["pos"], float(prop["size"]), prop["color"], int(prop["kind"]), float(prop["rotation"]))
	var prop_color: Color = _arena_theme.get("prop", Color(0.16, 0.19, 0.22))
	for landmark in _arena_landmarks:
		_draw_arena_landmark(prop_style, landmark["pos"], float(landmark["scale"]), int(landmark["kind"]), float(landmark["rotation"]), prop_color)
	# Anillo interior degradado: hunde visualmente los bordes sin apagar el centro.
	for ring in 16:
		var inset := float(ring) * 10.0
		var alpha := 0.042 * (1.0 - float(ring) / 16.0)
		draw_rect(Rect2(inset, inset, arena_size.x - inset * 2.0, arena_size.y - inset * 2.0), Color(0.01, 0.02, 0.028, alpha), false, 10.0)
	if not _arena_wall.is_empty():
		draw_polyline(_arena_wall, Color(0.015, 0.02, 0.025, 0.98), 16.0, true)
	for stroke in _arena_border_strokes:
		draw_polyline(stroke["points"], Color(border_color.r, border_color.g, border_color.b, float(stroke["alpha"])), float(stroke["width"]), true)
	draw_rect(Rect2(Vector2.ZERO, arena_size), Color(border_color, 0.75), false, 2.0)
	draw_rect(Rect2(Vector2(6.0, 6.0), arena_size - Vector2(12.0, 12.0)), Color(border_color, 0.18), false, 1.0)
	_draw_corner_brackets(border_color)

## Centros estables de las tres puertas. Se mantienen separados del dibujo para
## poder reutilizarlos después como salidas, elecciones o puntos de aparición.
func top_gate_positions() -> Array[Vector2]:
	var positions: Array[Vector2] = []
	for index in TOP_GATE_COUNT:
		positions.append(Vector2(arena_size.x * float(index + 1) / float(TOP_GATE_COUNT + 1), TOP_FACADE_DEPTH - 8.0))
	return positions

## Franja arquitectónica superior construida por capas. No depende de una
## textura gigante: cambia de paleta junto con el bioma y respeta cualquier
## resolución o tamaño futuro de arena.
func _draw_top_facade(floor_color: Color, border_color: Color, style: StringName) -> void:
	var wall := floor_color.darkened(0.42)
	var wall_dark := floor_color.darkened(0.62)
	var metal := border_color.darkened(0.24)
	var trim := border_color.lightened(0.18)
	if style == &"scrap":
		metal = Color("56352e")
		trim = Color("b45a3f")
	elif style == &"bush":
		metal = Color("31483a")
		trim = Color("78936c")
	elif style == &"shard":
		metal = Color("405a72")
		trim = Color("a5c9df")

	# Sombra proyectada y zócalo separan la pared del suelo transitable.
	draw_rect(Rect2(0.0, 7.0, arena_size.x, TOP_FACADE_DEPTH + 12.0), Color(0.0, 0.0, 0.0, 0.24))
	draw_rect(Rect2(0.0, 0.0, arena_size.x, TOP_FACADE_DEPTH), wall)
	for x in range(0, int(arena_size.x), 116):
		draw_rect(Rect2(float(x), 8.0, 108.0, TOP_FACADE_DEPTH - 20.0), Color(wall_dark, 0.44), false, 2.0)
		draw_line(Vector2(float(x + 12), 18.0), Vector2(float(x + 96), 18.0), Color(1.0, 1.0, 1.0, 0.07), 1.0)
	draw_rect(Rect2(0.0, TOP_FACADE_DEPTH - 10.0, arena_size.x, 10.0), wall_dark)
	draw_line(Vector2(0.0, TOP_FACADE_DEPTH), Vector2(arena_size.x, TOP_FACADE_DEPTH), trim, 3.0, true)

	var fallback_font := ThemeDB.fallback_font
	var gate_positions := top_gate_positions()
	for index in gate_positions.size():
		var center := gate_positions[index]
		var outer := Rect2(center.x - TOP_GATE_WIDTH * 0.5, -5.0, TOP_GATE_WIDTH, TOP_FACADE_DEPTH + 4.0)
		var frame := Rect2(outer.position + Vector2(8.0, 7.0), outer.size - Vector2(16.0, 9.0))
		var door := Rect2(frame.position + Vector2(12.0, 15.0), frame.size - Vector2(24.0, 17.0))
		draw_rect(outer.grow(5.0), Color(0.0, 0.0, 0.0, 0.38))
		draw_rect(outer, metal)
		draw_rect(frame, trim.darkened(0.35))
		draw_rect(door, Color("171c20"))
		# Dos hojas y paneles horizontales sugieren que la puerta puede abrirse.
		draw_line(Vector2(door.get_center().x, door.position.y), Vector2(door.get_center().x, door.end.y), Color(trim, 0.5), 2.0)
		for panel in 3:
			var panel_y := door.position.y + 15.0 + float(panel) * 18.0
			draw_line(Vector2(door.position.x + 7.0, panel_y), Vector2(door.end.x - 7.0, panel_y), Color(trim, 0.26), 2.0)
		# Cabecera numerada y luces de estado.
		var header := Rect2(center.x - 31.0, 3.0, 62.0, 22.0)
		draw_rect(header, wall_dark)
		draw_rect(header, trim, false, 1.5)
		draw_string(fallback_font, Vector2(center.x - 9.0, 20.0), str(index + 1), HORIZONTAL_ALIGNMENT_CENTER, 18.0, 16, Color("f4eee0"))
		draw_circle(Vector2(center.x - TOP_GATE_WIDTH * 0.5 + 15.0, 17.0), 4.5, Color("70e596"))
		draw_circle(Vector2(center.x + TOP_GATE_WIDTH * 0.5 - 15.0, 17.0), 4.5, Color("efb34c"))

func _draw_corner_brackets(color: Color) -> void:
	var arm := 54.0
	var thick := 4.0
	var corners := [
		[Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(0.0, 1.0)],
		[Vector2(arena_size.x, 0.0), Vector2(-1.0, 0.0), Vector2(0.0, 1.0)],
		[Vector2(0.0, arena_size.y), Vector2(1.0, 0.0), Vector2(0.0, -1.0)],
		[Vector2(arena_size.x, arena_size.y), Vector2(-1.0, 0.0), Vector2(0.0, -1.0)],
	]
	for corner in corners:
		var origin: Vector2 = corner[0]
		draw_line(origin, origin + corner[1] * arm, Color(color, 0.85), thick, true)
		draw_line(origin, origin + corner[2] * arm, Color(color, 0.85), thick, true)
		draw_line(origin + corner[1] * 8.0, origin + corner[1] * (arm - 6.0), Color(1.0, 1.0, 1.0, 0.14), 1.0, true)

func _draw_arena_prop(style: StringName, pos: Vector2, size: float, color: Color, kind: int, rotation: float) -> void:
	match style:
		&"scrap":
			match kind:
				0:
					draw_set_transform(pos, rotation, Vector2.ONE)
					draw_rect(Rect2(-size * 2.2, -size * 1.1, size * 4.4, size * 2.2), color)
					draw_rect(Rect2(-size * 1.9, -size * 0.8, size * 1.2, size * 0.6), Color(color.r, color.g, color.b, color.a * 0.6))
					draw_circle(Vector2(size * 1.5, 0.0), size * 0.32, color.lightened(0.35))
					draw_set_transform(Vector2.ZERO)
				1:
					draw_circle(pos, size * 1.5, color)
					draw_arc(pos, size * 1.5, 0.0, TAU, 12, color.lightened(0.22), 1.2, true)
					draw_circle(pos, size * 0.55, color.darkened(0.35))
				2:
					draw_line(pos - Vector2(size * 3.0, 0.0), pos + Vector2(size * 3.0, size * 0.7), color, maxf(1.2, size * 0.45), true)
					draw_circle(pos + Vector2(size * 3.0, size * 0.7), size * 0.8, color.darkened(0.2))
				3:
					for dot in 3:
						draw_circle(pos + Vector2(float(dot - 1) * size * 1.7, sin(float(dot)) * size * 0.4), size * 0.45, color)
				_:
					draw_circle(pos, size * 2.0, Color(color.r, color.g, color.b, color.a * 0.4))
					draw_line(pos - Vector2(size * 2.4, size * 0.4), pos + Vector2(size * 2.0, size * 0.6), Color(color.r, color.g, color.b, color.a * 0.55), 1.0, true)
		&"bush":
			match kind:
				0:
					for index in 5:
						var tip := pos + Vector2.from_angle(-PI * 0.5 + float(index - 2) * 0.32) * size * 2.4
						draw_line(pos, tip, color, 1.3, true)
						draw_circle(tip, size * 0.55, color.lightened(0.12))
				1:
					for offset in [Vector2(-size, 0.0), Vector2(size * 0.9, size * 0.5), Vector2(0.0, -size * 0.7)]:
						draw_circle(pos + offset, size * 0.9, color)
					draw_circle(pos, size * 0.5, color.lightened(0.2))
				2:
					draw_line(pos - Vector2(size * 2.0, size), pos + Vector2(size * 2.2, -size * 0.6), color, 1.5, true)
					draw_line(pos, pos + Vector2(size * 1.4, size * 1.6), color, 1.2, true)
				3:
					draw_circle(pos, size * 1.1, color)
					draw_circle(pos + Vector2(-size * 0.3, -size * 0.3), size * 0.45, color.lightened(0.3))
				_:
					draw_circle(pos, size * 1.8, Color(color.r, color.g, color.b, color.a * 0.5))
		&"shard":
			match kind:
				0:
					var points := PackedVector2Array([
						pos + Vector2(-size * 1.3, size * 1.5), pos + Vector2(-size * 0.5, -size * 2.0),
						pos + Vector2(size * 0.9, -size * 0.6), pos + Vector2(size * 1.4, size * 1.5),
					])
					draw_colored_polygon(points, color)
					draw_line(points[1], points[2], Color(1.0, 1.0, 1.0, color.a * 0.5), 1.0, true)
				1:
					draw_circle(pos, size * 2.0, Color(color.r, color.g, color.b, color.a * 0.35))
					draw_circle(pos, size * 1.0, Color(1.0, 1.0, 1.0, color.a * 0.18))
				2:
					draw_polyline(PackedVector2Array([
						pos - Vector2(size * 2.4, size * 0.4), pos + Vector2(-size * 0.4, 0.0),
						pos + Vector2(size * 0.6, size * 0.8), pos + Vector2(size * 2.2, size * 0.2),
					]), color, 1.2, true)
				3:
					for offset in [Vector2(-size, 0.0), Vector2(size * 0.8, size * 0.5), Vector2(0.0, -size * 0.8)]:
						draw_circle(pos + offset, size * 0.55, color)
				_:
					draw_line(pos - Vector2(size * 2.0, 0.0), pos + Vector2(size * 2.0, size * 0.3), color, 1.0, true)
		_:
			match kind:
				0:
					for index in 4:
						var dx := (float(index) - 1.5) * size * 0.8
						draw_line(pos, pos + Vector2(dx, -size * (2.2 + absf(dx) * 0.35)), color, 1.3, true)
				1:
					draw_circle(pos + Vector2(1.0, 1.4), size * 1.1, Color(0.0, 0.0, 0.0, 0.18))
					draw_circle(pos, size * 1.0, color)
					draw_circle(pos - Vector2(size * 0.25, size * 0.25), size * 0.3, color.lightened(0.2))
				2:
					draw_line(pos - Vector2(size * 2.0, 0.0), pos + Vector2(size * 2.0, size * 0.4), color.lightened(0.1), 1.8, true)
					draw_circle(pos - Vector2(size * 2.0, 0.0), size * 0.5, color.lightened(0.1))
					draw_circle(pos + Vector2(size * 2.0, size * 0.4), size * 0.5, color.lightened(0.1))
				3:
					for angle in [0.5, 1.7, 2.8, 4.0, 5.4]:
						draw_line(pos, pos + Vector2.from_angle(angle) * size * 2.0, color, 1.1, true)
				_:
					for offset in [Vector2(-size, 0.0), Vector2(size * 0.8, size * 0.5), Vector2(0.0, -size * 0.8)]:
						draw_circle(pos + offset, size * 0.45, color)

## Hitos grandes del bioma. Se dibujan bajo las entidades y con contraste
## contenido: orientan sin competir con enemigos ni materiales.
func _draw_arena_landmark(style: StringName, pos: Vector2, factor: float, kind: int, rotation: float, base: Color) -> void:
	var wood := Color(base.r, base.g, base.b, 0.8)
	var metal := Color(base.r * 1.25, base.g * 1.2, base.b * 1.1, 0.78)
	var bone := Color(0.9, 0.87, 0.76, 0.55)
	var green := Color(0.45, 0.62, 0.42, 0.55)
	var ice := Color(0.72, 0.88, 1.0, 0.4)
	draw_set_transform(pos, rotation, Vector2.ONE * factor)
	match style:
		&"hunt":
			match kind:
				0:
					draw_rect(Rect2(-5.0, -34.0, 10.0, 70.0), wood)
					draw_line(Vector2(-5.0, -34.0), Vector2(5.0, -34.0), bone, 3.0, true)
					draw_circle(Vector2(0.0, -42.0), 12.0, bone)
					draw_circle(Vector2(-4.0, -44.0), 2.2, Color(0.1, 0.08, 0.07, 0.8))
					draw_circle(Vector2(4.0, -44.0), 2.2, Color(0.1, 0.08, 0.07, 0.8))
					draw_circle(Vector2(-18.0, 38.0), 6.0, wood)
					draw_circle(Vector2(18.0, 40.0), 5.0, wood)
				1:
					draw_arc(Vector2(0.0, 4.0), 26.0, PI, TAU, 22, metal, 3.0, true)
					for offset in [-18.0, 0.0, 18.0]:
						draw_line(Vector2(offset, 4.0), Vector2(offset, 36.0), metal, 2.4, true)
					draw_line(Vector2(-30.0, 38.0), Vector2(30.0, 38.0), metal, 3.0, true)
					draw_line(Vector2(8.0, 30.0), Vector2(24.0, 26.0), bone, 3.0, true)
					draw_circle(Vector2(8.0, 30.0), 3.0, bone)
					draw_circle(Vector2(24.0, 26.0), 3.0, bone)
				_:
					# Empalizada de caza: se lee como construcción humana y no como un
					# árbol destructible, que sí otorga botín al romperse.
					for offset in [-26.0, -9.0, 9.0, 26.0]:
						var post_height := 34.0 + absf(offset) * 0.35
						draw_rect(Rect2(offset - 2.5, -post_height, 5.0, post_height + 30.0), wood)
						draw_colored_polygon(PackedVector2Array([
							Vector2(offset - 2.5, -post_height), Vector2(offset + 2.5, -post_height), Vector2(offset, -post_height - 8.0),
						]), bone)
					draw_line(Vector2(-30.0, -14.0), Vector2(30.0, -8.0), bone, 1.6, true)
					draw_line(Vector2(-30.0, 4.0), Vector2(30.0, 10.0), bone, 1.4, true)
					draw_colored_polygon(PackedVector2Array([
						Vector2(24.0, -30.0), Vector2(40.0, -24.0), Vector2(26.0, -16.0),
					]), Color(0.66, 0.27, 0.22, 0.7))
		&"scrap":
			match kind:
				0:
					draw_rect(Rect2(-30.0, -16.0, 30.0, 36.0), metal)
					_draw_ellipse(Vector2(-15.0, -16.0), Vector2(15.0, 5.0), metal.lightened(0.15))
					draw_line(Vector2(-30.0, -6.0), Vector2(0.0, -6.0), Color(0.0, 0.0, 0.0, 0.25), 2.0)
					draw_rect(Rect2(10.0, -6.0, 24.0, 26.0), metal.darkened(0.12))
					_draw_ellipse(Vector2(22.0, -6.0), Vector2(12.0, 4.0), metal.lightened(0.1))
					draw_circle(Vector2(-22.0, 4.0), 2.0, bone)
					draw_circle(Vector2(-8.0, 12.0), 2.0, bone)
				1:
					var hull := Rect2(-32.0, -14.0, 64.0, 30.0)
					draw_set_transform(pos, rotation + 0.14, Vector2.ONE * factor)
					draw_rect(hull, metal)
					for dot in 4:
						draw_circle(Vector2(-24.0 + float(dot) * 16.0, -6.0), 2.0, bone)
					draw_line(Vector2(-30.0, 6.0), Vector2(28.0, 8.0), Color(0.0, 0.0, 0.0, 0.25), 2.0)
				2:
					draw_line(Vector2(-34.0, 10.0), Vector2(34.0, 6.0), metal, 9.0, true)
					draw_rect(Rect2(-30.0, -1.0, 8.0, 22.0), metal.darkened(0.2))
					draw_rect(Rect2(22.0, -3.0, 8.0, 22.0), metal.darkened(0.2))
					draw_circle(Vector2(0.0, 8.0), 11.0, metal.darkened(0.35))
					draw_circle(Vector2(0.0, 8.0), 8.0, Color(base.r, base.g, base.b, 0.55))
					for angle in range(45, 360, 90):
						draw_line(Vector2(0.0, 8.0), Vector2(0.0, 8.0) + Vector2.from_angle(deg_to_rad(float(angle))) * 7.0, bone, 1.6, true)
		&"bush":
			match kind:
				0:
					draw_rect(Rect2(-38.0, -9.0, 76.0, 20.0), wood)
					draw_circle(Vector2(-38.0, 1.0), 10.0, wood.darkened(0.2))
					draw_arc(Vector2(-38.0, 1.0), 6.0, 0.0, TAU, 14, Color(0.1, 0.08, 0.05, 0.5), 1.2)
					for dot in 4:
						draw_circle(Vector2(-20.0 + float(dot) * 14.0, -8.0), 3.0, green)
				1:
					for spot in [Vector2(-16.0, 2.0), Vector2(4.0, -4.0), Vector2(20.0, 6.0)]:
						draw_rect(Rect2(spot.x - 2.5, spot.y, 5.0, 12.0), bone.darkened(0.15))
						draw_circle(spot + Vector2(0.0, -2.0), 9.0, green.lightened(0.12))
						draw_circle(spot + Vector2(0.0, -2.0), 5.0, green.darkened(0.25))
				_:
					for index in 6:
						var direction := Vector2.from_angle(-PI * 0.5 + (float(index) - 2.5) * 0.38)
						draw_line(Vector2.ZERO, direction * 30.0, green, 2.2, true)
						draw_circle(direction * 30.0, 4.0, green.lightened(0.15))
					draw_circle(Vector2.ZERO, 5.0, green.darkened(0.2))
		&"shard":
			match kind:
				0:
					for shard in [{"pos": Vector2(-14.0, 6.0), "scale": 1.0}, {"pos": Vector2(8.0, -2.0), "scale": 1.4}, {"pos": Vector2(24.0, 10.0), "scale": 0.8}]:
						var origin: Vector2 = shard["pos"]
						var scale: float = shard["scale"]
						var crystal := PackedVector2Array([
							origin + Vector2(-9.0, 24.0) * scale, origin + Vector2(-4.0, -18.0) * scale,
							origin + Vector2(7.0, -26.0) * scale, origin + Vector2(10.0, 22.0) * scale,
						])
						draw_colored_polygon(crystal, ice)
						draw_line(crystal[1], crystal[2], Color(1.0, 1.0, 1.0, 0.35), 1.4, true)
					draw_circle(Vector2(-14.0, 24.0), 8.0, Color(0.85, 0.94, 1.0, 0.18))
				1:
					var rock := PackedVector2Array([Vector2(-26.0, 18.0), Vector2(-18.0, -12.0), Vector2(6.0, -22.0), Vector2(26.0, -4.0), Vector2(22.0, 20.0)])
					draw_colored_polygon(rock, metal.darkened(0.15))
					draw_colored_polygon(PackedVector2Array([Vector2(-18.0, -12.0), Vector2(6.0, -22.0), Vector2(16.0, -8.0), Vector2(-8.0, 0.0)]), Color(0.9, 0.96, 1.0, 0.3))
				2:
					draw_polyline(PackedVector2Array([Vector2(-34.0, 8.0), Vector2(-16.0, 2.0), Vector2(-4.0, 10.0), Vector2(10.0, 2.0), Vector2(24.0, 12.0), Vector2(34.0, 6.0)]), ice, 2.0, true)
					draw_polyline(PackedVector2Array([Vector2(-12.0, 10.0), Vector2(-2.0, 24.0)]), ice, 1.6, true)
					draw_polyline(PackedVector2Array([Vector2(12.0, 10.0), Vector2(20.0, 26.0)]), ice, 1.6, true)
	draw_set_transform(Vector2.ZERO)

func _draw_ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for index in 20:
		var angle := TAU * float(index) / 20.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)

func _update_ambient_particles() -> void:
	if not is_instance_valid(_ambient):
		_ambient = CPUParticles2D.new()
		_ambient.name = "Ambient"
		_ambient.amount = 48
		_ambient.lifetime = 9.0
		_ambient.preprocess = 6.0
		_ambient.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		_ambient.direction = Vector2(0.15, -1.0)
		_ambient.spread = 42.0
		_ambient.gravity = Vector2(5.0, -7.0)
		_ambient.initial_velocity_min = 4.0
		_ambient.initial_velocity_max = 16.0
		_ambient.scale_amount_min = 0.7
		_ambient.scale_amount_max = 1.9
		_ambient.texture = _make_ambient_texture()
		_ambient.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(_ambient)
		move_child(_ambient, 0)
	_ambient.position = arena_size * 0.5
	_ambient.emission_rect_extents = arena_size * 0.5 - Vector2(40.0, 40.0)
	_ambient.color = _arena_theme.get("ambient", Color(0.9, 0.85, 0.7, 0.16))

func _make_ambient_texture() -> Texture2D:
	var image := Image.create(10, 10, false, Image.FORMAT_RGBA8)
	for y in 10:
		for x in 10:
			var distance := Vector2(float(x) - 4.5, float(y) - 4.5).length() / 4.5
			var alpha := clampf(1.0 - distance, 0.0, 1.0)
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha * alpha))
	return ImageTexture.create_from_image(image)
