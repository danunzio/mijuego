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

const STAT_TOOLTIPS: Dictionary = {
	&"character": "El personaje define tus bonificaciones iniciales y tu arma de comienzo.",
	&"level": "Sube al recoger experiencia. Cada nivel concede una mejora al terminar la oleada.",
	&"health": "Daño que puedes recibir antes de perder la partida.",
	&"speed": "Velocidad de desplazamiento del personaje en píxeles por segundo.",
	&"damage": "Daño efectivo del arma principal después de aplicar bonificaciones.",
	&"crit": "Probabilidad de golpe crítico y multiplicador aplicado al daño.",
	&"armor": "Reduce el daño recibido por contacto y proyectiles enemigos.",
	&"luck": "Mejora las probabilidades relacionadas con objetos y recompensas.",
	&"trees": "Aumenta en 0,33 la cantidad esperada de árboles en cada comprobación de 10 segundos.",
	&"cadence": "Tiempo real entre disparos del arma principal. Un valor menor es mejor.",
	&"range": "Distancia máxima a la que el arma principal detecta objetivos.",
	&"weapons": "Puedes llevar hasta seis armas. Dos armas iguales del mismo tier se fusionan.",
	&"materials": "Oro disponible para comprar, mejorar y hacer reroll. Los materiales del suelo otorgan este oro y experiencia al recogerlos.",
}

var _character_ids: Array[StringName] = []
var _pause_previous_dimmer_visible: bool = false
var _pause_previous_stats_visible: bool = false
var _pause_previous_timeline_visible: bool = false
var _materials_pulse_tween: Tween
var _wave_announcement_tween: Tween
var _health_feedback_tween: Tween
var _last_health: int = -1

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
	%ShopRerollButton.pressed.connect(func() -> void: shop_reroll_requested.emit())
	stats_text.meta_hover_started.connect(_on_stat_hover_started)
	stats_text.meta_hover_ended.connect(_on_stat_hover_ended)
	get_viewport().gui_focus_changed.connect(_on_gui_focus_changed)
	_apply_text_outlines(self)
	# La tabla lateral necesita más densidad que el resto de la interfaz. El
	# contorno global de 4 px duplicaba la altura efectiva de cada fila.
	stats_text.add_theme_constant_override("outline_size", 2)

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
	experience_bar.max_value = player.experience_needed()
	experience_bar.value = player.experience
	level_label.text = "NIVEL %d" % player.level
	if player.pending_upgrades > 0:
		level_label.text += "  ·  %d MEJORA(S)" % player.pending_upgrades
	materials_label.text = "ORO  %d" % player.materials
	%BagLabel.text = "BOLSA  %d" % bag
	%BagRow.visible = bag > 0
	%MaterialsRow.tooltip_text = "Oro disponible para gastar. Lo obtenés al recoger los materiales verdes del suelo."
	%BagRow.tooltip_text = "Materiales no recogidos. Cada nuevo material recuperará +1 de esta bolsa hasta vaciarla."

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
	_materials_pulse_tween.tween_method(func(color: Color) -> void: materials_label.add_theme_color_override("font_color", color), Color("9dff83"), Color("f1f6fa"), 0.24)

