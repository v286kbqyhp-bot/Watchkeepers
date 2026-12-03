extends Sprite2D
## 背影入场 → 呼吸停留 → 原地向右转 → 面朝右下步行离场 → 缺席20秒。
@export_range(1.0, 300.0, 1.0) var absent_seconds := 20.0
@export_range(1.0, 300.0, 1.0) var stay_seconds := 120.0
@export_range(0.1, 10.0, 0.1) var transition_seconds := 4.0
@export_range(0.1, 10.0, 0.1) var turn_seconds := 1.5
@export_range(0.1, 20.0, 0.1) var exit_seconds := 6.0
@export var entry_offset := Vector2(146, 320)
## 镜头原画像素。沿右下坡走近，最后一截肩部刚好越过画面右缘。
@export var exit_offset := Vector2(175, 151)
@export var walk_texture: Texture2D
@export var turn_texture: Texture2D
@export var exit_walk_texture: Texture2D
@export var animation_paused := false
var elapsed := 0.0
var home_position := Vector2.ZERO
var home_scale := Vector2.ONE
var rest_texture: Texture2D
var frame_pixels := Vector2i(160, 400)
var phase := "absent"

const STRIDE_SECONDS := 2.0
const WAIST_PIVOT := Vector2(74, 194)
const NEAR_SCALE := 1.14

func _ready() -> void:
	home_position = position
	home_scale = scale
	rest_texture = texture
	if rest_texture != null:
		frame_pixels = (Vector2i(rest_texture.get_size()) / Vector2i(hframes, vframes)).max(Vector2i.ONE)
	if material is ShaderMaterial:
		material.set_shader_parameter("frame_size_px", Vector2(frame_pixels))
	apply_time(0)

func _process(delta: float) -> void:
	if not animation_paused:
		apply_time(elapsed + delta)

func apply_time(seconds: float) -> void:
	elapsed = maxf(0, seconds)
	var arrival_end := absent_seconds + transition_seconds
	var turn_start := arrival_end + stay_seconds
	var exit_start := turn_start + turn_seconds
	var cycle := exit_start + exit_seconds
	var local := fmod(elapsed, cycle)
	var amount := 0.0
	var motion_time := 0.0
	var approach := 1.0
	var clip := rest_texture
	var clip_frame := 0
	var progress := 0.0
	if local < absent_seconds:
		phase = "absent"
	elif local < arrival_end:
		phase = "arriving"
		motion_time = local - absent_seconds
		amount = motion_time / transition_seconds
		clip = walk_texture
		clip_frame = int(motion_time * 6.0)
	elif local < turn_start:
		phase = "staying"
		amount = 1.0
		clip_frame = int((local - arrival_end) * 3.0)
	elif local < exit_start:
		phase = "turning"
		amount = 1.0
		clip = turn_texture
		progress = (local - turn_start) / turn_seconds
	else:
		phase = "leaving"
		motion_time = local - exit_start
		# 两次落脚构成一个步态循环。起步、摆臂与过脚时的重心前移共用这个相位。
		var ramp := minf(0.24, exit_seconds * 0.25)
		var gait_time := motion_time - ramp * 0.5
		if motion_time < ramp:
			gait_time = motion_time * motion_time / (2.0 * ramp)
		var strides := maxf(0.5, roundf(exit_seconds / STRIDE_SECONDS * 2.0) * 0.5)
		var stride := strides * gait_time / (exit_seconds - ramp * 0.5)
		var distance := (stride - 0.34 * sin(2.0 * TAU * stride) / (2.0 * TAU)) / strides
		var projection := lerpf(distance, distance * distance, 0.12)
		amount = 1.0 - projection
		approach = lerpf(1.0, NEAR_SCALE, projection)
		clip = exit_walk_texture
		progress = fposmod(stride, 1.0)
	visible = phase != "absent"
	var travel := exit_offset if phase == "leaving" else entry_offset
	scale = home_scale * approach
	var displacement := travel * (1.0 - amount) - WAIST_PIVOT * (scale - home_scale)
	position = home_position + (displacement if phase == "leaving" else displacement.round())
	modulate.a = 1.0
	if clip == null:
		clip = rest_texture
	if clip != texture and clip != null:
		var grid := (Vector2i(clip.get_size()) / frame_pixels).max(Vector2i.ONE)
		frame = 0
		texture = clip
		hframes = grid.x
		vframes = grid.y
	var frame_count := hframes * vframes
	if phase == "turning":
		clip_frame = roundi(progress * (frame_count - 1))
	elif phase == "leaving":
		clip_frame = roundi(progress * frame_count)
	frame = clip_frame % frame_count
