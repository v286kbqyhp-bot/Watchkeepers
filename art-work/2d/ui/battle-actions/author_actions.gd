extends Node
## 作为 Pixelorama Main 的子节点运行。原件只读，导出从重新打开的分层原稿裁取。
const TILE := Vector2i(48, 48)
const IDS := ["weapon_sword", "weapon_bow", "weapon_staff", "weapon_hammer", "skill_pull", "cancel", "heal"]
const DISC := "docs/art/crests/source/template_disc_color.pxo"
const FORGE := "art-work/2d/forge/folio/forge-illustrations.pxo"
const RUNE := "game/forge/art/runes/rune_xi.png"
# 《旗帜的传说》审阅稿第一排：三个盘面共用银灰边。锻造炉图案与十字各自独立。
const DISC_COLORS := {
	"c3d3c5": "9eadaf", "9db5ae": "88919a", "78938f": "61696c", "5c7779": "352e35"
}
const DISC_FACES := {"skill_pull": "9023a7", "heal": "86b8af"}
var root: String

func _ready() -> void:
	build.call_deferred()

func open_document(path: String) -> Project:
	OpenSave.open_pxo_file(path, false, false)
	await get_tree().process_frame
	return Global.current_project

func layer_image(doc: Project, i: int) -> Image:
	var image := doc.new_empty_image()
	var cel: PixelCel = doc.frames[0].cels[i]
	image.blit_rect(cel.image, Rect2i(Vector2i.ZERO, cel.image.get_size()), cel.offset)
	return image

func flattened(doc: Project) -> Image:
	var image := doc.new_empty_image()
	DrawingAlgos.blend_layers(image, doc.frames[0], Vector2i.ZERO, doc)
	return image

func add_layer(doc: Project, title: String, image: Image) -> void:
	var layer := PixelLayer.new(doc, title)
	layer.index = doc.layers.size()
	doc.layers.append(layer)
	doc.frames[0].cels.append(layer.new_cel_from_image(image))

func place_mark(sheet: Image, column: int, glyph: Image, extent: Vector2i) -> void:
	glyph.resize(extent.x, extent.y, Image.INTERPOLATE_NEAREST)
	var offset := Vector2i(column * TILE.x, 0) + (TILE - extent) / 2
	sheet.blit_rect(glyph, Rect2i(Vector2i.ZERO, extent), offset)

func recolor_disc_layer(original: Image, symbol: String) -> Image:
	var tile := original.duplicate() as Image
	var face := Color(DISC_FACES.get(symbol, "de1600"))
	for y in original.get_height():
		for x in original.get_width():
			var pixel := original.get_pixel(x, y)
			if pixel.a > 0.0:
				var source := pixel.to_html(false)
				var mapped := face if source == "8fa9a6" else Color(DISC_COLORS[source])
				tile.set_pixel(x, y, Color(mapped, pixel.a))
	return tile

func cancel_disc(base: Image) -> Image:
	# 复用作者的圆周像素。内圈向内收两像素，留出等宽黑边。
	var outer := Image.create_empty(TILE.x, TILE.y, false, Image.FORMAT_RGBA8)
	var inner := outer.duplicate() as Image
	for y in TILE.y:
		for x in TILE.x:
			if base.get_pixel(x, y).a > 0.0:
				outer.set_pixel(x, y, Color.BLACK)
				inner.set_pixel(x, y, Color.WHITE)
	inner.resize(TILE.x - 4, TILE.y - 4, Image.INTERPOLATE_NEAREST)
	outer.blend_rect(inner, Rect2i(Vector2i.ZERO, inner.get_size()), Vector2i(2, 2))
	return outer

func cancel_mark() -> Image:
	var mark := Image.create_empty(20, 20, false, Image.FORMAT_RGBA8)
	var last := mark.get_width() - 1
	for y in mark.get_height():
		for x in mark.get_width():
			if mini(absi(x - y), absi(x + y - last)) <= 1:
				mark.set_pixel(x, y, Color.BLACK)
	return mark

