extends Node2D
## 同一条光束时间线正放登场、倒放撤离。只临时改变实体的显示变换与材质。
signal settled

const SECONDS := 1.08
const BEAM := preload("res://battle/presentation/battle_transfer_beam.gdshader")
const Unit := preload("res://battle/presentation/elf_staff_unit.gd")
const Collector := preload("res://battle/units/crystal_collector.gd")
const Ghost := preload("res://battle/presentation/unit_preview_ghost.gd")
const SILHOUETTE := Color(0.84, 0.98, 1.0)

class Passage:
	var subject: Node2D
	var visual: Node2D
	var body_material: ShaderMaterial
	var normal_scale: Vector2
	var normal_alpha: float
	var beam: Polygon2D
	var width: float
	var height := 0.0
	var elapsed: float
	var departing: bool

var _passages: Dictionary[int, Passage] = {}
var _preview_alphas: Dictionary[Node2D, float] = {}
var running: bool:
	get: return not _passages.is_empty()

func _ready() -> void:
	# 光束盖在剪影前，实体本身继续用原来的脚底排序。
	z_index = 1
	set_process(false)

func is_playing(subject: Node2D) -> bool:
	return _passages.has(subject.get_instance_id())

func _visual(subject: Node2D) -> Node2D:
	return subject.visual_root if subject is Unit else subject

func show_placement_preview(subject: Node2D) -> void:
	var visual := _visual(subject)
	_preview_alphas[visual] = visual.modulate.a
	visual.modulate.a *= Ghost.MOVE_ALPHA

func clear_placement_previews() -> void:
	for visual in _preview_alphas:
		if is_instance_valid(visual): visual.modulate.a = _preview_alphas[visual]
	_preview_alphas.clear()

func play_group(subjects: Array[Node2D], departing := false) -> void:
	var spacing := minf(0.075, 0.35 / maxf(1, subjects.size() - 1))
	for i in subjects.size():
		play(subjects[i], departing, i * spacing)

func play(subject: Node2D, departing := false, delay := 0.0) -> void:
	var id := subject.get_instance_id()
	if _passages.has(id): _finish(id, false)
	if DisplayServer.accessibility_should_reduce_animation():
		subject.visible = not departing
		return
	var passage := Passage.new()
	passage.subject = subject
	passage.visual = _visual(subject)
	passage.body_material = subject.sprite.material
	passage.normal_scale = passage.visual.scale
	passage.normal_alpha = passage.visual.modulate.a
	passage.width = 23.0 if subject is Collector else 19.0
	passage.elapsed = -delay
	passage.departing = departing
	passage.beam = Polygon2D.new()
	var light := ShaderMaterial.new()
	light.shader = BEAM
	light.set_shader_parameter("width", passage.width)
	passage.beam.material = light
	add_child(passage.beam)
	_passages[id] = passage
	_sample(passage, 1.0 if departing else 0.0)
	subject.show()
	set_process(true)

func wait_until_settled() -> void:
	if running: await settled

func _process(delta: float) -> void:
	for id in _passages.keys():
		var passage := _passages[id]
		if not is_instance_valid(passage.subject) or not passage.subject.is_inside_tree():
			_finish(id, false)
			continue
		passage.elapsed += delta
		var time := clampf(passage.elapsed / SECONDS, 0.0, 1.0)
		_sample(passage, 1.0 - time if passage.departing else time)
		if time >= 1.0:
			_finish(id, passage.departing)
	_check_settled()

func _check_settled() -> void:
	if _passages.is_empty():
		set_process(false)
		settled.emit()

func _sample(passage: Passage, progress: float) -> void:
	var beam := passage.beam
	beam.visible = progress > 0.0 and progress < 1.0
	if beam.visible:
		beam.global_position = passage.visual.global_position
		var sky := beam.get_global_transform_with_canvas().affine_inverse() * Vector2.ZERO
		var height := maxf(48.0, ceilf(-sky.y) + 6.0)
		if height != passage.height:
			passage.height = height
			var extent := passage.width * 2.0
			beam.polygon = PackedVector2Array([
				Vector2(-extent, -height), Vector2(extent, -height),
				Vector2(extent, 16.0), Vector2(-extent, 16.0),
			])
			beam.material.set_shader_parameter("sky_height", height)
		beam.material.set_shader_parameter("progress", progress)
	var growth := smoothstep(0.25, 0.79, progress)
	passage.visual.scale = passage.normal_scale * lerpf(0.18, 1.0, growth)
	passage.visual.modulate.a = passage.normal_alpha * smoothstep(0.25, 0.45, progress)
	var light := SILHOUETTE
	light.a = 1.0 - smoothstep(0.59, 0.93, progress)
	passage.body_material.set_shader_parameter("transfer_light", light)

func _finish(id: int, hide_subject: bool) -> void:
	var passage := _passages[id]
	_passages.erase(id)
	passage.beam.hide()
	passage.beam.queue_free()
	if is_instance_valid(passage.subject) and hide_subject:
		passage.subject.hide()
	if is_instance_valid(passage.visual):
		passage.visual.scale = passage.normal_scale
		passage.visual.modulate.a = passage.normal_alpha
	passage.body_material.set_shader_parameter("transfer_light", Color.TRANSPARENT)
