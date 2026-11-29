extends SceneTree
var review: Node2D
const OUT := "res://../docs/art/shop/background-review-v2"
func _initialize() -> void: run.call_deferred()
func grab(name_: String) -> Image:
 for i in 24: await process_frame
 await RenderingServer.frame_post_draw
 var image: Image = review.stage.get_texture().get_image()
 image.save_png(OUT + "/" + name_ + ".png")
 return image
func run() -> void:
 review = load("res://shop/background_review.tscn").instantiate()
 root.add_child(review)
 review.animate = false
 review.set_time(0.0)
 await grab("warm-shadow-on-0")
 review.set_shadows(false)
 await grab("warm-shadow-off-0")
 review.set_time(1.0)
 await grab("warm-shadow-off-1")
 review.set_shadows(true)
 await grab("warm-shadow-on-1")
 review.set_time(0.0)
 await grab("warm-shadow-repeat-0")
 quit()
