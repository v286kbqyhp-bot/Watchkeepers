extends SceneTree
const WORK := "/Users/a488/Documents/ChatGPT/16days/art-work/2d/comics/imperial-council-v1"
func _initialize() -> void:
	var plate := Image.load_from_file(WORK + "/assets/background-style-reference.png")
	# Only the backgrounds were accepted. Generated portraits are never imported.
	plate.get_region(Rect2i(27,27,667,1034)).save_png(WORK + "/assets/castle-background.png")
	plate.get_region(Rect2i(734,27,687,347)).save_png(WORK + "/assets/council-background.png")
	for spec in [[3,Rect2i(1233,782,866,775),"king"],[15,Rect2i(1964,1261,709,751),"baron"]]:
		var img := Image.load_from_file(WORK + "/source-layers/layer-%02d.png" % spec[0])
		var cut := img.get_region(spec[1])
		cut.save_png(WORK + "/assets/" + spec[2] + "-original-lines.png")
		var review := Image.create(cut.get_width(), cut.get_height(), false, Image.FORMAT_RGBA8)
		review.fill(Color.WHITE)
		review.blend_rect(cut,Rect2i(Vector2i.ZERO,cut.get_size()),Vector2i.ZERO)
		review.save_png(WORK + "/assets/" + spec[2] + "-original-review.png")
	quit()
