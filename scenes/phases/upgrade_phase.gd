class_name UpgradePhase
extends GamePhase

enum Screen { MENU, CRAFT, ENHANCE }
enum Choice { ENHANCE, CRAFT, HEAL, NEXT_DAY }

const ROW_SCENE := preload("res://scenes/ui/MenuRow.tscn")
# shortcut: list order is fixed here; move it into UpgradeData if equipment becomes moddable.
const EQUIPMENT_ORDER: Array[StringName] = [&"pickaxe", &"sword", &"gauntlet", &"boots", &"armor"]

var screen := Screen.MENU

var _equipment: Array[UpgradeData] = []
var _rows: Array[MenuRow] = []
var _focus := 0

@onready var _title_label: Label = %TitleLabel
@onready var _hp_label: Label = %HPLabel
@onready var _rows_container: VBoxContainer = %Rows


func _ready() -> void:
	_title_label.text = "%d日目の夜   自強化" % GameState.day
	for resource in DataDir.load_all("res://data/upgrades"):
		_equipment.append(resource as UpgradeData)
	_equipment.sort_custom(func(a: UpgradeData, b: UpgradeData) -> bool:
		return EQUIPMENT_ORDER.find(a.id) < EQUIPMENT_ORDER.find(b.id))
	show_screen(Screen.MENU)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("move_down"):
		set_focus(_focus + 1)
		Audio.play(&"menu_move")
	elif event.is_action_pressed("move_up"):
		set_focus(_focus - 1)
		Audio.play(&"menu_move")
	elif event.is_action_pressed("interact"):
		activate_focused()


func show_screen(next: Screen, focus := 0) -> void:
	screen = next
	for row in _rows:
		row.queue_free()
	_rows.clear()
	var count := Choice.size() if screen == Screen.MENU else _equipment.size() + 1
	for i in count:
		var row: MenuRow = ROW_SCENE.instantiate()
		_rows_container.add_child(row)
		_rows.append(row)
	set_focus(focus)
	_refresh()


func activate_focused() -> void:
	if screen == Screen.MENU:
		_activate_menu(_focus)
		return
	if _focus == _equipment.size():
		Audio.play(&"menu_select")
		show_screen(Screen.MENU, Choice.CRAFT if screen == Screen.CRAFT else Choice.ENHANCE)
		return
	var upgrade := _equipment[_focus]
	if _can_choose(upgrade) and GameState.upgrade_equipment(upgrade):
		Audio.play(&"pickup")
		_refresh()


func row_count() -> int:
	return _rows.size()


func set_focus(index: int) -> void:
	_focus = wrapi(index, 0, _rows.size())
	for i in _rows.size():
		_rows[i].focused = i == _focus


func _activate_menu(button: int) -> void:
	match button:
		Choice.ENHANCE:
			Audio.play(&"menu_select")
			show_screen(Screen.ENHANCE)
		Choice.CRAFT:
			Audio.play(&"menu_select")
			show_screen(Screen.CRAFT)
		Choice.HEAL:
			if GameState.heal_with_shard():
				Audio.play(&"pickup")
				_refresh()
		Choice.NEXT_DAY:
			Audio.play(&"menu_select")
			finish()


# 装備製作 lists what is not made yet; パラメーター強化 lists what is (0036).
func _can_choose(upgrade: UpgradeData) -> bool:
	var made := GameState.upgrade_level(upgrade) > 0
	return (made if screen == Screen.ENHANCE else not made) and GameState.can_upgrade(upgrade)


func _refresh() -> void:
	_hp_label.text = "HP %d / %d   眷属の欠片 %d" % [GameState.hp, GameState.max_hp, GameState.inventory.get(GameState.SHARD, 0)]
	if screen == Screen.MENU:
		_set_row(Choice.ENHANCE, "パラメーター強化", "作った装備のレベルを上げる", "", true)
		_set_row(Choice.CRAFT, "装備製作", "素材で装備を作る", "", true)
		_set_row(Choice.HEAL, "ライフ回復", "眷属の欠片1個で体力 +%d" % GameState.HEAL_PER_SHARD, "", GameState.can_heal())
		_set_row(Choice.NEXT_DAY, "夜を明かす", "", "", true)
		return
	for i in _equipment.size():
		var upgrade := _equipment[i]
		_set_row(i, upgrade.display_name, _detail(upgrade), _cost(upgrade), _can_choose(upgrade))
	_set_row(_equipment.size(), "戻る", "", "", true)


func _set_row(index: int, name_text: String, detail: String, cost: String, available: bool) -> void:
	_rows[index].set_texts(name_text, detail, cost)
	_rows[index].available = available


func _detail(upgrade: UpgradeData) -> String:
	var level := GameState.upgrade_level(upgrade)
	if level == 0:
		return upgrade.description
	return "Lv %d / %d   %s" % [level, upgrade.max_level, upgrade.description]


func _cost(upgrade: UpgradeData) -> String:
	var level := GameState.upgrade_level(upgrade)
	if screen == Screen.CRAFT and level > 0:
		return "製作済み"
	if screen == Screen.ENHANCE and level == 0:
		return "未製作"
	if level >= upgrade.max_level:
		return "MAX"
	var parts: PackedStringArray = []
	var cost := GameState.upgrade_cost(upgrade)
	for item: ItemData in cost:
		var label := "欠片" if item == GameState.SHARD else item.display_name
		parts.append("%s %d / %d" % [label, GameState.inventory.get(item, 0), cost[item]])
	return "   ".join(parts)
