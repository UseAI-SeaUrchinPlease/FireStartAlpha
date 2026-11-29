class_name FireCalculator
extends RefCounted

const RAIN_MULTIPLIER := 0.7
const SHIELDED_RAIN_MULTIPLIER := 0.9


## Rain lowers the whole fire; a salamander scale softens it (0041).
static func temperature(contributions: Dictionary[ItemData, int], raining := false) -> float:
	if not _has_role(contributions, ItemData.FireRole.TINDER):
		return 0.0
	if not _has_role(contributions, ItemData.FireRole.IGNITER):
		return 0.0
	var tinder_multiplier := 1.0
	var weather_multiplier := RAIN_MULTIPLIER if raining else 1.0
	for item: ItemData in contributions:
		if contributions[item] > 0:
			tinder_multiplier = maxf(tinder_multiplier, item.tinder_heat_multiplier)
			if raining and item.shields_from_rain:
				weather_multiplier = SHIELDED_RAIN_MULTIPLIER
	var total := 0.0
	for item: ItemData in contributions:
		var heat := item.heat * (tinder_multiplier if item.fire_role == ItemData.FireRole.TINDER else 1.0)
		total += heat * contributions[item]
	return total * weather_multiplier


static func cooling_slowdown(contributions: Dictionary[ItemData, int]) -> float:
	var total := 0.0
	for item: ItemData in contributions:
		total += item.cooling_slowdown * contributions[item]
	return total


static func barrier_bonus(contributions: Dictionary[ItemData, int]) -> float:
	var total := 0.0
	for item: ItemData in contributions:
		total += item.barrier_bonus * contributions[item]
	return total


static func _has_role(contributions: Dictionary[ItemData, int], role: ItemData.FireRole) -> bool:
	for item: ItemData in contributions:
		if item.fire_role == role and contributions[item] > 0:
			return true
	return false
