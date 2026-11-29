extends SceneTree

const KNOWN_BLOCKS: Array[StringName] = [
	&"wall", &"tree", &"rock", &"grass", &"amber_tree", &"scale_rock", &"tinder_grass",
]
const BASE_BLOCKS: Array[StringName] = [&"tree", &"rock", &"grass"]
const UPPER_BLOCKS: Array[StringName] = [&"amber_tree", &"scale_rock", &"tinder_grass"]
const MAPS: Array[String] = [
	"res://data/maps/start.tres",
	"res://data/maps/wasteland.tres",
	"res://data/maps/stardust.tres",
	"res://data/maps/orpheus.tres",
]

var _failures := 0


func _init() -> void:
	var start: MapData = load(MAPS[0])
	var a := MapGenerator.generate(42, 48, 32, start)
	var b := MapGenerator.generate(42, 48, 32, start)
	var c := MapGenerator.generate(7, 48, 32, start)

	_check(a.cells.hash() == b.cells.hash(), "same seed produces the same map")
	_check(a.cells.hash() != c.cells.hash(), "different seed produces a different map")
	_check(a.ground.size() == a.width * a.height, "every cell has a ground tile")

	var border_ok := true
	for x in a.width:
		border_ok = border_ok and a.cells.get(Vector2i(x, 0)) == &"wall"
		border_ok = border_ok and a.cells.get(Vector2i(x, a.height - 1)) == &"wall"
	for y in a.height:
		border_ok = border_ok and a.cells.get(Vector2i(0, y)) == &"wall"
		border_ok = border_ok and a.cells.get(Vector2i(a.width - 1, y)) == &"wall"
	_check(border_ok, "the outer ring is wall")

	var ids_ok := true
	for cell: Vector2i in a.cells:
		ids_ok = ids_ok and a.cells[cell] in KNOWN_BLOCKS
	_check(ids_ok, "every block id is known")

	var spawn_clear := true
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			spawn_clear = spawn_clear and not a.cells.has(a.spawn_cell + Vector2i(dx, dy))
	_check(spawn_clear, "spawn cell and its neighbours are clear")
	_check(a.cells.size() > a.width * 2 + a.height * 2, "the map has obstacles beyond the border")

	var all_upper := start.duplicate() as MapData
	all_upper.upper_material_chance = 1.0
	var upper := MapGenerator.generate(42, 48, 32, all_upper)
	_check(_count(upper, BASE_BLOCKS) == 0 and _count(upper, UPPER_BLOCKS) > 0, "a chance of 1 turns every tree, rock and tuft into its upper block")
	var no_upper := start.duplicate() as MapData
	no_upper.upper_material_chance = 0.0
	_check(_count(MapGenerator.generate(42, 48, 32, no_upper), UPPER_BLOCKS) == 0, "a chance of 0 places no upper block")
	var no_grass := no_upper.duplicate() as MapData
	no_grass.grass_chance = 0.0
	_check(_count(MapGenerator.generate(42, 48, 32, no_grass), [&"grass"]) == 0, "a grass chance of 0 places no tufts")

	var dry := MapGenerator.generate(42, 48, 32, start)
	var wet := MapGenerator.generate(42, 48, 32, start, true)
	var kept := float(_count(wet, [&"grass"])) / _count(dry, [&"grass"])
	_check(kept > 0.3 and kept < 0.7, "rain removes about half of the plain grass tufts")
	var rest_same := true
	for cell: Vector2i in dry.cells:
		if dry.cells[cell] != &"grass":
			rest_same = rest_same and wet.cells.get(cell) == dry.cells[cell]
	_check(rest_same and wet.spawn_cell == dry.spawn_cell, "rain leaves every other block where it was")

	var maps_ok := true
	for path in MAPS:
		var map: MapData = load(path)
		maps_ok = maps_ok and map != null and not map.display_name.is_empty()
	_check(maps_ok, "all four maps load with a name")
	var blocks_ok := true
	for id in KNOWN_BLOCKS:
		blocks_ok = blocks_ok and ResourceLoader.exists("res://data/blocks/%s.tres" % id)
	_check(blocks_ok, "every generated block id has block data")

	if _failures == 0:
		print("test_map_generator: OK")
	quit(1 if _failures > 0 else 0)


func _count(layout: MapLayout, ids: Array[StringName]) -> int:
	var total := 0
	for cell: Vector2i in layout.cells:
		if layout.cells[cell] in ids:
			total += 1
	return total


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error("FAIL: " + message)
