extends SceneTree

var _frames := 0

func _initialize() -> void:
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)

func _process(_delta: float) -> bool:
	_frames += 1
	if _frames < 5:
		return false
	var image := root.get_viewport().get_texture().get_image()
	var path := "res://character_select_audit.png"
	var error := image.save_png(path)
	if error == OK:
		print("captura guardada: ", path)
		quit(0)
	else:
		printerr("no se pudo guardar la captura: ", error)
		quit(1)
	return true
