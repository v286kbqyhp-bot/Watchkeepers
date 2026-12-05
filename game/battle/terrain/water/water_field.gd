extends RefCounted
## 从水格生成旧水面 Shader 所需的岸线距离场；仅布局变化时重算。
const Board = preload("res://battle/board/board_state.gd")
const W := int(Board.BOUNDS.size.x)
const H := int(Board.BOUNDS.size.y)

static func build(cells: Array[Vector2i]) -> ImageTexture:
	var occupied := {}
	for cell in cells:
		occupied[cell] = true
	var mask := PackedByteArray()
	mask.resize(W*H)
	for y in range(H):
		for x in range(W):
			var point := Board.BOUNDS.position + Vector2(x + 0.5,y + 0.5)
			var p := Board.cell_coordinates(point) + Vector2(0.5,0.5)
			var c := Vector2i(p.floor())
			if not occupied.has(c):
				continue
			var nearest := 2.0
			for iy in range(-1,2):
				for ix in range(-1,2):
					var land := c+Vector2i(ix,iy)
					if not occupied.has(land):
						nearest = minf(nearest,(p-Vector2(land)-Vector2(.5,.5)).abs().max(Vector2(.5,.5)).distance_to(Vector2(.5,.5)))
			var erosion := .045+.025*sin(x*.43+y*.27)+.018*sin(y*.91-x*.17)
			mask[y*W+x] = 1 if nearest > erosion else 0
	var inner := distance(mask,1)
	var outer := distance(mask,0)
	var image := Image.create(W,H,false,Image.FORMAT_RGBA8)
	for y in range(H):
		for x in range(W):
			var i := y*W+x
			image.set_pixel(x,y,Color(float(mask[i]),minf(inner[i]/24.,1.),minf(outer[i]/8.,1.),1.))
	return ImageTexture.create_from_image(image)

static func distance(mask: PackedByteArray, inside: int) -> PackedFloat32Array:
	var d := PackedFloat32Array()
	d.resize(W*H)
	for i in range(d.size()):
		d[i] = 999. if mask[i] == inside else 0.
	for pass_index in range(2):
		var step_dir := 1 if pass_index == 0 else -1
		var offsets := [Vector2i(-step_dir,0),Vector2i(0,-step_dir),Vector2i(-step_dir,-step_dir),Vector2i(step_dir,-step_dir)]
		for yy in range(H):
			var y := yy if pass_index == 0 else H-1-yy
			for xx in range(W):
				var x := xx if pass_index == 0 else W-1-xx
				var i := y*W+x
				for k in range(4):
					var p: Vector2i = Vector2i(x,y)+offsets[k]
					var cost := 1. if k < 2 else 1.41421356
					if p.x >= 0 and p.x < W and p.y >= 0 and p.y < H:
						d[i] = minf(d[i],d[p.y*W+p.x]+cost)
					elif inside == 1:
						d[i] = minf(d[i],cost)
	return d
