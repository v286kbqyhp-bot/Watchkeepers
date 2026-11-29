extends Node
## Cabinet draft, authored with Pixelorama's native Project / PixelLayer / PixelCel API.
## Flat material colours only. Directional illumination and UI are outside this draft.

const OUT := "/Users/a488/Documents/ChatGPT/16days/docs/art/shop/counter-v1"
const SIZE := Vector2i(512, 216)
const WOOD := Color("a16640")
const WOOD_RED := Color("9b603d")
const WOOD_OCHRE := Color("a36a44")
const WOOD_GRAIN := Color("885235")
const WOOD_GRAIN_SOFT := Color("955c3b")
const JOINT := Color("67432f")
const OUTLINE := Color("4b3229")
const CLOTH := Color("683a49")
const THREAD := Color("734250")
const THREAD_DARK := Color("603543")

var layers: Array = []
var paint: Image
var doc: Project


func _ready() -> void:
	build.call_deferred()


func new_layer(label: String, key: String) -> void:
	paint = Image.create(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	layers.append({"name": label, "key": key, "image": paint})


func polygon(points: Array, colour: Color) -> void:
	var shape := PackedVector2Array()
	for p in points:
		shape.append(Vector2(p[0], p[1]))
	var bounds := Rect2(shape[0], Vector2.ZERO)
	for point in shape:
		bounds = bounds.expand(point)
	for y in range(maxi(0, floori(bounds.position.y)), mini(SIZE.y, ceili(bounds.end.y))):
		for x in range(maxi(0, floori(bounds.position.x)), mini(SIZE.x, ceili(bounds.end.x))):
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), shape):
				paint.set_pixel(x, y, colour)


func line(points: Array, colour: Color, width := 1) -> void:
	for i in range(points.size() - 1):
		var a := Vector2(points[i][0], points[i][1])
		var b := Vector2(points[i + 1][0], points[i + 1][1])
		var steps := maxi(1, ceili(maxf(absf(a.x - b.x), absf(a.y - b.y))))
		for n in range(steps + 1):
			var p := Vector2i(a.lerp(b, float(n) / steps).round())
			paint.fill_rect(Rect2i(p, Vector2i(width, width)), colour)


func offset(points: Array, x: int, y: int) -> Array:
	var result: Array = []
	for p in points:
		result.append([p[0] + x, p[1] + y])
	return result


func clipped_to(mask: Image) -> void:
	for y in SIZE.y:
		for x in SIZE.x:
			if mask.get_pixel(x, y).a == 0:
				paint.set_pixel(x, y, Color.TRANSPARENT)


func body() -> void:
	new_layer("柜身 · 木板基底", "body")
	polygon([[8, 12], [504, 12], [508, 203], [503, 215], [8, 215], [3, 203]], OUTLINE)
	polygon([[10, 15], [502, 15], [505, 202], [501, 212], [10, 212], [6, 202]], WOOD)
	# Separate timber boards have small intrinsic colour differences, independent of height.
	polygon([[13, 21], [109, 21], [109, 207], [11, 207]], WOOD_RED)
	polygon([[110, 21], [230, 21], [230, 207], [110, 207]], WOOD_OCHRE)
	polygon([[352, 21], [476, 21], [477, 207], [352, 207]], WOOD_RED)
	for x in [109, 230, 351, 477]:
		line([[x, 23], [x, 207]], JOINT)
	line([[15, 25], [12, 87], [10, 149], [10, 203]], JOINT)
	line([[496, 25], [499, 98], [501, 167], [501, 203]], JOINT)
	var base := paint
	new_layer("柜身 · 顺纹与接缝", "body_grain")
	for path in [
		[[10, 36], [10, 62], [9, 68], [9, 82]],
		[[8, 127], [9, 143], [8, 151], [8, 175]],
		[[503, 42], [503, 66], [504, 76]],
		[[505, 143], [504, 165], [505, 177], [505, 190]],
		[[31, 25], [48, 25], [55, 24], [73, 24]],
		[[177, 25], [195, 25], [200, 26], [222, 26]],
		[[283, 25], [309, 25], [314, 24], [329, 24]],
		[[391, 26], [405, 26], [411, 25], [436, 25]],
		[[28, 103], [47, 103], [52, 102], [66, 102]],
		[[169, 102], [187, 102], [196, 103], [215, 103]],
		[[291, 104], [316, 104], [320, 103], [335, 103]],
		[[421, 102], [431, 102], [436, 104], [456, 104]],
		[[42, 198], [66, 198], [70, 197], [89, 197]],
		[[179, 198], [193, 198], [197, 199], [216, 199]],
		[[279, 199], [298, 199], [303, 198], [323, 198]],
		[[408, 197], [423, 197], [431, 198], [449, 198]]
	]:
		line(path, WOOD_GRAIN_SOFT)
	clipped_to(base)


