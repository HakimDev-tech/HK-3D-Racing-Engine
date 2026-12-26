extends Node

signal pause_toggle_requested


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		pause_toggle_requested.emit()
		get_viewport().set_input_as_handled()
