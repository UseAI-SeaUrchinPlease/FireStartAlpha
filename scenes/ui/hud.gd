class_name Hud
extends CanvasLayer

## The day and night HUD, laid out like the screen sketch (0029, 0063).

const ICON_SIZE := Vector2(16, 16)
const RAIN_TINT := Color(0.7, 0.78, 1.0)

@onready var _time_label: Label = %TimeLabel
@onready var _detail_label: Label = %DetailLabel
@onready var _task_label: Label = %TaskLabel
@onready var _controls_label: Label = %ControlsLabel
@onready var _hp_bar: ProgressBar = %HPBar
@onready var _hp_label: Label = %HPLabel
@onready var _inventory: HBoxContainer = %Inventory
@onready var _weather_label: Label = %WeatherLabel
@onready var _options: Control = %Options
@onready var _guide_label: Label = %GuideLabel


func _ready() -> void:
	GameState.inventory_changed.connect(_refresh_inventory)
	GameState.hp_changed.connect(_refresh_hp)
	refresh_weather()
	_guide_label.text = _material_guide()
	_options.visible = false
	_refresh_inventory()
	_refresh_hp()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or (options_open() and event.is_action_pressed("interact")):
		get_viewport().set_input_as_handled()
		Audio.play(&"menu_select")
		set_options_open(not options_open())


## The day rolls the weather after its children are ready, so it calls this again.
func refresh_weather() -> void:
	_weather_label.text = "天候  雨" if GameState.raining else "天候  晴れ"


func set_time(text: String) -> void:
	_time_label.text = text


func set_detail(text: String) -> void:
	_detail_label.text = text


func set_tasks(lines: PackedStringArray) -> void:
	_task_label.text = "\n".join(lines)


## The keys for this phase, listed under the options key (0071).
func set_controls(lines: PackedStringArray) -> void:
	_controls_label.text = "\n".join(lines)


func options_open() -> bool:
	return _options.visible


## Opening the options pauses the game (0033). While it is open the HUD must keep running
## to hear the close key, but otherwise it follows its phase so a paused day ignores Esc.
func set_options_open(open: bool) -> void:
	_options.visible = open
	get_tree().paused = open
	process_mode = Node.PROCESS_MODE_ALWAYS if open else Node.PROCESS_MODE_INHERIT


## Darkens or brightens the phase's own light colour for rain.
static func weather_tint(color: Color) -> Color:
	return color * RAIN_TINT if GameState.raining else color


func _refresh_hp() -> void:
	_hp_bar.max_value = GameState.max_hp
	_hp_bar.value = GameState.hp
	_hp_label.text = "%d / %d" % [GameState.hp, GameState.max_hp]


func _refresh_inventory() -> void:
	for child in _inventory.get_children():
		child.queue_free()
	for item in _inventory_order():
		var slot := VBoxContainer.new()
		slot.add_theme_constant_override("separation", 0)
		var icon := TextureRect.new()
		icon.texture = item.icon
		icon.custom_minimum_size = ICON_SIZE
		icon.stretch_mode = TextureRect.STRETCH_SCALE
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var count := Label.new()
		count.text = str(GameState.inventory[item])
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		count.add_theme_font_size_override("font_size", 10)
		slot.add_child(icon)
		slot.add_child(count)
		_inventory.add_child(slot)


## Fuels, then igniters, then everything without a fire role (the kin shard).
func _inventory_order() -> Array[ItemData]:
	var items: Array[ItemData] = []
	for item: ItemData in GameState.inventory:
		items.append(item)
	items.sort_custom(_before)
	return items


func _before(a: ItemData, b: ItemData) -> bool:
	if _rank(a) != _rank(b):
		return _rank(a) < _rank(b)
	return String(a.id) < String(b.id)


func _rank(item: ItemData) -> int:
	match item.fire_role:
		ItemData.FireRole.FUEL, ItemData.FireRole.TINDER:
			return 0
		ItemData.FireRole.IGNITER:
			return 1
	return 2


func _material_guide() -> String:
	var items: Array[ItemData] = []
	for resource in DataDir.load_all("res://data/items"):
		var item := resource as ItemData
		if item.fire_role != ItemData.FireRole.NONE:
			items.append(item)
	items.sort_custom(_before)
	var lines: PackedStringArray = []
	for item in items:
		lines.append("%s　%s" % [item.display_name, item.description])
	return "\n".join(lines)
