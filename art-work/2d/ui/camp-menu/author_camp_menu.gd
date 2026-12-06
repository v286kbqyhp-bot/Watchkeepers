extends Node
## 将正式设施场景的实拍和导航图层存进 Pixelorama 原稿。
## 图集坐标与 game/camp/camp_menu_skin.gd 对应。
const CANVAS := Vector2i(560, 256)
const RAIL := Vector2i(190, 124)
const VIEW := Vector2i(94, 124)
const TAG := Vector2i(108, 29)
const TAG_X := 78
const TAG_Y := 12
const TAG_STEP := 32
const START := Vector2i(84, 32)
const START_ORIGIN := Vector2i(290, 128)
const WALLET := Vector2i(64, 23)
const WALLET_ORIGIN := Vector2i(290, 166)

const INK := Color("#161e1a")
const PATINA := Color("#826749")
const LIGHT := Color("#c3a075")
const FACES := [
	[Color("#35473d"), Color("#28392f"), Color("#728276")],
	[Color("#e7c488"), Color("#c69961"), Color("#ffe0a3")],
	[Color("#cc9f66"), Color("#ab7846"), Color("#e5bd84")],
]
const DEPART_FACES := [
	[Color("#f3cc70"), Color("#d29e44"), Color("#ffebac")],
	[Color("#ffe297"), Color("#ebb756"), Color("#fff1be")],
	[Color("#dbac53"), Color("#b8873c"), Color("#f3ca79")],
]

var _repo := OS.get_environment("CAMP_MENU_ROOT")
var _captures := OS.get_environment("CAMP_MENU_CAPTURE_DIR")


func _ready() -> void:
	_draw.call_deferred()


func _draw() -> void:
	if _repo.is_empty() or _captures.is_empty():
		printerr("Set CAMP_MENU_ROOT and CAMP_MENU_CAPTURE_DIR.")
		get_tree().quit(1)
		return
	var frame := _empty()
	var views := _empty()
	var tabs := _empty()
	var controls := _empty()
	_draw_frame(frame)
	var crops := [
		["forge", Rect2i(0, 56, 188, 268), 0.90],
		["shop", Rect2i(172, 13, 208, 286), 0.86],
		["prep", Rect2i(364, 300, 198, 264), 1.0],
	]
	for index in crops.size():
		var photo := Image.load_from_file(_captures.path_join(crops[index][0] + ".png"))
		if photo == null or not Rect2i(Vector2i.ZERO, photo.get_size()).encloses(crops[index][1]):
			printerr("Missing or undersized source render: ", crops[index][0])
			get_tree().quit(1)
			return
		_draw_view(views, index, photo.get_region(crops[index][1]), crops[index][2])
		for state in FACES.size():
			_draw_tab(tabs, index, state)
	for state in DEPART_FACES.size():
		_draw_start(controls, state)
	_draw_wallet(controls)
	await _save([frame, views, tabs, controls], ["弧形框与铜边", "锻炉、货架、营火实拍", "标签的常态、选中和按下", "出征与左上资源栏"])


func _outer_edge(y: int) -> int:
	var t := (float(y) - 61.0) / 77.0
	return floori(125.0 + 64.0 * sqrt(1.0 - t * t))


func _view_edge(y: int) -> int:
	var t := (float(y) - 56.0) / 69.0
	return floori(62.0 + 30.0 * sqrt(1.0 - t * t))


func _draw_frame(layer: Image) -> void:
	for y in RAIL.y:
		var outer := _outer_edge(y)
		var seam := _view_edge(y)
		for x in outer:
			var lip := mini(mini(y, RAIL.y - 1 - y), outer - 1 - x)
			var color := Color("#22332b")
			if lip <= 1:
				color = INK
			elif lip == 2:
				color = PATINA if y < 80 else Color("#564e38")
			elif y == 3 or y == RAIL.y - 5:
				color = Color("#4c4c36")
			elif x >= seam - 3 and x <= seam + 1:
				color = LIGHT if x == seam - 1 and y < 91 else PATINA if x < seam else INK
			elif lip <= 5:
				color = Color("#2c3c31")
			layer.set_pixel(x, y, color)


func _draw_view(layer: Image, index: int, photo: Image, gamma: float) -> void:
	photo.resize(VIEW.x, VIEW.y, Image.INTERPOLATE_NEAREST)
	var origin := Vector2i(index * 96, 128)
	for y in range(4, VIEW.y - 5):
		for x in _view_edge(y) - 3:
			var pixel := photo.get_pixel(x, y)
			layer.set_pixelv(origin + Vector2i(x, y), Color(pow(pixel.r, gamma), pow(pixel.g, gamma), pow(pixel.b, gamma)))


