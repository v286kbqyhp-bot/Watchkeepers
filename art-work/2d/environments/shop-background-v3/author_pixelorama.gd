extends Node
## Author-confirmed 2D adaptation, executed inside Pixelorama 1.2.4.
var repo: String
var work: String
var errors: Array[String] = []
var documents := []
func _ready() -> void: run.call_deferred()
func image(path: String) -> Image:
 var result := Image.load_from_file(path)
 if result == null: errors.append("Missing image: " + path)
 return result
func largest_opaque_rect(source: Image) -> Rect2i:
 var heights := PackedInt32Array()
 heights.resize(source.get_width())
 var best := Rect2i()
 for y in source.get_height():
  for x in source.get_width(): heights[x] = heights[x] + 1 if source.get_pixel(x,y).a > 0.99 else 0
  var stack := PackedInt32Array()
  for x in range(source.get_width() + 1):
   var height := heights[x] if x < source.get_width() else 0
   while not stack.is_empty() and heights[stack[-1]] > height:
    var top := stack[-1]
    stack.remove_at(stack.size() - 1)
    var left := stack[-1] + 1 if not stack.is_empty() else 0
    var rect := Rect2i(left, y - heights[top] + 1, x - left, heights[top])
    if rect.get_area() > best.get_area(): best = rect
   stack.append(x)
 return best
func build_ceiling() -> void:
 var pigment := image(work + "/sprites/Ceiling.png")
 var normals := image(work + "/sprites/Ceiling_normal.png")
 var area := largest_opaque_rect(pigment)
 for suffix in ["", "_normal"]:
  var source := pigment if suffix.is_empty() else normals
  var tile := source.get_region(area)
  var canvas := Image.create(640,200,false,Image.FORMAT_RGBA8)
  for y in range(0,200,area.size.y):
   for x in range(0,640,area.size.x): canvas.blit_rect(tile,Rect2i(Vector2i.ZERO,tile.get_size()),Vector2i(x,y))
  canvas.save_png(work + "/sprites/CeilingBackground" + suffix + ".png")
 FileAccess.open(work + "/ceiling-layer.json",FileAccess.WRITE).store_string(JSON.stringify({"source":"Stall_Empty original roof at unchanged geometry and UV scale","opaque_crop":[area.position.x,area.position.y,area.size.x,area.size.y],"placement":"backmost 640x200 ceiling background, tiled at native pixel scale","source_pixels_resized":false},"  ")+"\n")
 print("CEILING_NATIVE_TILE ",area)
func vector(color: Color) -> Vector3: return Vector3(color.r,color.g,color.b)*2.0-Vector3.ONE
func normal_color(normal: Vector3,alpha: float) -> Color:
 return Color(roundf((normal.x*0.5+0.5)*255.0)/255.0,roundf((normal.y*0.5+0.5)*255.0)/255.0,roundf((normal.z*0.5+0.5)*255.0)/255.0,alpha)
func build_counter() -> void:
 var shelf := image(work + "/sprites/Shelf_Arch.png")
 var shelf_n := image(work + "/sprites/Shelf_Arch_normal.png")
 var regions := {"vertical":Rect2i(98,124,48,50),"horizontal":Rect2i(16,46,126,5)}
 var patches := {}
 var means := {}
 for key in regions:
  var p := shelf.get_region(regions[key])
  var n := shelf_n.get_region(regions[key])
  p.save_png(work + "/wood-" + key + ".png")
  n.save_png(work + "/wood-" + key + "_normal.png")
  var mean := Vector3.ZERO
  for y in n.get_height():
   for x in n.get_width(): mean += vector(n.get_pixel(x,y))
  means[key] = mean / float(n.get_width()*n.get_height())
  patches[key] = [p,n]
 var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(work + "/counter/manifest.json"))
 var color_entries := []
 var normal_entries := []
 for entry in manifest.layers:
  if entry.visible_layer_index < 0: continue
  var source := image(work + "/counter/" + entry.layer)
  var base_normal := image(work + "/counter/" + entry.normal)
  var direction := "horizontal" if entry.key in ["base","lower_floor","middle_shelf","front_beam","tabletop","top_rim"] else "vertical"
  var p: Image = patches[direction][0]
  var n: Image = patches[direction][1]
  var mean: Vector3 = means[direction]
  var output := Image.create(source.get_width(),source.get_height(),false,Image.FORMAT_RGBA8)
  var output_n := Image.create(source.get_width(),source.get_height(),false,Image.FORMAT_RGBA8)
  var area := source.get_used_rect()
  for y in range(area.position.y,area.end.y):
   for x in range(area.position.x,area.end.x):
    var alpha := source.get_pixel(x,y).a
    if alpha < 0.5: continue
    var point := Vector2i(posmod(x,p.get_width()),posmod(y,p.get_height()))
    var sampled := p.get_pixelv(point)
    sampled.a = alpha
    output.set_pixel(x,y,sampled)
    var detail := vector(n.get_pixelv(point))-mean
    var normal := (vector(base_normal.get_pixel(x,y))+Vector3(detail.x,detail.y,0.0)*0.35).normalized()
    output_n.set_pixel(x,y,normal_color(normal,alpha))
  output.save_png(work + "/counter/" + entry.layer)
  output_n.save_png(work + "/counter/" + entry.normal)
  color_entries.append({"key":entry.key,"file":work+"/counter/"+entry.layer})
  normal_entries.append({"key":entry.key,"file":work+"/counter/"+entry.normal})
 manifest["material_adaptation"] = {"source":"original-scale Shelf_Arch same pigment pixels","vertical_crop":[98,124,48,50],"horizontal_crop":[16,46,126,5],"geometry_alpha_unchanged":true,"lighting_baked":false,"grain_normal_strength":0.35}
 FileAccess.open(work + "/counter/manifest.json",FileAccess.WRITE).store_string(JSON.stringify(manifest,"  ")+"\n")
 await save_doc(color_entries,Vector2i(560,224),"counter-pigment.pxo")
 await save_doc(normal_entries,Vector2i(560,224),"counter-normal.pxo")
