extends Control

## Menú principal. La interfaz se construye por código para mantener la escena
## mínima y evitar desincronizaciones entre .tscn y script.

const GAME_SCENE := "res://scenes/main.tscn"

const COLOR_BACKDROP := Color("121a21")
const COLOR_ACCENT := Color(0.35, 0.9, 1.0)
const COLOR_TEXT := Color(0.88, 0.92, 0.96)
const COLOR_MUTED := Color(0.55, 0.62, 0.69)

var _play_button: Button
var _continue_button: Button
var _settings_overlay: Control
var _volume_slider: HSlider
var _volume_value: Label
var _music_slider: HSlider
var _music_value: Label
var _fullscreen_check: CheckButton
var _screen_shake_check: CheckButton
var _settings_open: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = false
	_build_ui()
	_build_settings()
	var music := get_node_or_null("/root/MusicManager")
	if music:
		music.set_mode(&"menu")
	if _continue_button:
		_continue_button.grab_focus()
	else:
		_play_button.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if _settings_open:
		if event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			_close_settings()
		return
	if event.is_action_pressed("ui_accept"):
		# Marcar el evento primero: _start_run cambia de escena y deja al menú
		# fuera del árbol, con lo que get_viewport() pasaría a ser null.
		get_viewport().set_input_as_handled()
		if _continue_button and get_viewport().gui_get_focus_owner() == _continue_button:
			_continue_run()
		else:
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

	var animated_background := MenuBackground.new()
	add_child(animated_background)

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

	var save := get_node_or_null("/root/SaveData")
	if save and save.has_active_run():
		_continue_button = _make_button("CONTINUAR PARTIDA", true)
		_continue_button.pressed.connect(_continue_run)
		layout.add_child(_continue_button)

	_play_button = _make_button("NUEVA PARTIDA", _continue_button == null)
	_play_button.pressed.connect(_start_run)
	layout.add_child(_play_button)

	var settings_button := _make_button("AJUSTES", false)
	settings_button.pressed.connect(_open_settings)
	layout.add_child(settings_button)

	var quit_button := _make_button("SALIR", false)
	quit_button.pressed.connect(func() -> void: get_tree().quit())
	layout.add_child(quit_button)

	var spacer_bottom := Control.new()
	spacer_bottom.custom_minimum_size = Vector2(0.0, 22.0)
	layout.add_child(spacer_bottom)

	layout.add_child(_make_label(_progress_text(), 17, COLOR_MUTED, false))
	layout.add_child(_make_label("ENTER para jugar", 14, COLOR_MUTED, false))

