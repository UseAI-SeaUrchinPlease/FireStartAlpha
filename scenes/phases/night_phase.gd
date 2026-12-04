class_name NightPhase
extends GamePhase

const ENEMY_SCENE := preload("res://scenes/enemies/Enemy.tscn")
const PICKUP_SCENE := preload("res://scenes/world/ItemPickup.tscn")
const SHARD: ItemData = preload("res://data/items/kin_shard.tres")
const BARRIER_COLOR := Color(1.0, 0.6, 0.2)
# A sixth of the old 0.8 and 1, since the cutoff went up sixfold (0066, 0067).
const RADIUS_PER_DEGREE := 0.8 / 6.0
const COOLING_PER_SECOND := 6.0
# Fits on screen and leaves room to spawn enemies outside it (0067).
const MAX_BARRIER_RADIUS := 160.0
# Spawn numbers come from PR #11; the map multiplies them (0047).
const INITIAL_ENEMIES := 3
const INITIAL_ENEMIES_PER_DAY := 2
const MAX_ENEMIES := 6
const MAX_ENEMIES_PER_DAY := 2
const MAX_ENEMIES_CAP := 20
const SPAWN_INTERVAL := 12.0
const SPAWN_INTERVAL_DECAY_PER_DAY := 1.5
const SPAWN_INTERVAL_MIN := 4.0
const SPAWN_GAP := 160.0
const SPAWN_SPREAD := 80.0
const SPAWN_ATTEMPTS := 20
const FLOW_FIELD_COOLDOWN := 0.2
# Steps searched past the farthest enemy, so an enemy that moves on still has a path (0068).
const FLOW_FIELD_MARGIN := 4

@export var night_duration := 60.0

# Handed over from the day so the night is spent on the same map.
var world: GameWorld
var player: Player

var _temperature := 0.0
var _cooling := COOLING_PER_SECOND
var _barrier_bonus := 0.0
var _enemy_types: Array[EnemyData] = []
var _flow_field_left := 0.0
var _ended := false

@onready var _barrier: Node2D = %Barrier
@onready var _night_timer: Timer = %NightTimer
@onready var _spawn_timer: Timer = %SpawnTimer
@onready var _darkness: CanvasModulate = %Darkness
@onready var _hud: Hud = %Hud


func _ready() -> void:
	world.reparent(self)
	move_child(world, _barrier.get_index())
	player.reparent(self)
	_barrier.global_position = player.global_position
	_barrier.draw.connect(_draw_barrier)
	_temperature = GameState.fire_temperature
	_cooling = COOLING_PER_SECOND / (1.0 + FireCalculator.cooling_slowdown(GameState.fire_contributions))
	_barrier_bonus = FireCalculator.barrier_bonus(GameState.fire_contributions)

	GameState.hp_changed.connect(_on_hp_changed)
	_darkness.color = Hud.weather_tint(_darkness.color)
	_hud.set_tasks(PackedStringArray(["結界の中で夜明けを待つ", "外に出ると眷属が追ってくる"]))
	_hud.set_controls(PackedStringArray(["WASD・矢印  移動", "J  掘る（長押し）", "K  攻撃"]))

	for resource in DataDir.load_all("res://data/enemies"):
		var enemy_type := resource as EnemyData
		if enemy_type.min_day <= GameState.day:
			_enemy_types.append(enemy_type)
	for i in mini(_scaled(INITIAL_ENEMIES, INITIAL_ENEMIES_PER_DAY), max_enemies()):
		spawn_enemy()
	_spawn_timer.timeout.connect(spawn_enemy)
	_spawn_timer.start(spawn_interval())

	_night_timer.timeout.connect(finish)
	_night_timer.start(night_duration)