func show_wave_intro(wave: int, elite: bool = false) -> void:
	if is_instance_valid(_wave_announcement_tween):
		_wave_announcement_tween.kill()
	var banner: Label = %WaveAnnouncement
	banner.text = "OLEADA %d" % wave
	if elite:
		banner.text += "  ·  ÉLITE"
		banner.add_theme_color_override("font_color", Color("ffbd45"))
	else:
		banner.add_theme_color_override("font_color", Color("f1f8ff"))
	banner.visible = true
	banner.modulate.a = 0.0
	banner.pivot_offset = banner.size * 0.5
	banner.scale = Vector2(0.72, 0.72)
	_wave_announcement_tween = create_tween()
	_wave_announcement_tween.tween_property(banner, "modulate:a", 1.0, 0.12)
	_wave_announcement_tween.parallel().tween_property(banner, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_wave_announcement_tween.tween_interval(0.52)
	_wave_announcement_tween.tween_property(banner, "modulate:a", 0.0, 0.22)
	_wave_announcement_tween.tween_callback(func() -> void: banner.visible = false)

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
	var title := "¡OLEADA SUPERADA!" if victory else "HAS SIDO DERROTADO"
	end_label.text = "%s\n\n%s\n\nR o ENTER para reiniciar" % [title, summary]
	dimmer.visible = true
	end_panel.visible = true

func show_victory(summary: String, wave: int) -> void:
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
	stats_text.text = "[table=2]"
	stats_text.text += _stat_row(&"character", "PERSONAJE", player.character_name, "f1f6fa")
	stats_text.text += _stat_row(&"level", "NIVEL", str(player.level), "55e6ff")
	stats_text.text += _stat_row(&"health", "VIDA", "%d / %d" % [player.health, player.max_health], "ff6b72")
	stats_text.text += _stat_row(&"speed", "VELOCIDAD", "%d px/s" % roundi(player.move_speed), "f1f6fa")
	stats_text.text += _stat_row(&"damage", "DAÑO", str(damage), "ffe36e")
	stats_text.text += _stat_row(&"crit", "CRÍTICO", "%d%% · ×%.1f" % [roundi(player.crit_chance * 100.0), player.crit_multiplier], "ffb02e")
	stats_text.text += _stat_row(&"armor", "ARMADURA", str(roundi(player.armor)), "8fb4dd")
	stats_text.text += _stat_row(&"luck", "SUERTE", str(roundi(player.luck)), "8ef0a8")
	stats_text.text += _stat_row(&"trees", "ÁRBOLES", str(player.tree_bonus), "79d66f")
	stats_text.text += _stat_row(&"cadence", "CADENCIA", "%.2f s" % cadence, "f1f6fa")
	stats_text.text += _stat_row(&"range", "ALCANCE", "%d px" % reach, "f1f6fa")
	stats_text.text += _stat_row(&"weapons", "ARMAS", "%d / 6" % guns, "55e6ff")
	stats_text.text += _stat_row(&"materials", "ORO", str(player.materials), "66ff8a")
	stats_text.text += "[/table]"
	%StatsWeaponsTitle.text = "ARMAS  %d / 6" % guns
	_rebuild_weapon_grid(player)

func _stat_row(id: StringName, label: String, value: String, value_color: String) -> String:
	# `right` crea un párrafo adicional dentro de la celda y duplicaba la altura
	# de cada fila. La segunda columna ya aporta separación suficiente.
	return "[cell][url=%s][color=#8d9aa5]%s[/color][/url][/cell][cell][url=%s][color=#%s]%s[/color][/url][/cell]" % [id, label, id, value_color, value]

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
		var badge := Button.new()
		badge.custom_minimum_size = Vector2(68.0, 46.0)
		badge.focus_mode = Control.FOCUS_NONE
		badge.mouse_default_cursor_shape = Control.CURSOR_HELP
		badge.add_theme_font_size_override("font_size", 10)
		if slot < weapon_nodes.size() and weapon_nodes[slot] is AutoGun:
			var gun := weapon_nodes[slot] as AutoGun
			# En 68 px, los nombres largos expulsaban el icono de la ranura. El
			# arsenal prioriza ahora la silueta y el tier; el tooltip conserva todo.
			badge.text = "T%d" % gun.tier
			badge.icon = gun.inventory_icon if gun.inventory_icon else gun.weapon_texture
			badge.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
			badge.expand_icon = true
			badge.tooltip_text = "%s\nDaño: %.1f · Cadencia: %.2f s\nAlcance: %d px · Tier %d" % [gun.display_name, gun.effective_damage(), gun.effective_interval(), roundi(gun.effective_range()), gun.tier]
		else:
			badge.text = "—"
			badge.disabled = true
			badge.tooltip_text = "Espacio de arma vacío"
		stats_weapons_grid.add_child(badge)

func _short_weapon_name(value: String) -> String:
	var clean := value.replace(" I", "").replace(" II", "").replace(" III", "").replace(" IV", "")
	return clean.left(11)

func show_wave_completed(wave: int) -> void:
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
	completion_panel.visible = false
	item_panel.visible = false
	upgrade_panel.visible = true
	stats_panel.visible = true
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
	_pause_previous_dimmer_visible = dimmer.visible
	_pause_previous_stats_visible = stats_panel.visible
	_pause_previous_timeline_visible = wave_timeline.visible
	update_stats(player)
	dimmer.visible = true
	pause_panel.visible = true
	stats_panel.visible = true
	wave_timeline.visible = true
	%ResumeButton.grab_focus()

func hide_pause() -> void:
	pause_panel.visible = false
	dimmer.visible = _pause_previous_dimmer_visible
	stats_panel.visible = _pause_previous_stats_visible
	wave_timeline.visible = _pause_previous_timeline_visible

func show_shop(wave: int, offers: Array[Dictionary], player: Player, purchased: Dictionary, reroll_cost: int) -> void:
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
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(column)
	var header := HBoxContainer.new()
	header.custom_minimum_size = Vector2(0, 72)
	header.add_theme_constant_override("separation", 10)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(header)
	var icon := TextureRect.new()
	icon.texture = offer.get("icon") as Texture2D
	icon.custom_minimum_size = Vector2(64, 64)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(icon)
	var heading := VBoxContainer.new()
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(heading)
	var title := Label.new()
	title.text = String(offer["title"])
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 17)
	title.add_theme_color_override("font_color", Color("f1f6fa"))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heading.add_child(title)
	var category := Label.new()
	category.text = "%s · %s" % [offer["rarity_name"], _shop_kind_name(StringName(offer["kind"]))]
	category.add_theme_font_size_override("font_size", 13)
	category.add_theme_color_override("font_color", offer["rarity_color"])
	category.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heading.add_child(category)
	var separator := HSeparator.new()
	separator.modulate = offer["rarity_color"]
	separator.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(separator)
	var description := Label.new()
	description.text = String(offer["description"])
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.size_flags_vertical = Control.SIZE_EXPAND_FILL
	description.add_theme_font_size_override("font_size", 14)
	description.add_theme_color_override("font_color", Color("d3dce3"))
	description.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(description)
	var action := Label.new()
	action.custom_minimum_size = Vector2(0, 58)
	action.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	action.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	action.add_theme_font_size_override("font_size", 18)
	action.add_theme_color_override("font_color", Color("66ff8a"))
	action.text = _shop_action_text(offer, was_purchased, player)
	action.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(action)
	button.add_child(margin)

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
	var action := "COMPRAR  ·  %d M" % int(offer["cost"])
	if _is_mergeable(offer, player):
		action += "\nFUSIONA"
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
	completion_panel.visible = false
	item_panel.visible = true
	stats_panel.visible = true
	dimmer.visible = true
	%ItemName.text = String(item["title"])
	%ItemDescription.text = String(item["description"])
	%ItemIcon.texture = item.get("icon") as Texture2D
	%ItemsRemaining.text = "%d caja(s) restante(s)" % remaining
	update_stats(player)
	%TakeItemButton.grab_focus()

