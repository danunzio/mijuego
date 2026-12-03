class_name WeaponData
extends Resource

## Definición de un arma. Vive en un .tres para poder agregar contenido sin
## tocar código: stats, identidad de fusión y presentación salen del mismo dato.

const MAX_TIER: int = 4
const TIER_NAMES: Array[String] = ["", "I", "II", "III", "IV"]
const TIER_DAMAGE_FACTOR: Array[float] = [1.0, 2.0, 4.0, 8.0]

## Los saves anteriores guardaban el arma inicial del Explorador con el id de
## su estilo ("repeater"); el id canónico de la SMG es "smg".
const ID_ALIASES: Dictionary = {&"repeater": &"smg"}

@export var id: StringName = &""
@export var title: String = ""
@export var description: String = ""
@export var cost: int = 6
@export var damage: float = 1.0
@export var interval: float = 0.4
@export var attack_range: float = 250.0
@export_range(1, 4) var tier: int = 1
@export var reference_path: String = ""
@export var icon_path: String = ""
## Textura propia del arma, para armas iniciales con arte local.
@export var texture: Texture2D

@export_category("Presentation")
@export var style: StringName = &"sidearm"
@export var glyph_style: StringName = &"sidearm"
@export var weapon_color: Color = Color("ffe36e")
@export var projectile_color: Color = Color("ffe36e")
@export var projectile_style: StringName = &"bullet"
@export var projectile_speed: float = 720.0
@export var projectile_radius: float = 5.0
@export var projectiles_per_shot: int = 1
@export var spread_degrees: float = 0.0
@export var recoil_strength: float = 1.0

func display_name_for(weapon_tier: int) -> String:
	var clamped := clampi(weapon_tier, 1, MAX_TIER)
	if clamped <= 1:
		return title
	return "%s %s" % [title, TIER_NAMES[clamped]]

## Aplica stats base y presentación. No toca las bonificaciones acumuladas
## (damage_percent / attack_speed_percent) ni sell_value: eso lo decide la compra.
func apply_to(gun: AutoGun, weapon_tier: int = 1) -> void:
	if gun == null:
		return
	var clamped := clampi(weapon_tier, 1, MAX_TIER)
	gun.weapon_id = id
	gun.tier = clamped
	gun.display_name = display_name_for(clamped)
	gun.damage = damage * TIER_DAMAGE_FACTOR[clamped - 1]
	gun.fire_interval = interval
	gun.attack_range = attack_range + float(clamped - 1) * 10.0
	gun.weapon_style = style
	gun.glyph_style = glyph_style
	gun.weapon_color = weapon_color
	gun.projectile_color = projectile_color
	gun.projectile_style = projectile_style
	gun.projectile_speed = projectile_speed
	gun.projectile_radius = projectile_radius
	gun.projectiles_per_shot = projectiles_per_shot
	gun.spread_degrees = spread_degrees
	gun.recoil_strength = recoil_strength
	gun.queue_redraw()

static func normalize_id(value: StringName) -> StringName:
	return ID_ALIASES.get(value, value)
