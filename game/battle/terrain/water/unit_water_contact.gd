extends Node2D
## Visual adapter for an actor anchored at its feet, independently of battle rules.
const Board = preload("res://battle/board/board_state.gd")
var state: Resource
var actor: Node2D
var immersion := 0.0
var clock := 0.0
var water_material: ShaderMaterial
var previous_material: Material
var ground_material: ShaderMaterial
var ripple_material: ShaderMaterial
var mask_texture: Texture2D

func _ready() -> void:
	actor = get_parent() as Node2D
	previous_material = actor.material
	water_material = ShaderMaterial.new()
	water_material.shader = preload("res://battle/terrain/water/unit_wading.gdshader")
	actor.material = water_material
	ripple_material = ShaderMaterial.new()
	ripple_material.shader = preload("res://battle/terrain/water/contact_water_mask.gdshader")
	material = ripple_material
	_sync_water_mask()
	z_index = 1

func _sync_water_mask() -> void:
	if ground_material == null:
		visible = false
		return
	var current: Texture2D = ground_material.get_shader_parameter("water_field")
	if current != mask_texture:
		mask_texture = current
		ripple_material.set_shader_parameter("water_field",mask_texture)
	visible = mask_texture != null

func _process(delta: float) -> void:
	clock += delta
	_sync_water_mask()
	var cell := Board.from_world(actor.position)
	var wet: bool = Board.inside(cell) and state.get_cell(cell).get("surface", "plain") == "water"
	immersion = move_toward(immersion,1.0 if wet else 0.0,delta*5.0)
	water_material.set_shader_parameter("immersion",immersion)
	queue_redraw()

func _draw() -> void:
	if immersion <= 0.01:
		return
	var waterline := -5.0*immersion
	# Thin broken elliptical foam at the body/surface intersection, not a filled disk.
	for i in range(32):
		var angle := float(i)/32.0*TAU
		if sin(angle*5.0+clock*2.2) < -0.55:
			continue
		if sin(angle) < 0.0 and absf(cos(angle)*9.0) < 8.0:
			continue # Rear foam is occluded by the visible body.
		var next := float(i+1)/32.0*TAU
		var radius := 9.0+sin(angle*3.0+clock*2.0)*0.4
		var a := Vector2(cos(angle)*radius,sin(angle)*5.6*Board.SLOPE+waterline).round()
		var b := Vector2(cos(next)*radius,sin(next)*5.6*Board.SLOPE+waterline).round()
		draw_line(a,b,Color(0.87,0.97,0.94,immersion*0.85),1.0)
	# Quiet expanding ripples; fades out before the next cycle.
	for ring in range(2):
		var phase := fposmod(clock*0.55+float(ring)*0.5,1.0)
		var radius := 10.0+phase*7.0
		for i in range(20):
			if i%4 == ring:
				continue
			var a := float(i)/20.0*TAU
			if sin(a) < 0.0 and absf(cos(a)*radius) < 8.0:
				continue
			var b := float(i+1)/20.0*TAU
			var start := Vector2(cos(a)*radius,sin(a)*radius*0.72*Board.SLOPE+waterline).round()
			var end := Vector2(cos(b)*radius,sin(b)*radius*0.72*Board.SLOPE+waterline).round()
			draw_line(start,end,Color(0.74,0.91,0.88,(1.0-phase)*0.28*immersion),1.0)

func _exit_tree() -> void:
	if is_instance_valid(actor) and actor.material == water_material:
		actor.material = previous_material
