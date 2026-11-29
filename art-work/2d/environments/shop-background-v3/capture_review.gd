extends SceneTree
const OUT := "res://../docs/art/shop/background-review-v3"
var output: String
var review: Node2D
var errors: Array[String] = []
func _initialize() -> void: run.call_deferred()
func wait_frames() -> void:
 for _i in 5: await process_frame
 await RenderingServer.frame_post_draw
func frame(name_: String) -> Image:
 await wait_frames()
 var image: Image = review.stage.get_texture().get_image()
 image.convert(Image.FORMAT_RGBA8)
 image.save_png(output + "/" + name_)
 return image
func compare(a: Image, b: Image) -> int:
 var count := 0
 for y in a.get_height():
  for x in a.get_width():
   if a.get_pixel(x, y) != b.get_pixel(x, y): count += 1
 return count
func count_3d(node: Node) -> int:
 var count := 1 if node is MeshInstance3D else 0
 for child in node.get_children(): count += count_3d(child)
 return count
func run() -> void:
 output = ProjectSettings.globalize_path(OUT)
 DirAccess.make_dir_recursive_absolute(output + "/motion")
 review = load("res://shop/background_review.tscn").instantiate()
 root.add_child(review)
 review.animate = false
 errors.append_array(review.assembly_errors)
 review.set_time(0.0)
 review.set_diagnostic(1)
 var unlit := await frame("unlit-native.png")
 # Independent Pixelorama composites catch missing/misordered scene groups as well.
 var authored := Image.create(640,360,false,Image.FORMAT_RGBA8)
 authored.fill(Color(review.layout.clear_color))
 var work := ProjectSettings.globalize_path("res://../art-work/2d/environments/shop-background-v3")
 var background := Image.load_from_file(work+"/background-pigment.png")
 var counter := Image.load_from_file(work+"/counter-pigment.png")
 authored.blend_rect(background,Rect2i(Vector2i.ZERO,background.get_size()),Vector2i.ZERO)
 authored.blend_rect(counter,Rect2i(Vector2i.ZERO,counter.get_size()),Vector2i(review.layout.counter_position[0],review.layout.counter_position[1]))
 var box := Image.load_from_file(ProjectSettings.globalize_path("res://../docs/art/shop/display-box-v4/display-box.png"))
 for row in 2:
  for column in 4:
   var point := Vector2i(review.layout.counter_position[0],review.layout.counter_position[1])+Vector2i([34,155,277,398][column],[50,117][row])
   authored.blend_rect(box,Rect2i(Vector2i.ZERO,box.get_size()),point)
 var mismatch := compare(unlit,authored)
 for entry in [["CeilingBackground",1],["Shelves",5],["Stock",77],["Chandelier",1],["CandleFlameEffects",8],["ShelfShadowEffects",15]]:
  if review.layer_groups[entry[0]].get_child_count() != entry[1]: errors.append("Missing scene group content: "+entry[0])
 if mismatch != 0: errors.append("Native pigment mismatch: " + str(mismatch))
 review.set_diagnostic(2)
 await frame("normal-native.png")
 review.set_diagnostic(0)
 var start := await frame("shop-native.png")
 var screen := root.get_texture().get_image()
 screen.save_png(output + "/shop-1280.png")
 var expected := start.duplicate()
 expected.resize(1280, 720, Image.INTERPOLATE_NEAREST)
 var grid := compare(screen, expected)
 if grid != 0: errors.append("Integer nearest grid mismatch: " + str(grid))
 review.set_shadows(false)
 var no_shadow := await frame("shadows-off-native.png")
 var shadow_pixels := compare(start, no_shadow)
 if shadow_pixels < 100: errors.append("Real cast shadows did not affect visible pixels")
 review.set_shadows(true)
 review.light_offset = Vector2(-12, 0)
 review.set_time(0.0)
 var left := await frame("light-left-native.png")
 review.light_offset = Vector2(12, 0)
 review.set_time(0.0)
 var right := await frame("light-right-native.png")
 var moved_pixels := compare(left, right)
 if moved_pixels < 200: errors.append("Light movement did not affect scene")
 review.light_offset = Vector2.ZERO
 review.set_time(0.0)
 var changes := []
 var last := start
 for i in 24:
  review.set_time(float(i) / 12.0)
  var current := await frame("motion/frame-%03d.png" % i)
  changes.append(compare(last, current))
  last = current
 var frozen_a := await frame("paused-a-native.png")
 var frozen_b := await frame("paused-b-native.png")
 var frozen_difference := compare(frozen_a, frozen_b)
 if frozen_difference != 0: errors.append("Paused light/flame animation changed")
 review.set_time(0.0)
 var mesh_count := count_3d(review)
 if mesh_count != 0: errors.append("Runtime contains 3D meshes")
 if review.fire_nodes.size() != 8: errors.append("Expected 8 wick-aligned flame effects")
 var report := {"date": "2026-11-29", "godot": Engine.get_version_info().string, "failures": errors, "native_size": [640,360], "display_size": [1280,720], "pigment_reference": "independent Pixelorama background-pigment.png, counter-pigment.png and original empty-box layers", "pigment_composition_mismatch_pixels": mismatch, "nearest_integer_grid_mismatch_pixels": grid, "runtime_mesh_instance_3d_count": mesh_count, "background_layer_count": review.layout.layers.size(), "background_stock_count": review.layout.layers.filter(func(item): return item.role == 2).size(), "empty_foreground_box_count": 8, "flame_count": review.fire_nodes.size(), "flame_positions": review.layout.flames, "real_point_light_count": review.real_lights.size(), "light_mask_reason": "one lamp split into independent receiver/caster groups to avoid 2D self-shadow", "occluder_contour_count": review.occluders.size(), "cast_shadow_affected_pixels": shadow_pixels, "light_movement_affected_pixels": moved_pixels, "paused_frame_difference_pixels": frozen_difference, "shadow_filter": "Godot PCF13", "motion_frames": 24, "motion_changed_pixels": changes, "frame_rate": 12, "ui_reserved": review.layout.ui_reserved, "right_button_strip": review.layout.right_button_strip, "visual_approval": "pending_author_review", "main_game_scene_changed": false}
 FileAccess.open(output + "/validation.json", FileAccess.WRITE).store_string(JSON.stringify(report, "  ") + "\n")
 print("SHOP_BACKGROUND_V3 failures=", errors.size(), " pigment=", mismatch, " grid=", grid, " shadows=", shadow_pixels, " paused=", frozen_difference)
 quit(0 if errors.is_empty() else 1)
