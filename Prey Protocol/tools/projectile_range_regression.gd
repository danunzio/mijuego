extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var failures: Array[String] = []
	var world := Node2D.new()
	root.add_child(world)
	current_scene = world

	var player := (load("res://scenes/player.tscn") as PackedScene).instantiate() as Player
	player.position = Vector2(200.0, 200.0)
	world.add_child(player)
	player.range_bonus = 75.0
	var gun := player.primary_weapon()
	gun.attack_range = 225.0
	gun.projectile_speed = 600.0
	gun.set_physics_process(false)

	var enemy := (load("res://scenes/enemy.tscn") as PackedScene).instantiate() as Enemy
	enemy.position = Vector2(400.0, 200.0)
	enemy.move_speed = 0.0
	world.add_child(enemy)
	gun.fire(enemy)
	var bullet := get_first_node_in_group("projectiles") as Bullet
	_expect(bullet != null, "se crea el proyectil", failures)
	if bullet:
		_expect(is_equal_approx(bullet.max_distance, 300.0), "incluye +75 de alcance", failures)
		bullet.speed = 100.0
		bullet.lifetime = 10.0
		bullet.max_distance = 30.0
		bullet._physics_process(0.2)
		_expect(is_equal_approx(bullet.distance_traveled(), 20.0), "recorre el primer tramo", failures)
		bullet._physics_process(0.2)
		_expect(is_equal_approx(bullet.distance_traveled(), 30.0), "se detiene exactamente en el alcance", failures)
		_expect(bullet.is_queued_for_deletion(), "desaparece al agotar el alcance", failures)

	if failures.is_empty():
		print("PROJECTILE_RANGE_REGRESSION OK: selección, bonus y distancia máxima")
		quit(0)
	else:
		printerr("PROJECTILE_RANGE_REGRESSION FALLÓ: " + ", ".join(failures))
		quit(1)

func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(label)
