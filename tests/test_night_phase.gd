extends Node

const NIGHT_PHASE := preload("res://scenes/phases/NightPhase.tscn")
const WORLD := preload("res://scenes/world/World.tscn")
const PLAYER := preload("res://scenes/player/Player.tscn")
const ENEMY := preload("res://scenes/enemies/Enemy.tscn")
const ZOMBIE: EnemyData = preload("res://data/enemies/zombie.tres")
const SHARD: ItemData = preload("res://data/items/kin_shard.tres")
const MAP_SIZE := 64
const SHORT_NIGHT := 0.2

var _failures := 0


func _ready() -> void:
	_run()


func _run() -> void:
	var night := _night(600.0, 1.0)
	await get_tree().physics_frame
	# A frame may already have cooled the fire a little.
	night._temperature = 600.0
	_check(is_equal_approx(night.barrier_radius(), 80.0), "a 600° fire makes an 80px barrier")
	night._temperature = 6000.0
	_check(is_equal_approx(night.barrier_radius(), NightPhase.MAX_BARRIER_RADIUS), "the barrier stops growing at its cap")
	night._barrier_bonus = 16.0
	_check(is_equal_approx(night.barrier_radius(), NightPhase.MAX_BARRIER_RADIUS + 16.0), "amber wood still widens a barrier at its cap")
	night._barrier_bonus = 0.0
	night._temperature = 600.0
	_check(night.enemies().size() == 3, "day one starts with 3 enemies")
	var all_outside := true
	for enemy in night.enemies():
		all_outside = all_outside and not night.is_inside_barrier(enemy.global_position)
	_check(all_outside, "enemies appear outside the barrier")

	await get_tree().create_timer(0.5).timeout
	_check(night.barrier_radius() < 80.0, "the barrier shrinks as the fire cools")

	var enemy: Enemy = night.enemies()[0]
	var parked := enemy.global_position
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check(not enemy.hunting and enemy.global_position.is_equal_approx(parked), "enemies wait while the player is inside the barrier")

	enemy.global_position = night.player.global_position + Vector2(4.0, 0.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var fire_spot := night.player.global_position
	_check(enemy.global_position.distance_to(fire_spot) >= night.barrier_radius() - 1.0, "enemies are pushed out of the barrier")

	night.player.global_position += Vector2(night.barrier_radius() + 48.0, 0.0)
	enemy.global_position = night.player.global_position + Vector2(64.0, 0.0)
	await get_tree().physics_frame
	var gap := enemy.global_position.distance_to(night.player.global_position)
	await get_tree().create_timer(0.3).timeout
	_check(enemy.hunting and enemy.global_position.distance_to(night.player.global_position) < gap, "enemies chase a player outside the barrier")

	enemy.take_damage(999, night.player.global_position)
	await get_tree().physics_frame
	await get_tree().process_frame
	_check(_shards(night.world) == 1, "a defeated enemy drops one kin shard")

	var outcome := [""]
	night.failed.connect(func() -> void: outcome[0] = "failed")
	GameState.damage(GameState.hp)
	_check(outcome[0] == "failed", "reaching 0 HP at night is game over")
	night.queue_free()

	# The largest barrier, at its cap, must still let the far side walk around.
	for temperature in [360.0, 1200.0]:
		await _check_far_side_walks_around(temperature)

	night = _night(90.0, 1.0)
	await get_tree().physics_frame
	for spawned in night.enemies():
		spawned.free()
	_enemy(night, night.player.global_position)
	for i in 10:
		await get_tree().physics_frame
	_check(GameState.hp == GameState.max_hp, "an enemy touching a player inside the barrier does no damage")
	night.queue_free()

	night = _night(600.0, 2.0)
	await get_tree().physics_frame
	_check(night.enemies().size() == 6, "the map's count multiplier doubles the starting enemies")
	_check(night.max_enemies() == 12 and is_equal_approx(night.spawn_interval(), 6.0), "the multiplier raises the cap and shortens the interval")
	night.queue_free()

	GameState.reset()
	GameState.fire_temperature = 600.0
	night = _night(600.0, 1.0, SHORT_NIGHT)
	night.finished.connect(func() -> void: outcome[0] = "finished")
	await get_tree().create_timer(SHORT_NIGHT * 3.0).timeout
	_check(outcome[0] == "finished", "the night ends when the timer runs out")
	night.queue_free()

	var wood: ItemData = load("res://data/items/wood.tres")
	var amber: ItemData = load("res://data/items/amber_wood.tres")
	var fire: Dictionary[ItemData, int] = {wood: 20, amber: 2}
	night = _night(600.0, 1.0, 60.0, fire)
	await get_tree().physics_frame
	night._temperature = 600.0
	_check(is_equal_approx(night.barrier_radius(), 112.0), "two amber woods widen the barrier by 2 tiles")
	_check(is_equal_approx(night._cooling, 3.0), "twenty wood halve the 6° a second cooling")
	night._temperature = 0.0
	_check(night.barrier_radius() == 0.0, "amber wood's reach goes out with the fire")
	night.queue_free()

	await _check_no_attack_while_digging()
	_check_flow_field_stops()
	await _check_no_field_without_enemies()

	if _failures == 0:
		print("test_night_phase: OK")
	get_tree().quit(1 if _failures > 0 else 0)


# An open field, so the search distance is the walking distance.
func _check_flow_field_stops() -> void:
	var world := _world(load("res://data/maps/start.tres"))
	var goal := Vector2i(MAP_SIZE / 2, MAP_SIZE / 2)
	var target := goal + Vector2i(5, 0)
	var field := world.compute_flow_field(goal, [target] as Array[Vector2i], 4)
	var within_reach := true
	for cell: Vector2i in field:
		within_reach = within_reach and absi(cell.x - goal.x) + absi(cell.y - goal.y) <= 5 + 4
	_check(field.has(target) and within_reach, "the path search stops 4 steps past the farthest enemy")
	var everything := world.compute_flow_field(goal, [] as Array[Vector2i], MAP_SIZE * 2)
	var walled := world.compute_flow_field(goal, [target, Vector2i.ZERO] as Array[Vector2i], 4)
	_check(walled.size() == everything.size(), "an enemy that cannot be reached makes it search everything")
	world.get_parent().queue_free()


func _check_no_field_without_enemies() -> void:
	var night := _night(600.0, 1.0)
	await get_tree().physics_frame
	night.get_node("%SpawnTimer").stop()
	for spawned in night.enemies():
		spawned.free()
	night.player.global_position += Vector2(night.barrier_radius() + 48.0, 0.0)
	night.world.flow_field = {}
	await get_tree().create_timer(NightPhase.FLOW_FIELD_COOLDOWN * 2.0).timeout
	_check(night.world.flow_field.is_empty(), "no path is computed while there are no enemies")
	_enemy(night, night.player.global_position + Vector2(64.0, 0.0))
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check(not night.world.flow_field.is_empty(), "the first enemy to appear gets a path on the next frame")
	night.queue_free()


func _check_far_side_walks_around(temperature: float) -> void:
	var night := _night(temperature, 1.0)
	await get_tree().physics_frame
	# Later spawns could hit the player back into the barrier, where nothing hunts.
	night.get_node("%SpawnTimer").stop()
	for spawned in night.enemies():
		spawned.free()
	var fire_spot := night.player.global_position
	night.player.global_position = fire_spot + Vector2(night.barrier_radius() + 20.0, 0.0)
	var far_side := _enemy(night, fire_spot - Vector2(night.barrier_radius() + 4.0, 0.0))
	# Stop at arrival: once hit, the player is knocked back and the enemy keeps following.
	var deadline := get_tree().create_timer(30.0)
	Engine.time_scale = 4.0
	while deadline.time_left > 0.0 and far_side.global_position.distance_to(night.player.global_position) >= 24.0:
		await get_tree().physics_frame
	Engine.time_scale = 1.0
	_check(deadline.time_left > 0.0, "an enemy on the far side of a %d° barrier walks around it to the player" % temperature)
	night.queue_free()


func _night(temperature: float, count_multiplier: float, duration := 60.0, contributions: Dictionary[ItemData, int] = {}) -> NightPhase:
	GameState.reset()
	GameState.fire_temperature = temperature
	GameState.fire_contributions = contributions
	var map := (load("res://data/maps/start.tres") as MapData).duplicate() as MapData
	map.night_enemy_count_multiplier = count_multiplier
	GameState.map = map
	var world := _world(map)
	var player: Player = PLAYER.instantiate()
	world.get_parent().add_child(player)
	player.world = world
	player.global_position = world.cell_center(Vector2i(MAP_SIZE / 2, MAP_SIZE / 2))
	var night: NightPhase = NIGHT_PHASE.instantiate()
	night.world = world
	night.player = player
	night.night_duration = duration
	add_child(night)
	return night


func _enemy(night: NightPhase, at: Vector2) -> Enemy:
	var enemy: Enemy = ENEMY.instantiate()
	enemy.data = ZOMBIE
	enemy.target = night.player
	enemy.world = night.world
	enemy.global_position = at
	night.world.add_child(enemy)
	return enemy


func _world(map: MapData) -> GameWorld:
	var holder := Node.new()
	add_child(holder)
	var world: GameWorld = WORLD.instantiate()
	holder.add_child(world)
	var empty := map.duplicate() as MapData
	empty.grass_chance = 0.0
	var layout := MapGenerator.generate(1, MAP_SIZE, MAP_SIZE, empty)
	# An open field keeps spawning and chasing independent of the random layout.
	for cell: Vector2i in layout.cells.keys():
		if layout.cells[cell] != &"wall":
			layout.cells.erase(cell)
	world.build(layout)
	return world


func _check_no_attack_while_digging() -> void:
	GameState.reset()
	var world := _world(GameState.map)
	var player: Player = PLAYER.instantiate()
	world.get_parent().add_child(player)
	player.world = world
	player.global_position = world.cell_center(Vector2i(10, 10))
	var enemy: Enemy = ENEMY.instantiate()
	enemy.data = ZOMBIE
	enemy.world = world
	enemy.global_position = player.global_position + Vector2(0.0, Player.ATTACK_REACH)
	world.add_child(enemy)
	await get_tree().physics_frame
	await get_tree().physics_frame
	# Resume outside the physics step so the presses below count as "just pressed" right away.
	await get_tree().process_frame
	var hp: int = enemy._hp
	Input.action_press(&"dig")
	Input.action_press(&"attack")
	player._update_attack(0.0)
	_check(enemy._hp == hp, "attacking does nothing while digging")
	Input.action_release(&"attack")
	Input.action_release(&"dig")
	await get_tree().process_frame
	Input.action_press(&"attack")
	player._update_attack(0.0)
	Input.action_release(&"attack")
	_check(enemy._hp < hp, "attacking works again once digging stops")


func _shards(world: GameWorld) -> int:
	var count := 0
	for child in world.get_children():
		if child is ItemPickup and child.item == SHARD:
			count += 1
	return count


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error("FAIL: " + message)
