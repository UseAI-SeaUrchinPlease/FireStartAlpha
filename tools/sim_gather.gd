extends SceneTree

## Estimates which day the fire falls short of the cutoff on a map, for tuning in #43 (0069).
## Run: godot --headless --path . --script res://tools/sim_gather.gd -- [map id] [speed share]
## e.g. `-- start 0.33` (the defaults) for a player gathering a third as fast as the greedy run.
##
## Kept simple on purpose:
## - Each day the player walks to the nearest block and digs it, ignoring walls in the way,
##   for a whole dry day. The speed share scales what that run gathers.
## - Every fire is lit at exactly the cutoff and the rest carries over. Item roles (a fire needs
##   dry grass and an igniter), tinder doubling, rain and spending on equipment are left out.

const MAP_SIZE := Vector2i(96, 64)
const DAY_SECONDS := 90.0
const TILE_SIZE := 16.0
const WALK_SPEED := 90.0
const SEEDS := 20
const DAYS := 10


func _init() -> void:
	assert(_fail_day(1160.0, 600.0, 400.0) == 4, "the plan's worked example runs out on day 4")
	var args := OS.get_cmdline_user_args()
	var map_id := args[0] if args.size() > 0 else "start"
	var speed_share := float(args[1]) if args.size() > 1 else 0.33
	var map: MapData = load("res://data/maps/%s.tres" % map_id)

	var items := _greedy_day(map)
	var heat_per_day := 0.0
	var lines: PackedStringArray = []
	for item: ItemData in items:
		heat_per_day += item.heat * items[item]
		lines.append("%s %.1f" % [item.display_name, items[item]])
	print("%s: greedy run gathers per day  %s  (%d°)" % [map.display_name, ", ".join(lines), heat_per_day])

	var income := heat_per_day * speed_share
	print("at %.2f of that speed: %d° a day" % [speed_share, income])
	print("day  cutoff  stock before lighting")
	var stock := 0.0
	for day in range(1, DAYS + 1):
		stock += income
		var cutoff := map.base_target_temperature + map.target_temperature_per_day * (day - 1)
		print("%3d  %6d  %6d%s" % [day, cutoff, stock, "  <- runs out" if stock < cutoff else ""])
		if stock < cutoff:
			break
		stock -= cutoff
	quit()


## Average items one greedy day gathers, over fixed seeds so runs repeat.
func _greedy_day(map: MapData) -> Dictionary[ItemData, float]:
	var blocks: Dictionary[StringName, BlockData] = {}
	for resource in DataDir.load_all("res://data/blocks"):
		var block := resource as BlockData
		blocks[block.id] = block
	var totals: Dictionary[ItemData, float] = {}
	for map_seed in SEEDS:
		var layout := MapGenerator.generate(map_seed + 1, MAP_SIZE.x, MAP_SIZE.y, map)
		var left: Dictionary[Vector2i, BlockData] = {}
		for cell: Vector2i in layout.cells:
			var block := blocks[layout.cells[cell]]
			if block.drop_item != null:
				left[cell] = block
		var at := Vector2(layout.spawn_cell)
		var elapsed := 0.0
		while not left.is_empty():
			var nearest := Vector2i.ZERO
			var nearest_distance := INF
			for cell: Vector2i in left:
				var distance := at.distance_to(Vector2(cell))
				if distance < nearest_distance:
					nearest_distance = distance
					nearest = cell
			var block := left[nearest]
			elapsed += maxf(nearest_distance - 1.0, 0.0) * TILE_SIZE / WALK_SPEED + block.hardness
			if elapsed > DAY_SECONDS:
				break
			totals[block.drop_item] = totals.get(block.drop_item, 0.0) + block.drop_count
			at = Vector2(nearest)
			left.erase(nearest)
	for item: ItemData in totals:
		totals[item] /= SEEDS
	return totals


static func _fail_day(income: float, base: float, per_day: float) -> int:
	var stock := 0.0
	for day in range(1, DAYS + 1):
		stock += income
		var cutoff := base + per_day * (day - 1)
		if stock < cutoff:
			return day
		stock -= cutoff
	return 0
