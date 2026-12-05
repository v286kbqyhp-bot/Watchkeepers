extends Control
## Author-requested large yellow marker: a vertical bar followed by a greater-than sign.

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("171c1b"))
	draw_rect(Rect2(Vector2(3, 3), size - Vector2(6, 6)), Color("e8bd4d"))
	var ink := Color("171c1b")
	draw_rect(Rect2(18, 13, 5, 26), ink)
	# Pixel steps keep the chevron on the same hard-edged grid as the comic.
	for i in 6:
		draw_rect(Rect2(32 + i * 3, 12 + i * 2, 5, 4), ink)
		draw_rect(Rect2(32 + i * 3, 36 - i * 2, 5, 4), ink)
