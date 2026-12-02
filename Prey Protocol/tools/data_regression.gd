extends SceneTree

## Regresión de la capa de datos: armas, starters y personajes son recursos.
## Valida que agregar contenido no dependa de un match y que el arma inicial
## conserve sus stats y su identidad de fusión.

const SHOP_PATHS: Array[String] = [
	"res://resources/weapons/sidearm.tres",
	"res://resources/weapons/smg.tres",
	"res://resources/weapons/shotgun.tres",
	"res://resources/weapons/cannon.tres",
	"res://resources/weapons/marksman.tres",
	"res://resources/weapons/machinegun.tres",
	"res://resources/weapons/heavy_launcher.tres",
]
const STARTER_PATHS: Array[String] = [
	"res://resources/weapons/starter_sidearm.tres",
	"res://resources/weapons/starter_smg.tres",
	"res://resources/weapons/starter_marksman.tres",
]
const CHARACTER_PATHS: Array[String] = [
	"res://resources/characters/vanguard.tres",
	"res://resources/characters/scout.tres",
	"res://resources/characters/marksman.tres",
]

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var failures: Array[String] = []
	var shop_ids: Dictionary = {}
	var shop: Array[WeaponData] = []
	for path in SHOP_PATHS:
		var weapon := load(path) as WeaponData
		if weapon == null:
			failures.append("no carga " + path)
			continue
		if shop_ids.has(weapon.id):
			failures.append("id de arma duplicado: " + String(weapon.id))
		shop_ids[weapon.id] = true
		shop.append(weapon)
		if weapon.glyph_style == &"":
			failures.append("glifo vacío: " + String(weapon.id))

	var starters: Dictionary = {}
	for path in STARTER_PATHS:
		var weapon := load(path) as WeaponData
		if weapon == null:
			failures.append("no carga " + path)
			continue
		starters[weapon.id] = weapon
		_expect(shop_ids.has(weapon.id), "starter sin arma de tienda: " + String(weapon.id), failures)

	_expect_weapon(starters.get(&"sidearm"), "PISTOLA DE SERVICIO", 1.0, 0.42, 250.0, &"sidearm", &"bullet", 720.0, 5.0, failures)
	_expect_weapon(starters.get(&"smg"), "PISTOLA LIGERA", 1.0, 0.26, 220.0, &"repeater", &"rapid", 920.0, 3.0, failures)
	_expect_weapon(starters.get(&"marksman"), "RIFLE DE PRECISIÓN", 2.0, 0.55, 300.0, &"marksman", &"heavy", 760.0, 6.0, failures)

	var shop_marksman := _find_weapon(shop, &"marksman")
	if shop_marksman:
		# Antes caía en la rama por defecto y disparaba como una pistola.
		_expect(shop_marksman.style == &"marksman", "tienda: estilo del rifle", failures)
		_expect(shop_marksman.projectile_style == &"heavy", "tienda: proyectil del rifle", failures)
		_expect(is_equal_approx(shop_marksman.projectile_speed, 760.0), "tienda: velocidad del rifle", failures)
		_expect(is_equal_approx(shop_marksman.projectile_radius, 6.0), "tienda: radio del rifle", failures)

	var characters: Array[CharacterData] = []
	for path in CHARACTER_PATHS:
		var character := load(path) as CharacterData
		if character == null:
			failures.append("no carga " + path)
			continue
		characters.append(character)
		_expect(character.texture != null, "personaje sin textura: " + String(character.id), failures)
		_expect(character.weapon != null, "personaje sin arma: " + String(character.id), failures)
		if character.weapon:
			_expect(shop_ids.has(character.weapon.id), "arma inicial fuera del catálogo: " + String(character.id), failures)

	_expect(characters.size() == 3, "tres personajes", failures)
	var vanguard := _find_character(characters, &"vanguard")
	var scout := _find_character(characters, &"scout")
	if vanguard:
		_expect(vanguard.health_bonus == 4 and is_equal_approx(vanguard.speed_mult, 0.9), "stats de Vanguardia", failures)
		_expect(vanguard.description.contains("\n"), "descripción multilínea de Vanguardia", failures)
	if scout:
		_expect(is_equal_approx(scout.speed_mult, 1.25) and is_equal_approx(scout.pickup_mult, 1.4), "stats de Explorador", failures)

	# El arma inicial del Explorador debe fusionarse con la SMG de tienda.
	var player := (load("res://scenes/player.tscn") as PackedScene).instantiate() as Player
	root.add_child(player)
	for gun in player.get_node("Weapons").get_children():
		gun.set_physics_process(false)
	if scout:
		player.apply_character(scout)
		var starter := player.primary_weapon()
		_expect(starter != null and starter.weapon_id == &"smg", "id de fusión del starter", failures)
		_expect(starter != null and player.find_mergeable(&"smg", 1) == starter, "starter fusionable con la SMG", failures)

	_expect(WeaponData.normalize_id(&"repeater") == &"smg", "alias de save viejo", failures)

	if failures.is_empty():
		print("DATA_REGRESSION OK: armas, starters, personajes, rifle de tienda y fusión del Explorador")
		quit(0)
	else:
		printerr("DATA_REGRESSION FALLÓ: " + ", ".join(failures))
		quit(1)

func _expect_weapon(weapon, title: String, damage: float, interval: float, attack_range: float, style: StringName, projectile: StringName, speed: float, radius: float, failures: Array[String]) -> void:
	if weapon == null:
		failures.append("falta starter " + title)
		return
	_expect(weapon.title == title, "título " + title, failures)
	_expect(is_equal_approx(weapon.damage, damage), "daño " + title, failures)
	_expect(is_equal_approx(weapon.interval, interval), "cadencia " + title, failures)
	_expect(is_equal_approx(weapon.attack_range, attack_range), "alcance " + title, failures)
	_expect(weapon.style == style, "estilo " + title, failures)
	_expect(weapon.projectile_style == projectile, "proyectil " + title, failures)
	_expect(is_equal_approx(weapon.projectile_speed, speed), "velocidad " + title, failures)
	_expect(is_equal_approx(weapon.projectile_radius, radius), "radio " + title, failures)

func _find_weapon(catalog: Array[WeaponData], weapon_id: StringName) -> WeaponData:
	for weapon in catalog:
		if weapon.id == weapon_id:
			return weapon
	return null

func _find_character(catalog: Array[CharacterData], character_id: StringName) -> CharacterData:
	for character in catalog:
		if character.id == character_id:
			return character
	return null

func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(label)
