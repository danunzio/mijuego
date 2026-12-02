class_name CharacterData
extends Resource

## Definición de un personaje jugable. El arma inicial es un recurso propio
## (resources/weapons/starter_*.tres) para conservar sus variantes sin duplicar
## stats ni presentación.

@export var id: StringName = &""
@export var title: String = ""
@export_multiline var description: String = ""
@export var color: Color = Color.WHITE
@export var texture: Texture2D
@export var reference_path: String = ""

@export_category("Stats")
@export var health_bonus: int = 0
@export var speed_mult: float = 1.0
@export var damage_bonus: int = 0
@export var attack_speed_bonus: float = 0.0
@export var range_bonus: float = 0.0
@export var pickup_mult: float = 1.0
@export var crit_bonus: float = 0.0
@export var crit_multiplier: float = 2.0
@export var armor_bonus: float = 0.0
@export var luck_bonus: float = 0.0

@export_category("Loadout")
@export var weapon: WeaponData
