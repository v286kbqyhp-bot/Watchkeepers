extends RefCounted
## 结算纸和商店背包到位时共用的阻尼位移，单位为设计像素。
const DURATION := 0.25


static func offset(progress: float, display_scale := Vector2.ONE) -> Vector2:
	var phase := progress * DURATION * 58.0
	var shift := Vector2(sin(phase) * 4.0, cos(phase) * 9.0)
	return (shift * (1.0 - progress) * display_scale).round()