func cloth_panels() -> void:
	for row in 2:
		for col in 4:
			var x := 16 + 120 * col
			var y := 31 + 95 * row
			new_layer("布衬 · %s排 %d" % ["上" if row == 0 else "下", col + 1], "lining_%d_%d" % [row + 1, col + 1])
			polygon(offset([[11, 3], [101, 3], [109, 56], [4, 56]], x, y), CLOTH)
			# Textile seams and sparse yarn marks; no bright rim, cast shadow or gradient.
			line(offset([[14, 8], [12, 23], [9, 43], [9, 51]], x, y), THREAD_DARK)
			line(offset([[97, 8], [99, 25], [102, 46]], x, y), THREAD_DARK)
			line(offset([[13, 52], [32, 52], [40, 51], [57, 51]], x, y), THREAD)
			line(offset([[66, 52], [83, 52], [87, 51], [100, 51]], x, y), THREAD)
			var shift := (row * 3 + col * 7) % 19
			line(offset([[23 + shift, 17], [26 + shift, 17]], x, y), THREAD_DARK)
			line(offset([[63 - shift, 35], [66 - shift, 35]], x, y), THREAD_DARK)
			line(offset([[77, 22 + col], [80, 22 + col]], x, y), THREAD)


func display_frames() -> void:
	new_layer("陈列木框 · 八格独立开口", "display_frames")
	for row in 2:
		for col in 4:
			var x := 16 + 120 * col
			var y := 31 + 95 * row
			polygon(offset([[8, 0], [104, 0], [113, 66], [0, 66]], x, y), OUTLINE)
			polygon(offset([[9, 2], [103, 2], [111, 64], [2, 64]], x, y), WOOD)
			# Ring opening is genuinely transparent; cloth remains independently editable below it.
			polygon(offset([[13, 5], [99, 5], [106, 54], [7, 54]], x, y), Color.TRANSPARENT)
			line(offset([[12, 5], [6, 54], [106, 54], [100, 5]], x, y), JOINT)
			line(offset([[3, 60], [109, 60]], x, y), JOINT)
			# Exposed corner joinery follows the timber outline, with no corner ornaments.
			line(offset([[6, 4], [11, 9]], x, y), JOINT)
			line(offset([[104, 5], [100, 9]], x, y), JOINT)
	var frame_mask := paint
	new_layer("陈列木框 · 木质纹路", "frame_grain")
	for row in 2:
		for col in 4:
			var x := 16 + 120 * col
			var y := 31 + 95 * row
			line(offset([[16, 3], [31, 3], [36, 2], [48, 2]], x, y), WOOD_GRAIN_SOFT)
			line(offset([[70, 3], [77, 3], [82, 4], [93, 4]], x, y), WOOD_GRAIN_SOFT)
			line(offset([[5, 35], [4, 47], [4, 53]], x, y), WOOD_GRAIN)
			line(offset([[105, 27], [106, 35], [107, 44]], x, y), WOOD_GRAIN_SOFT)
			var variant := (col + row) % 3
			line(offset([[13 + variant * 8, 58], [29 + variant * 8, 58], [34 + variant * 8, 57], [52 + variant * 8, 57]], x, y), WOOD_GRAIN_SOFT)
			line(offset([[77 - variant * 4, 62], [91 - variant * 4, 62], [96 - variant * 4, 61]], x, y), WOOD_GRAIN)
	clipped_to(frame_mask)


