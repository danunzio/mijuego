class_name ArenaPreview
extends Control

## Vitrina del personaje con su arma para la sección ARENA del menú. Usa el
## rectángulo visible de cada textura, igual que el juego, para que el chibi y el
## rifle se vean al tamaño real y no rodeados de padding transparente.

@export var character_texture: Texture2D
@export var weapon_texture: Texture2D

var _time: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func _draw() -> void:
	var center := size * 0.5
	var bob := sin(_time * 2.1) * 3.5
	var breath := 1.0 + sin(_time * 2.1) * 0.006
	# Personaje
	_draw_fitted(character_texture, center + Vector2(-size.x * 0.08, bob), size.y * 0.66 * breath, 0.0)
	# Arma: a la derecha del personaje, a la altura del torso, apuntando a la derecha
	_draw_fitted(weapon_texture, center + Vector2(size.x * 0.16, -size.y * 0.06 + bob), 0.0, size.x * 0.46)

func _draw_fitted(texture: Texture2D, at: Vector2, target_height: float, target_width: float) -> void:
	if texture == null:
		return
	var used := TextureUtils.used_rect(texture)
	if used.size.x <= 0.0 or used.size.y <= 0.0:
		return
	var factor := (target_width / used.size.x) if target_width > 0.0 else (target_height / used.size.y)
	var origin := at - (used.position + used.size * 0.5) * factor
	draw_texture_rect(texture, Rect2(origin, texture.get_size() * factor), false)
