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
var overrides := {}

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if not arg.begins_with("--"):
			continue
		var parts := arg.substr(2).split("=", true, 1)
		overrides[parts[0]] = parts[1] if parts.size() > 1 else "true"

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
	# --seed de Godot no siembra el RNG global: sin esto, dos corridas con la
	# misma semilla dan resultados distintos e invalidan cualquier comparación.
	if overrides.has("seed"):
		seed(int(overrides["seed"]))
	var packed: PackedScene = load("res://scenes/main.tscn")
	game = packed.instantiate()
	# Si main.gd no compila, la escena se instancia como Node2D pelado y el flujo
	# entra en un bucle infinito de errores. Mejor fallar rápido y con un mensaje.
	if not game.has_method("_on_character_selected"):
		printerr("La escena principal no compiló: revisá los errores de script antes de simular.")
		finished = true
		quit()
		return
	var speed := float(overrides.get("speed", "1"))
	if speed > 1.0:
		Engine.time_scale = speed
		Engine.physics_ticks_per_second = int(round(60.0 * speed))
	max_waves = int(overrides.get("waves", max_waves))
	game.total_waves = max_waves
	game.enemy_spawn_interval = float(overrides.get("spawn", game.enemy_spawn_interval))
	game.minimum_spawn_interval = float(overrides.get("minspawn", game.minimum_spawn_interval))
	game.maximum_enemies = int(overrides.get("maxenemies", game.maximum_enemies))
	game.batch_scale = float(overrides.get("batch", game.batch_scale))
	game.enemy_damage_growth_scale = float(overrides.get("dmgscale", game.enemy_damage_growth_scale))
	game.opening_spawn_interval_multiplier = float(overrides.get("opening", game.opening_spawn_interval_multiplier))
	game.closing_spawn_interval_multiplier = float(overrides.get("closing", game.closing_spawn_interval_multiplier))
	game.weapon_slot_cost_growth = float(overrides.get("slotcost", game.weapon_slot_cost_growth))
	game.shop_wave_cost_growth = float(overrides.get("wavecost", game.shop_wave_cost_growth))
	game.wave_duration = float(overrides.get("wavedur", game.wave_duration))
	game.wave_duration_growth = float(overrides.get("wavegrowth", game.wave_duration_growth))
	game.maximum_wave_duration = float(overrides.get("maxwavedur", game.maximum_wave_duration))
	root.add_child(game)
	current_scene = game
	hud = game.get_node("HUD")
	player = game.get_node("Player")
	player.bot_controlled = true
	player.wave_recovery_ratio = float(overrides.get("recovery", player.wave_recovery_ratio))
	player.experience_growth = int(overrides.get("xpgrowth", player.experience_growth))
	player.experience_base = int(overrides.get("xpbase", player.experience_base))
	game._on_character_selected(StringName(overrides.get("character", "vanguard")))
	var gun := player.primary_weapon()
	var chaser: Dictionary = Game.ENEMY_TYPES[0]
	game.enemy_health_growth = float(overrides.get("hpgrowth", game.enemy_health_growth))
	print("SIM  escenario=%s personaje=%s vida=%d vel=%d dano=%d cad=%.2f alc=%d enemHP=%d director=grupos rec=%.2f hpgrowth=%.2f oleadas=%d" % [
		overrides.get("name", "base"), player.character_name, player.max_health, roundi(player.move_speed),
		roundi(gun.effective_damage()) if gun else 0,
		gun.effective_interval() if gun else 0.0,
		roundi(gun.effective_range()) if gun else 0,
		Game.scaled_enemy_health(chaser, 1, game.enemy_health_growth),
		player.wave_recovery_ratio, game.enemy_health_growth, max_waves,
	])

func _drive_flow() -> void:
	var phase: int = int(game._phase)
	if phase == Game.Phase.ITEMS:
		hud.item_take_requested.emit()
		last_phase = phase
		return
	if phase == Game.Phase.UPGRADES:
		_choose_upgrade()
		last_phase = phase
		return
	if phase == last_phase:
		return
	if phase == Game.Phase.WAVE_COMPLETE:
		_log_wave()
	elif phase == Game.Phase.SHOP:
		_buy_greedy()
		hud.next_wave_requested.emit()
	elif phase == Game.Phase.VICTORY:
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
		if distance > 0.01 and distance < 150.0:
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
	var best := 320.0 * 320.0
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

## Compra por prioridad y no por orden de slot: con orden de slot el bot podía
## gastar en objetos y quedarse sin comprar el arma, y moría con una sola arma.
func _buy_greedy() -> void:
	if overrides.has("debugshop"):
		var summary := []
		for offer in game._shop_offers:
			summary.append("%s:%s" % [String(offer["kind"]), str(offer.get("cost", 0))])
		print("SHOP w=%d mat=%d bolsa=%d armas=%d offers=[%s]" % [game.wave_number, player.materials, game._material_bag, player.weapon_count(), ", ".join(summary)])
	for attempt in 12:
		var slot := _best_affordable_slot()
		if slot < 0:
			return
		var materials_before := player.materials
		hud.shop_purchase_requested.emit(slot)
		if player.materials >= materials_before and not game._shop_purchased.has(slot):
			return

func _best_affordable_slot() -> int:
	var best := -1
	var best_priority := -1
	for slot in game._shop_offers.size():
		if game._shop_purchased.has(slot):
			continue
		var offer: Dictionary = game._shop_offers[slot]
		var kind := StringName(offer["kind"])
		if kind == &"sell" or player.materials < int(offer["cost"]):
			continue
		var priority := 1
		if kind == &"weapon":
			priority = 3
		elif kind == &"upgrade":
			priority = 2
		if priority > best_priority:
			best_priority = priority
			best = slot
	return best

func _log_wave() -> void:
	var chaser: Dictionary = Game.ENEMY_TYPES[0]
	var enemy_health := Game.scaled_enemy_health(chaser, game.wave_number, game.enemy_health_growth)
	var dps := 0.0
	for node in player.get_node("Weapons").get_children():
		var gun := node as AutoGun
		dps += float(gun.effective_damage()) / maxf(gun.effective_interval(), 0.01)
	var ttk := float(enemy_health) / maxf(dps, 0.01)
	print("W%02d nivel=%d hp=%d/%d armas=%d mat=%d spawn=%d bajas=%d arboles=%d cajas=%d enemHP=%d dps=%.1f ttk=%.2fs dur=%.1fs" % [
		game.wave_number, player.level, player.health, player.max_health,
		player.weapon_count(), player.materials,
		game.wave_enemies_spawned, game.wave_enemies_defeated, game.wave_trees_spawned, game.wave_crates_collected,
		enemy_health, dps, ttk,
		elapsed - wave_start,
	])

func _finish(reason: String) -> void:
	finished = true
	print("FIN  %s | oleada %d | nivel %d | hp %d/%d | armas %d | mat %d | t=%.0fs" % [
		reason, game.wave_number, player.level, player.health, player.max_health,
		player.weapon_count(), player.materials, elapsed,
	])
	quit()
