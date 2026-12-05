extends Node2D
## 血条固定头顶居中，状态紧凑排列在右侧。Node2D不接收鼠标，不决定伤害或死亡。
const ORDER := ["wet","dust","burning","dying"]
const TEXTURES := {
	"wet": preload("res://battle/art/ui/status/wet.png"),
	"dust": preload("res://battle/art/ui/status/dust.png"),
	"burning": preload("res://battle/art/ui/status/burning.png"),
	"dying": preload("res://battle/art/ui/status/dying.png")
}
const ICON_SIZE := 12.0
const SPACING := 10.0
const HEALTH_WIDTH := 18.0
const HEALTH_GAP := 1.0
var current_health := 3
var maximum_health := 3
var statuses: Array[String] = []
func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
func set_statuses(values: Array) -> void:
	var next: Array[String] = []
	for key in ORDER:
		if key in values: next.append(key)
	if statuses == next: return
	statuses = next
	queue_redraw()
func set_health(value: int, maximum: int) -> void:
	maximum = maxi(1,maximum)
	value = clampi(value,0,maximum)
	if current_health == value and maximum_health == maximum: return
	current_health = value
	maximum_health = maximum
	queue_redraw()
func total_width() -> float:
	return HEALTH_WIDTH if statuses.is_empty() else HEALTH_WIDTH+HEALTH_GAP+ICON_SIZE+(statuses.size()-1)*SPACING
func health_rect() -> Rect2:
	return Rect2(Vector2(-HEALTH_WIDTH*.5,-2),Vector2(HEALTH_WIDTH,4))
func icon_center(index: int) -> Vector2:
	return Vector2(HEALTH_WIDTH*.5+HEALTH_GAP+ICON_SIZE*.5+index*SPACING,0)
# 使用本地坐标，最近图标优先处理相邻图标2像素重叠区；血条不是状态命中区。
func status_at(point: Vector2) -> String:
	var closest := -1
	var distance := INF
	for i in range(statuses.size()):
		var center := icon_center(i)
		if Rect2(center-Vector2.ONE*ICON_SIZE*.5,Vector2.ONE*ICON_SIZE).has_point(point):
			var d := point.distance_squared_to(center)
			if d <= distance:
				distance = d
				closest = i
	return statuses[closest] if closest >= 0 else ""

func _draw() -> void:
	var bar := health_rect()
	draw_rect(bar,Color(.09,.10,.12,.95))
	var inner := bar.grow(-1)
	var segment_width := (inner.size.x-(maximum_health-1))/float(maximum_health)
	for i in range(maximum_health):
		var segment := Rect2(inner.position+Vector2(i*(segment_width+1),0),Vector2(segment_width,inner.size.y))
		draw_rect(segment,Color(.88,.16,.20) if i < current_health else Color(.26,.28,.31))
	for i in range(statuses.size()):
		draw_texture_rect(TEXTURES[statuses[i]],Rect2(icon_center(i)-Vector2.ONE*ICON_SIZE*.5,Vector2.ONE*ICON_SIZE),false)
