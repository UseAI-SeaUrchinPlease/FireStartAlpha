class_name ItemData
extends Resource

enum FireRole { NONE, FUEL, TINDER, IGNITER }

@export var id: StringName
@export var display_name: String
## One line for the material guide in the options menu (0032).
@export var description: String
@export var icon: Texture2D
@export var fire_role: FireRole = FireRole.NONE
@export var heat: float = 0.0
## Heat multiplier for every TINDER item in the same fire; the largest one wins, they do not stack (0040).
@export var tinder_heat_multiplier: float = 1.0
## Each piece slows the night's cooling: cooling = base / (1 + sum) (0061).
@export var cooling_slowdown: float = 0.0
## Each piece widens the barrier by this many pixels while the fire burns (0039).
@export var barrier_bonus: float = 0.0
## Softens rain's heat loss for the whole fire (0041).
@export var shields_from_rain := false