func show_character_select(characters: Array[Dictionary]) -> void:
	hide_transition()
	_character_ids.clear()
	for child in %CharacterCards.get_children():
		child.queue_free()
	for index in characters.size():
		_character_ids.append(StringName(characters[index]["id"]))
		%CharacterCards.add_child(_build_character_card(characters[index], index))
	dimmer.visible = true
	character_select_panel.visible = true
	if %CharacterCards.get_child_count() > 0:
		%CharacterCards.get_child(0).grab_focus()

func _build_character_card(data: Dictionary, index: int) -> Button:
	var card := Button.new()
	card.custom_minimum_size = Vector2(300, 470)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.pressed.connect(_on_character_pressed.bind(index))
	var layout := VBoxContainer.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.offset_left = 16.0
	layout.offset_top = 16.0
	layout.offset_right = -16.0
	layout.offset_bottom = -16.0
	layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_theme_constant_override("separation", 10)
	var portrait := TextureRect.new()
	portrait.texture = data["texture"]
	portrait.custom_minimum_size = Vector2(0, 240)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.size_flags_vertical = Control.SIZE_EXPAND_FILL
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_child(portrait)
	var title := Label.new()
	title.text = String(data["name"])
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", data["color"])
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_child(title)
	var description := Label.new()
	description.text = String(data["description"])
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	description.add_theme_font_size_override("font_size", 14)
	description.size_flags_vertical = Control.SIZE_EXPAND_FILL
	description.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_child(description)
	card.add_child(layout)
	return card

func _on_character_pressed(index: int) -> void:
	if index < 0 or index >= _character_ids.size():
		return
	character_selected.emit(_character_ids[index])
