extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	await process_frame

	var hud := game.get_node("HUD")
	var cards := hud.get_node("%CharacterCards") as GridContainer
	var initial_name := String(hud.get_node("%SelectedName").text)
	hud._select_character(1)
	var selected_name := String(hud.get_node("%SelectedName").text)
	var selected_progress := String(hud.get_node("%SelectedProgress").text)
	var selected_stats := String(hud.get_node("%SelectedStats").text)

	var save := root.get_node("SaveData")
	var previous_waves: Dictionary = save.character_best_waves.duplicate(true)
	var previous_levels: Dictionary = save.character_best_levels.duplicate(true)
	save._update_character_progress(&"scout", 7, 9)
	var progress_ok: bool = save.best_wave_for(&"scout") >= 7 and save.best_level_for(&"scout") >= 9
	save.character_best_waves = previous_waves
	save.character_best_levels = previous_levels

	var ui_ok: bool = cards.get_child_count() == 3 and not initial_name.is_empty() and selected_name == "EXPLORADOR"
	ui_ok = ui_ok and selected_progress.contains("MEJOR OLEADA") and selected_stats.contains("VELOCIDAD")
	print("CHARACTER_SELECTION_TEST cards=%d initial=%s selected=%s ui=%s progress=%s" % [
		cards.get_child_count(), initial_name, selected_name, ui_ok, progress_ok,
	])
	quit(0 if ui_ok and progress_ok else 1)
