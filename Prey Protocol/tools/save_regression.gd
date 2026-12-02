extends SceneTree

## Verifica la serialización y reconstrucción del checkpoint sin escribir el
## archivo real del usuario.

var _started := false

func _process(_delta: float) -> bool:
	if _started:
		return false
	_started = true
	var packed := load("res://scenes/main.tscn") as PackedScene
	var source := packed.instantiate() as Game
	root.add_child(source)
	source._on_character_selected(&"vanguard")
	source.wave_number = 7
	source._time_left = 31.5
	source._wave_elapsed = 18.5
	source.player.materials = 73
	source.player.max_health = 23
	source.player.health = 17
	source.player.level = 8
	source.player.range_bonus = 55.0
	source.player.tree_bonus = 2
	source.player.dodge_chance = 0.24
	source.player.harvest_bonus = 3
	source.player.health_regen = 1.5
	source.player.life_steal_chance = 0.12
	# Save viejo: el arma inicial del Explorador se guardaba con id "repeater".
	source.player.primary_weapon().weapon_id = &"repeater"
	var state := source._build_active_run_state()

	var restored := packed.instantiate() as Game
	root.add_child(restored)
	restored._restore_active_run(state)
	var failures: Array[String] = []
	_expect(restored.wave_number == 7, "oleada", failures)
	_expect(is_equal_approx(restored._time_left, 31.5), "tiempo", failures)
	_expect(restored.player.materials == 73, "oro", failures)
	_expect(restored.player.health == 17 and restored.player.max_health == 23, "vida", failures)
	_expect(restored.player.level == 8, "nivel", failures)
	_expect(is_equal_approx(restored.player.range_bonus, 55.0), "alcance", failures)
	_expect(restored.player.tree_bonus == 2, "árboles", failures)
	_expect(is_equal_approx(restored.player.dodge_chance, 0.24), "esquiva", failures)
	_expect(restored.player.harvest_bonus == 3, "cosecha", failures)
	_expect(is_equal_approx(restored.player.health_regen, 1.5), "regeneración", failures)
	_expect(is_equal_approx(restored.player.life_steal_chance, 0.12), "robo de vida", failures)
	_expect(restored.player.weapon_count() == source.player.weapon_count(), "armas", failures)
	_expect(restored.player.primary_weapon().weapon_id == &"smg", "alias de save viejo", failures)
	if failures.is_empty():
		print("SAVE_REGRESSION OK: oleada, tiempo, posición, estadísticas, economía y armas")
		quit(0)
	else:
		printerr("SAVE_REGRESSION FALLÓ: " + ", ".join(failures))
		quit(1)
	return true

func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(label)
