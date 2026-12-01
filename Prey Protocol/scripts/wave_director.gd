class_name WaveDirector
extends RefCounted

## Programa grupos de enemigos independientes dentro de cada oleada. Cada grupo
## conserva su propio reloj, de modo que perseguidores, tiradores y cargadores
## pueden superponerse sin depender de una única tirada aleatoria global.

var _groups: Array[Dictionary] = []

func begin_wave(wave: int, duration: float, first_minimum: int = 4, first_maximum: int = 5, first_delay: float = 1.0, first_interval: float = 3.0) -> void:
	_groups.clear()
	var schedule := _schedule_for(wave, duration)
	if wave == 1:
		schedule = [_group(&"chaser", first_minimum, first_maximum, first_delay, first_interval, duration - 1.0)]
	for template in schedule:
		var group := template.duplicate(true)
		group["next_time"] = float(group["start"])
		_groups.append(group)

func poll(elapsed: float) -> Array[Dictionary]:
	var due: Array[Dictionary] = []
	for group in _groups:
		var next_time := float(group["next_time"])
		var end_time := float(group["end"])
		if next_time > elapsed or next_time > end_time:
			continue
		due.append({
			"enemy_id": StringName(group["enemy_id"]),
			"count": randi_range(int(group["minimum"]), int(group["maximum"])),
		})
		group["next_time"] = next_time + float(group["interval"])
	return due

static func _group(enemy_id: StringName, minimum: int, maximum: int, start: float, interval: float, end: float) -> Dictionary:
	return {
		"enemy_id": enemy_id,
		"minimum": minimum,
		"maximum": maximum,
		"start": start,
		"interval": interval,
		"end": end,
	}

