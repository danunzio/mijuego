extends SceneTree

## Captura de pantalla del estado de juego para revisión visual.
## Uso:
##   Godot_v4.7.2-stable_win64_console.exe --path "Prey Protocol" \
##     --script res://tools/screenshot.gd -- --out=captura.png

var game: Node
var frame := 0
var output := "res://_shot.png"
var target_wave := 1
var scene_path := "res://scenes/main.tscn"

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			output = "res://" + arg.substr(6)
		elif arg.begins_with("--wave="):
			target_wave = int(arg.substr(7))
		elif arg.begins_with("--scene="):
			scene_path = "res://" + arg.substr(8)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1280, 720))

func _process(_delta: float) -> bool:
	frame += 1
	if frame == 2:
		var showcase := OS.get_cmdline_user_args().has("--arena")
		if showcase:
			Engine.set_meta("prey_arena_showcase", true)
		game = (load(scene_path) as PackedScene).instantiate()
		root.add_child(game)
		current_scene = game
		if scene_path.ends_with("main.tscn") and not showcase and not OS.get_cmdline_user_args().has("--select"):
			game._on_character_selected(&"vanguard")
		return false
	if frame == 4 and scene_path.ends_with("main_menu.tscn") and OS.get_cmdline_user_args().has("--settings"):
		game._open_settings()
		return false
	if frame == 3 and scene_path.ends_with("main.tscn"):
		if OS.get_cmdline_user_args().has("--manual"):
			game.player.manual_aim = true
			Input.warp_mouse(Vector2(1040.0, 500.0))
		if OS.get_cmdline_user_args().has("--arsenal"):
			game.player.materials = 300
			for weapon in game.weapon_catalog:
				if weapon.id == &"smg" or weapon.id == &"shotgun":
					game._buy_weapon(weapon, 0)
		if OS.get_cmdline_user_args().has("--edge"):
			game.player.position = game.arena_size * Vector2(0.06, 0.06)
			game._update_camera(1.0)
		if OS.get_cmdline_user_args().has("--fuse"):
			game.player.materials = 300
			game._buy_weapon(game.weapon_catalog[0], 0)
			game._buy_weapon(game.weapon_catalog[0], 0)
			var fused := game.player.get_node("Weapons").get_child(0) as AutoGun
			print("tras dos compras -> armas=%d tier=%d dano=%.1f" % [game.player.weapon_count(), fused.tier, fused.damage])
			game.player.materials = 120
		if OS.get_cmdline_user_args().has("--crit"):
			game.player.crit_chance = 1.0
			game.player.armor = 6.0
		if OS.get_cmdline_user_args().has("--levelup"):
			game.player.collect_material(game.player.experience_needed())
		game.wave_number = target_wave
		game._refresh_arena_theme()
		_populate()
		if OS.get_cmdline_user_args().has("--lowhp"):
			game.player.health = maxi(1, roundi(game.player.max_health * 0.18))
			game.player.stats_changed.emit()
		if OS.get_cmdline_user_args().has("--intro"):
			if game.wave_number == game.total_waves:
				game._spawn_boss()
				if OS.get_cmdline_user_args().has("--bosstelegraph") and is_instance_valid(game._boss):
					game._boss._volley_cooldown = 0.0
					game._boss._volley_windup = game._boss.boss_volley_windup
					game._boss._telegraph.radius = 90.0
					game._boss._telegraph.ring_color = Color("c17dff")
					game._boss._telegraph.visible = true
			var tint: Color = game._arena_theme.get("border", Color.WHITE)
			var elite_intro: bool = game._is_elite_wave() or OS.get_cmdline_user_args().has("--elite")
			game.hud.show_wave_intro(game.wave_number, elite_intro, game._biome_name(), OS.get_cmdline_user_args().has("--biome"), tint, game.wave_number == game.total_waves)
		if OS.get_cmdline_user_args().has("--boss") and not OS.get_cmdline_user_args().has("--intro"):
			game._spawn_boss()
			if OS.get_cmdline_user_args().has("--bosstelegraph") and is_instance_valid(game._boss):
				game._boss._volley_cooldown = 0.0
				game._boss._volley_windup = game._boss.boss_volley_windup
				game._boss._telegraph.visible = true
		if OS.get_cmdline_user_args().has("--trees"):
			for index in 3:
				game._spawn_tree()
		if OS.get_cmdline_user_args().has("--shop"):
			game._open_shop()
		elif OS.get_cmdline_user_args().has("--upgrade"):
			game.player.pending_upgrades = 1
			game.player.materials = 12
			game._begin_upgrades()
		elif OS.get_cmdline_user_args().has("--complete"):
			game.get_tree().paused = true
			game.hud.update_stats(game.player)
			game.hud.show_wave_completed(game.wave_number)
		elif OS.get_cmdline_user_args().has("--pause"):
			game._pause_game()
		elif OS.get_cmdline_user_args().has("--item"):
			game.get_tree().paused = true
			game.hud.update_stats(game.player)
			game.hud.show_found_item({"id": &"iron_heart", "title": "CORAZÓN DE HIERRO", "description": "+3 vida máxima y recuperación pasiva", "rarity": 2, "icon": null}, 1, game.player)
		return false
	var early_capture := OS.get_cmdline_user_args().has("--levelup") or OS.get_cmdline_user_args().has("--intro") or OS.get_cmdline_user_args().has("--complete") or OS.get_cmdline_user_args().has("--select") or OS.get_cmdline_user_args().has("--pause") or OS.get_cmdline_user_args().has("--item") or OS.get_cmdline_user_args().has("--boss")
	var capture_frame := 12 if early_capture else 45
	if frame == capture_frame:
		var image := root.get_texture().get_image()
		image.save_png(output)
		print("captura guardada: " + output)
		quit()
		return true
	return false

func _populate_elite_check() -> void:
	var origin: Vector2 = game.player.global_position
	# Usa el camino real de spawn de élite, no una copia armada a mano.
	game._spawn_elite()
	var enemies_node: Node2D = game.get_node("Enemies")
	var elite := enemies_node.get_child(enemies_node.get_child_count() - 1) as Enemy
	elite.position = origin + Vector2(0.0, -150.0)
	elite.take_damage(elite.max_health * 0.4)
	var chaser: Enemy = game._build_enemy(Game.ENEMY_TYPES[0])
	chaser.position = origin + Vector2(-200.0, 60.0)
	enemies_node.add_child(chaser)
	print("elite: vida=%d elite=%s caja=%.2f" % [roundi(elite.max_health), str(elite.elite), elite.item_drop_chance])

func _populate() -> void:
	if OS.get_cmdline_user_args().has("--empty") or OS.get_cmdline_user_args().has("--arena"):
		return
	if OS.get_cmdline_user_args().has("--elite"):
		_populate_elite_check()
		return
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
		if enemy.show_health_bar:
			enemy.take_damage(enemy.max_health * randf_range(0.3, 0.7))
	for index in 7:
		var drop: MaterialPickup = (load("res://scenes/material.tscn") as PackedScene).instantiate()
		var angle := TAU * float(index) / 7.0
		drop.position = origin + Vector2.from_angle(angle) * randf_range(90.0, 210.0)
		game.get_node("Enemies").add_child(drop)
