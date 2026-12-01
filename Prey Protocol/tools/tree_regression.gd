extends SceneTree

## Regresión de los árboles: son botín opcional y deben caer al octavo impacto,
## sin importar el daño del arma, como en la referencia.

var _started := false

func _process(_delta: float) -> bool:
	if _started:
		return false
	_started = true
	var packed := load("res://scenes/enemy.tscn") as PackedScene
	var tree := packed.instantiate() as Enemy
	tree.behavior = &"tree"
	tree.max_health = 8.0
	tree.hit_limit = 8
	tree.material_amount = 3
	tree.material_drop_chance = 1.0
	root.add_child(tree)
	for index in 7:
		tree.take_damage(999.0)
	var alive_after_seven := not tree._dead
	tree.take_damage(999.0)
	var dead_after_eight := tree._dead
	var player := (load("res://scenes/player.tscn") as PackedScene).instantiate() as Player
	root.add_child(player)
	var health_before := player.health
	player.armor = 12.0
	player.take_contact_damage(0)
	var failures: Array[String] = []
	if not alive_after_seven:
		failures.append("murió antes del octavo impacto")
	if not dead_after_eight:
		failures.append("sobrevivió al octavo impacto")
	if player.health != health_before:
		failures.append("el contacto sin daño lastimó al jugador")
	if player._invulnerability_left > 0.0:
		failures.append("el contacto sin daño activó invulnerabilidad")
	if failures.is_empty():
		print("TREE_REGRESSION OK: 7 impactos sobrevive, 8 derriba y el contacto no daña")
		quit(0)
	else:
		printerr("TREE_REGRESSION FALLÓ: " + ", ".join(failures))
		quit(1)
	return true
