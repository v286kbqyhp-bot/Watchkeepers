extends Node2D
## 独立特效叠加层；不修改草的贴图、材质、顶点或战斗状态。
var active := true
var clock := 0.0
var origins: Array[Vector2] = []
var flames: Array[Sprite2D] = []

func _ready() -> void:
	name = "FireEffects"
	z_index = 2
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat
	for cell in [Vector2(6,2),Vector2(7,2)]:
		var center := Vector2(320,80)+Vector2((cell.x-cell.y)*24,(cell.x+cell.y)*12)
		origins.append(center)
		for i in range(3):
			var flame := Sprite2D.new()
			flame.texture = preload("res://../tests/battle/archive/grass_interaction_trial/fire/flame.png")
			flame.hframes = 10
			flame.vframes = 6
			flame.offset = Vector2(0,-12)
			flame.position = center+[Vector2(-10,-1),Vector2(2,-5),Vector2(11,3)][i]
			flame.scale = Vector2(1.25,.85)*[.85,1.0,.80][i]
			flame.modulate = Color(1.,.90,.73,.90)
			flame.use_parent_material = true
			add_child(flame)
			flames.append(flame)
	update_effect(0.)

func set_active(value: bool) -> void:
	active = value
	visible = value

func update_effect(time: float) -> void:
	clock = time
	for i in range(flames.size()):
		flames[i].frame = (int(clock*18.)+i*13)%60
	queue_redraw()

func _draw() -> void:
	# 稀疏像素火星，不覆盖成大面积烟幕；跟火焰图层一起开关。
	for j in range(origins.size()):
		for i in range(5):
			var phase := fposmod(clock*.6+i*.21+j*.37,1.)
			var start := origins[j]+Vector2(float(i-2)*5.,-8.)
			var p := start+Vector2(sin(phase*5.+i)*3.+phase*4.,-phase*24.)
			var alpha := sin(phase*PI)*.75
			draw_rect(Rect2(p.round(),Vector2.ONE),Color(1.,.65,.22,alpha))
