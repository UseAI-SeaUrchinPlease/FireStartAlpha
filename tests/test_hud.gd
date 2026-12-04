extends Node

const HUD := preload("res://scenes/ui/Hud.tscn")
const DAY_PHASE := preload("res://scenes/phases/DayPhase.tscn")
const WOOD: ItemData = preload("res://data/items/wood.tres")
const FLINT: ItemData = preload("res://data/items/flint.tres")
const SHARD: ItemData = preload("res://data/items/kin_shard.tres")

var _failures := 0


func _ready() -> void:
	_run()


func _run() -> void:
	GameState.reset()
	GameState.add_item(SHARD, 1)
	GameState.add_item(FLINT, 2)
	GameState.add_item(WOOD, 3)
	GameState.raining = true
	var hud: Hud = HUD.instantiate()
	add_child(hud)
	var slots := hud.get_node("%Inventory").get_children()
	var order: Array[Texture2D] = []
	for slot in slots:
		order.append((slot.get_child(0) as TextureRect).texture)
	_check(order == [WOOD.icon, FLINT.icon, SHARD.icon], "the inventory lists fuels, then igniters, then the kin shard")
	_check((hud.get_node("%WeatherLabel") as Label).text.ends_with("雨"), "the HUD shows rain")
	_check(Hud.weather_tint(Color.WHITE) != Color.WHITE, "rain tints the light")

	await _press(&"pause")
	_check(hud.options_open() and get_tree().paused, "Esc opens the options and pauses the game")
	_check((hud.get_node("%GuideLabel") as Label).text.contains(WOOD.display_name), "the options show the material guide")
	await _press(&"interact")
	_check(not hud.options_open() and not get_tree().paused, "E closes the options and resumes")
	hud.queue_free()

	for raining in [false, true]:
		GameState.reset()
		var map := GameState.map.duplicate() as MapData
		map.rain_chance = 1.0 if raining else 0.0
		GameState.map = map
		var day: DayPhase = DAY_PHASE.instantiate()
		add_child(day)
		await get_tree().process_frame
		var light := (day.get_node("%Daylight") as CanvasModulate).color
		_check(GameState.raining == raining and (light != Color.WHITE) == raining, "a %s morning starts with %s light" % ["rainy" if raining else "dry", "tinted" if raining else "plain"])
		_check((day.get_node("%Hud/%WeatherLabel") as Label).text.ends_with("雨" if raining else "晴れ"), "the day's HUD shows the weather it rolled")
		day.queue_free()
	GameState.reset()

	await _check_layouts()

	if _failures == 0:
		print("test_hud: OK")
	get_tree().quit(1 if _failures > 0 else 0)


# The longest texts: a real four-digit cutoff for the day's task, and the title and how-to screens.
func _check_layouts() -> void:
	# Headless runs use a square window; the anchored screens need the game's design size.
	get_window().size = Vector2i(_screen().size)
	await get_tree().process_frame
	GameState.map = load("res://data/maps/orpheus.tres")
	GameState.reset()
	GameState.day = 10
	GameState.add_item(WOOD, 99)
	GameState.add_item(FLINT, 99)
	GameState.add_item(SHARD, 99)
	var day: DayPhase = DAY_PHASE.instantiate()
	add_child(day)
	await get_tree().process_frame
	var hud: Hud = day.get_node("%Hud")
	var tasks := hud.get_node("%TaskLabel") as Label
	_check(tasks.text.contains("%d°" % GameState.target_temperature()), "the day's task names the cutoff")
	var controls := hud.get_node("%ControlsLabel") as Label
	_check(controls.text.contains("J  掘る"), "the day lists the keys")
	var screen := _screen()
	var placed := true
	for label: Control in [tasks, controls]:
		var rect := label.get_global_rect()
		placed = placed and screen.encloses(rect)
		for other in ["%Inventory", "%HPLabel", "%HPBar", "%TimeLabel"]:
			placed = placed and not rect.intersects(hud.get_node(other).get_global_rect())
	_check(placed and not tasks.get_global_rect().intersects(controls.get_global_rect()), "the tasks and keys stay on screen and clear of the rest of the HUD")
	day.queue_free()
	GameState.reset()

	for path in ["res://scenes/main/Title.tscn", "res://scenes/main/HowToPlay.tscn"]:
		var scene: Node = load(path).instantiate()
		add_child(scene)
		await get_tree().process_frame
		var layout := scene.get_node("UI/Root/Layout") as Control
		_check(screen.encloses(layout.get_global_rect()), "%s stays on screen" % path.get_file())
		scene.queue_free()


func _screen() -> Rect2:
	return Rect2(0.0, 0.0, ProjectSettings.get_setting("display/window/size/viewport_width"), ProjectSettings.get_setting("display/window/size/viewport_height"))


func _press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	get_viewport().push_input(event)
	await get_tree().process_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error("FAIL: " + message)
