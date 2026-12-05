extends Node2D
## 三态视觉组件；生命、收益和正式状态转换由单位规则层驱动。
const Board = preload("res://battle/board/board_state.gd")
const ATLAS := preload("res://battle/art/units/crystal_collector/working.png")
const CRYSTAL_MASK := preload("res://battle/art/units/crystal_collector/crystal-mask.png")
const GLOW_SHADER := preload("res://battle/units/crystal_collector_glow.gdshader")
const Steam := preload("res://battle/units/collector_steam.gd")
const STATES := ["working", "damaged", "destroyed"]
const STATE_TEXTURES := {
	"working": [ATLAS, CRYSTAL_MASK],
	"damaged": [preload("res://battle/art/units/crystal_collector/damaged.png"), preload("res://battle/art/units/crystal_collector/damaged-mask.png")],
	"destroyed": [preload("res://battle/art/units/crystal_collector/destroyed.png"), preload("res://battle/art/units/crystal_collector/destroyed-mask.png")]
}
const FRAME_SIZE := Vector2i(80,96)
const FRAME_COUNT := 24
const FPS := 12.0
const ANCHOR := Vector2(39,67)
const VISUAL_SCALE := 0.68
static var _first_frame_top := {}
var sprite: Sprite2D
var glow_material: ShaderMaterial
var steam: Polygon2D
var elapsed := 0.0
var working := true
var _visual_state := "working"
var visual_state: String:
	get: return _visual_state

func _ready() -> void:
	scale = Vector2.ONE * VISUAL_SCALE
	sprite = Sprite2D.new()
	sprite.name = "CollectorSprite"
	sprite.texture = ATLAS
	sprite.hframes = 6
	sprite.vframes = 4
	sprite.centered = false
	sprite.offset = -ANCHOR
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	glow_material = ShaderMaterial.new()
	glow_material.shader = GLOW_SHADER
	glow_material.set_shader_parameter("crystal_mask", CRYSTAL_MASK)
	sprite.material = glow_material
	add_child(sprite)
	steam = Steam.new()
	steam.name = "CrackSteam"
	add_child(steam)
	_apply_visual_state()
	queue_redraw()

func get_ui_head_position() -> Vector2:
	var texture := sprite.texture
	if not _first_frame_top.has(texture):
		var frame := texture.get_image().get_region(Rect2i(Vector2i.ZERO,FRAME_SIZE))
		_first_frame_top[texture] = frame.get_used_rect().position.y
	return to_global(Vector2(0,float(_first_frame_top[texture]) - ANCHOR.y))

func set_visual_state(value: String) -> bool:
	if value not in STATES:
		return false
	if value == _visual_state:
		return true
	_visual_state = value
	elapsed = 0.0
	if is_instance_valid(sprite):
		_apply_visual_state()
	return true

func _apply_visual_state() -> void:
	var destroyed := _visual_state == "destroyed"
	# Reset frame before changing atlas dimensions (24-frame -> single wreck).
	sprite.frame = 0
	sprite.hframes = 1 if destroyed else 6
	sprite.vframes = 1 if destroyed else 4
	sprite.texture = STATE_TEXTURES[_visual_state][0]
	glow_material.set_shader_parameter("crystal_mask", STATE_TEXTURES[_visual_state][1])
	glow_material.set_shader_parameter("atlas_grid", Vector2(sprite.hframes, sprite.vframes))
	glow_material.set_shader_parameter("glow_strength", 0.0 if destroyed else 1.0)
	glow_material.set_shader_parameter("damage_amount", 1.0 if _visual_state == "damaged" else 0.0)
	glow_material.set_shader_parameter("animation_time", 0.0)
	steam.set_emitting(_visual_state == "damaged")

func _process(delta: float) -> void:
	if working and _visual_state != "destroyed":
		elapsed = fposmod(elapsed+delta,FRAME_COUNT/FPS)
		sprite.frame = int(elapsed*FPS)%FRAME_COUNT
		glow_material.set_shader_parameter("animation_time", elapsed)

func _draw() -> void:
	# 接地阴影在单位层，不把建筑烘进地表；排序由脚底锚点决定。
	draw_set_transform(Vector2.ZERO,0.,Vector2(1.,Board.SLOPE * 0.9))
	draw_circle(Vector2.ZERO,16.,Color(.09,.13,.10,.18))
	draw_set_transform(Vector2.ZERO)
