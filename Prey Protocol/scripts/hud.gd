class_name GameHUD
extends CanvasLayer

signal upgrade_selected(upgrade_id: StringName)
signal upgrade_reroll_requested
signal resume_requested
signal restart_requested
signal menu_requested
signal shop_purchase_requested(slot: int)
signal shop_reroll_requested
signal next_wave_requested
signal item_take_requested
signal victory_continue_requested
signal character_selected(character_id: StringName)

@onready var health_bar: ProgressBar = %HealthBar
@onready var experience_bar: ProgressBar = %ExperienceBar
@onready var health_label: Label = %HealthLabel
@onready var level_label: Label = %LevelLabel
@onready var materials_label: Label = %MaterialsLabel
@onready var wave_label: Label = %WaveLabel
@onready var time_label: Label = %TimeLabel
@onready var end_panel: PanelContainer = %EndPanel
@onready var end_label: Label = %EndLabel
@onready var dimmer: ColorRect = %Dimmer
@onready var completion_panel: PanelContainer = %CompletionPanel
@onready var upgrade_panel: PanelContainer = %UpgradePanel
@onready var upgrade_buttons: Array[Button] = [%UpgradeButton1, %UpgradeButton2, %UpgradeButton3, %UpgradeButton4]
@onready var stats_panel: PanelContainer = %StatsPanel
@onready var stats_text: RichTextLabel = %StatsText
@onready var pause_panel: PanelContainer = %PausePanel
@onready var shop_panel: PanelContainer = %ShopPanel
@onready var shop_buttons: Array[Button] = [%ShopButton1, %ShopButton2, %ShopButton3, %ShopButton4]
@onready var item_panel: PanelContainer = %ItemPanel
@onready var victory_panel: PanelContainer = %VictoryPanel
@onready var character_select_panel: PanelContainer = %CharacterSelectPanel
@onready var boss_panel: PanelContainer = %BossPanel
@onready var boss_bar: ProgressBar = %BossBar
@onready var wave_timeline: Control = %WaveTimeline
@onready var stats_weapons_grid: GridContainer = %StatsWeaponsGrid
@onready var health_meter: HudMeter = %HealthMeter
@onready var xp_meter: HudMeter = %XpMeter
@onready var arsenal_row: HBoxContainer = %ArsenalRow
@onready var wallet: PanelContainer = %Wallet
@onready var top_left: Control = $TopLeft
@onready var top_center: Control = $TopCenter
@onready var wave_sub: Label = %WaveAnnouncementSub
@onready var biome_flash: ColorRect = %BiomeFlash

const STAT_TOOLTIPS: Dictionary = {
	&"character": "El personaje define tus bonificaciones iniciales y tu arma de comienzo.",
	&"level": "Sube al recoger experiencia. Cada nivel concede una mejora al terminar la oleada.",
	&"health": "Daño que puedes recibir antes de perder la partida.",
	&"speed": "Velocidad de desplazamiento del personaje en píxeles por segundo.",
	&"damage": "Daño efectivo del arma principal después de aplicar bonificaciones.",
	&"crit": "Probabilidad de golpe crítico y multiplicador aplicado al daño.",
	&"armor": "Reduce el daño recibido por contacto y proyectiles enemigos.",
	&"dodge": "Probabilidad de evitar un golpe por completo. Máximo 60 %; un valor negativo cuenta como 0.",
	&"regen": "Vida que se recupera por segundo durante el combate. Se suma a la curación entre oleadas.",
	&"life_steal": "Probabilidad de recuperar 1 HP al acertar un enemigo. Tope 30 % y 0,25 s de cooldown.",
	&"harvest": "Materiales extra que se cobran al terminar cada oleada, antes de abrir la tienda.",
	&"luck": "Mejora las probabilidades relacionadas con objetos y recompensas.",
	&"trees": "Aumenta en 0,33 la cantidad esperada de árboles en cada comprobación de 10 segundos.",
	&"cadence": "Tiempo real entre disparos del arma principal. Un valor menor es mejor.",
	&"attack_speed": "Porcentaje aditivo de velocidad de ataque del arma principal. +100 % reduce el intervalo a la mitad; el piso es 0,08 s.",
	&"range": "Distancia máxima a la que el arma principal detecta objetivos.",
	&"weapons": "Puedes llevar hasta seis armas. Dos armas iguales del mismo tier se fusionan.",
	&"materials": "Oro disponible para comprar, mejorar y hacer reroll. Los materiales del suelo otorgan este oro y experiencia al recogerlos.",
	&"dps": "Daño por segundo estimado de todo el arsenal, sin contar críticos.",
}

var _character_ids: Array[StringName] = []
var _character_data: Array[Dictionary] = []
var _selected_character_index: int = 0
var _pause_previous_dimmer_visible: bool = false
var _pause_previous_stats_visible: bool = false
var _pause_previous_timeline_visible: bool = false
var _materials_pulse_tween: Tween
var _wave_announcement_tween: Tween
var _health_feedback_tween: Tween
var _health_ghost_tween: Tween
var _flash_tween: Tween
var _last_health: int = -1
var _arsenal_signature: String = ""
var _health_ratio: float = 1.0
var _low_health_overlay: ColorRect
var _low_health_material: ShaderMaterial
var _low_health_time: float = 0.0
const RARITY_NAMES: Array[String] = ["COMÚN", "RARA", "ÉPICA"]
const RARITY_COLORS: Array[Color] = [Color("9fe08a"), Color("62b6ff"), Color("c17dff")]

const SLOT_FILLED := Color(0.015, 0.03, 0.042, 0.9)
const SLOT_EDGE := Color(0.28, 0.38, 0.44, 0.9)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for index in upgrade_buttons.size():
		upgrade_buttons[index].pressed.connect(_on_upgrade_pressed.bind(index))
	%UpgradeRerollButton.pressed.connect(func() -> void: upgrade_reroll_requested.emit())
	for index in shop_buttons.size():
		shop_buttons[index].pressed.connect(_on_shop_pressed.bind(index))
	%ResumeButton.pressed.connect(func() -> void: resume_requested.emit())
	%RestartButton.pressed.connect(func() -> void: restart_requested.emit())
	%MenuButton.pressed.connect(func() -> void: menu_requested.emit())
	%NextWaveButton.pressed.connect(func() -> void: next_wave_requested.emit())
	%TakeItemButton.pressed.connect(func() -> void: item_take_requested.emit())
	%VictoryContinueButton.pressed.connect(func() -> void: victory_continue_requested.emit())
	%VictoryRestartButton.pressed.connect(func() -> void: restart_requested.emit())
	%StartRunButton.pressed.connect(_confirm_character_selection)
	%ShopRerollButton.pressed.connect(func() -> void: shop_reroll_requested.emit())
	stats_text.meta_hover_started.connect(_on_stat_hover_started)
	stats_text.meta_hover_ended.connect(_on_stat_hover_ended)
	get_viewport().gui_focus_changed.connect(_on_gui_focus_changed)
	_apply_text_outlines(self)
	_apply_identity()
	_style_actions()
	_build_stats_footer()
	_build_item_badge()
	_build_low_health_overlay()
	# La tabla lateral necesita más densidad que el resto de la interfaz. El
	# contorno global de 4 px duplicaba la altura efectiva de cada fila.
	stats_text.add_theme_constant_override("outline_size", 2)

