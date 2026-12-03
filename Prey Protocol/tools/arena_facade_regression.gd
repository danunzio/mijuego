extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate() as Game
	root.add_child(game)
	await process_frame
	var gates: Array[Vector2] = game.top_gate_positions()
	var valid := gates.size() == 3
	if valid:
		valid = gates[0].x < gates[1].x and gates[1].x < gates[2].x
		valid = valid and is_equal_approx(gates[1].x, game.arena_size.x * 0.5)
		for gate in gates:
			valid = valid and gate.y < 100.0 and gate.x > 0.0 and gate.x < game.arena_size.x
	valid = valid and is_equal_approx(game.player.arena_top_margin, Game.TOP_FACADE_DEPTH + game.player.arena_margin)
	var top_wall := game.get_node("ArenaWalls/Top") as CollisionShape2D
	valid = valid and is_equal_approx(top_wall.position.y, Game.TOP_FACADE_DEPTH)
	print("ARENA_FACADE_TEST gates=%s valid=%s" % [str(gates), valid])
	quit(0 if valid else 1)
