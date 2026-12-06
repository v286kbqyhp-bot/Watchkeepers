extends CanvasLayer
## 保留切换前的最后一帧，淡出到黑后露出新界面。挂在 Viewport 上，整场景更换也不会中断。

signal finished

const META := &"screen_fade"
const FADE_OUT := 0.20
const FADE_IN := 0.25
const LAYER := 1100 # 共用设置页位于 1000。

var previous_frame: TextureRect
var shade: ColorRect
var _viewport: Viewport
var _input_was_disabled := false
var _elapsed := 0.0
var _phase := 0
var _out_duration := FADE_OUT
var _in_duration := FADE_IN


static func begin(context: Node) -> void:
	if not context.is_inside_tree() or DisplayServer.get_name() == "headless": return
	var viewport := context.get_viewport()
	# 同一次导航可能依次关闭战备、切换子场景；只拍一次旧画面。
	if viewport.has_meta(META): return
	var frame := viewport.get_texture().get_image()
	if frame == null or frame.is_empty(): return
	var fade := load("res://art/ui/screen_fade.gd").new() as CanvasLayer
	fade.name = "ScreenFade"
	viewport.set_meta(META, fade)
	viewport.add_child(fade)
	fade.play(frame)


static func is_active(context: Node) -> bool:
	return context.is_inside_tree() and context.get_viewport().has_meta(META)


static func change_scene(context: Node, path: String) -> Error:
	# 先验证资源，失败时保持原场景及输入。
	var packed := load(path) as PackedScene
	if packed == null: return ERR_CANT_OPEN
	begin(context)
	return context.get_tree().change_scene_to_packed(packed)


func play(frame: Image) -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	_viewport = get_viewport()
	_input_was_disabled = _viewport.is_input_disabled()
	_viewport.set_input_as_handled()
	_viewport.set_disable_input(true)
	previous_frame = TextureRect.new()
	previous_frame.texture = ImageTexture.create_from_image(frame)
	previous_frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	previous_frame.stretch_mode = TextureRect.STRETCH_SCALE
	previous_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(previous_frame)
	previous_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade = ColorRect.new()
	shade.color = Color(0, 0, 0, 0)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var reduced := DisplayServer.accessibility_should_reduce_animation()
	_out_duration = 0.08 if reduced else FADE_OUT
	_in_duration = 0.12 if reduced else FADE_IN
	RenderingServer.frame_pre_draw.connect(_advance)


func _advance() -> void:
	if shade == null: return
	# 仅随实际渲染推进；首次编译、暂不绘制或卡顿都不能跳过整段淡入。
	var step := minf(get_process_delta_time() / maxf(Engine.time_scale, 0.001), 1.0 / 30.0)
	_elapsed += step
	if _phase == 0:
		shade.color.a = minf(_elapsed / _out_duration, 1.0)
		if _elapsed >= _out_duration:
			previous_frame.hide()
			_phase = 1
			_elapsed = 0.0
	elif _phase == 1:
		# 新场景及离屏 Viewport 至少在完整黑屏下渲染一帧。
		_phase = 2
		_elapsed = 0.0
	else:
		shade.color.a = maxf(1.0 - _elapsed / _in_duration, 0.0)
		if _elapsed >= _in_duration: _finish()


func _finish() -> void:
	RenderingServer.frame_pre_draw.disconnect(_advance)
	visible = false
	_restore_input()
	finished.emit()
	queue_free()


func _restore_input() -> void:
	if not is_instance_valid(_viewport) or not _viewport.has_meta(META) or _viewport.get_meta(META) != self: return
	_viewport.remove_meta(META)
	_viewport.set_disable_input(_input_was_disabled)


func _exit_tree() -> void:
	_restore_input()
