extends Button
func _ready() -> void:
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	add_theme_font_size_override("font_size",14)
	for state in ["normal","hover","pressed","disabled","focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.04,0.04,0.04) if state != "hover" else Color(0.19,0.19,0.19)
		style.set_corner_radius_all(22)
		add_theme_stylebox_override(state,style)
	add_theme_color_override("font_color",Color(0.7,0.7,0.7))
func _has_point(point: Vector2) -> bool:
	return point.distance_to(size*.5) <= size.x*.5
