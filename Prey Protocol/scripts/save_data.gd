extends Node

## Progreso persistente entre partidas. Se guarda en user:// para no ensuciar
## el repositorio y sobrevivir a reinstalaciones de la build.

const SAVE_PATH := "user://progress.cfg"

var best_wave: int = 0
var runs: int = 0
var victories: int = 0
var master_volume: float = 0.8
var fullscreen: bool = true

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
	master_volume = float(config.get_value("settings", "master_volume", 0.8))
	fullscreen = bool(config.get_value("settings", "fullscreen", true))

func save_progress() -> void:
	var config := ConfigFile.new()
	config.set_value("progress", "best_wave", best_wave)
	config.set_value("progress", "runs", runs)
	config.set_value("progress", "victories", victories)
	config.set_value("settings", "master_volume", master_volume)
	config.set_value("settings", "fullscreen", fullscreen)
	config.save(SAVE_PATH)

func record_run(wave: int, victory: bool) -> void:
	runs += 1
	if victory:
		victories += 1
	best_wave = maxi(best_wave, wave)
	save_progress()

func set_master_volume(value: float) -> void:
	master_volume = clampf(value, 0.0, 1.0)
	apply_audio()
	save_progress()

func set_fullscreen(enabled: bool) -> void:
	fullscreen = enabled
	apply_screen()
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
	save_progress()
