extends SceneTree

## Simulador de balance headless.
## Uso:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path "Prey Protocol" \
##     --fixed-fps 60 --script res://tools/balance_sim.gd
## El bot esquiva enemigos, recoge materiales, elige mejoras y compra en la tienda.

var game: Node
var hud: Node
var player: Player
var elapsed := 0.0
var started := false
var finished := false
var last_phase := -99
var wave_start := 0.0
var max_waves := 20

func _process(delta: float) -> bool:
	elapsed += delta
	if not started:
		started = true
		_start()
		return false
	if finished:
		return true
	_update_bot()
	_drive_flow()
	return false

func _start() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	game = packed.instantiate()
	game.total_waves = max_waves
	root.add_child(game)
	current_scene = game
	hud = game.get_node("HUD")
	player = game.get_node("Player")
	player.bot_controlled = true
	print("SIM  inicio | vida %d | armas %d | oleadas %d" % [
		player.max_health, player.weapon_count(), max_waves,
	])

func _drive_flow() -> void:
	var phase: int = int(game._phase)
	if phase == last_phase:
		return
	if phase == Game.Phase.WAVE_COMPLETE:
		_log_wave()
	elif phase == Game.Phase.ITEMS:
		hud.item_take_requested.emit()
	elif phase == Game.Phase.UPGRADES:
		_choose_upgrade()
	elif phase == Game.Phase.SHOP:
		_buy_greedy()
		hud.next_wave_requested.emit()
	elif phase == Game.Phase.VICTORY:
		_log_wave()
		_finish("VICTORIA")
	elif phase == Game.Phase.DEFEAT:
		_finish("DERROTA")
	if phase == Game.Phase.COMBAT and last_phase != Game.Phase.COMBAT:
		wave_start = elapsed
	last_phase = phase

func _update_bot() -> void:
	if player == null or not is_instance_valid(player):
		return
	var avoidance := Vector2.ZERO
	for node in get_nodes_in_group("enemies"):
		var enemy := node as Node2D
		if enemy == null:
			continue
		var offset := player.global_position - enemy.global_position
		var distance := offset.length()
		if distance > 0.01 and distance < 260.0:
			avoidance += offset / (distance * distance) * 70.0
	var direction := avoidance.normalized()
	if direction == Vector2.ZERO:
		var pickup := _nearest_pickup()
		if pickup:
			direction = player.global_position.direction_to(pickup.global_position)
		else:
			direction = Vector2.from_angle(elapsed * 0.6)
	var margin := 70.0
	if player.global_position.x < margin:
		direction.x += 1.0
	elif player.global_position.x > game.arena_size.x - margin:
		direction.x -= 1.0
	if player.global_position.y < margin:
		direction.y += 1.0
	elif player.global_position.y > game.arena_size.y - margin:
		direction.y -= 1.0
	player.bot_direction = direction.normalized()

func _nearest_pickup() -> Node2D:
	var nearest: Node2D
	var best := 180.0 * 180.0
	for node in get_nodes_in_group("pickups"):
		var pickup := node as Node2D
		if pickup == null:
			continue
		var distance := player.global_position.distance_squared_to(pickup.global_position)
		if distance < best:
			best = distance
			nearest = pickup
	return nearest

func _choose_upgrade() -> void:
	var priority := {&"damage": 5, &"fire_rate": 4, &"max_health": 3, &"range": 2, &"move_speed": 1}
	var best_index := 0
	var best_score := -1
	for index in hud.upgrade_buttons.size():
		var upgrade_id := StringName(hud.upgrade_buttons[index].get_meta("upgrade_id"))
		var score: int = priority.get(upgrade_id, 0)
		if score > best_score:
			best_score = score
			best_index = index
	var chosen := StringName(hud.upgrade_buttons[best_index].get_meta("upgrade_id"))
	hud.upgrade_selected.emit(chosen)

func _buy_greedy() -> void:
	for attempt in 12:
		var bought := false
		for slot in game._shop_offers.size():
			if game._shop_purchased.has(slot):
				continue
			var offer: Dictionary = game._shop_offers[slot]
			if StringName(offer["kind"]) == &"sell":
				continue
			if player.materials < int(offer["cost"]):
				continue
			var materials_before := player.materials
			hud.shop_purchase_requested.emit(slot)
			if player.materials < materials_before or game._shop_purchased.has(slot):
				bought = true
				break
		if not bought:
			return

func _log_wave() -> void:
	var enemy_health: int = 3 + (game.wave_number - 1) * game.enemy_health_per_wave
	var dps := 0.0
	for node in player.get_node("Weapons").get_children():
		var gun := node as AutoGun
		dps += float(gun.damage) / maxf(gun.fire_interval, 0.01)
	var ttk := float(enemy_health) / maxf(dps, 0.01)
	print("W%02d nivel=%d hp=%d/%d armas=%d mat=%d enemHP=%d dps=%.1f ttk=%.2fs dur=%.1fs" % [
		game.wave_number, player.level, player.health, player.max_health,
		player.weapon_count(), player.materials, enemy_health, dps, ttk,
		elapsed - wave_start,
	])

func _finish(reason: String) -> void:
	finished = true
	print("FIN  %s | oleada %d | nivel %d | hp %d/%d | armas %d | mat %d | t=%.0fs" % [
		reason, game.wave_number, player.level, player.health, player.max_health,
		player.weapon_count(), player.materials, elapsed,
	])
	quit()
