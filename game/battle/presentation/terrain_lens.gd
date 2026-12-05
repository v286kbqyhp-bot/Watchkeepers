extends Control
## 两个窗口采样同一个 PixelWorld。地块特写取脚下菱形，实景保留周围动画。
const Board = preload("res://battle/board/board_state.gd")
const Field = preload("res://battle/presentation/field_skin.gd")
const COLLECTOR = preload("res://battle/art/units/crystal_collector/working.png")
const RUIN = preload("res://battle/art/units/crystal_collector/destroyed.png")
var diamond := false
var viewport_source: SubViewport
var cell := Vector2i(-1,-1)
var state: Resource

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func inspect(view: SubViewport, at: Vector2i, board: Resource) -> void:
	viewport_source = view
	cell = at
	state = board
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(viewport_source) or not Board.inside(cell): return
	var tex := viewport_source.get_texture()
	var center: Vector2 = viewport_source.canvas_transform * Board.to_world(cell)
	var world = viewport_source.get_child(0)
	if diamond:
		var half := minf(size.x*.47,size.y*.52)
		var origin := (size*.5 + Vector2(0, size.y*.12)).round()
		var tile := Board.diamond(Vector2.ZERO)
		var points := PackedVector2Array()
		var uv := PackedVector2Array()
		for point in tile:
			points.append((origin + point * (half/24.0)).round())
			uv.append((center + viewport_source.canvas_transform.basis_xform(point))/Vector2(viewport_source.size))
		var object_image: Texture2D
		var sample := Rect2()
		if state.terrain_kind(cell) == "rock" and world.rocks.has(cell):
			var rock = world.rocks[cell]
			object_image = rock.get_node("RockSprite").texture
			sample = Rect2(Vector2.ZERO,object_image.get_size()) if object_image else Rect2()
		elif state.terrain_kind(cell) == "collector":
			object_image = COLLECTOR if state.terrain_health(cell)>0 else RUIN
			sample = Rect2(12,15,50,60)
		if object_image:
			draw_colored_polygon(points,Field.INK.lightened(.14))
			var h := size.y*.77
			var target := Vector2(h*sample.size.x/sample.size.y,h)
			draw_texture_rect_region(object_image, Rect2((origin-Vector2(target.x*.5,target.y*.8)).round(),target.round()),sample)
		else:
			draw_polygon(points,PackedColorArray([Color.WHITE]),uv,tex)
	else:
		var extent := Vector2(78,56)
		var source := Rect2((center-Vector2(39,39)).round(),extent)
		var rendered := extent * minf(size.x/extent.x,size.y/extent.y)
		draw_texture_rect_region(tex,Rect2(((size-rendered)*.5).round(),rendered.round()),source)
