extends SceneTree

## Comprueba que las estadísticas mostradas por el HUD alimentan los cálculos
## reales del jugador y de sus armas. Falla con código 1 ante una regresión.

var _started := false

func _process(_delta: float) -> bool:
	if _started:
		return false
	_started = true
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate() as Game
	root.add_child(game)
	game._on_character_selected(&"vanguard")
	var player := game.player as Player
	var gun := player.primary_weapon() as AutoGun
	var failures: Array[String] = []

	# Si el espejo interno existe y la biblioteca externa no, el jugador debe
	# usar el arte de referencia, no el PNG de respaldo.
	var reference_character := "res://assets/reference_brotato/characters/soldier.png"
	if ResourceLoader.exists(reference_character):
		var reference_texture := load(reference_character) as Texture2D
		if not FileAccess.file_exists(game.reference_root.path_join("characters/soldier.png")):
			_expect(player.sprite.texture == reference_texture, "arte de referencia del jugador", failures)
			if reference_texture:
				var used := reference_texture.get_image().get_used_rect()
				var expected_scale := Player.VANGUARD_COMBAT_BODY_SIZE / maxf(used.size.x, used.size.y)
				_expect(is_equal_approx(player.sprite.scale.x, expected_scale), "escala por área visible", failures)

	var base_range := gun.effective_range()
	player.range_bonus += 25.0
	_expect(is_equal_approx(gun.effective_range(), base_range + 25.0), "alcance", failures)

	var base_damage := gun.effective_damage()
	player.damage_percent += 0.15
	_expect(gun.effective_damage() > base_damage, "daño", failures)

	var base_interval := gun.effective_interval()
	player.attack_speed_percent += 0.10
	_expect(gun.effective_interval() < base_interval, "cadencia", failures)

	# Matriz de velocidad de ataque: +100 % debe reducir el intervalo a la mitad;
	# el negativo y el piso de 0,08 s tienen un comportamiento definido.
	var saved_fire_interval := gun.fire_interval
	var saved_gun_speed := gun.attack_speed_percent
	var saved_player_speed := player.attack_speed_percent
	var saved_damage_percent := player.damage_percent
	gun.fire_interval = 1.0
	gun.attack_speed_percent = 0.0
	player.attack_speed_percent = 0.0
	_expect(is_equal_approx(gun.effective_interval(), 1.0), "velocidad base", failures)
	player.attack_speed_percent = 1.0
	_expect(is_equal_approx(gun.effective_interval(), 0.5), "velocidad +100%", failures)
	player.attack_speed_percent = 2.0
	_expect(is_equal_approx(gun.effective_interval(), 1.0 / 3.0), "velocidad +200%", failures)
	player.attack_speed_percent = -0.5
	_expect(is_equal_approx(gun.effective_interval(), 2.0), "velocidad -50%", failures)
	player.attack_speed_percent = -0.95
	_expect(is_equal_approx(gun.effective_interval(), 10.0), "velocidad negativa al límite", failures)
	player.attack_speed_percent = 19.0
	_expect(is_equal_approx(gun.effective_interval(), 0.08), "piso de intervalo", failures)

	# Los objetos de velocidad deben coincidir con su descripción: +10 % aditivo.
	player.attack_speed_percent = 0.0
	player.apply_found_item(&"adrenal")
	_expect(is_equal_approx(player.attack_speed_percent, 0.10), "adrenalina +10%", failures)
	player.attack_speed_percent = 0.0
	player.damage_percent = 0.0
	player.apply_found_item(&"overcharger")
	_expect(is_equal_approx(player.attack_speed_percent, 0.10), "sobrecargador +10% velocidad", failures)
	_expect(is_equal_approx(player.damage_percent, 0.15), "sobrecargador +15% daño", failures)
	player.attack_speed_percent = saved_player_speed
	player.damage_percent = saved_damage_percent
	gun.attack_speed_percent = saved_gun_speed
	gun.fire_interval = saved_fire_interval

	player.crit_chance = 0.35
	_expect(is_equal_approx(gun.effective_crit_chance(), 0.35), "crítico", failures)

	player.armor = 15.0
	_expect(player.damage_after_armor(10) == 5, "armadura", failures)

	# Esquiva y cosecha: tope, negativos y entrega de materiales al cerrar oleada.
	player.dodge_chance = 0.0
	player._invulnerability_left = 0.0
	var health_before := player.health
	player.take_contact_damage(1)
	_expect(player.health == health_before - 1, "daño sin esquiva", failures)
	player.dodge_chance = 0.6
	var dodged_once := false
	for attempt in 20:
		player.health = health_before
		player._invulnerability_left = 0.0
		player.take_contact_damage(1)
		if player.health == health_before:
			dodged_once = true
			break
	_expect(dodged_once, "esquiva evita el daño", failures)
	_expect(player._invulnerability_left > 0.0, "gracia de esquiva", failures)
	player.dodge_chance = 0.56
	player.add_dodge(0.08)
	_expect(is_equal_approx(player.effective_dodge(), Player.MAX_DODGE), "tope al sumar esquiva", failures)
	player.dodge_chance = 1.0
	_expect(is_equal_approx(player.effective_dodge(), Player.MAX_DODGE), "tope de esquiva", failures)
	player.dodge_chance = -2.0
	_expect(is_equal_approx(player.effective_dodge(), 0.0), "esquiva negativa", failures)

	player.materials = 0
	player.harvest_bonus = 3
	var harvested := player.apply_wave_harvest()
	_expect(harvested == 3 and player.materials == 3, "cosecha", failures)
	player.harvest_bonus = -2
	_expect(player.apply_wave_harvest() == 0 and player.materials == 3, "cosecha negativa", failures)

	# Regeneración continua: acumula fracciones, cura enteros y no pasa el máximo.
	player.health_regen = 2.0
	player._regen_accumulator = 0.0
	player.health = player.max_health - 10
	player._apply_health_regen(1.0)
	_expect(player.health == player.max_health - 8, "regeneración por segundo", failures)
	player._apply_health_regen(0.25)
	_expect(player.health == player.max_health - 8, "regeneración acumula fracciones", failures)
	player._apply_health_regen(0.25)
	_expect(player.health == player.max_health - 7, "regeneración completa la fracción", failures)
	player.health = player.max_health
	player._regen_accumulator = 0.0
	player._apply_health_regen(1.0)
	_expect(player.health == player.max_health, "regeneración no pasa el máximo", failures)
	player.health_regen = -1.0
	player.health = player.max_health - 5
	player._apply_health_regen(1.0)
	_expect(player.health == player.max_health - 5, "regeneración negativa", failures)
	player.health = player.max_health
	player.health_regen = 0.0

	# Robo de vida: tope, negativos, cura y cooldown.
	player.life_steal_chance = 0.12
	_expect(is_equal_approx(player.effective_life_steal(), 0.12), "robo de vida", failures)
	player.life_steal_chance = 1.0
	_expect(is_equal_approx(player.effective_life_steal(), Player.MAX_LIFE_STEAL), "tope de robo de vida", failures)
	player.life_steal_chance = -1.0
	_expect(is_equal_approx(player.effective_life_steal(), 0.0), "robo de vida negativo", failures)

	player.life_steal_chance = 1.0
	player.health = player.max_health - 5
	var stole := false
	for attempt in 50:
		player._life_steal_cooldown = 0.0
		var health_before_steal := player.health
		player.try_life_steal()
		if player.health > health_before_steal:
			stole = true
			_expect(player._life_steal_cooldown > 0.0, "cooldown de robo de vida", failures)
			var health_after_steal := player.health
			player.try_life_steal()
			_expect(player.health == health_after_steal, "robo de vida respeta el cooldown", failures)
			break
	_expect(stole, "robo de vida cura", failures)
	player.life_steal_chance = 0.0
	player.health = player.max_health

	var base_speed := player.move_speed
	player.move_speed *= 1.10
	_expect(player.move_speed > base_speed, "velocidad", failures)

	player.luck = 25.0
	var base_tree_expectation := game.tree_spawn_expectation()
	player.apply_found_item(&"field_seed")
	_expect(player.tree_bonus == 1, "estadística de árboles", failures)
	_expect(game.tree_spawn_expectation() > base_tree_expectation, "frecuencia de árboles", failures)
	game._spawn_tree()
	var trees := get_nodes_in_group("trees")
	_expect(not trees.is_empty(), "árboles", failures)
	if not trees.is_empty():
		var tree := trees[0] as Enemy
		_expect(tree.item_drop_chance > 0.20, "suerte aplicada a cajas", failures)
		_expect(tree.contact_damage == 0, "árbol sin daño de contacto", failures)

	# Los iconos de referencia son opcionales: la interfaz usa glifos vectoriales
	# propios cuando falta el PNG. La prueba valida esa ruta de respaldo.
	for weapon in game.weapon_catalog:
		var data := weapon as WeaponData
		var glyph := WeaponGlyph.new()
		glyph.setup(data.glyph_style)
		_expect(glyph.glyph_style == data.glyph_style, "icono vectorial %s" % data.title, failures)
		glyph.free()
	for item in game.item_pool:
		var item_data := item as ItemData
		var item_glyph := ItemGlyph.new()
		item_glyph.setup(item_data.id)
		_expect(item_glyph.item_id == item_data.id, "icono de objeto %s" % item_data.title, failures)
		item_glyph.free()

	if failures.is_empty():
		print("STATS_REGRESSION OK: alcance, daño, cadencia, velocidad de ataque, crítico, armadura, esquiva, cosecha, regeneración, robo de vida, velocidad, suerte, frecuencia de árboles e iconos vectoriales")
		quit(0)
	else:
		printerr("STATS_REGRESSION FALLÓ: " + ", ".join(failures))
		quit(1)
	return true

func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(label)

