extends Button

const ATLAS := preload("res://battle/art/ui/field/field-actions.png")
const COLUMNS := ["weapon_sword", "weapon_bow", "weapon_staff", "weapon_hammer", "skill_pull", "cancel", "heal"]
const TILE := 48
enum Feedback { REST, HOVER, HELD }
# 缩放、向下压入的局部像素、蒙层透明度。悬停停靠值沿用商店按钮。
const REST_POSE := Vector3(1.0, 0.0, 0.0)
const HOVER_POSE := Vector3(1.045, 0.0, 0.09)
const HELD_POSE := Vector3(0.96, 2.0, 0.0)
const RELEASE_RISE_SECONDS := 0.06
var feedback := Feedback.REST
var _pose := REST_POSE
var _motion: Tween
var symbol_id := ""
var gray := false

func set_symbol(id: String) -> void:
	if symbol_id == id: return
	symbol_id = id
	queue_redraw()

func _ready() -> void:
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	material = preload("res://battle/presentation/field_skin.gd").round_icon_material()
	var empty := StyleBoxEmpty.new()
	for state in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		add_theme_stylebox_override(state, empty)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visibility_changed.connect(func():
		if not is_visible_in_tree():
			if _motion: _motion.kill()
			feedback = Feedback.REST
			_apply_pose(REST_POSE)
	)

func set_feedback(next: Feedback) -> void:
	if feedback == next: return
	var releasing := feedback == Feedback.HELD
	feedback = next
	if _motion: _motion.kill()
	var target := HELD_POSE if next == Feedback.HELD else (HOVER_POSE if next == Feedback.HOVER else REST_POSE)
	if DisplayServer.accessibility_should_reduce_animation() or not is_visible_in_tree():
		_apply_pose(target)
		return
	_motion = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if next == Feedback.HOVER or releasing:
		var peak := Vector3(1.10, 0, 0.22 if next == Feedback.HOVER else 0.09)
		_motion.tween_method(_apply_pose, _pose, peak, RELEASE_RISE_SECONDS)
		_motion.tween_method(_apply_pose, peak, target, 0.14).set_trans(Tween.TRANS_BACK)
	else:
		_motion.tween_method(_apply_pose, _pose, target, 0.065)
	queue_redraw() # 灰底从按下当帧起生效。

func _apply_pose(value: Vector3) -> void:
	_pose = value
	queue_redraw()

func set_gray(value: bool) -> void:
	if gray == value: return
	gray = value
	queue_redraw()

func atlas_region() -> Rect2i:
	# 同一底盘供所有角色使用。图集依次为可用、禁用、按住、禁用按住、亮面。
	var top := ATLAS.get_height() - 3 * TILE if feedback == Feedback.HELD else 0
	return Rect2i(COLUMNS.find(symbol_id) * TILE, top + int(gray) * TILE, TILE, TILE)

func face_rect() -> Rect2:
	var extent := size * _pose.x
	return Rect2((size - extent) * 0.5 + Vector2.DOWN * _pose.y, extent)

func _draw() -> void:
	if symbol_id.is_empty(): return
	var face := face_rect()
	draw_texture_rect_region(ATLAS, face, Rect2(atlas_region()))
	if _pose.z > 0.0:
		var veil := Rect2(0, ATLAS.get_height() - TILE, TILE, TILE)
		draw_texture_rect_region(ATLAS, face, veil, Color(1, 1, 1, _pose.z))

func _has_point(point: Vector2) -> bool:
	return point.distance_to(size * 0.5) <= size.x * 0.5
