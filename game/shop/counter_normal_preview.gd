extends "res://shop/counter_preview.gd"
## 仅供检查法线。灯光在运行时计算，不改写底色或法线贴图。

@export var animate_light := true ## 自动左右移动测试灯。
@export var travel_seconds := 6.0 ## 测试灯完成一次往返的秒数。
@export var light_height := 360.0 ## 灯距 2D 画面的虚拟高度，单位：屏幕像素。
var elapsed := 0.0
@onready var moving_light: PointLight2D = $MovingLight


func _ready() -> void:
	super._ready()
	get_window().title = "柜台法线检查 · 运行时移动光"
	moving_light.height = light_height
	moving_light.position = Vector2(400,160)


func _process(delta: float) -> void:
	if not animate_light:
		return
	elapsed += delta
	var viewport_size := get_viewport_rect().size
	var phase := elapsed / maxf(travel_seconds,0.1) * TAU
	moving_light.position = Vector2(viewport_size.x * (0.5 + sin(phase)*0.32),viewport_size.y*0.22)
