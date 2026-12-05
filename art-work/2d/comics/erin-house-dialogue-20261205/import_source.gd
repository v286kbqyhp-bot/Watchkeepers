extends Node
const ROOT := "/Users/a488/Documents/ChatGPT/16days"
const WORK := ROOT + "/art-work/2d/comics/erin-house-dialogue-20261205"
const PSD := "/Users/a488/Library/Mobile Documents/com~apple~CloudDocs/漫画/未命名作品.psd"
func _ready() -> void:
	run.call_deferred()
func run() -> void:
	await get_tree().create_timer(1.5).timeout
	PhotoshopParser.open_photoshop_file(PSD)
	await get_tree().process_frame
	var doc: Project = Global.current_project
	var report := {"size": [doc.size.x, doc.size.y], "layers": []}
	var expected := {}
	for i in doc.layers.size():
		var layer := doc.layers[i]
		var cel: PixelCel = doc.frames[0].cels[i]
		var canvas := Image.create(doc.size.x, doc.size.y, false, Image.FORMAT_RGBA8)
		canvas.blit_rect(cel.image, Rect2i(Vector2i.ZERO, cel.image.get_size()), cel.offset)
		canvas.save_png(WORK + "/source-layers/layer-%02d.png" % i)
		expected[i] = canvas.get_data()
		report.layers.append({"index":i,"name":layer.name,"visible":layer.visible,"opacity":layer.opacity,"bounds":str(canvas.get_used_rect())})
	doc.include_blended_images = true
	var merged := doc.new_empty_image()
	DrawingAlgos.blend_layers(merged, doc.frames[0], Vector2i.ZERO, doc)
	merged.save_png(WORK + "/source-composite.png")
	var saved := OpenSave.save_pxo_file(WORK + "/source-import.pxo", false, doc)
	OpenSave.open_pxo_file(WORK + "/source-import.pxo", false, true)
	await get_tree().process_frame
	var loaded: Project = Global.current_project
	var failures: Array[String] = []
	if not saved: failures.append("Source PXO save failed")
	if loaded.layers.size() != expected.size(): failures.append("Source layer count differs")
	for i in loaded.layers.size():
		var cel: PixelCel = loaded.frames[0].cels[i]
		var canvas := Image.create(loaded.size.x, loaded.size.y, false, Image.FORMAT_RGBA8)
		canvas.blit_rect(cel.image, Rect2i(Vector2i.ZERO, cel.image.get_size()), cel.offset)
		if canvas.get_data() != expected[i]: failures.append("Source pixels differ " + str(i))
	report["failures"] = failures
	FileAccess.open(WORK + "/source-import.json", FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
	print("SOURCE_IMPORT ",JSON.stringify(report))
	get_tree().quit(0 if failures.is_empty() else 1)