func tabletop_and_rails() -> void:
	new_layer("台面与横档 · 木材基底", "tabletop_rails")
	polygon([[11, 1], [499, 1], [511, 8], [511, 18], [505, 22], [6, 22], [0, 18], [0, 8]], OUTLINE)
	polygon([[12, 3], [498, 3], [508, 9], [508, 17], [504, 20], [7, 20], [3, 17], [3, 9]], WOOD)
	line([[3, 10], [508, 10]], JOINT)
	# Small board-to-board changes are material colour, not a lit top face.
	polygon([[17, 4], [151, 4], [151, 9], [7, 9]], WOOD_RED)
	polygon([[313, 4], [493, 4], [502, 9], [313, 9]], WOOD_OCHRE)
	line([[152, 3], [152, 9]], JOINT)
	line([[312, 3], [312, 9]], JOINT)
	for y in [107, 202]:
		polygon([[5, y], [506, y], [511, y + 4], [510, y + 10], [505, y + 14], [6, y + 14], [1, y + 10], [0, y + 4]], OUTLINE)
		polygon([[7, y + 2], [504, y + 2], [508, y + 5], [507, y + 9], [504, y + 12], [7, y + 12], [4, y + 9], [3, y + 5]], WOOD)
		line([[4, y + 5], [507, y + 5]], JOINT)
		line([[21, y + 7], [21, y + 10]], JOINT)
		line([[490, y + 7], [490, y + 10]], JOINT)
	var rail_mask := paint
	new_layer("台面与横档 · 顺纹细节", "tabletop_grain")
	for path in [
		[[26, 7], [49, 7], [56, 6], [75, 6], [79, 7], [94, 7]],
		[[101, 5], [122, 5], [129, 6], [143, 6]],
		[[173, 7], [194, 7], [201, 6], [229, 6]],
		[[236, 4], [246, 4], [252, 5], [270, 5], [275, 6], [294, 6]],
		[[341, 7], [366, 7], [375, 6], [390, 6]],
		[[412, 5], [425, 5], [430, 6], [456, 6], [461, 7], [481, 7]],
		[[19, 15], [36, 15], [43, 14], [62, 14]],
		[[84, 18], [104, 18], [110, 17], [134, 17]],
		[[186, 14], [203, 14], [211, 15], [239, 15]],
		[[285, 17], [302, 17], [308, 16], [336, 16], [342, 17], [359, 17]],
		[[399, 14], [418, 14], [423, 15], [447, 15]],
		[[457, 18], [471, 18], [476, 17], [491, 17]]
	]:
		line(path, WOOD_GRAIN_SOFT)
	# Knots are short, tapering grain clusters; they are not repeated stripe textures.
	line([[70, 14], [75, 13], [81, 13], [85, 14], [81, 15], [75, 15], [70, 14]], WOOD_GRAIN)
	line([[372, 15], [377, 14], [382, 14], [386, 15], [382, 16], [377, 16]], WOOD_GRAIN)
	for row in 2:
		var y := 107 + 95 * row
		var variants: Array = [
			[[29, y + 9], [53, y + 9], [58, y + 8], [79, y + 8]],
			[[104, y + 4], [127, y + 4], [133, y + 3], [151, y + 3]],
			[[174, y + 8], [192, y + 8], [199, y + 9], [225, y + 9]],
			[[251, y + 4], [278, y + 4], [285, y + 3], [304, y + 3]],
			[[326, y + 9], [346, y + 9], [354, y + 8], [376, y + 8]],
			[[403, y + 4], [421, y + 4], [429, y + 3], [450, y + 3]],
			[[456, y + 9], [472, y + 9], [478, y + 8], [493, y + 8]]
		]
		for path in variants:
			line(path, WOOD_GRAIN_SOFT)
	clipped_to(rail_mask)


func build() -> void:
	# Use Pixelorama's full UI environment so native save/open and previews are real.
	await get_tree().create_timer(1.5).timeout
	var main := get_tree().current_scene
	if is_instance_valid(main.get("splash_dialog")):
		(main.get("splash_dialog") as Window).hide()
	body()
	cloth_panels()
	display_frames()
	tabletop_and_rails()
	doc = Project.new([], "柜台样稿", SIZE)
	var frame := Frame.new()
	for i in layers.size():
		var entry: Dictionary = layers[i]
		var native_layer := PixelLayer.new(doc, entry.name)
		native_layer.index = i
		doc.layers.append(native_layer)
		frame.cels.append(native_layer.new_cel_from_image(entry.image))
	doc.frames.append(frame)
	doc.include_blended_images = true
	Global.projects.append(doc)
	Global.current_project_index = Global.projects.size() - 1
	DirAccess.make_dir_recursive_absolute(OUT.path_join("parts"))
	var assembled := doc.new_empty_image()
	DrawingAlgos.blend_layers(assembled, frame, Vector2i.ZERO, doc)
	assembled.save_png(OUT.path_join("counter.png"))
	for entry: Dictionary in layers:
		(entry.image as Image).save_png(OUT.path_join("parts").path_join(entry.key + ".png"))
	var review := Image.new()
	review.copy_from(assembled)
	review.resize(SIZE.x * 3, SIZE.y * 3, Image.INTERPOLATE_NEAREST)
	review.save_png(OUT.path_join("counter-review-3x.png"))
	var ok := OpenSave.save_pxo_file(OUT.path_join("counter.pxo"), false, doc)
	print("CABINET_SOURCE_SAVED ", ok, " layers=", layers.size(), " size=", SIZE)
	# Reopen the saved native document for the software preview, not an imported flat PNG.
	OpenSave.open_pxo_file(OUT.path_join("counter.pxo"), false, true)
	await get_tree().create_timer(1.0).timeout
	for node in get_tree().get_nodes_in_group("CanvasCameras"):
		if node.has_method("fit_to_frame"):
			node.fit_to_frame(SIZE)
	await get_tree().create_timer(1.0).timeout
	var screen := get_viewport().get_texture().get_image()
	screen.save_png(OUT.path_join("pixelorama-editor.png"))
	print("CABINET_EDITOR_CAPTURED")
	if OS.get_environment("CABINET_QUIT") == "1":
		get_tree().quit(0 if ok else 1)
