@tool
extends "res://../tests/battle/archive/source_ground_trial/world.gd"
## v3：显式像素点样稿。草 2–3 像素，树枝单像素线，不使用旧版厚木块。
func _ready() -> void:
	super._ready()
	var layer := Node2D.new()
	layer.name = "NaturalCellEdges"
	layer.z_index = -1
	add_child(layer)
	# x/y 为格心坐标；axis=0 沿 x 向地缝，axis=1 沿 y 向地缝。
	# 固定坐标必须为 n+0.5，对齐地面 shader 的 cell+0.5 采样。
	var placements := [
		[2.15,0.5,"branch",0,0], [3.5,1.18,"branch",1,1],
		[4.5,2.76,"branch",2,1], [2.5,3.82,"branch",3,1],
		[1.5,4.35,"branch",4,1], [4.02,5.5,"branch",5,0],
		[6.24,3.5,"branch",2,0], [0.5,2.98,"branch",0,1],
		# 砖缝：短簇和空段交替，不围合成圈。
		[2.46,0.5,"grass",0,0], [2.60,0.5,"grass",2,0],
		[3.5,0.84,"grass",1,1], [3.5,0.97,"flower",0,1],
		[3.5,1.49,"grass",2,1],
		[4.5,1.54,"grass",0,1], [4.5,1.69,"grass",1,1],
		[4.5,1.82,"grass",2,1], [4.5,1.97,"flower",1,1],
		[4.5,2.44,"grass",1,1],
		[2.5,3.42,"grass",2,1], [2.5,3.55,"grass",0,1],
		[3.24,3.5,"grass",1,0], [3.40,3.5,"grass",2,0],
		# 泥土/草地缝：稀疏的两三像素，不占格心。
		[1.5,3.20,"grass",0,1], [1.5,3.38,"grass",2,1],
		[1.5,4.64,"grass",1,1], [1.5,4.80,"flower",2,1],
		[3.63,5.5,"grass",0,0], [3.79,5.5,"grass",1,0],
		[6.56,3.5,"grass",2,0], [6.72,3.5,"grass",0,0],
		[6.86,3.5,"flower",1,0],
		[5.5,6.15,"grass",1,1], [5.5,6.29,"grass",2,1],
	]
	for item in placements:
		_place_edge(layer,Vector2(item[0],item[1]),item[2],item[3],item[4])
func _place_edge(layer: Node2D,p: Vector2,kind: String,variant: int,axis: int) -> void:
	var fixed_coordinate := p.y if axis == 0 else p.x
	assert(absf(fixed_coordinate - (floorf(fixed_coordinate)+0.5)) < 0.001,"Decoration root must lie on a seam")
	var tex := load("res://battle/boundary_cc0_trial/sprites-v3/%s-%d-%d.png" % [kind,variant,axis]) as Texture2D
	var spr := Sprite2D.new()
	spr.texture = tex
	var unlit := CanvasItemMaterial.new()
	unlit.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	spr.material = unlit
	# Native 24px image origin (12,12), no shadow copy or black outline.
	spr.centered = false
	spr.offset = Vector2(-12,-12)
	spr.position = (Vector2(320,80)+Vector2((p.x-p.y)*24,(p.x+p.y)*12)).round()
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	layer.add_child(spr)
