extends Node
const ROOT := "/Users/a488/Documents/ChatGPT/16days"
const WORK := ROOT + "/art-work/2d/comics/erin-house-dialogue-20261205"
const SIZE := Vector2i(2732,2048)
var entries: Array = []
var failures: Array[String] = []
var font: FontFile
var fallback: FontFile
func _ready() -> void:
	run.call_deferred()
func text_image(title: String, text_: String, pos: Vector2, zoom: int, bounds: Rect2i) -> void:
	var vp := SubViewport.new(); vp.size=SIZE;vp.transparent_bg=true;vp.disable_3d=true
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS;add_child(vp)
	var label := Label.new();label.text=text_;label.position=pos;label.scale=Vector2(zoom,zoom)
	label.add_theme_font_override("font",font);label.add_theme_font_size_override("font_size",12)
	label.add_theme_color_override("font_color",Color("252420"));label.add_theme_constant_override("line_spacing",-1)
	label.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST;vp.add_child(label)
	for c in text_:
		if c!="\n" and not font.has_char(c.unicode_at(0)) and not fallback.has_char(c.unicode_at(0)):failures.append("Missing glyph: "+c)
	await get_tree().process_frame;RenderingServer.force_draw()
	var im := vp.get_texture().get_image();im.convert(Image.FORMAT_RGBA8)
	if not bounds.encloses(im.get_used_rect()):failures.append("Text outside box: "+title+str(im.get_used_rect()))
	entries.append({"name":title,"image":im,"visible":true,"opacity":1.0});vp.queue_free()
func run() -> void:
	await get_tree().create_timer(1).timeout
	font=FontFile.new();font.load_dynamic_font(ROOT+"/art-library/sources/2d/fonts/ark-pixel-font-12px/extracted/ark-pixel-12px-proportional-zh_hans.ttf")
	fallback=FontFile.new();fallback.load_dynamic_font(ROOT+"/art-library/sources/2d/fonts/fusion-pixel-font-12px/extracted/fusion-pixel-12px-proportional-zh_hans.ttf")
	for f in [font,fallback]:f.antialiasing=TextServer.FONT_ANTIALIASING_NONE;f.hinting=TextServer.HINTING_NONE;f.allow_system_fallback=false
	font.fallbacks=[fallback]
	var info: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(WORK+"/source-import.json"))
	for d in info.layers:
		var im:=Image.load_from_file(WORK+"/source-layers/layer-%02d.png" % int(d.index));im.convert(Image.FORMAT_RGBA8)
		entries.append({"name":"原稿%02d／"%int(d.index)+str(d.name),"image":im,"visible":false if int(d.index)==13 else d.visible,"opacity":d.opacity})
	var retained: Image=(entries[13].image as Image).duplicate()
	retained.fill_rect(Rect2i(720,940,90,80),Color.TRANSPARENT)
	retained.fill_rect(Rect2i(1070,360,65,95),Color.TRANSPARENT)
	entries.append({"name":"原稿编号／仅移除②③，完整原层保留隐藏","image":retained,"visible":true,"opacity":1.0})
	await text_image("②身份／希尔","希尔",Vector2(735,925),3,Rect2i(610,890,330,170))
	await text_image("②身份／男爵的手下","哈克南良男爵的手下",Vector2(660,1000),2,Rect2i(610,890,330,170))
	await text_image("③希尔／推荐艾琳","洛萨特家的女儿\n艾琳，还被软禁\n在他们的宅邸里。\n她出身魔法世家，\n也懂得魔法，\n应该是个不错\n的人选。",Vector2(1010,315),2,Rect2i(1000,300,205,270))
	var doc:=Project.new([],"第二篇漫画 · ②③已确认台词",SIZE);var frame:=Frame.new()
	for e in entries:
		var layer:=PixelLayer.new(doc,e.name);layer.index=doc.layers.size();layer.visible=e.visible;layer.opacity=e.opacity;doc.layers.append(layer);frame.cels.append(layer.new_cel_from_image(e.image))
	doc.frames.append(frame);doc.include_blended_images=true;Global.projects.append(doc);Global.current_project_index=Global.projects.size()-1
	var path:=WORK+"/第二篇漫画-②③台词.pxo"
	if not OpenSave.save_pxo_file(path,false,doc):failures.append("Save failed")
	var composite:=doc.new_empty_image();DrawingAlgos.blend_layers(composite,frame,Vector2i.ZERO,doc)
	composite.save_png(WORK+"/第二篇漫画-②③台词.png")
	composite.get_region(Rect2i(540,215,830,910)).save_png(WORK+"/②③排字预览.png")
	OpenSave.open_pxo_file(path,false,true);await get_tree().process_frame
	var read:Project=Global.current_project
	if read.layers.size()!=entries.size():failures.append("Layer count changed")
	for i in read.layers.size():
		var cel:PixelCel=read.frames[0].cels[i];var im:=Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8);im.blit_rect(cel.image,Rect2i(Vector2i.ZERO,cel.image.get_size()),cel.offset)
		if im.get_data()!=(entries[i].image as Image).get_data():failures.append("Pixel readback mismatch "+str(i))
	var check:=read.new_empty_image();DrawingAlgos.blend_layers(check,read.frames[0],Vector2i.ZERO,read)
	if check.get_data()!=composite.get_data():failures.append("Composite mismatch")
	FileAccess.open(WORK+"/placement-validation.json",FileAccess.WRITE).store_string(JSON.stringify({"failures":failures,"layers":entries.size(),"source_layers_retained":14,"changed_content":[2,3],"size":[SIZE.x,SIZE.y]},"  "))
	print("DIALOGUE_PLACEMENT failures=",failures.size())
	get_tree().quit(0 if failures.is_empty() else 1)
