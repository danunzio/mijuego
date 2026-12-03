extends Node

## Progreso persistente entre partidas. Se guarda en user:// para no ensuciar
## el repositorio y sobrevivir a reinstalaciones de la build.

const SAVE_PATH := "user://progress.cfg"

var best_wave: int = 0
var runs: int = 0
var victories: int = 0
var character_best_waves: Dictionary = {}
var character_best_levels: Dictionary = {}
var master_volume: float = 0.8
var music_volume: float = 0.45
var fullscreen: bool = true
var screen_shake: bool = true
## false = disparo automático al enemigo más cercano (por defecto).
## true = el arma apunta al mouse y sólo dispara con click.
var manual_aim: bool = false
var active_run: Dictionary = {}
var resume_requested: bool = false

func _ready() -> void:
	load_progress()
	apply_audio()
	apply_screen()

func load_progress() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	best_wave = int(config.get_value("progress", "best_wave", 0))
	runs = int(config.get_value("progress", "runs", 0))
	victories = int(config.get_value("progress", "victories", 0))
	character_best_waves = config.get_value("progress", "character_best_waves", {}) as Dictionary
	character_best_levels = config.get_value("progress", "character_best_levels", {}) as Dictionary
	master_volume = float(config.get_value("settings", "master_volume", 0.8))
	music_volume = float(config.get_value("settings", "music_volume", 0.45))
	fullscreen = bool(config.get_value("settings", "fullscreen", true))
	screen_shake = bool(config.get_value("settings", "screen_shake", true))
	manual_aim = bool(config.get_value("settings", "manual_aim", false))
	active_run = config.get_value("run", "active", {}) as Dictionary

func save_progress() -> void:
	var config := ConfigFile.new()
	config.set_value("progress", "best_wave", best_wave)
	config.set_value("progress", "runs", runs)
	config.set_value("progress", "victories", victories)
	config.set_value("progress", "character_best_waves", character_best_waves)
	config.set_value("progress", "character_best_levels", character_best_levels)
	config.set_value("settings", "master_volume", master_volume)
	config.set_value("settings", "music_volume", music_volume)
	config.set_value("settings", "fullscreen", fullscreen)
	config.set_value("settings", "screen_shake", screen_shake)
	config.set_value("settings", "manual_aim", manual_aim)
	config.set_value("run", "active", active_run)
	config.save(SAVE_PATH)

func save_active_run(state: Dictionary) -> void:
	active_run = state.duplicate(true)
	save_progress()

func clear_active_run() -> void:
	active_run.clear()
	resume_requested = false
	save_progress()

func has_active_run() -> bool:
	return not active_run.is_empty()

func record_run(wave: int, victory: bool, character_id: StringName = &"", character_level: int = 1) -> void:
	runs += 1
	if victory:
		victories += 1
	best_wave = maxi(best_wave, wave)
	_update_character_progress(character_id, wave, character_level)
	save_progress()

func update_character_progress(character_id: StringName, wave: int, character_level: int) -> void:
	_update_character_progress(character_id, wave, character_level)
	save_progress()

func _update_character_progress(character_id: StringName, wave: int, character_level: int) -> void:
	if character_id.is_empty():
		return
	var key := String(character_id)
	character_best_waves[key] = maxi(int(character_best_waves.get(key, 0)), wave)
	character_best_levels[key] = maxi(int(character_best_levels.get(key, 0)), character_level)

func best_wave_for(character_id: StringName) -> int:
	return int(character_best_waves.get(String(character_id), 0))

func best_level_for(character_id: StringName) -> int:
	return int(character_best_levels.get(String(character_id), 0))

func set_master_volume(value: float) -> void:
	master_volume = clampf(value, 0.0, 1.0)
	apply_audio()
	save_progress()

func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	var music := get_node_or_null("/root/MusicManager")
	if music:
		music.set_volume(music_volume)
	save_progress()

func set_fullscreen(enabled: bool) -> void:
	fullscreen = enabled
	apply_screen()
	save_progress()

func set_screen_shake(enabled: bool) -> void:
	screen_shake = enabled
	save_progress()

func set_manual_aim(enabled: bool) -> void:
	manual_aim = enabled
	save_progress()

func apply_audio() -> void:
	var bus := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(master_volume, 0.001)))

func apply_screen() -> void:
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	)

func reset() -> void:
	best_wave = 0
	runs = 0
	victories = 0
	character_best_waves.clear()
	character_best_levels.clear()
	save_progress()
