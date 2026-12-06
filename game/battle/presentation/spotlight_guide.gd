extends CanvasLayer
## 已验收的纸面、框选和红箭头共用层。队列内保持暂停，最后一条读完后恢复游戏。
signal finished
signal step_completed(id: String)

const BookPopup := preload("res://art/ui/book_popup.gd")
const Book := preload("res://forge/forge_book_skin.gd")
const Field := preload("res://battle/presentation/field_skin.gd")
const Ribbon := preload("res://battle/presentation/attack_ribbon.gd")
const META := &"spotlight_guide"

var veil := ColorRect.new()
var marks := Highlight.new()
var paper := PanelContainer.new()
var title := Label.new()
var body := Label.new()
var continue_label := Label.new()
var column := VBoxContainer.new()
var bar_rect := Rect2()
var detail_rect := Rect2()
var _context: Node
var _steps: Array[Dictionary] = []
var step_index := 0
var _update_targets: Callable
var _restore_context: Callable
var _transition_pending := false
var _tree: SceneTree
var _previous_focus: Control
var _previous_paused := false
var _started := false
var _closing := false
var _held_input := ""
var _shade := ShaderMaterial.new()
var _layout_key: Array = []

class Highlight extends Control:
	var targets: Array[Rect2] = []
	var arrow_start := Vector2.ZERO
	var arrow_end := Vector2.ZERO
	var unit_scale := 1.0

	func _draw() -> void:
		for area in targets:
			draw_rect(area, Field.GOLD_LINE, false, 2.0 * unit_scale)
		if arrow_start.distance_to(arrow_end) > 2:
			Ribbon.paint(self, PackedVector2Array([arrow_start, arrow_start.lerp(arrow_end, 0.5), arrow_end]), Vector3(0, 1, 1), 1.5 * unit_scale)

func _ready() -> void:
	name = "SpotlightGuide"
	layer = 1050
	process_mode = Node.PROCESS_MODE_ALWAYS
	var copy := BackBufferCopy.new()
	copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(copy)
	add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	veil.color = Color(0.17, 0.17, 0.17, 0.56)
	_shade.shader = preload("res://battle/presentation/harvest_guide.gdshader")
	veil.material = _shade
	add_child(marks)
	marks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(paper)
	paper.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.add_theme_stylebox_override("panel", Book.workbook_style(28, 24, true))
	paper.add_child(column)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 14)
	var font := BookPopup.lettering()
	for label in [title, body, continue_label]:
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_theme_font_override("font", font)
		label.add_theme_color_override("font_color", BookPopup.INK)
		column.add_child(label)
	title.text = ""
	title.add_theme_font_size_override("font_size", 24)
	body.text = ""
	body.add_theme_font_size_override("font_size", 18)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_constant_override("line_spacing", 5)
	continue_label.text = "点击继续"
	continue_label.add_theme_font_size_override("font_size", 16)
	continue_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	paper.accessibility_name = "%s。%s。点击继续" % [title.text, body.text]
	paper.focus_mode = Control.FOCUS_ALL
	veil.hide()
	marks.hide()
	paper.hide()

func present_steps(context: Node, steps: Array[Dictionary], update_targets: Callable, restore_context: Callable) -> void:
	_context = context
	_steps = steps
	_update_targets = update_targets
	_restore_context = restore_context
	_tree = get_tree()
	_previous_focus = get_viewport().gui_get_focus_owner()
	_previous_paused = _tree.paused
	_started = true
	get_viewport().set_meta(META, self)
	_tree.paused = true
	_show_step(0)
	veil.show()
	marks.show()
	paper.show()
	paper.grab_focus()

func current_id() -> String:
	return _steps[step_index].id if step_index < _steps.size() else ""

func _show_step(index: int) -> void:
	step_index = index
	_held_input = ""
	_transition_pending = false
	_layout_key.clear()
	var step: Dictionary = _steps[step_index]
	title.text = step.title
	body.text = step.body
	paper.accessibility_name = "%s。%s。点击继续" % [title.text, body.text]
	step.prepare.call()
	_place()

func _process(_delta: float) -> void:
	if not _started or _closing: return
	if not is_instance_valid(_context):
		dismiss()
		return
	_place()

