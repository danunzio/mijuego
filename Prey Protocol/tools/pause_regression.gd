extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var game := packed.instantiate() as Game
	root.add_child(game)
	current_scene = game
	await process_frame
	game._on_character_selected(&"vanguard")
	var player := game.get_node("Player") as Player
	player.bot_controlled = true
	player.bot_direction = Vector2.RIGHT
	for frame in 8:
		await physics_frame
	var moving_position := player.position
	game._pause_game()
	var paused_position := player.position
	for frame in 12:
		await process_frame
	var frozen := player.position.is_equal_approx(paused_position)
	game._resume_game()
	for frame in 8:
		await physics_frame
	var resumed := not player.position.is_equal_approx(paused_position)
	print("PAUSE_TEST moving=%s paused=%s after=%s frozen=%s resumed=%s phase=%d tree_paused=%s" % [
		moving_position, paused_position, player.position, frozen, resumed, game._phase, paused,
	])
	paused = false
	quit(0 if frozen and resumed else 1)