## Jerarquía tipográfica: Chakra Petch para títulos y cifras, Barlow para
## texto corrido. Los tamaños viven acá para que el HUD no derive pantalla a
## pantalla.
func _apply_identity() -> void:
	_display(health_label, 13)
	_tint(health_label, UIKit.INK, 3)
	_display(level_label, 11)
	_tint(level_label, Color("8fa3b0"), 3)
	_display(wave_label, 12)
	_tint(wave_label, Color("b3c9d3"), 3)
	_display(time_label, 17)
	_tint(time_label, UIKit.INK, 4)
	_display(materials_label, 16)
	_tint(materials_label, Color("9dff83"), 3)
	_display(%BagLabel, 15)
	_display(%CratesLabel, 14)
	_display(%WaveAnnouncement, 36)
	_lift_outline(%WaveAnnouncement, 9)
	_display(%WaveAnnouncementSub, 14)
	_lift_outline(%WaveAnnouncementSub, 4)
	_display(%ShopTitle, 28)
	_display(%UpgradeTitle, 28)
	_display(%CompletionLabel, 28)
	_tint(%CompletionLabel, UIKit.ACCENT, 4)
	_display(%BossName, 15)
	_tint(%BossName, Color("d9b8ff"), 3)
	_display(%StatsWeaponsTitle, 13)
	_tint(%StatsWeaponsTitle, Color("8fa3b0"), 2)
	_display(%ItemFoundTitle, 28)
	_display(%ItemName, 22)
	_body(%ItemDescription, 15)
	_display(%EndLabel, 22)
	_body(%VictorySummary, 16)
	_display(%ShopBalanceLabel, 22)
	_tint(%ShopBalanceLabel, UIKit.GOLD, 3)
	_display_path("StatsPanel/StatsLayout/StatsTitle", 28)
	_display_path("PausePanel/PauseLayout/PauseTitle", 28)
	_display_path("CharacterSelectPanel/SelectLayout/SelectTitle", 28)
	_display_path("VictoryPanel/VictoryLayout/VictoryTitle", 28)
	_body(%ShopSubtitle, 15)
	_tint(%ShopSubtitle, UIKit.MUTED, 3)
	_body(%UpgradeSubtitle, 15)
	_tint(%UpgradeSubtitle, UIKit.MUTED, 3)
	_body_path("CharacterSelectPanel/SelectLayout/SelectSubtitle", 15)
	_body_path("PausePanel/PauseLayout/PauseHint", 15)
	_body(%ItemsRemaining, 14)
	_tint(%ItemsRemaining, UIKit.MUTED, 2)
	stats_text.add_theme_font_override("normal_font", UIKit.BODY)
	stats_text.add_theme_font_override("bold_font", UIKit.BODY_BOLD)
	%ShopWeaponsLabel.visible = false
	health_meter.segments = 0
	health_meter.accent = Color("ff5c68")
	xp_meter.show_ghost = false
	xp_meter.accent = UIKit.ACCENT

func _display(control: Control, font_size: int) -> void:
	if control:
		UIKit.display_font(control, font_size)

func _body(control: Control, font_size: int) -> void:
	if control:
		UIKit.body_font(control, font_size)

func _tint(control: Control, color: Color, outline: int) -> void:
	if control:
		UIKit.text_style(control, color, outline)

func _lift_outline(control: Control, size: int) -> void:
	if control:
		control.add_theme_constant_override("outline_size", size)

func _display_path(path: String, font_size: int) -> void:
	_display(get_node_or_null(path) as Control, font_size)

func _body_path(path: String, font_size: int) -> void:
	_body(get_node_or_null(path) as Control, font_size)

## Pie del panel de estadísticas: completa el espacio inferior con la leyenda
## de rarezas y una ayuda de interacción, en vez de dejar un bloque vacío.
func _build_item_badge() -> void:
	var layout := item_panel.get_node("ItemLayout") as VBoxContainer
	var badge := RarityBadge.new()
	badge.name = "ItemRarityBadge"
	badge.custom_minimum_size = Vector2(22.0, 22.0)
	badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	layout.add_child(badge)
	layout.move_child(badge, %ItemName.get_index())

func _build_stats_footer() -> void:
	var layout := stats_panel.get_node("StatsLayout") as VBoxContainer
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(spacer)
	var legend := HBoxContainer.new()
	legend.alignment = BoxContainer.ALIGNMENT_CENTER
	legend.add_theme_constant_override("separation", 9)
	for entry in [["COMÚN", 0, Color("9fe08a")], ["RARA", 1, Color("62b6ff")], ["ÉPICA", 2, Color("c17dff")]]:
		var chip := HBoxContainer.new()
		chip.add_theme_constant_override("separation", 4)
		var marker := RarityBadge.new()
		marker.setup(int(entry[1]))
		marker.custom_minimum_size = Vector2(9.0, 9.0)
		marker.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		chip.add_child(marker)
		var chip_label := Label.new()
		chip_label.text = String(entry[0])
		chip_label.add_theme_font_override("font", UIKit.BODY_MEDIUM)
		chip_label.add_theme_font_size_override("font_size", 11)
		chip_label.add_theme_color_override("font_color", entry[2])
		chip.add_child(chip_label)
		legend.add_child(chip)
	layout.add_child(legend)
	var hint := Label.new()
	hint.text = "PASA EL CURSOR SOBRE UNA ESTADÍSTICA"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_override("font", UIKit.BODY)
	hint.add_theme_font_size_override("font_size", 10)
	hint.add_theme_color_override("font_color", Color("5e747e"))
	layout.add_child(hint)

func _style_actions() -> void:
	_style_button(%ShopRerollButton, false, 16)
	_style_button(%UpgradeRerollButton, false, 16)
	_style_button(%NextWaveButton, true, 19)
	_style_button(%TakeItemButton, true, 17)
	_style_button(%VictoryContinueButton, true, 17)
	_style_button(%VictoryRestartButton, false, 16)
	_style_button(%ResumeButton, true, 17)
	_style_button(%RestartButton, false, 16)
	_style_button(%MenuButton, false, 16)

func _style_button(button: Button, primary: bool, font_size: int) -> void:
	var idle_fill := Color(0.045, 0.125, 0.155, 0.98) if primary else Color(0.018, 0.03, 0.04, 0.94)
	var idle_edge := UIKit.ACCENT if primary else Color(0.22, 0.3, 0.35, 0.9)
	var hover_fill := Color(0.07, 0.19, 0.22, 1.0) if primary else Color(0.04, 0.065, 0.08, 1.0)
	button.add_theme_font_override("font", UIKit.DISPLAY)
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", UIKit.ACCENT if primary else UIKit.INK)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_focus_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.add_theme_color_override("font_disabled_color", Color(0.44, 0.5, 0.55, 1.0))
	button.add_theme_stylebox_override("normal", _button_box(idle_fill, idle_edge))
	button.add_theme_stylebox_override("hover", _button_box(hover_fill, idle_edge.lightened(0.25)))
	button.add_theme_stylebox_override("focus", _button_box(hover_fill, UIKit.ACCENT))
	button.add_theme_stylebox_override("pressed", _button_box(hover_fill, Color.WHITE))
	button.add_theme_stylebox_override("disabled", _button_box(Color(0.014, 0.02, 0.026, 0.82), Color(0.13, 0.17, 0.2, 0.9)))

