class_name MapData
extends Resource

@export var id: StringName
@export var display_name: String
@export var base_target_temperature: float = 100.0
@export var target_temperature_per_day: float = 30.0
@export var night_enemy_count_multiplier: float = 1.0
## Applied to night enemies' HP and attack.
@export var night_enemy_strength_multiplier: float = 1.0
@export var rain_chance: float = 0.2
## Chance that an empty cell gets a grass tuft.
@export var grass_chance: float = 0.04
## Chance that a tree, rock or grass tuft is replaced by its upper-material block.
@export var upper_material_chance: float = 0.02
