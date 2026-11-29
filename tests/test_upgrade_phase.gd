extends Node

const UPGRADE_PHASE := preload("res://scenes/phases/UpgradePhase.tscn")

var _failures := 0


func _ready() -> void:
	_run()


func _run() -> void:
	var pickaxe: UpgradeData = load("res://data/upgrades/pickaxe.tres")
	var sword: UpgradeData = load("res://data/upgrades/sword.tres")
	var gauntlet: UpgradeData = load("res://data/upgrades/gauntlet.tres")
	var boots: UpgradeData = load("res://data/upgrades/boots.tres")
	var armor: UpgradeData = load("res://data/upgrades/armor.tres")
	var shard := GameState.SHARD

	GameState.reset()
	_check(GameState.hp == 100 and GameState.max_hp == 100, "a run starts with 100 HP")
	_check(not GameState.upgrade_equipment(pickaxe), "nothing can be crafted without materials")
	GameState.add_item(pickaxe.material, 3)
	_check(GameState.upgrade_equipment(pickaxe), "3 of its material craft the pickaxe")
	_check(GameState.upgrade_level(pickaxe) == 1 and not GameState.inventory.has(pickaxe.material), "crafting gives level 1 and uses the material")
	_check(is_equal_approx(GameState.dig_speed_multiplier(), 1.25), "a level 1 pickaxe digs 25% faster")

	GameState.add_item(pickaxe.material, 3)
	_check(not GameState.upgrade_equipment(pickaxe), "levelling up also needs kin shards")
	GameState.add_item(shard, 1)
	_check(GameState.upgrade_cost(pickaxe) == {pickaxe.material: 3, shard: 1}, "level 1 to 2 costs 3 material and 1 shard")
	_check(GameState.upgrade_equipment(pickaxe) and GameState.upgrade_level(pickaxe) == 2, "material and a shard raise the level")
	_check(GameState.upgrade_cost(pickaxe) == {pickaxe.material: 6, shard: 2}, "level 2 to 3 costs 6 material and 2 shards")
	GameState.add_item(pickaxe.material, 100)
	GameState.add_item(shard, 100)
	for i in 3:
		GameState.upgrade_equipment(pickaxe)
	_check(GameState.upgrade_level(pickaxe) == 5 and not GameState.can_upgrade(pickaxe), "equipment stops at level 5")

	for upgrade in [sword, gauntlet, boots, armor]:
		GameState.add_item(upgrade.material, 3)
		GameState.upgrade_equipment(upgrade)
	_check(GameState.attack_damage() == 2, "a sword adds 1 attack")
	_check(is_equal_approx(GameState.attack_cooldown_multiplier(), 0.9), "gauntlets shorten the attack interval by 10%")
	_check(is_equal_approx(GameState.move_speed_multiplier(), 1.1), "boots add 10% speed")
	_check(GameState.max_hp == 120 and GameState.hp == 120, "armor adds 20 max HP and heals by as much")

	GameState.reset()
	GameState.add_item(shard, 2)
	_check(not GameState.heal_with_shard(), "healing is refused at full HP")
	GameState.damage(30)
	_check(GameState.heal_with_shard() and GameState.hp == 90, "a shard heals 20")
	_check(GameState.heal_with_shard() and GameState.hp == 100, "healing stops at max HP")
	_check(not GameState.inventory.has(shard), "each heal uses a shard")

	GameState.reset()
	GameState.add_item(sword.material, 3)
	var phase: UpgradePhase = UPGRADE_PHASE.instantiate()
	var outcome := [""]
	phase.finished.connect(func() -> void: outcome[0] = "finished")
	add_child(phase)
	await get_tree().process_frame
	_check(phase.row_count() == 4, "the screen shows four buttons")
	phase.set_focus(UpgradePhase.Choice.ENHANCE)
	phase.activate_focused()
	_check(phase.screen == UpgradePhase.Screen.ENHANCE and phase.row_count() == 6, "パラメーター強化 lists five pieces of equipment and 戻る")
	phase.set_focus(1)
	phase.activate_focused()
	_check(GameState.upgrade_level(sword) == 0, "unmade equipment cannot be levelled up")
	phase.set_focus(5)
	phase.activate_focused()
	_check(phase.screen == UpgradePhase.Screen.MENU, "戻る goes back to the four buttons")
	phase.set_focus(UpgradePhase.Choice.CRAFT)
	phase.activate_focused()
	phase.set_focus(1)
	phase.activate_focused()
	_check(GameState.upgrade_level(sword) == 1, "装備製作 crafts the chosen equipment")
	phase.set_focus(5)
	phase.activate_focused()
	phase.set_focus(UpgradePhase.Choice.NEXT_DAY)
	phase.activate_focused()
	_check(outcome[0] == "finished", "夜を明かす finishes the phase")
	phase.queue_free()

	# Level 4 shows the longest costs: a two-digit material count next to 3-digit stocks.
	GameState.reset()
	GameState.add_item(shard, 120)
	for resource in DataDir.load_all("res://data/upgrades"):
		var upgrade := resource as UpgradeData
		GameState.add_item(upgrade.material, 1000)
		for level in 4:
			GameState.upgrade_equipment(upgrade)
	phase = UPGRADE_PHASE.instantiate()
	add_child(phase)
	await get_tree().process_frame
	phase.set_focus(UpgradePhase.Choice.ENHANCE)
	phase.activate_focused()
	await get_tree().process_frame
	await get_tree().process_frame
	# Headless runs use a square window and this layout is centred, so compare against the game's design size centred in it.
	var design := Vector2(ProjectSettings.get_setting("display/window/size/viewport_width"), ProjectSettings.get_setting("display/window/size/viewport_height"))
	# The layout keeps a 10px margin; text that is too long widens it to the screen edge and beyond.
	var screen := Rect2(get_viewport().get_visible_rect().get_center() - design / 2.0, design).grow(-10.0)
	var labels_on_screen := true
	for label: Label in phase.find_children("*", "Label", true, false):
		labels_on_screen = labels_on_screen and screen.encloses(label.get_global_rect())
	_check(labels_on_screen, "with hundreds of materials and dozens of shards the level 4 list stays on screen")
	phase.queue_free()

	if _failures == 0:
		print("test_upgrade_phase: OK")
	get_tree().quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error("FAIL: " + message)
