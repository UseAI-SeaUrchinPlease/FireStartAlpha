class_name UpgradeData
extends Resource

## One piece of equipment. Crafting it is level 1; each level adds the bonuses below once (0024, 0036).
@export var id: StringName
@export var display_name: String
@export var description: String
## Paid to craft and to level up (0037).
@export var material: ItemData
@export var max_level: int = 5
@export var max_hp_bonus: int = 0
@export var attack_bonus: int = 0
@export var dig_speed_bonus: float = 0.0
## Fraction taken off the time between attacks.
@export var attack_interval_bonus: float = 0.0
@export var move_speed_bonus: float = 0.0
