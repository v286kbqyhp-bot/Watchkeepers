extends RefCounted
## 作者授权制作的 5×7 数字点阵；只绘制整数像素块，无字体抗锯齿或滤波。
const WIDTH := 5
const HEIGHT := 7
const ADVANCE := 6
const GLYPHS := {
	"0": [14,17,17,17,17,17,14],
	"1": [4,12,4,4,4,4,14],
	"2": [14,17,1,2,4,8,31],
	"3": [30,1,1,14,1,1,30],
	"4": [2,6,10,18,31,2,2],
	"5": [31,16,16,30,1,1,30],
	"6": [14,16,16,30,17,17,14],
	"7": [31,1,2,4,8,8,8],
	"8": [14,17,17,14,17,17,14],
	"9": [14,17,17,15,1,1,14],
	"（": [2,4,8,8,8,4,2],
	"+": [0,4,4,31,4,4,0],
	"）": [8,4,2,2,2,4,8],
}
static func measure(text: String, pixel_size: int) -> Vector2:
	return Vector2(maxi(0,text.length()*ADVANCE-1)*pixel_size,HEIGHT*pixel_size)

static func paint(canvas: CanvasItem, origin: Vector2, text: String, pixel_size: int, color: Color) -> void:
	var start := origin.round()
	for index in range(text.length()):
		var rows: Array = GLYPHS.get(text[index],[])
		for y in range(rows.size()):
			for x in range(WIDTH):
				if int(rows[y]) & (1 << (WIDTH-1-x)):
					var position := start+Vector2(index*ADVANCE+x,y)*pixel_size
					canvas.draw_rect(Rect2(position,Vector2.ONE*pixel_size),color,true,-1,false)
