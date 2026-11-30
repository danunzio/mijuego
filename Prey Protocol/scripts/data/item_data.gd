class_name ItemData
extends Resource

## Definición de un objeto pasivo de tienda o de caja.

@export var id: StringName = &""
@export var title: String = ""
@export var description: String = ""
@export_range(0, 2) var rarity: int = 0
@export var cost: int = 6
@export var icon_path: String = ""
