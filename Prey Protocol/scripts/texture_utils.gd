class_name TextureUtils
extends RefCounted

## Devuelve el rectángulo opaco de una textura. El arte de referencia de Brotato
## trae mucho padding transparente; escalar por el lienzo completo hacía que el
## personaje se viera a la mitad del tamaño del sprite original.

static var _used_rect_cache: Dictionary = {}

static func used_rect(texture: Texture2D) -> Rect2:
	if texture == null:
		return Rect2()
	var key := texture.get_instance_id()
	if _used_rect_cache.has(key):
		return _used_rect_cache[key]
	var rect := Rect2(Vector2.ZERO, texture.get_size())
	var image := texture.get_image()
	if image and not image.is_empty():
		var used := image.get_used_rect()
		if used.size.x > 0 and used.size.y > 0:
			rect = used
	_used_rect_cache[key] = rect
	return rect