func _place() -> void:
	if _update_targets.is_valid(): _update_targets.call()
	var scale_factor: float = maxf(1.0, minf(veil.size.x / 1280.0, veil.size.y / 720.0))
	var targets: Array = _steps[step_index].targets.call()
	if targets.is_empty():
		dismiss()
		return
	bar_rect = targets[0].grow(2 * scale_factor)
	detail_rect = targets[-1].grow(2 * scale_factor)
	var screen := veil.size
	var key := [current_id(), screen, bar_rect, detail_rect, paper.size]
	if key == _layout_key or screen.x <= 0 or screen.y <= 0: return
	_layout_key = key
	marks.targets.assign([bar_rect, detail_rect])
	marks.unit_scale = scale_factor
	_shade.set_shader_parameter("bar_rect", _normalized(bar_rect, screen))
	_shade.set_shader_parameter("detail_rect", _normalized(detail_rect, screen))
	paper.scale = Vector2.ONE * scale_factor
	var extent := screen / scale_factor
	var compact := extent.x < 760 or extent.y < 480
	var width := minf(400.0, extent.x - 32.0)
	var on_left := bar_rect.get_center().x < screen.x * 0.5
	if compact:
		var free_width := extent.x - detail_rect.end.x / scale_factor - 28.0 if on_left else detail_rect.position.x / scale_factor - 28.0
		width = minf(350.0, free_width)
	width = maxf(220.0 if compact else 280.0, width)
	body.add_theme_font_size_override("font_size", 16 if compact else 18)
	column.add_theme_constant_override("separation", 10 if compact else 14)
	paper.custom_minimum_size.x = width
	paper.size.x = width
	paper.reset_size()
	var paper_size := paper.size * scale_factor
	var x := maxf(detail_rect.end.x + 62 * scale_factor, bar_rect.end.x + 32 * scale_factor)
	var y := maxf(bar_rect.end.y + 34 * scale_factor, detail_rect.get_center().y - 22 * scale_factor)
	if compact:
		x = maxf(detail_rect.end.x + 20 * scale_factor, screen.x - paper_size.x - 16 * scale_factor)
		y = maxf(bar_rect.end.y + 26 * scale_factor, 68 * scale_factor)
	paper.position = Vector2(minf(x, screen.x - paper_size.x - 16 * scale_factor), minf(y, screen.y - paper_size.y - 16 * scale_factor)).round()
	marks.arrow_start = paper.position + Vector2(4, minf(64.0, paper.size.y * 0.3)) * scale_factor
	marks.arrow_end = Vector2(detail_rect.end.x + 7 * scale_factor, detail_rect.position.y + minf(44 * scale_factor, detail_rect.size.y * 0.35))
	if not on_left:
		x = detail_rect.position.x - paper_size.x - (20 if compact else 62) * scale_factor
		paper.position.x = maxf(16 * scale_factor, x)
		marks.arrow_start = paper.position + Vector2(paper.size.x - 4, minf(64.0, paper.size.y * 0.3)) * scale_factor
		marks.arrow_end = Vector2(detail_rect.position.x - 7 * scale_factor, detail_rect.position.y + minf(44 * scale_factor, detail_rect.size.y * 0.35))
	marks.queue_redraw()

func _normalized(rect: Rect2, screen: Vector2) -> Vector4:
	return Vector4(rect.position.x / screen.x, rect.position.y / screen.y, rect.end.x / screen.x, rect.end.y / screen.y)

func _input(event: InputEvent) -> void:
	if not _started or _closing: return
	get_viewport().set_input_as_handled()
	if _transition_pending: return
	var input_id := ""
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		input_id = "mouse"
	elif event is InputEventKey and event.keycode in [KEY_ENTER, KEY_SPACE] and not event.echo:
		input_id = str(event.keycode)
	if input_id.is_empty(): return
	if event.is_pressed():
		_held_input = input_id
	elif _held_input == input_id:
		_held_input = ""
		if event is InputEventMouseButton and event.canceled: return
		_transition_pending = true
		advance.call_deferred()

func advance() -> void:
	if _closing or not _started: return
	var completed := current_id()
	step_completed.emit(completed)
	if step_index + 1 < _steps.size():
		_show_step(step_index + 1)
	else:
		dismiss()

func dismiss() -> void:
	if _closing: return
	_closing = true
	_restore()
	finished.emit()
	queue_free()

func _restore() -> void:
	if not _started: return
	_started = false
	if _restore_context.is_valid(): _restore_context.call()
	if is_instance_valid(_tree): _tree.paused = _previous_paused
	if is_instance_valid(_previous_focus) and _previous_focus.is_visible_in_tree(): _previous_focus.grab_focus()
	if get_viewport().has_meta(META) and get_viewport().get_meta(META) == self: get_viewport().remove_meta(META)

func _exit_tree() -> void:
	_restore()
