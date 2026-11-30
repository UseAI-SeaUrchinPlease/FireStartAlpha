class_name GameWorld
extends Node2D

const PICKUP_SCENE := preload("res://scenes/world/ItemPickup.tscn")
const TILE_SIZE := 16
const GROUND_ATLAS: Dictionary[StringName, Vector2i] = {
	&"grass_floor": Vector2i(0, 0),
	&"dirt_floor": Vector2i(1, 0),
}
const FLOW_FIELD_DIRECTIONS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const FLOW_FIELD_NEIGHBORS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1),
]

var map: MapLayout
## Shared by every enemy so they path around blocks without each running a search (from PR #11).
var flow_field: Dictionary[Vector2i, Vector2i] = {}

var _blocks_by_id: Dictionary[StringName, BlockData] = {}

@onready var _ground: TileMapLayer = %Ground
@onready var _blocks: TileMapLayer = %Blocks


func _ready() -> void:
	for resource in DataDir.load_all("res://data/blocks"):
		var block := resource as BlockData
		_blocks_by_id[block.id] = block


func build(map_data: MapLayout) -> void:
	map = map_data
	_ground.clear()
	_blocks.clear()
	for cell: Vector2i in map.ground:
		_ground.set_cell(cell, 0, GROUND_ATLAS[map.ground[cell]])
	for cell: Vector2i in map.cells:
		_blocks.set_cell(cell, 0, _blocks_by_id[map.cells[cell]].atlas_coords)


func get_block(cell: Vector2i) -> BlockData:
	var id: StringName = map.cells.get(cell, &"")
	return _blocks_by_id.get(id)


func dig(cell: Vector2i) -> void:
	var block := get_block(cell)
	if block == null:
		return
	map.cells.erase(cell)
	_blocks.erase_cell(cell)
	Audio.play(&"break")
	if block.drop_item != null:
		var pickup: ItemPickup = PICKUP_SCENE.instantiate()
		pickup.item = block.drop_item
		pickup.count = block.drop_count
		pickup.position = cell_center(cell)
		add_child(pickup)


func contains(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < map.width and cell.y < map.height


func cell_at(world_position: Vector2) -> Vector2i:
	return _blocks.local_to_map(_blocks.to_local(world_position))


func cell_center(cell: Vector2i) -> Vector2:
	return _blocks.to_global(_blocks.map_to_local(cell))


func pixel_size() -> Vector2:
	return Vector2(map.width, map.height) * TILE_SIZE


## Breadth-first distances from goal_cell, turned into the next step for each cell. The search
## stops margin steps past the farthest of targets, or covers everything it can reach when a
## target is unreachable (0068). Diagonals are taken only when both side cells are open, so
## enemies do not snag on corners (PR #11). Cells for which is_closed returns true are avoided.
func compute_flow_field(goal_cell: Vector2i, targets: Array[Vector2i], margin: int, is_closed := Callable()) -> Dictionary[Vector2i, Vector2i]:
	var distances: Dictionary[Vector2i, int] = {goal_cell: 0}
	var queue: Array[Vector2i] = [goal_cell]
	var unreached: Dictionary[Vector2i, bool] = {}
	for target in targets:
		unreached[target] = true
	unreached.erase(goal_cell)
	var last_distance := margin if unreached.is_empty() else -1
	var head := 0
	while head < queue.size():
		var current: Vector2i = queue[head]
		head += 1
		if last_distance >= 0 and distances[current] >= last_distance:
			break
		for dir in FLOW_FIELD_DIRECTIONS:
			var neighbor := current + dir
			if distances.has(neighbor) or not contains(neighbor) or get_block(neighbor) != null:
				continue
			if is_closed.is_valid() and is_closed.call(neighbor):
				continue
			distances[neighbor] = distances[current] + 1
			queue.append(neighbor)
			if unreached.erase(neighbor) and unreached.is_empty():
				last_distance = distances[neighbor] + margin

	var field: Dictionary[Vector2i, Vector2i] = {}
	for cell: Vector2i in distances:
		var best_step := Vector2i.ZERO
		var best_distance: int = distances[cell]
		for dir in FLOW_FIELD_NEIGHBORS:
			var neighbor := cell + dir
			if not distances.has(neighbor) or distances[neighbor] >= best_distance:
				continue
			if dir.x != 0 and dir.y != 0:
				if not distances.has(cell + Vector2i(dir.x, 0)) or not distances.has(cell + Vector2i(0, dir.y)):
					continue
			best_distance = distances[neighbor]
			best_step = dir
		if best_step != Vector2i.ZERO:
			field[cell] = best_step
	return field
