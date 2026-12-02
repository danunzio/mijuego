extends SceneTree

## Regresión de hitboxes y hurtboxes: los radios documentados deben coincidir con
## las formas reales y el daño por contacto debe depender de la superposición,
## no del movimiento del enemigo.

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var failures: Array[String] = []
	var player := (load("res://scenes/player.tscn") as PackedScene).instantiate() as Player
	player.position = Vector2(200.0, 200.0)
	root.add_child(player)
	# El arma dispara a current_scene, que no existe en esta prueba aislada.
	for gun in player.get_node("Weapons").get_children():
		gun.set_physics_process(false)

	var enemy := (load("res://scenes/enemy.tscn") as PackedScene).instantiate() as Enemy
	enemy.move_speed = 0.0
	enemy.contact_damage = 1
	enemy.max_health = 100.0
	enemy.health = 100.0
	enemy.target = player
	enemy.position = player.position + Vector2(60.0, 0.0)
	root.add_child(enemy)

	# 60 px: la hurtbox (34) y el cuerpo enemigo (30) se superponen 4 px.
	for frame in 4:
		await physics_frame
	_expect(player.health == 9, "contacto a 60 px hiere con el enemigo quieto", failures)

	# 70 px: fuera de la hurtbox, no debe haber daño. Se mantiene la
	# invulnerabilidad mientras el Area2D actualiza su caché tras el teletransporte.
	player._invulnerability_left = 5.0
	enemy.position = player.position + Vector2(70.0, 0.0)
	for frame in 4:
		await physics_frame
	player._invulnerability_left = 0.0
	for frame in 4:
		await physics_frame
	_expect(player.health == 9, "contacto a 70 px no hiere", failures)

	_expect(is_equal_approx((player.get_node("CollisionShape2D").shape as CircleShape2D).radius, 30.0), "cuerpo del jugador r=30", failures)
	_expect(is_equal_approx((player.get_node("Hurtbox/CollisionShape2D").shape as CircleShape2D).radius, 34.0), "hurtbox del jugador r=34", failures)
	_expect(is_equal_approx((enemy.get_node("CollisionShape2D").shape as CircleShape2D).radius, 30.0), "enemigo base r=30", failures)

	var tree := (load("res://scenes/enemy.tscn") as PackedScene).instantiate() as Enemy
	tree.behavior = &"tree"
	tree.max_health = 8.0
	root.add_child(tree)
	await physics_frame
	_expect(is_equal_approx((tree.get_node("CollisionShape2D").shape as CircleShape2D).radius, 28.0), "árbol r=28", failures)

	var bullet := (load("res://scenes/projectile.tscn") as PackedScene).instantiate() as Bullet
	bullet.projectile_radius = 7.0
	root.add_child(bullet)
	await physics_frame
	_expect(is_equal_approx((bullet.get_node("CollisionShape2D").shape as CircleShape2D).radius, 7.0), "bala con radio propio", failures)

	if failures.is_empty():
		print("HITBOX_REGRESSION OK: contacto, radios de cuerpo, árbol y bala")
		quit(0)
	else:
		printerr("HITBOX_REGRESSION FALLÓ: " + ", ".join(failures))
		quit(1)

func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(label)
