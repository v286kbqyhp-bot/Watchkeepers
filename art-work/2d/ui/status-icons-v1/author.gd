extends Node
const WORK := "D:/16days-art-review/art-work/2d/ui/status-icons-v1"
const OUT := "D:/16days-art-review/game/battle/art/ui/status"
var errors: Array[String] = []
var masks := {
"wet": [".......##.......","......####......",".....######.....","....########....","...##########...","...##########...","..############..","..############..","..############..","...##########...","....########....",".....######....."],
"dust": ["....########....","...##########...","...###....###...","..........###...",".........####...",".......#####....","......####......","......###.......","......###.......","................","......###.......","......###......."],
"burning": ["........#.......",".......###......","......####......",".....#####..#...","....######.##...","..#.#########...","..###########...","..############..","..############..","...##########...","....########....",".....######....."],
"dying": ["....########....","...##########...","..############..","..############..","..##...##...##..","..##...##...##..","..############..","...####..####...","....########....","....##.##.##....","....##.##.##....","................"]}
func _ready() -> void:
	run.call_deferred()
func run() -> void:
	await get_tree().create_timer(1.0).timeout
	DirAccess.make_dir_recursive_absolute(OUT)
	var sheet := Image.create(640,176,false,Image.FORMAT_RGBA8)
	sheet.fill(Color("333840"))
	var count := 0
	for key in masks:
		var base := Image.create(20,20,false,Image.FORMAT_RGBA8)
		var shadow := Image.create(20,20,false,Image.FORMAT_RGBA8)
		var highlight := Image.create(20,20,false,Image.FORMAT_RGBA8)
		for y in range(masks[key].size()):
			var row: String = masks[key][y]
			for x in range(row.length()):
				if row[x] != "#": continue
				var main_color := Color("f0f1ec")
				var dark_color := Color("8994a8")
				var light_color := Color("ffffff")
				if key == "wet":
					main_color = Color("329edf")
					dark_color = Color("23589b")
					light_color = Color("b6efff")
				elif key == "burning":
					main_color = Color("f79136")
					dark_color = Color("cf4933")
					light_color = Color("ffe490")
				base.set_pixel(x+2,y+4,main_color)
				var bottom_edge: bool = y+1 >= masks[key].size() or masks[key][y+1][x] != "#"
				var right_edge: bool = x+1 >= row.length() or row[x+1] != "#"
				if bottom_edge or right_edge:
					shadow.set_pixel(x+2,y+4,dark_color)
				if key == "wet" and ((x == 5 and y in [4,5,6,7]) or (x == 6 and y in [3,4]) or (x == 4 and y == 7)):
					highlight.set_pixel(x+2,y+4,light_color)
				elif key == "burning":
					if y >= 6 and absf(float(x)-7.5) < (float(y)-4.0)*0.55:
						highlight.set_pixel(x+2,y+4,light_color)
				elif key in ["dust","dying"] and y <= 2:
					highlight.set_pixel(x+2,y+4,light_color)
		var doc := Project.new([],key,Vector2i(20,20))
		var frame := Frame.new()
		var images := [base,shadow,highlight]
		for index in range(3):
			var layer := PixelLayer.new(doc,["base_color","edge_shadow","highlight"][index])
			layer.index = index
			doc.layers.append(layer)
			frame.cels.append(layer.new_cel_from_image(images[index]))
		doc.frames.append(frame)
		doc.order_layers()
		doc.include_blended_images = true
		Global.projects.append(doc)
		Global.current_project_index = Global.projects.size()-1
		if not OpenSave.save_pxo_file(WORK+"/"+key+".pxo",false,doc): errors.append(key+" save")
		var result := doc.new_empty_image()
		DrawingAlgos.blend_layers(result,frame,Vector2i.ZERO,doc)
		result.save_png(OUT+"/"+key+".png")
		OpenSave.open_pxo_file(WORK+"/"+key+".pxo",false,true)
		await get_tree().process_frame
		var loaded: Project = Global.current_project
		if loaded.layers.size() != 3: errors.append(key+" layers")
		for index in range(3):
			var cel: PixelCel = loaded.frames[0].cels[index]
			var reconstructed := Image.create(20,20,false,Image.FORMAT_RGBA8)
			reconstructed.blit_rect(cel.image,Rect2i(Vector2i.ZERO,cel.image.get_size()),cel.offset)
			if reconstructed.get_data() != images[index].get_data(): errors.append(key+" layer pixels")
		var back := loaded.new_empty_image()
		DrawingAlgos.blend_layers(back,loaded.frames[0],Vector2i.ZERO,loaded)
		if back.get_data() != result.get_data(): errors.append(key+" composite")
		result.resize(128,128,Image.INTERPOLATE_NEAREST)
		sheet.blend_rect(result,Rect2i(0,0,128,128),Vector2i(16+count*160,24))
		count += 1
	sheet.save_png(WORK+"/review.png")
	FileAccess.open(WORK+"/validation.json",FileAccess.WRITE).store_string(JSON.stringify({"software":"Pixelorama 1.2.4 native Project/PixelLayer/OpenSave", "icons":masks.keys(),"layers_per_icon":3,"layer_and_composite_readback":true,"failures":errors},"  "))
	print("STATUS_PIXELORAMA failures=",errors.size())
	get_tree().quit(0 if errors.is_empty() else 1)
func _exit_tree() -> void:
	for project in Global.projects.duplicate(): project.remove()