## Adaptación de la progresión de Crash Zone a los cinco roles propios de Prey
## Protocol. No copia su bestiario: conserva la enseñanza gradual de conductas.
static func _schedule_for(wave: int, duration: float) -> Array[Dictionary]:
	match clampi(wave, 1, 20):
		1: return [_group(&"chaser", 4, 5, 1.0, 3.0, duration - 1.0)]
		2: return [_group(&"swarm", 3, 4, 1.0, 3.0, duration - 1.0), _group(&"chaser", 4, 5, 10.0, 5.0, duration - 1.0)]
		3: return [_group(&"chaser", 5, 6, 1.0, 3.0, duration - 1.0), _group(&"swarm", 3, 4, 10.0, 7.0, duration - 1.0)]
		4: return [_group(&"shooter", 1, 2, 1.0, 6.0, duration - 1.0), _group(&"chaser", 5, 6, 4.0, 3.0, duration - 1.0), _group(&"charger", 1, 1, 18.0, 8.0, duration - 1.0)]
		5: return [_group(&"chaser", 6, 7, 1.0, 4.0, duration - 1.0), _group(&"swarm", 3, 4, 3.0, 5.0, duration - 1.0), _group(&"shooter", 1, 2, 25.0, 7.0, duration - 1.0)]
		6: return [_group(&"charger", 2, 3, 1.0, 6.0, duration - 1.0), _group(&"swarm", 3, 4, 3.0, 4.0, duration - 1.0), _group(&"chaser", 4, 5, 24.0, 6.0, duration - 1.0)]
		7: return [_group(&"chaser", 5, 6, 1.0, 3.0, duration - 1.0), _group(&"charger", 2, 3, 10.0, 7.0, duration - 1.0), _group(&"shooter", 1, 2, 30.0, 6.0, duration - 1.0)]
		8: return [_group(&"brute", 1, 2, 1.0, 10.0, duration - 1.0), _group(&"shooter", 1, 2, 2.0, 4.0, duration - 1.0), _group(&"chaser", 3, 4, 5.0, 6.0, duration - 1.0)]
		9: return [_group(&"swarm", 5, 6, 1.0, 3.0, duration - 1.0), _group(&"charger", 2, 3, 10.0, 5.0, duration - 1.0), _group(&"brute", 1, 2, 22.0, 10.0, duration - 1.0)]
		10: return [_group(&"chaser", 6, 7, 1.0, 3.0, duration - 1.0), _group(&"brute", 1, 2, 5.0, 10.0, duration - 1.0), _group(&"charger", 2, 2, 20.0, 6.0, duration - 1.0), _group(&"swarm", 4, 5, 30.0, 4.0, duration - 1.0)]
		11: return [_group(&"charger", 2, 3, 1.0, 6.0, duration - 1.0), _group(&"chaser", 3, 4, 3.0, 6.0, duration - 1.0), _group(&"swarm", 3, 4, 5.0, 4.0, duration - 1.0), _group(&"shooter", 2, 3, 25.0, 5.0, duration - 1.0)]
		12: return [_group(&"swarm", 7, 8, 1.0, 3.0, duration - 1.0), _group(&"charger", 2, 3, 5.0, 5.0, duration - 1.0), _group(&"brute", 1, 2, 15.0, 7.0, duration - 1.0), _group(&"chaser", 3, 4, 25.0, 4.0, duration - 1.0)]
		13: return [_group(&"brute", 2, 3, 1.0, 7.0, duration - 1.0), _group(&"shooter", 2, 3, 4.0, 7.0, duration - 1.0), _group(&"chaser", 4, 5, 8.0, 5.0, duration - 1.0), _group(&"charger", 1, 2, 30.0, 6.0, duration - 1.0)]
		14: return [_group(&"shooter", 2, 3, 1.0, 7.0, duration - 1.0), _group(&"brute", 2, 3, 2.0, 7.0, duration - 1.0), _group(&"chaser", 5, 6, 15.0, 5.0, duration - 1.0), _group(&"swarm", 3, 4, 22.0, 5.0, duration - 1.0)]
		15: return [_group(&"chaser", 6, 7, 1.0, 5.0, duration - 1.0), _group(&"brute", 2, 3, 2.0, 5.0, duration - 1.0), _group(&"shooter", 2, 2, 8.0, 4.0, duration - 1.0), _group(&"swarm", 3, 4, 12.0, 5.0, duration - 1.0), _group(&"charger", 1, 2, 20.0, 5.0, duration - 1.0)]
		16: return [_group(&"brute", 2, 3, 1.0, 6.0, duration - 1.0), _group(&"chaser", 5, 6, 5.0, 5.0, duration - 1.0), _group(&"charger", 2, 3, 20.0, 5.0, duration - 1.0), _group(&"shooter", 2, 3, 32.0, 5.0, duration - 1.0)]
		17: return [_group(&"charger", 3, 4, 1.0, 4.0, duration - 1.0), _group(&"shooter", 2, 3, 4.0, 7.0, duration - 1.0), _group(&"swarm", 4, 5, 7.0, 5.0, duration - 1.0), _group(&"brute", 2, 3, 30.0, 6.0, duration - 1.0), _group(&"chaser", 4, 5, 40.0, 5.0, duration - 1.0)]
		18: return [_group(&"charger", 4, 5, 1.0, 4.0, duration - 1.0), _group(&"brute", 2, 3, 4.0, 7.0, duration - 1.0), _group(&"shooter", 2, 3, 10.0, 5.0, duration - 1.0), _group(&"swarm", 4, 5, 20.0, 4.0, duration - 1.0), _group(&"chaser", 4, 5, 30.0, 4.0, duration - 1.0)]
		19: return [_group(&"chaser", 5, 6, 1.0, 2.0, duration - 1.0), _group(&"brute", 2, 3, 4.0, 4.0, duration - 1.0), _group(&"shooter", 2, 3, 10.0, 4.0, duration - 1.0), _group(&"charger", 2, 3, 15.0, 5.0, duration - 1.0), _group(&"swarm", 4, 5, 25.0, 4.0, duration - 1.0)]
		_: return [_group(&"chaser", 4, 5, 1.0, 5.0, 18.0), _group(&"brute", 1, 2, 10.0, 8.0, 35.0), _group(&"charger", 2, 3, 20.0, 8.0, 55.0), _group(&"shooter", 1, 2, 30.0, 9.0, duration - 1.0)]

