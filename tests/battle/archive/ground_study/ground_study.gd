extends Node2D
## 可运行的独立地面研究，数字键 1–5 查看叠层。未接入正式棋盘。
var mat: ShaderMaterial
var title_label: Label
func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("263931"))
	var rect := ColorRect.new()
	rect.size = Vector2(640,360)
	mat = ShaderMaterial.new()
	mat.shader = load("res://../tests/battle/archive/ground_study/ground_layers.gdshader")
	rect.material = mat
	add_child(rect)
	title_label = Label.new()
	title_label.position = Vector2(16,12)
	title_label.add_theme_font_size_override("font_size",16)
	add_child(title_label)
	set_layer(5)
	var unit := Sprite2D.new()
	unit.texture = load("res://battle/art/unit_warden_sword_albedo.png")
	unit.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	unit.position = Vector2(320,201)
	add_child(unit)
	var note := Label.new()
	note.text = "1–5: layers | 4 × 4 cells | original textures | no fog"
	note.position = Vector2(16,330)
	note.add_theme_font_size_override("font_size",12)
	add_child(note)
func set_layer(n: int) -> void:
	mat.set_shader_parameter("layer_count",n)
	title_label.text = "GROUND STUDY / " + ["SOIL","GRASS BLEND","STONE MASK","GRID MASK","MOSS DETAIL"][n-1]
func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode >= KEY_1 and event.keycode <= KEY_5:
		set_layer(event.keycode-KEY_1+1)
