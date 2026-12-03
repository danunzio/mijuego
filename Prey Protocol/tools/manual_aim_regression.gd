extends SceneTree

## Verifica el modo de apuntado con mouse: el ajuste llega al jugador, el arma
## apunta al cursor, sólo dispara con click, la mira aparece únicamente en ese
## modo y el personaje se refleja hacia donde apunta.

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var failures: Array[String] = []
	# SaveData es autoload: se reutiliza el que ya cargó el archivo real, sin
	# restaurar la partida del usuario ni escribir nada en disco.
	var save = root.get_node_or_null("SaveData")
	if save == null:
		save = (load("res://scripts/save_data.gd") as GDScript).new()
		save.name = "SaveData"
		root.add_child(save)
		await process_frame
	var original_manual: bool = save.manual_aim
	save.manual_aim = true
	save.resume_requested = false
	save.active_run.clear()

	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate() as Game
	root.add_child(game)
	current_scene = game
	await process_frame
	_expect(game.player.manual_aim, "el ajuste llega al jugador", failures)
	# Restaurar el ajuste global antes de que cualquier guardado lo persista.
	save.manual_aim = original_manual
	game._on_character_selected(&"vanguard")
	await process_frame
	_expect(game._crosshair != null and game._crosshair.visible, "mira visible en modo manual", failures)

	var gun := game.player.primary_weapon()
	gun.orient_toward(game.player.global_position + Vector2.LEFT * 140.0)
	_expect(gun.global_transform.x.normalized().dot(Vector2.LEFT) > 0.99, "arma apunta a la izquierda", failures)
	_expect(game.player.sprite.flip_h, "personaje mira a la izquierda", failures)
	gun.orient_toward(game.player.global_position + Vector2.RIGHT * 140.0)
	_expect(gun.global_transform.x.normalized().dot(Vector2.RIGHT) > 0.99, "arma apunta a la derecha", failures)
	_expect(not game.player.sprite.flip_h, "personaje mira a la derecha", failures)

	# Sin click no debe salir ningún proyectil, aunque haya apuntado.
	var before := _bullet_count(game)
	for index in 8:
		await physics_frame
	_expect(_bullet_count(game) == before, "sin click no dispara", failures)

	# Un click sostenido dispara hacia el mouse.
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = Vector2(900.0, 500.0)
	Input.parse_input_event(press)
	for index in 6:
		await physics_frame
	var after := _bullet_count(game)
	_expect(after > before, "click dispara", failures)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = Vector2(900.0, 500.0)
	Input.parse_input_event(release)

	# El disparo directo a un punto usa esa dirección y no exige enemigo.
	var bullets_before_direct := _bullet_count(game)
	gun.fire_toward(gun.global_position + Vector2.RIGHT * 150.0)
	var bullet := _last_bullet(game)
	_expect(_bullet_count(game) == bullets_before_direct + 1 and bullet != null, "fire_toward crea proyectil", failures)
	if bullet:
		_expect(bullet.direction.x > 0.99, "proyectil hacia la derecha", failures)

	# La pausa devuelve el cursor y esconde la mira; al reanudar vuelve.
	game._pause_game()
	await process_frame
	await process_frame
	_expect(not game._crosshair.visible, "mira oculta en pausa", failures)
	game._resume_game()
	await process_frame
	await process_frame
	_expect(game._crosshair.visible, "mira vuelve al reanudar", failures)

	# Al volver al automático la mira desaparece.
	game.player.manual_aim = false
	await process_frame
	await process_frame
	_expect(not game._crosshair.visible, "mira oculta en automático", failures)

	if failures.is_empty():
		print("MANUAL_AIM_REGRESSION OK: ajuste, apuntado al mouse, click, mira y espejado")
		quit(0)
	else:
		printerr("MANUAL_AIM_REGRESSION FALLÓ: " + ", ".join(failures))
		quit(1)

func _bullet_count(game: Game) -> int:
	var total := 0
	for child in game.get_children():
		if child is Bullet:
			total += 1
	return total

func _last_bullet(game: Game) -> Bullet:
	var last: Bullet
	for child in game.get_children():
		if child is Bullet:
			last = child
	return last

func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(label)
