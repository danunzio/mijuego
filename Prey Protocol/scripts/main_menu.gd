extends Control

## Menú principal. La interfaz se construye por código para mantener la escena
## mínima y evitar desincronizaciones entre .tscn y script.

const GAME_SCENE := "res://scenes/main.tscn"

const COLOR_BACKDROP := Color("121a21")
const COLOR_ACCENT := Color(0.35, 0.9, 1.0)
const COLOR_TEXT := Color(0.88, 0.92, 0.96)
const COLOR_MUTED := Color(0.55, 0.62, 0.69)

var _play_button: Button

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = false
	_build_ui()
	_play_button.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		# Marcar el evento primero: _start_run cambia de escena y deja al menú
		# fuera del árbol, con lo que get_viewport() pasaría a ser null.
		get_viewport().set_input_as_handled()
		_start_run()

func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = COLOR_BACKDROP
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)

	var vignette := ColorRect.new()
	vignette.material = _vignette_material()
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vignette)

	var layout := VBoxContainer.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	layout.custom_minimum_size = Vector2(520.0, 0.0)
	layout.offset_left = -260.0
	layout.offset_right = 260.0
	layout.offset_top = -220.0
	layout.offset_bottom = 220.0
	layout.alignment = BoxContainer.ALIGNMENT_CENTER
	layout.add_theme_constant_override("separation", 18)
	add_child(layout)

	layout.add_child(_make_label("PREY PROTOCOL", 62, COLOR_ACCENT, true))
	layout.add_child(_make_label("Sobreviví a la cacería", 20, COLOR_MUTED, false))

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0.0, 26.0)
	layout.add_child(spacer)

	_play_button = _make_button("JUGAR", true)
	_play_button.pressed.connect(_start_run)
	layout.add_child(_play_button)

	var quit_button := _make_button("SALIR", false)
	quit_button.pressed.connect(func() -> void: get_tree().quit())
	layout.add_child(quit_button)

	var spacer_bottom := Control.new()
	spacer_bottom.custom_minimum_size = Vector2(0.0, 22.0)
	layout.add_child(spacer_bottom)

	layout.add_child(_make_label(_progress_text(), 17, COLOR_MUTED, false))
	layout.add_child(_make_label("ENTER para jugar", 14, COLOR_MUTED, false))

func _progress_text() -> String:
	# Se accede por ruta y no por identificador: así el menú también funciona en
	# contextos sin autoloads (pruebas headless, capturas con --script).
	var save := get_node_or_null("/root/SaveData")
	if save == null or int(save.runs) <= 0:
		return "Todavía no completaste una partida"
	return "Mejor oleada  %d   ·   Partidas  %d   ·   Victorias  %d" % [
		int(save.best_wave),
		int(save.runs),
		int(save.victories),
	]

func _make_label(text: String, font_size: int, color: Color, bold: bool) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("outline_size", 6 if bold else 4)
	label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	return label

func _make_button(text: String, primary: bool) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(460.0, 62.0)
	button.add_theme_font_size_override("font_size", 26)
	button.add_theme_color_override("font_color", COLOR_TEXT)
	button.add_theme_constant_override("outline_size", 4)
	button.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	button.add_theme_stylebox_override("normal", _button_style(primary, false))
	button.add_theme_stylebox_override("hover", _button_style(primary, true))
	button.add_theme_stylebox_override("focus", _button_style(primary, true))
	button.add_theme_stylebox_override("pressed", _button_style(primary, true))
	return button

func _button_style(primary: bool, highlight: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	if primary:
		style.bg_color = Color(0.08, 0.16, 0.2, 0.98) if not highlight else Color(0.12, 0.28, 0.34, 1.0)
		style.border_color = COLOR_ACCENT if highlight else Color(0.28, 0.62, 0.72, 1.0)
	else:
		style.bg_color = Color(0.06, 0.08, 0.1, 0.96) if not highlight else Color(0.1, 0.14, 0.17, 1.0)
		style.border_color = Color(0.2, 0.26, 0.31, 1.0) if not highlight else Color(0.4, 0.48, 0.55, 1.0)
	return style

func _vignette_material() -> ShaderMaterial:
	var shader := load("res://shaders/vignette.gdshader") as Shader
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("strength", 0.65)
	material.set_shader_parameter("inner", 0.35)
	return material

func _start_run() -> void:
	get_tree().change_scene_to_file(GAME_SCENE)
