class_name WeaponData
extends Resource

## Definición de un arma comprable. Vive en un .tres para poder agregar armas
## sin tocar código, y para que el tier sea parte del dato y no de un match.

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
