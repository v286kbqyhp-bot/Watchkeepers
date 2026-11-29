extends Node3D
## 可实例化的符石外观。配色与刻印对应关系为本轮审阅方案。

@export var rune_id := ""
@export var display_name := ""
@export var glow_color := Color(0.63, 0.25, 1.0)
## Tiny Magic Glyphs 原图中的 8×8 单元坐标。
@export var glyph_cell := Vector2i(1, 0)
## 刻印、边缘和晶体内部亮度倍率。
@export_range(0.0, 5.0) var glyph_energy := 0.7
@export_range(0.0, 1.0) var edge_energy := 0.4
@export_range(0.0, 1.0) var stone_energy := 0.25
## 外层不透明度，越小越能看到背面晶面。
@export_range(0.05, 1.0) var opacity := 0.48
## 本地悬浮振幅，石体宽度为 2 个模型单位。
@export var float_amplitude := 0.045
@export var motion_phase := 0.0

var stone: Node3D
var elapsed := 0.0
var stone_material: ShaderMaterial
var interior_material: ShaderMaterial

func _ready() -> void:
	stone = preload("res://runes/glow_study/stone.glb").instantiate()
	add_child(stone)
	stone_material = ShaderMaterial.new()
	stone_material.shader = preload("res://runes/glow_study/stone.gdshader")
	stone_material.set_shader_parameter("glyph_atlas", preload("res://runes/glow_study/glyphs-outlined-noglow-alpha.png"))
	interior_material = ShaderMaterial.new()
	interior_material.shader = preload("res://runes/glow_study/crystal_interior.gdshader")
	for mesh in stone.find_children("*", "MeshInstance3D"):
		mesh.material_override = stone_material
		var interior := MeshInstance3D.new()
		interior.mesh = mesh.mesh
		interior.material_override = interior_material
		mesh.add_child(interior)
	update_materials()

func _process(delta: float) -> void:
	elapsed += delta
	stone.position.y = sin(elapsed * 1.4 + motion_phase) * float_amplitude
	stone.rotation.y = sin(elapsed * 0.6 + motion_phase) * 0.14
	update_materials()

func update_materials() -> void:
	stone_material.set_shader_parameter("glow_color", glow_color)
	stone_material.set_shader_parameter("glyph_energy", glyph_energy)
	stone_material.set_shader_parameter("edge_energy", edge_energy)
	stone_material.set_shader_parameter("stone_energy", stone_energy)
	stone_material.set_shader_parameter("glyph_cell", Vector2(glyph_cell))
	stone_material.set_shader_parameter("opacity", opacity)
	interior_material.set_shader_parameter("glow_color", glow_color)
	interior_material.set_shader_parameter("stone_energy", stone_energy)
