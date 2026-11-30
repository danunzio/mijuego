extends SceneTree

## Captura de pantalla del estado de juego para revisión visual.
## Uso:
##   Godot_v4.7.2-stable_win64_console.exe --path "Prey Protocol" \
##     --script res://tools/screenshot.gd -- --out=captura.png

var game: Node
var frame := 0
var output := "res://_shot.png"
var target_wave := 1

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			output = "res://" + arg.substr(6)
		elif arg.begins_with("--wave="):
			target_wave = int(arg.substr(7))
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1280, 720))

func _process(_delta: float) -> bool:
	frame += 1
	if frame == 2:
		game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
		root.add_child(game)
		current_scene = game
		game._on_character_selected(&"vanguard")
		return false
	if frame == 3:
		game.wave_number = target_wave
		game._refresh_arena_theme()
		_populate()
		return false
	if frame == 45:
		var image := root.get_texture().get_image()
		image.save_png(output)
		print("captura guardada: " + output)
		quit()
		return true
	return false

func _populate() -> void:
	var types: Array = [
		Game.ENEMY_TYPES[0],
		Game.ENEMY_TYPES[0],
		Game.ENEMY_TYPES[2],
		Game.ENEMY_TYPES[3],
		Game.ENEMY_TYPES[4],
		Game.ENEMY_TYPES[1],
	]
	var origin: Vector2 = game.player.global_position
	for index in 9:
		var enemy: Enemy = game._build_enemy(types[index % types.size()])
		var angle := TAU * float(index) / 9.0 + 0.3
		enemy.position = origin + Vector2.from_angle(angle) * randf_range(150.0, 330.0)
		game.get_node("Enemies").add_child(enemy)
	for index in 7:
		var drop: MaterialPickup = (load("res://scenes/material.tscn") as PackedScene).instantiate()
		var angle := TAU * float(index) / 7.0
		drop.position = origin + Vector2.from_angle(angle) * randf_range(90.0, 210.0)
		game.get_node("Enemies").add_child(drop)
