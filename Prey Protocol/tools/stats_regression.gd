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

	var base_range := gun.effective_range()
	player.range_bonus += 25.0
	_expect(is_equal_approx(gun.effective_range(), base_range + 25.0), "alcance", failures)

	var base_damage := gun.effective_damage()
	player.damage_percent += 0.15
	_expect(gun.effective_damage() > base_damage, "daño", failures)

	var base_interval := gun.effective_interval()
	player.attack_speed_percent += 0.10
	_expect(gun.effective_interval() < base_interval, "cadencia", failures)

	player.crit_chance = 0.35
	_expect(is_equal_approx(gun.effective_crit_chance(), 0.35), "crítico", failures)

	player.armor = 15.0
	_expect(player.damage_after_armor(10) == 5, "armadura", failures)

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
		glyph.setup(data.id)
		_expect(glyph.weapon_id == data.id, "icono vectorial %s" % data.title, failures)
		glyph.free()
	for item in game.item_pool:
		var item_data := item as ItemData
		var item_glyph := ItemGlyph.new()
		item_glyph.setup(item_data.id)
		_expect(item_glyph.item_id == item_data.id, "icono de objeto %s" % item_data.title, failures)
		item_glyph.free()

	if failures.is_empty():
		print("STATS_REGRESSION OK: alcance, daño, cadencia, crítico, armadura, velocidad, suerte, frecuencia de árboles e iconos vectoriales")
		quit(0)
	else:
		printerr("STATS_REGRESSION FALLÓ: " + ", ".join(failures))
		quit(1)
	return true

func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(label)