func build() -> void:
	await get_tree().create_timer(0.4).timeout
	root = OS.get_environment("WATCHKEEPERS_ROOT")
	var work := root.path_join("art-work/2d/ui/battle-actions")
	var out := root.path_join("game/battle/art/ui/actions")
	if root.is_empty() or DirAccess.make_dir_recursive_absolute(out) != OK:
		push_error("Set WATCHKEEPERS_ROOT to the game repository.")
		get_tree().quit(1)
		return
	var disc := await open_document(root.path_join(DISC))
	var forge := await open_document(root.path_join(FORGE))
	var base := flattened(disc)
	var ink := flattened(forge)
	if base.get_data() != Image.load_from_file(root.path_join("game/art/crests/template_disc_color.png")).get_data() or ink.get_data() != Image.load_from_file(root.path_join("game/forge/art/folio/forge-illustrations.png")).get_data():
		push_error("Source PXO and runtime artwork differ.")
		get_tree().quit(1)
		return
	var doc := Project.new([], "战斗操作图标", Vector2i(TILE.x * IDS.size(), TILE.y))
	doc.frames.append(Frame.new())
	for i in disc.layers.size():
		var sheet := doc.new_empty_image()
		var original := layer_image(disc, i)
		for column in IDS.size():
			if IDS[column] != "cancel":
				var tile := recolor_disc_layer(original, IDS[column])
				sheet.blit_rect(tile, Rect2i(Vector2i.ZERO, TILE), Vector2i(column * TILE.x, 0))
		add_layer(doc, disc.layers[i].name, sheet)
	var cancel_base := doc.new_empty_image()
	place_mark(cancel_base, 5, cancel_disc(base), TILE)
	add_layer(doc, "取消 · 黑圈白底", cancel_base)
	var weapons := doc.new_empty_image()
	for i in 4:
		# 与 ForgeBookSkin.glyph() 的 16×16 武器签切片一致。
		var glyph := ink.get_region(Rect2i(i * 18 + 1, 134, 16, 16))
		place_mark(weapons, i, glyph, Vector2i(32, 32))
	add_layer(doc, "攻击 · 锻造炉剑、弓、杖、锤", weapons)
	var skill := doc.new_empty_image()
	var rune := Image.load_from_file(root.path_join(RUNE))
	rune = rune.get_region(rune.get_used_rect())
	var size_in_disc := Vector2i((Vector2(rune.get_size()) * 32.0 / maxi(rune.get_width(), rune.get_height())).round())
	place_mark(skill, 4, rune, size_in_disc)
	add_layer(doc, "技能 · 牵引符文", skill)
	var cross := doc.new_empty_image()
	var mark := cancel_mark()
	place_mark(cross, 5, mark, mark.get_size())
	add_layer(doc, "取消 · 黑叉", cross)
	var healing := doc.new_empty_image()
	var plus := Image.create_empty(24, 24, false, Image.FORMAT_RGBA8)
	var green := Color("38eb70")
	plus.fill_rect(Rect2i(8, 0, 8, 24), green)
	plus.fill_rect(Rect2i(0, 8, 24, 8), green)
	place_mark(healing, IDS.find("heal"), plus, plus.get_size())
	add_layer(doc, "治疗 · 绿色十字", healing)
	doc.order_layers()
	doc.include_blended_images = true
	doc.export_profile.directory_path = out
	Global.projects.append(doc)
	Global.current_project_index = Global.projects.size() - 1
	await get_tree().process_frame
	var pxo := work.path_join("battle-action-icons.pxo")
	if not OpenSave.save_pxo_file(pxo, false, doc):
		get_tree().quit(1)
		return
	var saved := await open_document(pxo)
	var success := saved.layers.size() == doc.layers.size()
	for i in mini(saved.layers.size(), doc.layers.size()):
		success = success and saved.layers[i].name == doc.layers[i].name and layer_image(saved, i).get_data() == layer_image(doc, i).get_data()
	var result := flattened(saved)
	success = success and result.get_data() == flattened(doc).get_data()
	for i in IDS.size():
		var tile := result.get_region(Rect2i(Vector2i(i * TILE.x, 0), TILE))
		var png := out.path_join(IDS[i] + ".png")
		success = success and tile.save_png(png) == OK and Image.load_from_file(png).get_data() == tile.get_data()
	var preview := result.duplicate() as Image
	preview.resize(preview.get_width() * 3, preview.get_height() * 3, Image.INTERPOLATE_NEAREST)
	success = success and preview.save_png(root.path_join("docs/art/battle/inline-playtest/action-icons.png")) == OK
	print("Pixelorama battle actions: ", saved.layers.size(), " layers, ", IDS.size(), " exports, verified=", success)
	# 只关闭脚本自己打开的四个文档，释放其图层对 Project 的引用。
	for project: Project in [saved, doc, forge, disc]:
		var tab := Global.projects.find(project)
		if tab >= 0:
			Global.tabs.delete_tab(tab)
			await get_tree().process_frame
			await get_tree().process_frame
	get_tree().quit.call_deferred(0 if success else 1)
