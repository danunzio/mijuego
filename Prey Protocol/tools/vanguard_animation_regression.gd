extends SceneTree

## El Vanguardia dejó las ocho direcciones por un soldado chibi de una sola vista.
## Esta regresión conserva el contrato visual: chibi en selección y combate, arma
## única montada en la cintura y espejado del personaje según el lado al que apunta.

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
	_expect(preview != null and preview.resource_path.contains("character_soldier_chibi"), "retrato chibi en selección", failures)

	game._on_character_selected(&"vanguard")
	var player := game.player as Player
	_expect(player.sprite.texture.resource_path.contains("character_soldier_chibi"), "cuerpo chibi en combate", failures)
	_expect(not player._uses_directional_frames, "sin hojas direccionales", failures)
	_expect(player.character_animation_frame() == -1, "vista única sin cuadros de dirección", failures)

	# La mirada la decide el arma: el sprite se refleja hacia el lado del objetivo.
	player.face_weapon_toward(player.global_position + Vector2.LEFT * 100.0)
	_expect(player.sprite.flip_h, "mira a la izquierda cuando el arma apunta allí", failures)
	player.face_weapon_toward(player.global_position + Vector2.RIGHT * 100.0)
	_expect(not player.sprite.flip_h, "mira a la derecha cuando el arma apunta allí", failures)

	# Sólo un arma externa se monta sobre la cintura. El resto del arsenal sigue
	# procesando disparos, pero queda visualmente oculto.
	var gun_scene := load("res://scenes/gun.tscn") as PackedScene
	player.get_node("Weapons").add_child(gun_scene.instantiate())
	player.get_node("Weapons").add_child(gun_scene.instantiate())
	player.refresh_weapon_layout()
	var weapons := player.get_node("Weapons").get_children()
	_expect(weapons[0].visible and weapons[0].position == Player.WEAPON_WAIST_MOUNT, "arma visible sobre la cintura", failures)
	_expect(not weapons[1].visible, "segunda arma oculta", failures)
	_expect(not weapons[2].visible, "tercera arma oculta", failures)
	_expect(weapons[2].is_physics_processing(), "arsenal oculto conserva funcionamiento", failures)
	var visible_weapon := weapons[0] as AutoGun
	_expect(visible_weapon.weapon_texture != null and visible_weapon.weapon_texture.resource_path.contains("weapon_rifle_right"), "rifle de asalto como arma inicial", failures)
	visible_weapon.orient_toward(visible_weapon.global_position + Vector2.RIGHT * 100.0)
	_expect(visible_weapon.scale.y > 0.0, "orientación normal hacia derecha", failures)
	visible_weapon.orient_toward(visible_weapon.global_position + Vector2.LEFT * 100.0)
	_expect(visible_weapon.scale.y < 0.0, "arma espejada hacia izquierda", failures)

	if failures.is_empty():
		print("VANGUARD_ANIMATION_TEST OK: chibi de vista única, mirada al arma y arma de cintura")
		quit(0)
	else:
		printerr("VANGUARD_ANIMATION_TEST FALLÓ: " + ", ".join(failures))
		quit(1)

func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(label)
