class_name FirePhase
extends GamePhase

signal cancelled

const SLOT_SCENE := preload("res://scenes/ui/FireSlot.tscn")
const RESULT_DELAY := 2.0
# A sixth of the old 0.4, since the cutoff went up sixfold (0066).
const FLAME_PER_DEGREE := 0.4 / 6.0
const FLAME_MIN := 24
const FLAME_MAX := 140

var can_cancel := false

var _slots: Array[FireSlot] = []
var _focus := 0
var _resolved := false

@onready var _title_label: Label = %TitleLabel
@onready var _predict_label: Label = %PredictLabel
@onready var _temp_gauge: ProgressBar = %TempGauge
@onready var _result_label: Label = %ResultLabel
@onready var _flame: CPUParticles2D = %Flame
@onready var _smoke: CPUParticles2D = %Smoke
@onready var _slots_grid: GridContainer = %Slots
@onready var _back_label: Label = %BackLabel
@onready var _hint_label: Label = %HintLabel


func _ready() -> void:
	for item in _fire_items():
		var slot: FireSlot = SLOT_SCENE.instantiate()
		_slots_grid.add_child(slot)
		_slots_grid.move_child(slot, _slots.size())
		slot.setup(item, GameState.inventory[item])
		_slots.append(slot)
	_title_label.text = "%d日目   着火   足切り %d°" % [GameState.day, GameState.target_temperature()]
	if GameState.raining:
		_title_label.text += "   雨（温度 ×%.1f、鱗片で ×%.1f）" % [FireCalculator.RAIN_MULTIPLIER, FireCalculator.SHIELDED_RAIN_MULTIPLIER]
	_back_label.visible = can_cancel
	if can_cancel:
		_hint_label.text += "   戻るで E 昼に戻る"
	_temp_gauge.max_value = GameState.target_temperature()
	_set_focus(0)
	_refresh_prediction()
	# Every slot starts full, so this is the hottest fire the player can make.
	if not can_cancel and FireCalculator.temperature(_contributions(), GameState.raining) < GameState.target_temperature():
		_resolve_failure("全部入れても足りない…")


func _unhandled_input(event: InputEvent) -> void:
	if _resolved:
		return
	if event.is_action_pressed("move_right"):
		_set_focus(_focus + 1)
		Audio.play(&"menu_move")
	elif event.is_action_pressed("move_left"):
		_set_focus(_focus - 1)
		Audio.play(&"menu_move")
	elif event.is_action_pressed("interact"):
		# The day resumes inside cancel(); without this the same press reopens the ignition screen.
		get_viewport().set_input_as_handled()
		if _focus == _slots.size():
			cancel()
		else:
			ignite()
	elif _focus == _slots.size():
		return
	elif event.is_action_pressed("move_up", true):
		_slots[_focus].change_count(1)
		_refresh_prediction()
		Audio.play(&"menu_move")
	elif event.is_action_pressed("move_down", true):
		_slots[_focus].change_count(-1)
		_refresh_prediction()
		Audio.play(&"menu_move")


func cancel() -> void:
	if _resolved or not can_cancel:
		return
	_resolved = true
	Audio.play(&"menu_select")
	cancelled.emit()


func ignite() -> void:
	if _resolved:
		return
	var contributions := _contributions()
	var temperature := FireCalculator.temperature(contributions, GameState.raining)
	var target := GameState.target_temperature()
	if temperature < target:
		_result_label.text = "足切り温度に届いていない  %d° / %d°" % [temperature, target]
		Audio.play(&"menu_move")
		return
	_resolved = true
	for item: ItemData in contributions:
		GameState.remove_item(item, contributions[item])
	GameState.fire_temperature = temperature
	GameState.fire_contributions = contributions
	_result_label.text = "火がついた！  %d°" % temperature
	_flame.amount = clampi(int(temperature * FLAME_PER_DEGREE), FLAME_MIN, FLAME_MAX)
	_flame.emitting = true
	Audio.play(&"fire_success")
	await get_tree().create_timer(RESULT_DELAY).timeout
	finish()


func _resolve_failure(message: String) -> void:
	_resolved = true
	_result_label.text = message
	_smoke.restart()
	Audio.play(&"fire_fail")
	await get_tree().create_timer(RESULT_DELAY).timeout
	fail()


func _set_focus(index: int) -> void:
	var targets := _slots.size() + (1 if can_cancel else 0)
	_focus = wrapi(index, 0, targets)
	for i in _slots.size():
		_slots[i].focused = i == _focus
	_back_label.modulate = FireSlot.FOCUSED_COLOR if _focus == _slots.size() else Color.WHITE


func _fire_items() -> Array[ItemData]:
	var items: Array[ItemData] = []
	for item: ItemData in GameState.inventory:
		if item.fire_role != ItemData.FireRole.NONE and GameState.inventory[item] > 0:
			items.append(item)
	items.sort_custom(func(a: ItemData, b: ItemData) -> bool: return a.fire_role < b.fire_role)
	return items


func _contributions() -> Dictionary[ItemData, int]:
	var result: Dictionary[ItemData, int] = {}
	for slot in _slots:
		if slot.item != null and slot.count > 0:
			result[slot.item] = slot.count
	return result


func _refresh_prediction() -> void:
	_result_label.text = ""
	var predicted := FireCalculator.temperature(_contributions(), GameState.raining)
	_predict_label.text = "予想 %d°" % predicted
	_temp_gauge.value = predicted