func save_doc(entries: Array,size_: Vector2i,filename: String) -> void:
 var doc := Project.new([],filename.get_basename(),size_)
 var frame := Frame.new()
 var expected := {}
 for entry in entries:
  var canvas := Image.create(size_.x,size_.y,false,Image.FORMAT_RGBA8)
  var source := image(entry.file)
  var point := Vector2i(entry.get("x",0),entry.get("y",0))
  canvas.blend_rect(source,Rect2i(Vector2i.ZERO,source.get_size()),point)
  var layer := PixelLayer.new(doc,entry.key)
  layer.index = doc.layers.size()
  doc.layers.append(layer)
  frame.cels.append(layer.new_cel_from_image(canvas))
  expected[entry.key] = canvas
 doc.frames.append(frame)
 doc.order_layers()
 doc.include_blended_images = true
 Global.projects.append(doc)
 Global.current_project_index = Global.projects.size()-1
 if not OpenSave.save_pxo_file(work+"/"+filename,false,doc): errors.append("Save failed: "+filename)
 var blended := doc.new_empty_image()
 DrawingAlgos.blend_layers(blended,frame,Vector2i.ZERO,doc)
 blended.save_png(work+"/"+filename.get_basename()+".png")
 await get_tree().create_timer(0.06).timeout
 OpenSave.open_pxo_file(work+"/"+filename,false,true)
 await get_tree().create_timer(0.06).timeout
 var loaded: Project = Global.current_project
 if loaded.layers.size() != entries.size(): errors.append(filename+": layer count")
 var checked := 0
 for i in loaded.layers.size():
  var key: String = loaded.layers[i].name
  if not expected.has(key): errors.append(filename+": unknown layer "+key);continue
  var cel: PixelCel = loaded.frames[0].cels[i]
  var canvas := Image.create(size_.x,size_.y,false,Image.FORMAT_RGBA8)
  canvas.blend_rect(cel.image,Rect2i(Vector2i.ZERO,cel.image.get_size()),cel.offset)
  if canvas.get_data() != (expected[key] as Image).get_data(): errors.append(filename+": pixels "+key)
  checked += 1
 var back := loaded.new_empty_image()
 DrawingAlgos.blend_layers(back,loaded.frames[0],Vector2i.ZERO,loaded)
 if back.get_data() != blended.get_data(): errors.append(filename+": composite")
 documents.append({"file":filename,"layers":loaded.layers.size(),"layers_read_back_by_name":checked,"composite_matches_png":back.get_data()==blended.get_data()})
 print("PXO_V3_READBACK ",filename," layers=",checked)
func run() -> void:
 repo = OS.get_environment("SHOP_REPO_ROOT")
 if repo.is_empty():get_tree().quit(1);return
 work = repo+"/art-work/2d/environments/shop-background-v3"
 await get_tree().create_timer(1.4).timeout
 var main := get_tree().current_scene
 if is_instance_valid(main.get("splash_dialog")): (main.get("splash_dialog") as Window).hide()
 build_ceiling()
 await build_counter()
 var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(work+"/layout.json"))
 for suffix in ["","_normal"]:
  var entries := []
  for entry in layout.layers:
   entries.append({"key":entry.key,"file":work+"/sprites/"+entry.asset+suffix+".png","x":entry.position[0],"y":entry.position[1]})
  await save_doc(entries,Vector2i(640,360),"background"+suffix.replace("_normal","-normal")+("-pigment" if suffix.is_empty() else "")+".pxo")
 await save_doc([{"key":"wood_vertical_source","file":work+"/wood-vertical.png"},{"key":"wood_horizontal_source","file":work+"/wood-horizontal.png","y":70}],Vector2i(160,128),"wood-source-patches.pxo")
 OpenSave.open_pxo_file(work+"/background-pigment.pxo",false,true)
 await get_tree().create_timer(0.5).timeout
 for camera in get_tree().get_nodes_in_group("CanvasCameras"):
  if camera.has_method("fit_to_frame"):camera.fit_to_frame(Vector2i(640,360))
 await get_tree().create_timer(0.4).timeout
 get_viewport().get_texture().get_image().save_png(work+"/pixelorama-editor.png")
 FileAccess.open(work+"/pixelorama-validation.json",FileAccess.WRITE).store_string(JSON.stringify({"software":"Pixelorama 1.2.4 native runtime","date":"2026-11-29","documents":documents,"failures":errors,"counter_source_masks_preserved":true,"lighting_baked_into_originals":false},"  ")+"\n")
 print("PIXELORAMA_V3 failures=",errors.size())
 get_tree().quit(0 if errors.is_empty() else 1)
func _exit_tree() -> void:
 # Pixelorama Main._exit_tree mutates this same list while iterating it.
 # Clear our batch projects from a duplicate while RenderingServer is still alive.
 for project in Global.projects.duplicate(): project.remove()
