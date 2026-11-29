extends Node
const GifWriter := preload("res://addons/gdgifexporter/exporter.gd")
const Quantizer := preload("res://addons/gdgifexporter/quantization/median_cut.gd")
func _ready() -> void: run.call_deferred()
func run() -> void:
 var repo := OS.get_environment("SHOP_REPO_ROOT")
 var output := repo+"/docs/art/shop/background-review-v3"
 await get_tree().create_timer(1.0).timeout
 var main := get_tree().current_scene
 if is_instance_valid(main.get("splash_dialog")): (main.get("splash_dialog") as Window).hide()
 var full := GifWriter.new(640,360)
 var close := GifWriter.new(384,332)
 var strip := Image.create(1152,664,false,Image.FORMAT_RGBA8)
 var errors := []
 for i in 24:
  var source := Image.load_from_file(output+"/motion/frame-%03d.png" % i)
  if full.add_frame(source,1.0/12.0,Quantizer)!=0:errors.append("Full frame "+str(i))
  var crop := source.get_region(Rect2i(222,0,96,83))
  crop.resize(384,332,Image.INTERPOLATE_NEAREST)
  if close.add_frame(crop,1.0/12.0,Quantizer)!=0:errors.append("Close frame "+str(i))
  if i%4==0:
   var c := i/4
   strip.blit_rect(crop,Rect2i(0,0,384,332),Vector2i((c%3)*384,(c/3)*332))
  await get_tree().process_frame
 FileAccess.open(output+"/real-time-lighting.gif",FileAccess.WRITE).store_buffer(full.export_file_data())
 FileAccess.open(output+"/candle-closeup.gif",FileAccess.WRITE).store_buffer(close.export_file_data())
 strip.save_png(output+"/candle-filmstrip.png")
 FileAccess.open(output+"/motion-export.json",FileAccess.WRITE).store_string(JSON.stringify({"software":"Pixelorama native GIF exporter","frames":24,"failures":errors,"source":"actual Godot frame captures, not game asset textures"},"  ")+"\n")
 print("V3_MOTION failures=",errors.size())
 get_tree().quit(0 if errors.is_empty() else 1)
func _exit_tree() -> void:
 for project in Global.projects.duplicate(): project.remove()