func _draw_tab(layer: Image, index: int, state: int) -> void:
	var origin := Vector2i(196 + index * TAG.x, state * TAG.y)
	var colors: Array = FACES[state]
	for y in TAG.y:
		var rail_y := TAG_Y + TAG_STEP * index + y
		var left := maxi(0, _view_edge(rail_y) - TAG_X + 2)
		var right := _outer_edge(rail_y) - TAG_X - 5
		for x in range(left, right):
			var inset := mini(x - left, right - 1 - x)
			if inset < 2 and (y == 0 or y == TAG.y - 1):
				continue
			layer.set_pixelv(origin + Vector2i(x, y), _surface_color(colors, y, TAG.y, inset))


func _draw_start(layer: Image, state: int) -> void:
	var origin := START_ORIGIN + Vector2i(state * START.x, 0)
	var colors: Array = DEPART_FACES[state]
	for y in START.y:
		var left := roundi(absf(float(y) - 15.5) * 0.75)
		for x in range(left, START.x):
			var color := _surface_color(colors, y, START.y, x - left)
			layer.set_pixelv(origin + Vector2i(x, y), color)


func _surface_color(colors: Array, y: int, height: int, inset: int) -> Color:
	if y == 0:
		return colors[2]
	if y == height - 1:
		return INK
	if inset == 0 or y == height - 2:
		return (colors[1] as Color).darkened(0.17)
	var band := floorf(float(y) / float(height) * 6.0) / 6.0
	return (colors[0] as Color).lerp(colors[1], band)


func _draw_wallet(layer: Image) -> void:
	for y in WALLET.y:
		var left := maxi(0, 3 - mini(y, WALLET.y - 1 - y))
		var right := WALLET.x - left - maxi(0, 5 - (WALLET.y - 1 - y))
		for x in range(left, right):
			var color := Color("#223027")
			if y == 0 or y == WALLET.y - 2:
				color = Color("#847858")
			elif x == left or x == right - 1 or y == WALLET.y - 1:
				color = INK
			layer.set_pixelv(WALLET_ORIGIN + Vector2i(x, y), color)


func _empty() -> Image:
	return Image.create_empty(CANVAS.x, CANVAS.y, false, Image.FORMAT_RGBA8)


func _save(layers: Array[Image], layer_names: Array[String]) -> void:
	var doc := Project.new([], "守望者 · 营地设施", CANVAS)
	var frame := Frame.new()
	for index in layers.size():
		var pixel_layer := PixelLayer.new(doc, layer_names[index])
		pixel_layer.index = index
		doc.layers.append(pixel_layer)
		frame.cels.append(pixel_layer.new_cel_from_image(layers[index]))
	doc.frames.append(frame)
	doc.order_layers()
	doc.include_blended_images = true
	Global.projects.append(doc)
	Global.current_project_index = Global.projects.size() - 1
	await get_tree().process_frame
	var original := _repo.path_join("art-work/2d/ui/camp-menu/camp-menu.pxo")
	if not OpenSave.save_pxo_file(original, false, doc):
		get_tree().quit(1)
		return
	var expected := _empty()
	DrawingAlgos.blend_layers(expected, frame, Vector2i.ZERO, doc)
	OpenSave.open_pxo_file(original, false, true)
	await get_tree().process_frame
	await get_tree().process_frame
	var restored: Project = Global.current_project
	var composite := _empty()
	DrawingAlgos.blend_layers(composite, restored.frames[0], Vector2i.ZERO, restored)
	var valid := restored.layers.size() == layers.size() and composite.get_data() == expected.get_data()
	for index in mini(layers.size(), restored.layers.size()):
		var cel: PixelCel = restored.frames[0].cels[index]
		var full := _empty()
		full.blit_rect(cel.image, Rect2i(Vector2i.ZERO, cel.image.get_size()), cel.offset)
		valid = valid and restored.layers[index].name == layer_names[index] and full.get_data() == layers[index].get_data()
	composite.resize(CANVAS.x * 2, CANVAS.y * 2, Image.INTERPOLATE_NEAREST)
	valid = valid and composite.save_png(_repo.path_join("game/camp/art/menu/camp-menu.png")) == OK
	print("Camp menu Pixelorama layers and export: ", "OK" if valid else "FAILED")
	get_tree().quit(0 if valid else 1)
