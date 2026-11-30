extends Node

## Progreso persistente entre partidas. Se guarda en user:// para no ensuciar
## el repositorio y sobrevivir a reinstalaciones de la build.

const SAVE_PATH := "user://progress.cfg"

var best_wave: int = 0
var runs: int = 0
var victories: int = 0

func _ready() -> void:
	load_progress()

func load_progress() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	best_wave = int(config.get_value("progress", "best_wave", 0))
	runs = int(config.get_value("progress", "runs", 0))
	victories = int(config.get_value("progress", "victories", 0))

func save_progress() -> void:
	var config := ConfigFile.new()
	config.set_value("progress", "best_wave", best_wave)
	config.set_value("progress", "runs", runs)
	config.set_value("progress", "victories", victories)
	config.save(SAVE_PATH)

func record_run(wave: int, victory: bool) -> void:
	runs += 1
	if victory:
		victories += 1
	best_wave = maxi(best_wave, wave)
	save_progress()

func reset() -> void:
	best_wave = 0
	runs = 0
	victories = 0
	save_progress()
