extends "res://battle/boundary_cc0_trial/landscape_preview.gd"
func _ready() -> void:
	super._ready()
	view.get_child(0).free()
	view.add_child(preload("res://battle/water_study/world.tscn").instantiate())
func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		view.get_child(0).handle_key(event.keycode)
