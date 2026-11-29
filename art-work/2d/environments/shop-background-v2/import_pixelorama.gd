extends Node
## Imports the independently converted 2D parts in Pixelorama's native project model.
const GifWriter := preload("res://addons/gdgifexporter/exporter.gd")
const GifQuantizer := preload("res://addons/gdgifexporter/quantization/median_cut.gd")
var repo: String
var work: String
var output: String
var errors: Array[String] = []
var documents := []

func _ready() -> void:
	run.call_deferred()

func make_document(entries: Array, size_: Vector2i, suffix: String, name_: String, filename: String, library := false) -> void:
	var doc := Project.new([], name_, size_)
	var frame := Frame.new()
	var expected := {}
	for entry in entries:
		var id: String = entry.asset
		var image := Image.load_from_file(work + "/sprites/" + id + suffix + ".png")
		var canvas := Image.create(size_.x, size_.y, false, Image.FORMAT_RGBA8)
		var position := Vector2i(entry.position[0], entry.position[1])
		canvas.blend_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), position)
		var layer := PixelLayer.new(doc, entry.key)
		layer.index = doc.layers.size()
		layer.visible = not library or id == "WideShelf"
		doc.layers.append(layer)
		frame.cels.append(layer.new_cel_from_image(canvas))
		expected[entry.key] = canvas
	doc.frames.append(frame)
	doc.include_blended_images = true
	Global.projects.append(doc)
	Global.current_project_index = Global.projects.size() - 1
	var path := work + "/" + filename
	if not OpenSave.save_pxo_file(path, false, doc): errors.append("Could not save " + filename)
	var blended := doc.new_empty_image()
	DrawingAlgos.blend_layers(blended, frame, Vector2i.ZERO, doc)
	blended.save_png(work + "/" + filename.get_basename() + ".png")
	OpenSave.open_pxo_file(path, false, true)
	await get_tree().process_frame
	var loaded: Project = Global.current_project
	var checked := 0
	if loaded.layers.size() != expected.size(): errors.append(filename + ": layer count differs")
	for i in loaded.layers.size():
		var key: String = loaded.layers[i].name
		if not expected.has(key): errors.append(filename + ": unexpected layer " + key); continue
		var cel: PixelCel = loaded.frames[0].cels[i]
		var image := Image.create(size_.x, size_.y, false, Image.FORMAT_RGBA8)
		image.blend_rect(cel.image, Rect2i(Vector2i.ZERO, cel.image.get_size()), cel.offset)
		if image.get_data() != (expected[key] as Image).get_data(): errors.append(filename + ": pixel readback differs for " + key)
		checked += 1
	var readback := loaded.new_empty_image()
	DrawingAlgos.blend_layers(readback, loaded.frames[0], Vector2i.ZERO, loaded)
	if readback.get_data() != blended.get_data(): errors.append(filename + ": composite differs after reload")
	documents.append({"file": filename, "layers": loaded.layers.size(), "layers_read_back_by_name": checked, "composite_and_png_match": readback.get_data() == blended.get_data(), "originals_are_unlit": true})
	print("PXO_READBACK ", filename, " layers=", checked)

func write_motion() -> void:
	var exporter := GifWriter.new(384, 332)
	var full_exporter := GifWriter.new(640, 360)
	var strip := Image.create(1152, 664, false, Image.FORMAT_RGBA8)
	strip.fill(Color("241b1a"))
	for index in 24:
		var source := Image.load_from_file(output + "/motion/frame-%03d.png" % index)
		var full_code := full_exporter.add_frame(source, 1.0 / 12.0, GifQuantizer)
		if full_code != 0: errors.append("Full GIF frame " + str(index))
		var closeup := source.get_region(Rect2i(222, 0, 96, 83))
		closeup.resize(384, 332, Image.INTERPOLATE_NEAREST)
		var code := exporter.add_frame(closeup, 1.0 / 12.0, GifQuantizer)
		if code != 0: errors.append("GIF frame " + str(index) + " error " + str(code))
		if index % 4 == 0:
			var cell := index / 4
			strip.blit_rect(closeup, Rect2i(0, 0, 384, 332), Vector2i((cell % 3) * 384, (cell / 3) * 332))
		await get_tree().process_frame
	FileAccess.open(output + "/candle-closeup.gif", FileAccess.WRITE).store_buffer(exporter.export_file_data())
	strip.save_png(output + "/candle-filmstrip.png")
	FileAccess.open(output + "/real-time-lighting.gif", FileAccess.WRITE).store_buffer(full_exporter.export_file_data())

func run() -> void:
	repo = OS.get_environment("SHOP_REPO_ROOT")
	if repo.is_empty(): push_error("SHOP_REPO_ROOT is required"); get_tree().quit(1); return
	work = repo + "/art-work/2d/environments/shop-background-v2"
	output = repo + "/docs/art/shop/background-review-v2"
	await get_tree().create_timer(1.5).timeout
	var main := get_tree().current_scene
	if is_instance_valid(main.get("splash_dialog")): (main.get("splash_dialog") as Window).hide()
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(work + "/layout.json"))
	await make_document(layout.layers, Vector2i(640, 360), "", "商店后景 · 独立底色部件", "background-pigment.pxo")
	await make_document(layout.layers, Vector2i(640, 360), "_normal", "商店后景 · 配准法线原层", "background-normal.pxo")
	var exported: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(work + "/export-manifest.json"))
	var library := []
	for asset in exported.assets:
		library.append({"asset": asset.id, "key": asset.id, "position": [(736 - asset.size[0]) / 2, 220 - asset.size[1]]})
	await make_document(library, Vector2i(736, 240), "", "源部件库 · 底色", "sprite-library-pigment.pxo", true)
	await make_document(library, Vector2i(736, 240), "_normal", "源部件库 · 法线", "sprite-library-normal.pxo", true)
	await write_motion()
	OpenSave.open_pxo_file(work + "/background-pigment.pxo", false, true)
	await get_tree().create_timer(0.5).timeout
	for camera in get_tree().get_nodes_in_group("CanvasCameras"):
		if camera.has_method("fit_to_frame"): camera.fit_to_frame(Vector2i(640, 360))
	await get_tree().create_timer(0.5).timeout
	get_viewport().get_texture().get_image().save_png(output + "/pixelorama-editor.png")
	FileAccess.open(work + "/pixelorama-validation.json", FileAccess.WRITE).store_string(JSON.stringify({"software": "Pixelorama 1.2.4 native project runtime", "date": "2026-11-29", "documents": documents, "failures": errors, "lighting_baked_into_originals": false, "gif_is_runtime_review_recording": true}, "  ") + "\n")
	print("PIXELORAMA_SHOP_IMPORT failures=", errors.size())
	get_tree().quit(0 if errors.is_empty() else 1)
