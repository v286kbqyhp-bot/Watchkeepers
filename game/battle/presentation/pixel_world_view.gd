extends Control
## 像素世界显示容器：只负责实例化、整数缩放和输入转交，不决定地形内容。
@export var world_scene: PackedScene = preload("res://battle/terrain/base/landscape.tscn")
var view: SubViewport
var display: TextureRect

func _ready() -> void:
	view = SubViewport.new()
	view.name = "PixelWorld"
	view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	if world_scene:
		view.add_child(world_scene.instantiate())
	display = TextureRect.new()
	display.name = "PixelDisplay"
	display.texture = view.get_texture()
	display.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(display)
	resized.connect(_fit)
	_fit()

func _fit() -> void:
	if not is_instance_valid(view) or not is_instance_valid(display):
		return
	var available := size.max(Vector2.ONE)
	var factor := maxf(1.0,floorf(minf(available.x/384.0,available.y/216.0)))
	view.size = Vector2i(ceil(available/factor)).max(Vector2i(2,2))
	view.canvas_transform = Transform2D(0.0,(Vector2(view.size)*0.5-Vector2(320,164)).floor())
	display.size = Vector2(view.size)*factor

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and view.get_child_count() > 0:
		var world := view.get_child(0)
		if world.has_method("handle_key"):
			world.handle_key(event.keycode)
