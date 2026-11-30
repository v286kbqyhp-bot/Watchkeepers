extends Polygon2D
## 裂口的局部泄气；位于同一单位内部，不增加地形或全屏雾层。
const SHADER := preload("res://battle/units/collector_steam.gdshader")
var emitting := false
var elapsed := 0.0
var opacity := 0.0
var effect: ShaderMaterial

func _ready() -> void:
	polygon = PackedVector2Array([Vector2(-34,-69),Vector2(35,-69),Vector2(35,0),Vector2(-34,0)])
	effect = ShaderMaterial.new()
	effect.shader = SHADER
	material = effect
	hide()

func set_emitting(value: bool) -> void:
	emitting = value
	if value:
		show()

func set_time(value: float) -> void:
	elapsed = value
	effect.set_shader_parameter("effect_time", elapsed)

func _process(delta: float) -> void:
	# 开裂渐出，离开受损态后 0.4 秒内散尽，不把雾留在完好态。
	opacity = move_toward(opacity, 1.0 if emitting else 0.0, delta * 2.5)
	visible = opacity > 0.0
	if visible:
		set_time(fposmod(elapsed + delta, 360.0))
	effect.set_shader_parameter("opacity", opacity)
