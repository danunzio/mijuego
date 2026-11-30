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

var _character_ids: Array[StringName] = []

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
	_apply_text_outlines(self)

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
	health_bar.max_value = player.max_health
	health_bar.value = player.health
	health_label.text = "%d / %d HP" % [player.health, player.max_health]
	experience_bar.max_value = player.experience_needed()
	experience_bar.value = player.experience
	level_label.text = "NIVEL %d" % player.level
	if player.pending_upgrades > 0:
		level_label.text += "  ·  %d MEJORA(S)" % player.pending_upgrades
	materials_label.text = "MATERIALES  %d" % player.materials
	if bag > 0:
		materials_label.text += "  ·  BOLSA %d" % bag

func update_crates(count: int) -> void:
	%CratesLabel.text = "CAJAS  %d" % count
	%CratesLabel.visible = count > 0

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
	stats_text.text = "[table=2][cell][color=#8d9aa5]PERSONAJE[/color][/cell][cell][right][color=#f1f6fa]%s[/color][/right][/cell]" % player.character_name
	stats_text.text += "[cell][color=#8d9aa5]NIVEL[/color][/cell][cell][right][color=#55e6ff]%d[/color][/right][/cell]" % player.level
	stats_text.text += "[cell][color=#8d9aa5]VIDA[/color][/cell][cell][right][color=#ff6b72]%d / %d[/color][/right][/cell]" % [player.health, player.max_health]
	stats_text.text += "[cell][color=#8d9aa5]VELOCIDAD[/color][/cell][cell][right]%d px/s[/right][/cell]" % roundi(player.move_speed)
	stats_text.text += "[cell][color=#8d9aa5]DAÑO PRINCIPAL[/color][/cell][cell][right][color=#ffe36e]%d[/color][/right][/cell]" % damage
	stats_text.text += "[cell][color=#8d9aa5]CRÍTICO[/color][/cell][cell][right][color=#ffb02e]%d%% · ×%.1f[/color][/right][/cell]" % [roundi(player.crit_chance * 100.0), player.crit_multiplier]
	stats_text.text += "[cell][color=#8d9aa5]ARMADURA[/color][/cell][cell][right][color=#8fb4dd]%d[/color][/right][/cell]" % roundi(player.armor)
	stats_text.text += "[cell][color=#8d9aa5]SUERTE[/color][/cell][cell][right][color=#8ef0a8]%d[/color][/right][/cell]" % roundi(player.luck)
	stats_text.text += "[cell][color=#8d9aa5]CADENCIA[/color][/cell][cell][right]%.2f s[/right][/cell]" % cadence
	stats_text.text += "[cell][color=#8d9aa5]ALCANCE[/color][/cell][cell][right]%d px[/right][/cell]" % reach
	stats_text.text += "[cell][color=#8d9aa5]ARMAS[/color][/cell][cell][right][color=#55e6ff]%d / 6[/color][/right][/cell]" % guns
	stats_text.text += "[cell][color=#8d9aa5]MATERIALES[/color][/cell][cell][right][color=#66ff8a]%d[/color][/right][/cell][/table]" % player.materials
	stats_text.tooltip_text = "Personaje: %s | Nivel: %d | Vida: %d/%d | Velocidad: %d | Daño: %d | Crítico: %d%% | Armadura: %d | Cadencia: %.2f | Alcance: %d | Armas: %d/6 | Materiales: %d" % [
		player.character_name,
		player.level,
		player.health,
		player.max_health,
		roundi(player.move_speed),
		damage,
		roundi(player.crit_chance * 100.0),
		roundi(player.armor),
		cadence,
		reach,
		guns,
		player.materials,
	]

func show_wave_completed(wave: int) -> void:
	dimmer.visible = true
	completion_panel.visible = true
	stats_panel.visible = true
	%CompletionLabel.text = "¡OLEADA %d COMPLETADA!" % wave

func show_upgrades(options: Array[Dictionary], pending: int = 1, materials: int = 0, reroll_cost: int = 1) -> void:
	completion_panel.visible = false
	item_panel.visible = false
	upgrade_panel.visible = true
	stats_panel.visible = true
	wave_timeline.visible = true
	%UpgradeTitle.text = "¡SUBIDA DE NIVEL!"
	%UpgradeSubtitle.text = "ELIGE UNA MEJORA PERMANENTE · %d PENDIENTE(S)" % pending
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
	update_stats(player)
	dimmer.visible = true
	pause_panel.visible = true
	stats_panel.visible = true
	wave_timeline.visible = true
	%ResumeButton.grab_focus()

func show_shop(wave: int, offers: Array[Dictionary], player: Player, purchased: Dictionary, reroll_cost: int) -> void:
	upgrade_panel.visible = false
	shop_panel.visible = true
	stats_panel.visible = true
	dimmer.visible = true
	wave_timeline.visible = false
	%ShopTitle.text = "TIENDA · OLEADA %d" % wave
	%ShopBalanceLabel.text = "◆  %d MATERIALES" % player.materials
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
