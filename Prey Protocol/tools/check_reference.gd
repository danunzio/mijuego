extends SceneTree

## Diagnóstico del arte de referencia.
## Uso:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path "Prey Protocol" \
##     --script res://tools/check_reference.gd
## Imprime el tipo de textura resuelto: ImageTexture indica lectura desde la
## biblioteca externa (reference_root) y CompressedTexture2D el espejo interno.

const SAMPLE: Array[String] = [
	"characters/soldier.png",
	"enemies/baby_alien.png",
	"weapons/pistol.png",
	"items/scope.png",
]

var started := false
var game: Node

func _process(_delta: float) -> bool:
	if started:
		return false
	started = true
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)

	_inspect("BIBLIOTECA EXTERNA (configuración actual)")
	if _first_class() != "ImageTexture":
		push_warning("La biblioteca externa no se está usando: revisar reference_root.")

	game._texture_cache.clear()
	game.use_reference_art = false
	_inspect("ESPEJO INTERNO (use_reference_art = false)")

	game._texture_cache.clear()
	game.use_reference_art = true
	game.reference_root = "C:/ruta/que/no/existe"
	_inspect("RUTA INVÁLIDA (debe caer al espejo)")

	game._texture_cache.clear()
	var missing: Texture2D = game._reference_texture("enemies/archivo_inexistente.png", null)
	print("ARCHIVO INEXISTENTE -> " + ("null (fallback correcto)" if missing == null else missing.get_class()))
	quit()
	return true

func _inspect(label: String) -> void:
	for path in SAMPLE:
		game._reference_texture(path, null)
	print("=== %s ===" % label)
	for key in game._texture_cache.keys():
		var texture: Texture2D = game._texture_cache[key]
		print("  %-28s %-20s %dx%d" % [key, texture.get_class(), texture.get_width(), texture.get_height()])
	print("  cache: %d entrada(s)" % game._texture_cache.size())

func _first_class() -> String:
	for key in game._texture_cache.keys():
		return (game._texture_cache[key] as Texture2D).get_class()
	return ""