func _physics_process(delta: float) -> void:
	var outside := not is_inside_barrier(player.global_position)
	var hunters := enemies()
	_flow_field_left -= delta
	if outside and not hunters.is_empty() and _flow_field_left <= 0.0:
		var cells: Array[Vector2i] = []
		for enemy in hunters:
			cells.append(world.cell_at(enemy.global_position))
		world.flow_field = world.compute_flow_field(world.cell_at(player.global_position), cells, FLOW_FIELD_MARGIN, _is_deep_in_barrier)
		_flow_field_left = FLOW_FIELD_COOLDOWN
	var radius := barrier_radius()
	for enemy in hunters:
		enemy.hunting = outside
		# Enemies cannot enter the barrier (0034); push them back to its edge.
		var offset := enemy.global_position - _barrier.global_position
		if radius > 0.0 and offset.length() < radius:
			enemy.global_position = _barrier.global_position + offset.normalized() * radius


func _process(delta: float) -> void:
	_temperature = maxf(_temperature - _cooling * delta, 0.0)
	_barrier.queue_redraw()
	_hud.set_time("夜明けまで %d" % ceili(_night_timer.time_left))
	_hud.set_detail("焚火 %d°" % ceili(_temperature))


## Amber wood's extra reach goes out with the fire (0061) and is added past the cap (0067).
func barrier_radius() -> float:
	if _temperature <= 0.0:
		return 0.0
	return minf(_temperature * RADIUS_PER_DEGREE, MAX_BARRIER_RADIUS) + _barrier_bonus


func is_inside_barrier(point: Vector2) -> bool:
	return point.distance_to(_barrier.global_position) < barrier_radius()


func enemies() -> Array[Enemy]:
	var result: Array[Enemy] = []
	for child in world.get_children():
		if child is Enemy:
			result.append(child)
	return result


func max_enemies() -> int:
	return mini(_scaled(MAX_ENEMIES, MAX_ENEMIES_PER_DAY), MAX_ENEMIES_CAP)


func spawn_interval() -> float:
	var interval := SPAWN_INTERVAL - SPAWN_INTERVAL_DECAY_PER_DAY * (GameState.day - 1)
	return maxf(interval / GameState.map.night_enemy_count_multiplier, SPAWN_INTERVAL_MIN)


func spawn_enemy() -> void:
	if _enemy_types.is_empty() or enemies().size() >= max_enemies():
		return
	for attempt in SPAWN_ATTEMPTS:
		var distance := barrier_radius() + SPAWN_GAP + randf() * SPAWN_SPREAD
		var cell := world.cell_at(_barrier.global_position + Vector2.from_angle(randf() * TAU) * distance)
		if not world.contains(cell) or world.get_block(cell) != null:
			continue
		var enemy: Enemy = ENEMY_SCENE.instantiate()
		enemy.data = _enemy_types.pick_random()
		enemy.target = player
		enemy.world = world
		enemy.strength = GameState.map.night_enemy_strength_multiplier
		enemy.position = world.cell_center(cell)
		enemy.died.connect(_drop_shard.bind(enemy))
		world.add_child(enemy)
		return


# Paths go around the barrier instead of through it, or enemies on the far side stick to its edge.
# The outermost tile stays open so an enemy pushed to the edge is still on the field.
func _is_deep_in_barrier(cell: Vector2i) -> bool:
	return world.cell_center(cell).distance_to(_barrier.global_position) < barrier_radius() - GameWorld.TILE_SIZE


func _scaled(base: int, per_day: int) -> int:
	return ceili((base + per_day * (GameState.day - 1)) * GameState.map.night_enemy_count_multiplier)


func _drop_shard(enemy: Enemy) -> void:
	var pickup: ItemPickup = PICKUP_SCENE.instantiate()
	pickup.item = SHARD
	pickup.position = enemy.position
	world.add_child.call_deferred(pickup)


func _on_hp_changed() -> void:
	if GameState.hp <= 0 and not _ended:
		_ended = true
		_night_timer.stop()
		_spawn_timer.stop()
		fail()


func _draw_barrier() -> void:
	var radius := barrier_radius()
	if radius <= 0.0:
		return
	_barrier.draw_circle(Vector2.ZERO, radius, Color(BARRIER_COLOR, 0.15))
	_barrier.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, BARRIER_COLOR, 1.0)
