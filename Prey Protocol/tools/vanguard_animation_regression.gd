extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var failures: Array[String] = []
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate() as Game
	root.add_child(game)
	current_scene = game
	await process_frame
	var cards := game._resolved_characters()
	var preview: Texture2D = cards[0]["texture"] as Texture2D
	_expect(preview != null and preview.resource_path.contains("vanguard_commando"), "retrato nuevo en selección", failures)

	game._on_character_selected(&"vanguard")
	var player := game.player as Player
	_expect(player.character_animation_frame() == 0, "comienza en idle", failures)
	_expect(player.sprite.texture.resource_path.contains("vanguard_commando"), "cuerpo nuevo en combate", failures)
	player.bot_controlled = true
	player.bot_direction = Vector2.RIGHT
	var primary := player.primary_weapon()
	primary.orient_toward(player.global_position + Vector2.RIGHT * 100.0)
	_expect(player.character_animation_frame() == 6, "muestra perfil este al moverse a la derecha", failures)
	player._move_cycle = PI * 0.5
	player._update_character_animation(1.0, Vector2.RIGHT)
	_expect(player.sprite.texture.resource_path.contains("directional_walk"), "alterna la segunda posición de piernas al caminar", failures)
	player._move_cycle = PI * 1.5
	player._update_character_animation(1.0, Vector2.RIGHT)
	_expect(not player.sprite.texture.resource_path.contains("directional_walk"), "recupera la primera posición en el paso opuesto", failures)
	player.bot_direction = Vector2.UP
	primary.orient_toward(player.global_position + Vector2.UP * 100.0)
	_expect(player.character_animation_frame() == 4, "muestra espalda al moverse hacia arriba", failures)
	_expect(player.get_node("Weapons").z_index < 0, "arma queda detrás del cuerpo mirando al norte", failures)
	player.bot_direction = Vector2(-1.0, 1.0).normalized()
	primary.orient_toward(player.global_position + Vector2(-1.0, 1.0).normalized() * 100.0)
	_expect(player.character_animation_frame() == 1, "muestra diagonal sudoeste", failures)
	_expect(player.get_node("Weapons").z_index > 0, "arma queda delante en vista frontal", failures)

	# Sólo un arma externa se monta sobre la cintura. El resto del arsenal sigue
	# procesando disparos, pero queda visualmente oculto.
	var gun_scene := load("res://scenes/gun.tscn") as PackedScene
	player.get_node("Weapons").add_child(gun_scene.instantiate())
	player.get_node("Weapons").add_child(gun_scene.instantiate())
	player.refresh_weapon_layout()
	var weapons := player.get_node("Weapons").get_children()
	_expect(weapons[0].visible and weapons[0].position == Player.WEAPON_WAIST_MOUNT, "arma visible sobre cintura", failures)
	_expect(not weapons[1].visible, "segunda arma oculta", failures)
	_expect(not weapons[2].visible, "tercera arma oculta", failures)
	_expect(weapons[2].is_physics_processing(), "arsenal oculto conserva funcionamiento", failures)
	var visible_weapon := weapons[0] as AutoGun
	visible_weapon.orient_toward(visible_weapon.global_position + Vector2.RIGHT * 100.0)
	_expect(visible_weapon.scale.y > 0.0, "orientación normal hacia derecha", failures)
	visible_weapon.orient_toward(visible_weapon.global_position + Vector2.LEFT * 100.0)
	_expect(visible_weapon.scale.y < 0.0, "arma espejada hacia izquierda", failures)

	if failures.is_empty():
		print("VANGUARD_ANIMATION_TEST OK: ocho direcciones, arma única de cintura y profundidad")
		quit(0)
	else:
		printerr("VANGUARD_ANIMATION_TEST FALLÓ: " + ", ".join(failures))
		quit(1)

func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(label)