func _button_box(fill: Color, edge: Color) -> StyleBoxFlat:
	var box := UIKit.flat_box(fill, edge, 1, 6)
	box.content_margin_left = 12.0
	box.content_margin_right = 12.0
	box.content_margin_top = 8.0
	box.content_margin_bottom = 8.0
	return box

## Aviso de vida baja: viñeta roja pulsante que no tapa la acción. Reutiliza el
## shader de viñeta con un tinte propio y queda por debajo del HUD.
func _build_low_health_overlay() -> void:
	_low_health_overlay = ColorRect.new()
	_low_health_overlay.name = "LowHealthOverlay"
	_low_health_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_low_health_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_low_health_material = ShaderMaterial.new()
	_low_health_material.shader = load("res://shaders/vignette.gdshader")
	_low_health_material.set_shader_parameter("tint", Color(1.0, 0.16, 0.22, 1.0))
	_low_health_material.set_shader_parameter("inner", 0.52)
	_low_health_material.set_shader_parameter("strength", 0.0)
	_low_health_overlay.material = _low_health_material
	add_child(_low_health_overlay)
	move_child(_low_health_overlay, 0)

func _process(delta: float) -> void:
	if _low_health_material == null:
		return
	var danger := _health_ratio > 0.0 and _health_ratio <= 0.3
	if danger:
		_low_health_time += delta
		var pulse := 0.22 + 0.07 * sin(_low_health_time * 7.0)
		_low_health_material.set_shader_parameter("strength", pulse)
	else:
		_low_health_time = 0.0
		_low_health_material.set_shader_parameter("strength", 0.0)

func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	var index := -1
	if key.keycode >= KEY_1 and key.keycode <= KEY_4:
		index = int(key.keycode - KEY_1)
	if index >= 0:
		if upgrade_panel.visible and not upgrade_buttons[index].disabled:
			upgrade_buttons[index].pressed.emit()
			get_viewport().set_input_as_handled()
		elif shop_panel.visible and shop_buttons[index].visible and not shop_buttons[index].disabled:
			shop_buttons[index].pressed.emit()
			get_viewport().set_input_as_handled()
	elif key.keycode == KEY_R:
		if upgrade_panel.visible and not %UpgradeRerollButton.disabled:
			%UpgradeRerollButton.pressed.emit()
			get_viewport().set_input_as_handled()
		elif shop_panel.visible and not %ShopRerollButton.disabled:
			%ShopRerollButton.pressed.emit()
			get_viewport().set_input_as_handled()

func _on_gui_focus_changed(control: Control) -> void:
	if control is Button:
		get_tree().call_group("sfx", "play_ui_move")

## El texto por defecto se pierde sobre el piso y sobre los paneles claros.
## Un contorno oscuro en todos los controles resuelve la legibilidad sin
## depender de una tipografía externa.
func _apply_text_outlines(node: Node) -> void:
	if node is Label or node is RichTextLabel or node is Button:
		var control := node as Control
		control.add_theme_constant_override("outline_size", 4)
		control.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	for child in node.get_children():
		_apply_text_outlines(child)

