extends Node

signal inventory_changed
signal hp_changed

const START_HP := 100
const HEAL_PER_SHARD := 20
const CRAFT_COST := 3
const LEVEL_UP_MATERIAL_PER_LEVEL := 3
const MIN_ATTACK_COOLDOWN_MULTIPLIER := 0.1
const SHARD: ItemData = preload("res://data/items/kin_shard.tres")

## Swap the map in Project Settings > astol_sphere/current_map (0053).
var map: MapData = load(ProjectSettings.get_setting("astol_sphere/current_map"))
var day: int = 1
var hp: int = START_HP
var max_hp: int = START_HP
## Temperature of tonight's fire; the night shrinks the barrier from it.
## Rolled at the start of each day from the map; lasts through that night (0041).
var raining := false
var fire_temperature := 0.0
## What went into tonight's fire; wood and amber wood change the night (0039).
var fire_contributions: Dictionary[ItemData, int] = {}
var inventory: Dictionary[ItemData, int] = {}
var upgrades: Dictionary[UpgradeData, int] = {}


func reset() -> void:
	day = 1
	max_hp = START_HP
	hp = max_hp
	raining = false
	fire_temperature = 0.0
	fire_contributions.clear()
	inventory.clear()
	upgrades.clear()
	inventory_changed.emit()
	hp_changed.emit()


func apply_unlocks(active: Array[UnlockData]) -> void:
	for unlock in active:
		max_hp += unlock.max_hp_bonus
		if unlock.start_item != null and unlock.start_item_count > 0:
			add_item(unlock.start_item, unlock.start_item_count)
	hp = max_hp
	hp_changed.emit()


func advance_day() -> void:
	day += 1


func target_temperature() -> float:
	return map.base_target_temperature + map.target_temperature_per_day * (day - 1)


func attack_damage() -> int:
	var total := 1
	for upgrade: UpgradeData in upgrades:
		total += upgrade.attack_bonus * upgrades[upgrade]
	return total


func dig_speed_multiplier() -> float:
	var total := 1.0
	for upgrade: UpgradeData in upgrades:
		total += upgrade.dig_speed_bonus * upgrades[upgrade]
	return total


func upgrade_level(upgrade: UpgradeData) -> int:
	return upgrades.get(upgrade, 0)


func attack_cooldown_multiplier() -> float:
	var total := 1.0
	for upgrade: UpgradeData in upgrades:
		total -= upgrade.attack_interval_bonus * upgrades[upgrade]
	return maxf(total, MIN_ATTACK_COOLDOWN_MULTIPLIER)


func move_speed_multiplier() -> float:
	var total := 1.0
	for upgrade: UpgradeData in upgrades:
		total += upgrade.move_speed_bonus * upgrades[upgrade]
	return total


## Crafting (level 0 → 1) takes the material only; each level after that takes
## 3 × level of the material and level shards (0037, 0059).
func upgrade_cost(upgrade: UpgradeData) -> Dictionary[ItemData, int]:
	var level := upgrade_level(upgrade)
	var cost: Dictionary[ItemData, int] = {}
	if level == 0:
		cost[upgrade.material] = CRAFT_COST
	else:
		cost[upgrade.material] = LEVEL_UP_MATERIAL_PER_LEVEL * level
		cost[SHARD] = level
	return cost


func can_upgrade(upgrade: UpgradeData) -> bool:
	if upgrade_level(upgrade) >= upgrade.max_level:
		return false
	var cost := upgrade_cost(upgrade)
	for item: ItemData in cost:
		if inventory.get(item, 0) < cost[item]:
			return false
	return true


## Crafts the equipment when it is not made yet, otherwise raises its level.
func upgrade_equipment(upgrade: UpgradeData) -> bool:
	if not can_upgrade(upgrade):
		return false
	var cost := upgrade_cost(upgrade)
	for item: ItemData in cost:
		remove_item(item, cost[item])
	upgrades[upgrade] = upgrade_level(upgrade) + 1
	max_hp += upgrade.max_hp_bonus
	hp = mini(hp + upgrade.max_hp_bonus, max_hp)
	hp_changed.emit()
	return true


func can_heal() -> bool:
	return hp < max_hp and inventory.get(SHARD, 0) > 0


func heal_with_shard() -> bool:
	if not can_heal():
		return false
	remove_item(SHARD, 1)
	hp = mini(hp + HEAL_PER_SHARD, max_hp)
	hp_changed.emit()
	return true


func add_item(item: ItemData, count: int = 1) -> void:
	inventory[item] = inventory.get(item, 0) + count
	inventory_changed.emit()


func remove_item(item: ItemData, count: int) -> void:
	var left: int = inventory.get(item, 0) - count
	if left <= 0:
		inventory.erase(item)
	else:
		inventory[item] = left
	inventory_changed.emit()


func damage(amount: int) -> void:
	hp = maxi(hp - amount, 0)
	hp_changed.emit()