func _build_settings() -> void:
	_settings_overlay = Control.new()
	_settings_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_settings_overlay.visible = false
	add_child(_settings_overlay)

	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.88)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_settings_overlay.add_child(dim)

	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(560.0, 0.0)
	panel.offset_left = -280.0
	panel.offset_right = 280.0
	panel.offset_top = -255.0
	panel.offset_bottom = 255.0
	panel.add_theme_stylebox_override("panel", _settings_panel_style())
	_settings_overlay.add_child(panel)

	var content := VBoxContainer.new()
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 24)
	panel.add_child(content)

	content.add_child(_make_label("AJUSTES", 40, COLOR_ACCENT, true))

	var volume_row := HBoxContainer.new()
	volume_row.alignment = BoxContainer.ALIGNMENT_CENTER
	volume_row.add_theme_constant_override("separation", 14)
	var volume_title := _make_label("VOLUMEN", 18, COLOR_MUTED, false)
	volume_title.custom_minimum_size = Vector2(130.0, 0.0)
	volume_row.add_child(volume_title)
	_volume_slider = HSlider.new()
	_volume_slider.min_value = 0.0
	_volume_slider.max_value = 1.0
	_volume_slider.step = 0.05
	_volume_slider.custom_minimum_size = Vector2(240.0, 28.0)
	_volume_slider.value = _current_volume()
	_volume_slider.value_changed.connect(_on_volume_changed)
	volume_row.add_child(_volume_slider)
	_volume_value = _make_label("%d%%" % roundi(_current_volume() * 100.0), 18, COLOR_TEXT, false)
	_volume_value.custom_minimum_size = Vector2(70.0, 0.0)
	volume_row.add_child(_volume_value)
	content.add_child(volume_row)

	var music_row := HBoxContainer.new()
	music_row.alignment = BoxContainer.ALIGNMENT_CENTER
	music_row.add_theme_constant_override("separation", 14)
	var music_title := _make_label("MÚSICA", 18, COLOR_MUTED, false)
	music_title.custom_minimum_size = Vector2(130.0, 0.0)
	music_row.add_child(music_title)
	_music_slider = HSlider.new()
	_music_slider.min_value = 0.0
	_music_slider.max_value = 1.0
	_music_slider.step = 0.05
	_music_slider.custom_minimum_size = Vector2(240.0, 28.0)
	_music_slider.value = _current_music_volume()
	_music_slider.value_changed.connect(_on_music_volume_changed)
	music_row.add_child(_music_slider)
	_music_value = _make_label("%d%%" % roundi(_current_music_volume() * 100.0), 18, COLOR_TEXT, false)
	_music_value.custom_minimum_size = Vector2(70.0, 0.0)
	music_row.add_child(_music_value)
	content.add_child(music_row)

	_fullscreen_check = CheckButton.new()
	_fullscreen_check.text = "PANTALLA COMPLETA"
	_fullscreen_check.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fullscreen_check.button_pressed = _current_fullscreen()
	_fullscreen_check.add_theme_font_size_override("font_size", 20)
	_fullscreen_check.add_theme_color_override("font_color", COLOR_TEXT)
	_fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	content.add_child(_fullscreen_check)

	_screen_shake_check = CheckButton.new()
	_screen_shake_check.text = "VIBRACIÓN DE PANTALLA"
	_screen_shake_check.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_screen_shake_check.button_pressed = _current_screen_shake()
	_screen_shake_check.add_theme_font_size_override("font_size", 20)
	_screen_shake_check.add_theme_color_override("font_color", COLOR_TEXT)
	_screen_shake_check.toggled.connect(_on_screen_shake_toggled)
	content.add_child(_screen_shake_check)

	var back_button := _make_button("VOLVER", false)
	back_button.pressed.connect(_close_settings)
	content.add_child(back_button)

func _settings_panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.05, 0.07, 0.99)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.3, 0.72, 0.85, 0.9)
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_left = 10
	style.corner_radius_bottom_right = 10
	style.content_margin_left = 32.0
	style.content_margin_right = 32.0
	style.content_margin_top = 28.0
	style.content_margin_bottom = 28.0
	return style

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

func _current_volume() -> float:
	var save := get_node_or_null("/root/SaveData")
	return float(save.master_volume) if save else 0.8

func _current_fullscreen() -> bool:
	var save := get_node_or_null("/root/SaveData")
	return bool(save.fullscreen) if save else true

func _current_music_volume() -> float:
	var save := get_node_or_null("/root/SaveData")
	return float(save.music_volume) if save else 0.45

func _current_screen_shake() -> bool:
	var save := get_node_or_null("/root/SaveData")
	return bool(save.screen_shake) if save else true

func _on_volume_changed(value: float) -> void:
	_volume_value.text = "%d%%" % roundi(value * 100.0)
	var save := get_node_or_null("/root/SaveData")
	if save:
		save.set_master_volume(value)

func _on_fullscreen_toggled(enabled: bool) -> void:
	var save := get_node_or_null("/root/SaveData")
	if save:
		save.set_fullscreen(enabled)

func _on_music_volume_changed(value: float) -> void:
	_music_value.text = "%d%%" % roundi(value * 100.0)
	var save := get_node_or_null("/root/SaveData")
	if save:
		save.set_music_volume(value)

func _on_screen_shake_toggled(enabled: bool) -> void:
	var save := get_node_or_null("/root/SaveData")
	if save:
		save.set_screen_shake(enabled)

func _open_settings() -> void:
	_settings_open = true
	_settings_overlay.visible = true
	if _volume_slider:
		_volume_slider.grab_focus()

func _close_settings() -> void:
	_settings_open = false
	_settings_overlay.visible = false
	_play_button.grab_focus()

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
	var save := get_node_or_null("/root/SaveData")
	if save:
		save.clear_active_run()
	get_tree().change_scene_to_file(GAME_SCENE)

func _continue_run() -> void:
	var save := get_node_or_null("/root/SaveData")
	if save == null or not save.has_active_run():
		return
	save.resume_requested = true
	get_tree().change_scene_to_file(GAME_SCENE)
