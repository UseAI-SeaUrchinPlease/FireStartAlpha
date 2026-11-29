class_name MapGenerator
extends RefCounted

const FOREST_FREQUENCY := 0.08
const FOREST_THRESHOLD := 0.25
const ROCK_FREQUENCY := 0.12
const ROCK_THRESHOLD := 0.4
const DIRT_FREQUENCY := 0.05
const DIRT_THRESHOLD := 0.3
const SPAWN_CLEARANCE := 3
## Rain keeps this share of the grass tufts that stay plain grass (0041, 0062).
const RAIN_GRASS_KEEP := 0.5
const UPPER_BLOCKS: Dictionary[StringName, StringName] = {
	&"tree": &"amber_tree",
	&"rock": &"scale_rock",
	&"grass": &"tinder_grass",
}


static func generate(map_seed: int, width: int, height: int, map: MapData, raining := false) -> MapLayout:
	var forest := _noise(map_seed, FOREST_FREQUENCY)
	var rocks := _noise(map_seed + 1, ROCK_FREQUENCY)
	var dirt := _noise(map_seed + 2, DIRT_FREQUENCY)
	var rng := RandomNumberGenerator.new()
	rng.seed = map_seed
	# Separate so rain removes tufts without reshuffling the rest of the map.
	var rain_rng := RandomNumberGenerator.new()
	rain_rng.seed = map_seed + 3

	var data := MapLayout.new()
	data.width = width
	data.height = height
	data.spawn_cell = Vector2i(Vector2(width, height) * 0.5)

	for y in height:
		for x in width:
			var cell := Vector2i(x, y)
			data.ground[cell] = &"dirt_floor" if dirt.get_noise_2d(x, y) > DIRT_THRESHOLD else &"grass_floor"
			var tuft := rng.randf() < map.grass_chance
			if x == 0 or y == 0 or x == width - 1 or y == height - 1:
				data.cells[cell] = &"wall"
			elif cell.distance_to(data.spawn_cell) <= SPAWN_CLEARANCE:
				continue
			elif forest.get_noise_2d(x, y) > FOREST_THRESHOLD:
				data.cells[cell] = &"tree"
			elif rocks.get_noise_2d(x, y) > ROCK_THRESHOLD:
				data.cells[cell] = &"rock"
			elif tuft:
				data.cells[cell] = &"grass"
			else:
				continue
			if rng.randf() < map.upper_material_chance:
				data.cells[cell] = UPPER_BLOCKS.get(data.cells[cell], data.cells[cell])
			if raining and data.cells[cell] == &"grass" and rain_rng.randf() >= RAIN_GRASS_KEEP:
				data.cells.erase(cell)
	return data


static func _noise(noise_seed: int, frequency: float) -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.seed = noise_seed
	noise.frequency = frequency
	return noise