func update_player(player: Player, bag: int = 0) -> void:
	if _last_health >= 0 and player.health != _last_health:
		_pulse_health(player.health > _last_health)
	_last_health = player.health
	health_bar.max_value = player.max_health
	health_bar.value = player.health
	health_label.text = "%d / %d HP" % [player.health, player.max_health]
	var health_ratio := clampf(float(player.health) / float(maxi(player.max_health, 1)), 0.0, 1.0)
	_health_ratio = health_ratio
	health_meter.ratio = health_ratio
	if health_ratio < health_meter.ghost:
		if is_instance_valid(_health_ghost_tween):
			_health_ghost_tween.kill()
		_health_ghost_tween = create_tween()
		_health_ghost_tween.tween_property(health_meter, "ghost", health_ratio, 0.42).set_delay(0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		health_meter.ghost = health_ratio
	experience_bar.max_value = player.experience_needed()
	experience_bar.value = player.experience
	xp_meter.ratio = clampf(float(player.experience) / float(maxi(player.experience_needed(), 1)), 0.0, 1.0)
	level_label.text = "NIVEL %d" % player.level
	if player.pending_upgrades > 0:
		level_label.text += "  ·  %d MEJORA(S)" % player.pending_upgrades
	materials_label.text = "ORO  %d" % player.materials
	_sync_arsenal(player)
	%BagLabel.text = "BOLSA  %d" % bag
	%BagRow.visible = bag > 0
	%MaterialsRow.tooltip_text = "Oro disponible para gastar. Lo obtenés al recoger los materiales verdes del suelo."
	%BagRow.tooltip_text = "Materiales no recogidos. Cada nuevo material recuperará +1 de esta bolsa hasta vaciarla."

## Repinta la tira de arsenal solo cuando cambia la composición. Seis iconos
## vectoriales mantienen la build visible durante el combate sin tapar la acción.
func _sync_arsenal(player: Player) -> void:
	var weapons := player.get_node("Weapons").get_children()
	var signature := ""
	for node in weapons:
		if node is AutoGun:
			signature += "%s:%d;" % [node.weapon_id, node.tier]
	if signature == _arsenal_signature:
		return
	_arsenal_signature = signature
	for child in arsenal_row.get_children():
		arsenal_row.remove_child(child)
		child.queue_free()
	for slot in 6:
		var holder := PanelContainer.new()
		holder.custom_minimum_size = Vector2(42.0, 42.0)
		holder.mouse_filter = Control.MOUSE_FILTER_PASS
		var filled := slot < weapons.size() and weapons[slot] is AutoGun
		var fill := SLOT_FILLED if filled else Color(0.012, 0.02, 0.028, 0.9)
		var edge := SLOT_EDGE if filled else Color(0.14, 0.19, 0.22, 0.65)
		holder.add_theme_stylebox_override("panel", UIKit.flat_box(fill, edge, 1, 5))
		holder.modulate = Color(1.0, 1.0, 1.0, 1.0)
		if filled:
			var gun := weapons[slot] as AutoGun
			var margin := MarginContainer.new()
			margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
			for side in ["left", "top", "right", "bottom"]:
				margin.add_theme_constant_override("margin_" + side, 4)
			var glyph := WeaponGlyph.new()
			glyph.setup(gun.glyph_style, gun.tier)
			glyph.show_tier = true
			glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
			margin.add_child(glyph)
			holder.add_child(margin)
			holder.tooltip_text = "%s\nTier %d · Daño %.1f · Cadencia %.2f s" % [
				gun.display_name, gun.tier, gun.effective_damage(), gun.effective_interval(),
			]
		else:
			var empty := Label.new()
			empty.text = "—"
			empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			empty.add_theme_font_size_override("font_size", 15)
			empty.add_theme_color_override("font_color", Color(0.3, 0.37, 0.41, 0.8))
			empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
			holder.add_child(empty)
			holder.tooltip_text = "Espacio de arma vacío"
		arsenal_row.add_child(holder)

func _set_combat_hud_visible(shown: bool) -> void:
	arsenal_row.visible = shown
	wallet.visible = shown
	top_left.visible = shown
	top_center.visible = shown

func _pulse_health(healed: bool) -> void:
	if is_instance_valid(_health_feedback_tween):
		_health_feedback_tween.kill()
	health_bar.pivot_offset = health_bar.size * 0.5
	health_bar.scale = Vector2.ONE * 1.08
	var feedback_color := Color("73ff8c") if healed else Color("ff5c68")
	health_label.add_theme_color_override("font_color", feedback_color)
	_health_feedback_tween = create_tween().set_parallel(true)
	_health_feedback_tween.tween_property(health_bar, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_health_feedback_tween.tween_method(func(color: Color) -> void: health_label.add_theme_color_override("font_color", color), feedback_color, Color("f1f6fa"), 0.28)

func update_crates(count: int) -> void:
	%CratesLabel.text = "CAJAS  %d" % count
	%CratesLabel.visible = count > 0

func pulse_materials(value: int = 1) -> void:
	if is_instance_valid(_materials_pulse_tween):
		_materials_pulse_tween.kill()
	%MaterialsRow.pivot_offset = %MaterialsRow.size * 0.5
	%MaterialsRow.scale = Vector2.ONE * (1.22 if value > 1 else 1.12)
	materials_label.add_theme_color_override("font_color", Color("9dff83"))
	_materials_pulse_tween = create_tween().set_parallel(true)
	_materials_pulse_tween.tween_property(%MaterialsRow, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_materials_pulse_tween.tween_method(func(color: Color) -> void: materials_label.add_theme_color_override("font_color", color), Color("b6ff9e"), Color("9dff83"), 0.24)

func show_wave_intro(wave: int, elite: bool = false, biome: String = "", biome_changed: bool = false, tint: Color = Color.WHITE, boss: bool = false) -> void:
	if is_instance_valid(_wave_announcement_tween):
		_wave_announcement_tween.kill()
	var banner: Label = %WaveAnnouncement
	var sub: Label = %WaveAnnouncementSub
	banner.visible = true
	sub.visible = true
	var sub_color := Color("93a3ae")
	var flash_color := tint
	var flash_strength := 0.0
	if boss:
		banner.text = "EL COLOSO"
		banner.add_theme_color_override("font_color", Color("c17dff"))
		sub.text = "OLEADA %d  ·  JEFE DE ARENA" % wave
		sub_color = Color("d9b8ff")
		flash_color = Color("c17dff")
		flash_strength = 0.14
	elif elite:
		banner.text = "OLEADA %d" % wave
		banner.add_theme_color_override("font_color", Color("ffbd45"))
		sub.text = "OLEADA DE ÉLITE"
		sub_color = Color("ffd27a")
		flash_color = Color("ffb02e")
		flash_strength = 0.1
	else:
		banner.text = "OLEADA %d" % wave
		banner.add_theme_color_override("font_color", Color("f1f8ff"))
		if biome_changed and not biome.is_empty():
			sub.text = "NUEVO BIOMA  ·  " + biome.to_upper()
			sub_color = UIKit.ACCENT
			flash_color = tint
			flash_strength = 0.075
		elif not biome.is_empty():
			sub.text = biome.to_upper()
			sub_color = Color("93a3ae")
		else:
			sub.visible = false
	sub.add_theme_color_override("font_color", sub_color)
	if flash_strength > 0.0:
		_screen_flash(flash_color, flash_strength)
	banner.modulate.a = 0.0
	banner.pivot_offset = banner.size * 0.5
	banner.scale = Vector2(0.72, 0.72)
	sub.modulate.a = 0.0
	_wave_announcement_tween = create_tween()
	_wave_announcement_tween.tween_property(banner, "modulate:a", 1.0, 0.12)
	_wave_announcement_tween.parallel().tween_property(banner, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if sub.visible:
		_wave_announcement_tween.parallel().tween_property(sub, "modulate:a", 1.0, 0.2).set_delay(0.06)
	_wave_announcement_tween.tween_interval(0.55)
	_wave_announcement_tween.tween_property(banner, "modulate:a", 0.0, 0.22)
	if sub.visible:
		_wave_announcement_tween.parallel().tween_property(sub, "modulate:a", 0.0, 0.22)
	_wave_announcement_tween.tween_callback(func() -> void:
		banner.visible = false
		sub.visible = false
	)

func _screen_flash(color: Color, strength: float) -> void:
	if is_instance_valid(_flash_tween):
		_flash_tween.kill()
	biome_flash.color = color
	biome_flash.modulate.a = 0.0
	_flash_tween = create_tween()
	_flash_tween.tween_property(biome_flash, "modulate:a", strength, 0.06)
	_flash_tween.tween_property(biome_flash, "modulate:a", 0.0, 0.5)

func update_wave(wave: int, time_left: float, biome: String = "", elite: bool = false) -> void:
	wave_label.text = "OLEADA %d" % wave
	if not biome.is_empty():
		wave_label.text += "  ·  " + biome
	if elite:
		wave_label.text += "  ·  ÉLITE"
		wave_label.add_theme_color_override("font_color", Color("ffb02e"))
	else:
		wave_label.remove_theme_color_override("font_color")
	time_label.text = "TIEMPO  %02d" % ceili(maxf(time_left, 0.0))
	wave_timeline.call("configure", wave, 20)

func show_result(victory: bool, summary: String) -> void:
	arsenal_row.visible = false
	wallet.visible = false
	var title := "¡OLEADA SUPERADA!" if victory else "HAS SIDO DERROTADO"
	end_label.text = "%s\n\n%s\n\nR o ENTER para reiniciar" % [title, summary]
	dimmer.visible = true
	end_panel.visible = true

func show_victory(summary: String, wave: int) -> void:
	arsenal_row.visible = false
	wallet.visible = false
	completion_panel.visible = false
	item_panel.visible = false
	upgrade_panel.visible = false
	shop_panel.visible = false
	pause_panel.visible = false
	dimmer.visible = true
	victory_panel.visible = true
	%VictoryTitle.text = "¡PROTOCOLO SUPERADO!"
	%VictorySummary.text = "OLEADA %d COMPLETADA\n\n%s" % [wave, summary]
	%VictoryContinueButton.grab_focus()

func show_boss(title: String, max_health: int) -> void:
	%BossName.text = title
	boss_bar.max_value = max_health
	boss_bar.value = max_health
	boss_panel.visible = true
	boss_panel.pivot_offset = boss_panel.size * 0.5
	boss_panel.modulate.a = 0.0
	boss_panel.scale = Vector2(0.92, 0.92)
	var entrance := create_tween().set_parallel(true)
	entrance.tween_property(boss_panel, "modulate:a", 1.0, 0.3)
	entrance.tween_property(boss_panel, "scale", Vector2.ONE, 0.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func update_boss(health: float, max_health: float) -> void:
	boss_bar.max_value = max_health
	boss_bar.value = maxf(health, 0.0)

func hide_boss() -> void:
	boss_panel.visible = false

func update_stats(player: Player) -> void:
	var guns := player.get_node("Weapons").get_child_count()
	var primary := player.primary_weapon()
	var damage := roundi(primary.effective_damage()) if primary else 0
	var cadence := primary.effective_interval() if primary else 0.0
	var reach := roundi(primary.effective_range()) if primary else 0
	var attack_speed := player.attack_speed_percent
	if primary:
		attack_speed += primary.attack_speed_percent
	stats_text.text = "[table=2]"
	stats_text.text += _stat_row(&"character", "PERSONAJE", player.character_name, "f1f6fa")
	stats_text.text += _stat_row(&"level", "NIVEL", str(player.level), "55e6ff")
	stats_text.text += _stat_row(&"health", "VIDA", "%d / %d" % [player.health, player.max_health], "ff6b72")
	stats_text.text += _stat_row(&"speed", "VELOCIDAD", "%d px/s" % roundi(player.move_speed), "f1f6fa")
	stats_text.text += _stat_row(&"damage", "DAÑO", str(damage), "ffe36e")
	stats_text.text += _stat_row(&"crit", "CRÍTICO", "%d%% · ×%.1f" % [roundi(player.crit_chance * 100.0), player.crit_multiplier], "ffb02e")
	stats_text.text += _stat_row(&"armor", "ARMADURA", str(roundi(player.armor)), "8fb4dd")
	stats_text.text += _stat_row(&"dodge", "ESQUIVA", "%d%%" % roundi(player.effective_dodge() * 100.0), "7ce0ff")
	stats_text.text += _stat_row(&"regen", "REGEN", "+%.1f/s" % player.health_regen, "6dff83")
	stats_text.text += _stat_row(&"life_steal", "ROBO VIDA", "%d%%" % roundi(player.effective_life_steal() * 100.0), "ff8fa3")
	stats_text.text += _stat_row(&"luck", "SUERTE", str(roundi(player.luck)), "8ef0a8")
	stats_text.text += _stat_row(&"trees", "ÁRBOLES", str(player.tree_bonus), "79d66f")
	stats_text.text += _stat_row(&"harvest", "COSECHA", "+%d" % maxi(player.harvest_bonus, 0), "8ef0a8")
	stats_text.text += _stat_row(&"cadence", "CADENCIA", "%.2f s" % cadence, "f1f6fa")
	stats_text.text += _stat_row(&"attack_speed", "VEL. ATAQUE", "%+d%%" % roundi(attack_speed * 100.0), "55e6ff")
	stats_text.text += _stat_row(&"range", "ALCANCE", "%d px" % reach, "f1f6fa")
	stats_text.text += _stat_row(&"weapons", "ARMAS", "%d / 6" % guns, "55e6ff")
	var dps := 0.0
	for node in player.get_node("Weapons").get_children():
		var gun := node as AutoGun
		if gun:
			dps += gun.effective_damage() / maxf(gun.effective_interval(), 0.01)
	stats_text.text += _stat_row(&"dps", "DPS", str(roundi(dps)), "ffe36e")
	stats_text.text += _stat_row(&"materials", "ORO", str(player.materials), "66ff8a")
	stats_text.text += "[/table]"
	%StatsWeaponsTitle.text = "ARMAS  %d / 6" % guns
	_rebuild_weapon_grid(player)

func _stat_row(id: StringName, label: String, value: String, value_color: String) -> String:
	# `right` crea un párrafo adicional dentro de la celda y duplicaba la altura
	# de cada fila. La segunda columna ya aporta separación suficiente.
	return "[cell][url=%s][color=#8d9aa5]%s[/color][/url][/cell][cell][url=%s][color=#%s]  %s[/color][/url][/cell]" % [id, label, id, value_color, value]

func _on_stat_hover_started(meta: Variant) -> void:
	stats_text.tooltip_text = String(STAT_TOOLTIPS.get(StringName(str(meta)), ""))
	stats_text.mouse_default_cursor_shape = Control.CURSOR_HELP

func _on_stat_hover_ended(_meta: Variant) -> void:
	stats_text.tooltip_text = "Pasa el cursor sobre una estadística para ver su función."
	stats_text.mouse_default_cursor_shape = Control.CURSOR_ARROW

func _rebuild_weapon_grid(player: Player) -> void:
	for child in stats_weapons_grid.get_children():
		stats_weapons_grid.remove_child(child)
		child.queue_free()
	var weapon_nodes := player.get_node("Weapons").get_children()
	for slot in 6:
		var holder := PanelContainer.new()
		holder.custom_minimum_size = Vector2(68.0, 44.0)
		holder.mouse_filter = Control.MOUSE_FILTER_PASS
		if slot < weapon_nodes.size() and weapon_nodes[slot] is AutoGun:
			var gun := weapon_nodes[slot] as AutoGun
			holder.add_theme_stylebox_override("panel", UIKit.flat_box(Color(0.02, 0.034, 0.045, 0.92), Color(0.3, 0.42, 0.48, 0.85), 1, 5))
			var row := HBoxContainer.new()
			row.alignment = BoxContainer.ALIGNMENT_CENTER
			row.add_theme_constant_override("separation", 3)
			row.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var glyph := WeaponGlyph.new()
			glyph.setup(gun.glyph_style, gun.tier)
			glyph.custom_minimum_size = Vector2(28, 28)
			glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(glyph)
			var tier_label := Label.new()
			tier_label.text = "T%d" % gun.tier
			UIKit.display_font(tier_label, 11)
			tier_label.add_theme_color_override("font_color", AutoGun.TIER_RING_COLORS[clampi(gun.tier, 1, 3)].lightened(0.2) if gun.tier > 1 else Color("8fa3b0"))
			tier_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(tier_label)
			holder.add_child(row)
			holder.tooltip_text = "%s\nDaño: %.1f · Cadencia: %.2f s\nAlcance: %d px · Tier %d" % [
				gun.display_name, gun.effective_damage(), gun.effective_interval(), roundi(gun.effective_range()), gun.tier,
			]
		else:
			holder.add_theme_stylebox_override("panel", UIKit.flat_box(Color(0.01, 0.018, 0.024, 0.5), Color(0.13, 0.17, 0.2, 0.7), 1, 5))
			var empty := Label.new()
			empty.text = "—"
			empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			empty.add_theme_color_override("font_color", Color(0.3, 0.37, 0.42, 0.85))
			empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
			holder.add_child(empty)
			holder.tooltip_text = "Espacio de arma vacío"
		stats_weapons_grid.add_child(holder)

func _short_weapon_name(value: String) -> String:
	var clean := value.replace(" I", "").replace(" II", "").replace(" III", "").replace(" IV", "")
	return clean.left(11)

func show_wave_completed(wave: int) -> void:
	arsenal_row.visible = false
	wallet.visible = false
	dimmer.visible = true
	completion_panel.visible = true
	stats_panel.visible = true
	%CompletionLabel.text = "¡OLEADA %d COMPLETADA!" % wave
	completion_panel.pivot_offset = completion_panel.size * 0.5
	completion_panel.scale = Vector2(0.78, 0.78)
	completion_panel.modulate.a = 0.0
	var completion_tween := create_tween().set_parallel(true)
	completion_tween.tween_property(completion_panel, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	completion_tween.tween_property(completion_panel, "modulate:a", 1.0, 0.14)

func show_upgrades(options: Array[Dictionary], pending: int = 1, materials: int = 0, reroll_cost: int = 1) -> void:
	arsenal_row.visible = false
	wallet.visible = false
	completion_panel.visible = false
	item_panel.visible = false
	upgrade_panel.visible = true
	stats_panel.visible = false
	wave_timeline.visible = true
	%UpgradeTitle.text = "¡SUBIDA DE NIVEL!"
	%UpgradeSubtitle.text = "ELIGE UNA MEJORA PERMANENTE · %d PENDIENTE(S)  ·  TECLAS 1–4" % pending
	for index in upgrade_buttons.size():
		var option: Dictionary = options[index]
		var button := upgrade_buttons[index]
		button.call("configure", option)
	%UpgradeRerollButton.text = "REROLL · %d M" % reroll_cost
	%UpgradeRerollButton.disabled = materials < reroll_cost
	upgrade_buttons[0].grab_focus()

func hide_transition() -> void:
	_set_combat_hud_visible(true)
	completion_panel.visible = false
	upgrade_panel.visible = false
	shop_panel.visible = false
	item_panel.visible = false
	pause_panel.visible = false
	victory_panel.visible = false
	character_select_panel.visible = false
	end_panel.visible = false
	boss_panel.visible = false
	stats_panel.visible = false
	wave_timeline.visible = false
	dimmer.visible = false

func show_pause(player: Player) -> void:
	wallet.visible = false
	arsenal_row.visible = false
	_pause_previous_dimmer_visible = dimmer.visible
	_pause_previous_stats_visible = stats_panel.visible
	_pause_previous_timeline_visible = wave_timeline.visible
	update_stats(player)
	dimmer.visible = true
	pause_panel.visible = true
	stats_panel.visible = true
	wave_timeline.visible = false
	%ResumeButton.grab_focus()

func hide_pause() -> void:
	_set_combat_hud_visible(true)
	pause_panel.visible = false
	dimmer.visible = _pause_previous_dimmer_visible
	stats_panel.visible = _pause_previous_stats_visible
	wave_timeline.visible = _pause_previous_timeline_visible

func show_shop(wave: int, offers: Array[Dictionary], player: Player, purchased: Dictionary, reroll_cost: int) -> void:
	arsenal_row.visible = false
	wallet.visible = false
	upgrade_panel.visible = false
	shop_panel.visible = true
	stats_panel.visible = true
	dimmer.visible = true
	wave_timeline.visible = false
	%ShopTitle.text = "TIENDA · OLEADA %d" % wave
	%ShopBalanceLabel.text = "◆  %d ORO" % player.materials
	%ShopWeaponsLabel.text = _weapon_inventory_text(player)
	%NextWaveButton.text = "COMENZAR OLEADA %d" % (wave + 1)
	for index in shop_buttons.size():
		var button := shop_buttons[index]
		if index >= offers.size():
			button.visible = false
			continue
		button.visible = true
		var offer: Dictionary = offers[index]
		var was_purchased: bool = purchased.has(index)
		button.text = ""
		button.disabled = _shop_offer_disabled(offer, was_purchased, player)
		button.icon = null
		button.tooltip_text = _shop_button_text(offer, was_purchased, player)
		_render_shop_card(button, offer, was_purchased, player)
		button.set_meta("slot", index)
	%ShopRerollButton.text = "REROLL · %d M" % reroll_cost
	%ShopRerollButton.disabled = player.materials < reroll_cost
	update_stats(player)
	var focused_offer := false
	for button in shop_buttons:
		if button.visible and not button.disabled:
			button.grab_focus()
			focused_offer = true
			break
	if not focused_offer:
		%NextWaveButton.grab_focus()

func _weapon_inventory_text(player: Player) -> String:
	var names: PackedStringArray = []
	for child in player.get_node("Weapons").get_children():
		var gun := child as AutoGun
		if gun:
			names.append(gun.display_name)
	return "ARMAS  %d / 6\n%s" % [player.weapon_count(), "  ·  ".join(names)]

func _render_shop_card(button: Button, offer: Dictionary, was_purchased: bool, player: Player) -> void:
	for child in button.get_children():
		button.remove_child(child)
		child.queue_free()
	var rarity_color: Color = offer["rarity_color"]
	var affordable := _shop_offer_affordable(offer, was_purchased, player)
	button.add_theme_stylebox_override("normal", _shop_card_style(rarity_color, false, false))
	button.add_theme_stylebox_override("hover", _shop_card_style(rarity_color, true, false))
	button.add_theme_stylebox_override("focus", _shop_card_style(rarity_color, true, false))
	button.add_theme_stylebox_override("pressed", _shop_card_style(rarity_color, true, false))
	button.add_theme_stylebox_override("disabled", _shop_card_style(rarity_color, false, true))
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 13)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(column)
	var header := HBoxContainer.new()
	header.custom_minimum_size = Vector2(0, 64)
	header.add_theme_constant_override("separation", 10)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(header)
	var icon_slot := CenterContainer.new()
	icon_slot.custom_minimum_size = Vector2(60, 60)
	icon_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_slot.add_child(_offer_icon(offer))
	header.add_child(icon_slot)
	var heading := VBoxContainer.new()
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_theme_constant_override("separation", 3)
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(heading)
	var title := Label.new()
	title.text = String(offer["title"])
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size = Vector2(0, 38)
	title.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UIKit.display_font(title, 14)
	UIKit.text_style(title, UIKit.INK, 3)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heading.add_child(title)
	var category_row := HBoxContainer.new()
	category_row.add_theme_constant_override("separation", 6)
	category_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badge := RarityBadge.new()
	badge.setup(int(offer["rarity"]))
	badge.custom_minimum_size = Vector2(13.0, 13.0)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	category_row.add_child(badge)
	var category := Label.new()
	category.text = "%s  ·  %s" % [offer["rarity_name"], _shop_kind_name(StringName(offer["kind"]))]
	UIKit.body_font(category, 12, true)
	UIKit.text_style(category, rarity_color, 2)
	category.mouse_filter = Control.MOUSE_FILTER_IGNORE
	category_row.add_child(category)
	heading.add_child(category_row)
	var separator := HSeparator.new()
	separator.modulate = Color(rarity_color, 0.55)
	separator.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(separator)
	var description := Label.new()
	description.text = String(offer["description"])
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UIKit.body_font(description, 14)
	UIKit.text_style(description, Color("d3dce3"), 2)
	description.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(description)
	var price_plate := PanelContainer.new()
	price_plate.custom_minimum_size = Vector2(0, 42)
	price_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var price_edge := Color(rarity_color, 0.45) if affordable else Color(0.16, 0.2, 0.23, 0.9)
	price_plate.add_theme_stylebox_override("panel", UIKit.flat_box(Color(0.01, 0.018, 0.026, 0.85), price_edge, 1, 5))
	var action := Label.new()
	action.text = _shop_action_text(offer, was_purchased, player)
	action.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	action.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UIKit.display_font(action, 16)
	UIKit.text_style(action, _shop_action_color(offer, was_purchased, player), 3)
	action.mouse_filter = Control.MOUSE_FILTER_IGNORE
	price_plate.add_child(action)
	column.add_child(price_plate)
	button.add_child(margin)

func _shop_card_style(rarity: Color, highlighted: bool, faded: bool) -> StyleBoxFlat:
	var background := Color(0.022, 0.036, 0.048, 0.97)
	var edge := rarity.darkened(0.45)
	if highlighted:
		background = Color(0.04, 0.062, 0.076, 0.99)
		edge = rarity
	elif faded:
		background = Color(0.012, 0.018, 0.024, 0.85)
		edge = Color(rarity.r, rarity.g, rarity.b, 0.28)
	return UIKit.flat_box(background, edge, 1 if faded else 2, 7)

func _offer_icon(offer: Dictionary) -> Control:
	var weapon := offer.get("weapon") as WeaponData
	if weapon != null:
		return _weapon_icon(weapon.glyph_style, int(offer.get("tier", 1)))
	var glyph_style := StringName(str(offer.get("glyph_style", offer.get("weapon_id", ""))))
	if glyph_style != &"":
		return _weapon_icon(glyph_style, 1)
	var item_id := StringName(str(offer.get("item_id", "")))
	if item_id != &"":
		var item_glyph := ItemGlyph.new()
		item_glyph.setup(item_id)
		item_glyph.custom_minimum_size = Vector2(56, 56)
		return item_glyph
	var texture := offer.get("icon") as Texture2D
	if texture != null:
		var view := TextureRect.new()
		view.texture = texture
		view.custom_minimum_size = Vector2(56, 56)
		view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return view
	var fallback := ItemGlyph.new()
	fallback.setup(&"overcharger")
	fallback.custom_minimum_size = Vector2(56, 56)
	return fallback

func _weapon_icon(style: StringName, weapon_tier: int) -> Control:
	var glyph := WeaponGlyph.new()
	glyph.setup(style, weapon_tier)
	glyph.show_tier = weapon_tier > 1
	glyph.custom_minimum_size = Vector2(56, 56)
	return glyph

func _shop_offer_affordable(offer: Dictionary, was_purchased: bool, player: Player) -> bool:
	if was_purchased:
		return false
	if StringName(offer["kind"]) == &"sell":
		return true
	return player.materials >= int(offer["cost"])

func _shop_action_color(offer: Dictionary, was_purchased: bool, player: Player) -> Color:
	if was_purchased:
		return Color(0.45, 0.52, 0.57, 1.0)
	if StringName(offer["kind"]) == &"sell":
		return UIKit.GOLD
	if player.materials < int(offer["cost"]):
		return UIKit.DANGER
	return UIKit.GOLD

func _shop_kind_name(kind: StringName) -> String:
	match kind:
		&"item": return "OBJETO"
		&"upgrade": return "SERVICIO"
		&"sell": return "VENTA"
		_: return "ARMA"

func _shop_action_text(offer: Dictionary, was_purchased: bool, player: Player) -> String:
	if was_purchased:
		return "COMPRADA"
	if StringName(offer["kind"]) == &"sell":
		return "VENDER  ·  +%d M" % int(offer["payout"])
	var cost := int(offer["cost"])
	if player.materials < cost:
		return "FALTAN  %d M" % (cost - player.materials)
	var action := "COMPRAR  ·  %d M" % cost
	if _is_mergeable(offer, player):
		action += "  ·  FUSIONA"
	elif StringName(offer["kind"]) == &"weapon" and player.weapon_count() >= 6:
		return "ARSENAL COMPLETO"
	return action

## Una compra fusiona si ya hay un arma del mismo id y tier.
func _is_mergeable(offer: Dictionary, player: Player) -> bool:
	var weapon := offer.get("weapon") as WeaponData
	if weapon == null:
		return false
	return player.find_mergeable(weapon.id, int(offer.get("tier", 1))) != null

func _shop_button_text(offer: Dictionary, was_purchased: bool, player: Player) -> String:
	var kind_name := "ARMA"
	match StringName(offer["kind"]):
		&"item":
			kind_name = "OBJETO"
		&"upgrade":
			kind_name = "SERVICIO"
		&"sell":
			kind_name = "VENTA"
	var action := "COMPRAR · %d M" % int(offer["cost"])
	if was_purchased:
		action = "COMPRADA"
	elif StringName(offer["kind"]) == &"sell":
		action = "VENDER · +%d M" % int(offer["payout"])
	elif _is_mergeable(offer, player):
		action += " · FUSIONA"
	return "%s\n%s · %s\n────────────\n%s\n\n%s" % [
		offer["title"], offer["rarity_name"], kind_name, offer["description"], action,
	]

func _shop_offer_disabled(offer: Dictionary, was_purchased: bool, player: Player) -> bool:
	if was_purchased:
		return true
	if offer.has("weapon_path") and player.get_node_or_null(offer["weapon_path"]) == null:
		return true
	var kind := StringName(offer["kind"])
	if kind == &"sell":
		return false
	if kind == &"weapon" and player.weapon_count() >= 6:
		# Con las seis armas ocupadas, la compra sigue habilitada si fusiona.
		if not _is_mergeable(offer, player):
			return true
	return player.materials < int(offer["cost"])

func _on_upgrade_pressed(index: int) -> void:
	var upgrade_id := StringName(upgrade_buttons[index].get_meta("upgrade_id"))
	upgrade_selected.emit(upgrade_id)

func _on_shop_pressed(index: int) -> void:
	shop_purchase_requested.emit(index)

func show_found_item(item: Dictionary, remaining: int, player: Player) -> void:
	arsenal_row.visible = false
	wallet.visible = false
	completion_panel.visible = false
	item_panel.visible = true
	stats_panel.visible = true
	dimmer.visible = true
	var rarity := clampi(int(item.get("rarity", 0)), 0, 2)
	%ItemFoundTitle.text = "%s  ·  OBJETO ENCONTRADO" % RARITY_NAMES[rarity]
	%ItemFoundTitle.add_theme_color_override("font_color", RARITY_COLORS[rarity])
	var badge := item_panel.get_node_or_null("ItemLayout/ItemRarityBadge") as RarityBadge
	if badge:
		badge.setup(rarity)
	%ItemName.text = String(item["title"])
	%ItemDescription.text = String(item["description"])
	_set_item_art(item)
	%ItemsRemaining.text = "%d caja(s) restante(s)" % remaining
	update_stats(player)
	%TakeItemButton.grab_focus()

## Si el PNG de referencia no existe, el panel muestra el icono vectorial del
## objeto en lugar de dejar un hueco.
func _set_item_art(item: Dictionary) -> void:
	var layout := item_panel.get_node("ItemLayout") as VBoxContainer
	var previous := layout.get_node_or_null("ItemFallbackIcon")
	if previous:
		layout.remove_child(previous)
		previous.queue_free()
	var texture := item.get("icon") as Texture2D
	%ItemIcon.visible = texture != null
	if texture:
		%ItemIcon.texture = texture
		return
	var glyph := ItemGlyph.new()
	glyph.name = "ItemFallbackIcon"
	glyph.setup(StringName(str(item.get("id", ""))))
	glyph.custom_minimum_size = Vector2(66.0, 66.0)
	glyph.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	layout.add_child(glyph)
	layout.move_child(glyph, %ItemIcon.get_index())

func show_character_select(characters: Array[Dictionary]) -> void:
	arsenal_row.visible = false
	wallet.visible = false
	hide_transition()
	_character_ids.clear()
	_character_data = characters.duplicate(true)
	_selected_character_index = 0
	for child in %CharacterCards.get_children():
		child.queue_free()
	for index in characters.size():
		_character_ids.append(StringName(characters[index]["id"]))
		%CharacterCards.add_child(_build_character_card(characters[index], index))
	dimmer.visible = true
	character_select_panel.visible = true
	_set_combat_hud_visible(false)
	if %CharacterCards.get_child_count() > 0:
		_select_character(0)
		%CharacterCards.get_child(0).grab_focus()

func _build_character_card(data: Dictionary, index: int) -> Button:
	var card := Button.new()
	card.custom_minimum_size = Vector2(138, 176)
	card.toggle_mode = true
	card.add_theme_stylebox_override("normal", UIKit.flat_box(Color(0.018, 0.03, 0.04, 0.97), Color(0.2, 0.3, 0.35, 0.9), 1, 8))
	card.add_theme_stylebox_override("hover", UIKit.flat_box(Color(0.035, 0.06, 0.075, 0.99), UIKit.ACCENT, 2, 8))
	card.add_theme_stylebox_override("focus", UIKit.flat_box(Color(0.035, 0.06, 0.075, 0.99), UIKit.ACCENT, 2, 8))
	card.add_theme_stylebox_override("pressed", UIKit.flat_box(Color(0.05, 0.08, 0.095, 1.0), UIKit.ACCENT, 2, 8))
	card.pressed.connect(_select_character.bind(index))
	card.focus_entered.connect(_select_character.bind(index))
	var layout := VBoxContainer.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.offset_left = 8.0
	layout.offset_top = 8.0
	layout.offset_right = -8.0
	layout.offset_bottom = -8.0
	layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_theme_constant_override("separation", 4)
	var portrait := TextureRect.new()
	portrait.texture = data["texture"]
	portrait.custom_minimum_size = Vector2(0, 102)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.size_flags_vertical = Control.SIZE_EXPAND_FILL
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_child(portrait)
	var title := Label.new()
	title.text = String(data["name"])
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIKit.display_font(title, 15)
	title.add_theme_color_override("font_color", data["color"])
	title.add_theme_constant_override("outline_size", 3)
	title.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_child(title)
	var record := Label.new()
	var card_best_level := int(data.get("best_level", 0))
	record.text = "NIVEL %d" % card_best_level if card_best_level > 0 else "SIN REGISTRO"
	record.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	record.add_theme_font_override("font", UIKit.BODY_MEDIUM)
	record.add_theme_font_size_override("font_size", 10)
	record.add_theme_color_override("font_color", Color("f0c75e") if card_best_level > 0 else Color("71808a"))
	record.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_child(record)
	var description := Label.new()
	description.text = String(data["description"])
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	description.add_theme_font_size_override("font_size", 14)
	description.size_flags_vertical = Control.SIZE_EXPAND_FILL
	description.add_theme_font_override("font", UIKit.BODY)
	description.add_theme_font_size_override("font_size", 14)
	description.add_theme_color_override("font_color", Color("b7c7d0"))
	description.mouse_filter = Control.MOUSE_FILTER_IGNORE
	description.visible = false
	layout.add_child(description)
	var weapon := data.get("weapon", {}) as Dictionary
	var weapon_name := String(weapon.get("name", ""))
	if not weapon_name.is_empty():
		var rule := ColorRect.new()
		rule.custom_minimum_size = Vector2(0.0, 1.0)
		rule.color = Color(data["color"] as Color, 0.3)
		rule.visible = false
		layout.add_child(rule)
		var kit := Label.new()
		kit.text = "ARMA INICIAL  ·  %s" % weapon_name
		kit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		kit.add_theme_font_override("font", UIKit.BODY_MEDIUM)
		kit.add_theme_font_size_override("font_size", 11)
		kit.add_theme_color_override("font_color", Color("93a7b1"))
		kit.mouse_filter = Control.MOUSE_FILTER_IGNORE
		kit.visible = false
		layout.add_child(kit)
	var select := Label.new()
	select.text = "SELECCIONAR"
	select.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIKit.display_font(select, 14)
	select.add_theme_color_override("font_color", UIKit.ACCENT)
	select.mouse_filter = Control.MOUSE_FILTER_IGNORE
	select.visible = false
	layout.add_child(select)
	card.add_child(layout)
	return card

func _select_character(index: int) -> void:
	if index < 0 or index >= _character_ids.size():
		return
	_selected_character_index = index
	for card_index in %CharacterCards.get_child_count():
		var card := %CharacterCards.get_child(card_index) as Button
		if card:
			card.button_pressed = card_index == index
	var data := _character_data[index]
	%SelectedName.text = String(data["name"])
	%SelectedName.add_theme_color_override("font_color", data["color"] as Color)
	%SelectedPortrait.texture = data.get("texture") as Texture2D
	%SelectedDescription.text = String(data["description"])
	var best_level := int(data.get("best_level", 0))
	var best_wave := int(data.get("best_wave", 0))
	%SelectedProgress.text = "NIVEL MÁXIMO  %s   ·   MEJOR OLEADA  %s" % [
		str(best_level) if best_level > 0 else "—",
		str(best_wave) if best_wave > 0 else "—",
	]
	%SelectedStats.text = "[table=2][cell][color=#8d9aa5]VIDA[/color][/cell][cell][right]%d HP[/right][/cell][cell][color=#8d9aa5]VELOCIDAD[/color][/cell][cell][right]%d px/s[/right][/cell][cell][color=#8d9aa5]DAÑO INICIAL[/color][/cell][cell][right]%.1f[/right][/cell][cell][color=#8d9aa5]CADENCIA[/color][/cell][cell][right]%.2f s[/right][/cell][cell][color=#8d9aa5]ALCANCE[/color][/cell][cell][right]%d px[/right][/cell][/table]" % [
		int(data.get("health", 10)), int(data.get("speed", 300)), float(data.get("damage", 1.0)),
		float(data.get("cadence", 0.4)), roundi(float(data.get("range", 250.0))),
	]
	var weapon := data.get("weapon", {}) as Dictionary
	%SelectedWeapon.text = "%s\n%s" % [weapon.get("name", "SIN ARMA"), weapon.get("description", "")]

func _confirm_character_selection() -> void:
	if _selected_character_index < 0 or _selected_character_index >= _character_ids.size():
		return
	character_selected.emit(_character_ids[_selected_character_index])
