extends GamePhase

## Shown before day one of every run: the day's flow in four lines (0072).


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		Audio.play(&"menu_select")
		finish()
