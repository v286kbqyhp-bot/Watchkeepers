extends "res://battle/presentation/elf_staff_unit.gd"
## 已有 Blender 动作的战场播放适配；复用原四朝向、水域、阴影与选择逻辑。
signal emergence_finished
const Sfx := preload("res://art/audio/game_sfx.gd")
const CLIP_DIR := "res://battle/art/units/combat/"
const EMERGE_FRAMES := 10
const EMERGE_FRAME_TIME := 0.15
const PUSH_SECONDS := 0.24
const REBOUND_CONTACT := 0.375 # 回弹轨迹在此处触到两格交界。
const PUSH_TO_CONTACT_SECONDS := 1.0 / 60.0 # 扣血时已后仰，推动的脚底在下一拍到达接触处。
const POSE_HOLD_SECONDS := 2.0 / 60.0 # 从命中当帧算起，先显示原色的受击姿势。
const HIT_FLASH_SECONDS := 3.0 / 60.0
const FEEDBACK_END := POSE_HOLD_SECONDS + HIT_FLASH_SECONDS
# 命中时直接取原动作的后仰／失衡姿势。两种地精使用同一 Blender 源帧，图集采样率不同。
const GOBLIN_RECOIL := {"hit":30, "hit_head":105, "defeat":24}
const RECOIL_SOURCE_FRAMES := {
	"goblin": GOBLIN_RECOIL,
	"goblin_archer": GOBLIN_RECOIL,
	"dragon": {"hit":11, "defeat":25},
	"elf": {"hit":36, "hit_head":110, "defeat":24},
	"druid": {"hit":40, "hit_head":40, "defeat":21},
	"eirvanna": {"hit":21, "defeat":27, "air_defeat":42},
}
# 武器已收回的源帧。白袍女法杖的正反面宝石从 129 帧起固定；
# 弓在 141 帧重新搭箭，下劈工程的 Recovered 标记是 145 帧。
const RECOVERED_SOURCE_FRAMES := {
	"eirvanna": {"staff":129, "bow":141, "sword":145},
	"druid": {"staff":150, "bow":141, "sword":145},
}
var character_id := "elf"
var equipped_weapon := "weapon_staff"
var airborne := false
var clips := {}
var clip_name := ""
var clip_time := 0.0
var clip_playing := false
var clip_hold := false
var clip_material: ShaderMaterial
var impact_callback: Callable
var finish_callback: Callable
var impact_sent := false
var staff_attack_pending := false
var staff_released := false
var _sound_weapon := ""
var staff_anchors := {}
var reaction_count := 0
var displacement_start := Vector2.ZERO
var displacement_time := 1.0
var rebound_offset := Vector2.ZERO
var _on_rebound_contact: Callable
var _draw_rebound_contact := false
var emergence_time := 0.0
var _feedback_time := -1.0
var _feedback_frame := -1
var _flash_receiver := false
var _portrait: AtlasTexture

func _ready() -> void:
	var manifest = JSON.parse_string(FileAccess.get_file_as_string(CLIP_DIR+"clips.json"))
	clips = manifest.characters.get(character_id,{})
	staff_anchors = JSON.parse_string(FileAccess.get_file_as_string(CLIP_DIR+"staff_fx_anchors.json"))
	var cues: Dictionary = RECOIL_SOURCE_FRAMES.get(character_id, {})
	var recovered: Dictionary = RECOVERED_SOURCE_FRAMES.get(character_id, {})
	for key: String in clips:
		var clip: Dictionary = clips[key]
		var action := key.trim_prefix("air_").trim_prefix("ground_")
		var finish_sample: int = clip.frames.size()
		if recovered.has(action) and clip.impact >= 0:
			finish_sample = clip.frames.bsearch(float(recovered[action]))
		clip.finish_time = finish_sample / float(clip.fps)
		var cue: int = cues.get(key, cues.get(key.trim_prefix("air_").trim_prefix("ground_"), -1))
		if cue >= 0:
			clip.recoil_frame = mini(clip.frames.bsearch(float(cue)), clip.frames.size() - 1)
		for view in clip.views.values(): view.resource = load(CLIP_DIR+view.texture)
	super._ready()
	spell_impact.connect(func():
		if staff_attack_pending and not impact_sent:
			impact_sent = true
			_play_impact_sound()
			impact_callback.call()
	)
	clip_material = mat_walk.duplicate()
	_set_idle_clip()
	_refresh_head_height()

func _refresh_head_height() -> void:
	var texture: Texture2D = sprite.texture
	if texture != null:
		var image := texture.get_image()
		var top := 80
		for y in range(80):
			for x in range(80):
				if image.get_pixel(x,y).a > 0.5: top = mini(top,y)
		head_height = maxf(18,_foot_px().y-top)

## 编号固定在占格中心上方。两个高度分别取自地精和飞龙前后图集重合的躯干区域。
func get_attack_order_anchor() -> Vector2:
	var body_height := 21.0 if character_id == "dragon" else 17.0
	return global_position + Vector2.UP * body_height

## 部署和攻击顺序共用该单位正面待机的第一帧。
func idle_portrait() -> AtlasTexture:
	var key := _variant_clip("idle")
	var clip: Dictionary = clips.get(key, clips.get("idle", clips.get(equipped_weapon.trim_prefix("weapon_"), {})))
	if clip.is_empty(): return null
	var texture: Texture2D = clip.views.front.resource
	if _portrait == null or _portrait.atlas != texture:
		_portrait = AtlasTexture.new()
		_portrait.atlas = texture
		_portrait.region = Rect2(texture.get_image().get_region(Rect2i(0, 0, 80, 80)).get_used_rect())
	return _portrait

func set_weapon_visual(weapon: String) -> void:
	equipped_weapon = weapon
	if not clip_playing and not clip_hold and not staff_attack_pending: _set_idle_clip()

func set_unit_type_visual(unit_type: String) -> void:
	var next := unit_type == "空中"
	if airborne == next: return
	airborne = next
	if not clip_playing and not clip_hold and not staff_attack_pending:
		_set_idle_clip()
		_refresh_head_height()

func _variant_clip(key: String) -> String:
	var prefix := "air_" if airborne else ("ground_" if character_id == "druid" else "")
	return prefix+key if clips.has(prefix+key) else key

func contains(point: Vector2) -> bool:
	return sprite.is_pixel_opaque(sprite.to_local(point))

func _set_idle_clip() -> void:
	clip_playing = false
	clip_hold = false
	clip_time = 0.0
	var key := equipped_weapon.trim_prefix("weapon_")
	clip_name = key if clips.has(key) else ("idle" if clips.has("idle") else "")
	var idle := _variant_clip("idle")
	if clips.has(idle): clip_name = idle
	anim_state = "idle"
	anim_frame = 0
	_refresh_textures()

func restore_action_pose(facing: Vector2i, defeated: bool, previous_reactions: int) -> void:
	reaction_count = previous_reactions
	displacement_time = 1.0
	_on_rebound_contact = Callable()
	_draw_rebound_contact = false
	_feedback_time = -1.0
	_flash_receiver = false
	_set_hit_flash(false)
	snap_to_cell()
	set_facing_dir(facing)
	_set_idle_clip()
	var down := _variant_clip("defeat")
	if defeated and clips.has(down):
		_start_clip(down)
		clip_playing = false
		clip_time = clips[down].finish_time
		_apply_clip_frame()

func _foot_px() -> Vector2:
	if _uses_clip():
		var p: Array = clips[_active_clip_name()].views[view_mode].foot
		return Vector2(p[0],p[1])
	return super._foot_px()

func _refresh_textures() -> void:
	if _uses_clip() and clip_material != null: _apply_clip_frame()
	else: super._refresh_textures()

func _apply_attack_frame(idx: int) -> void:
	if _uses_clip() and clip_material != null: _apply_clip_frame()
	else: super._apply_attack_frame(idx)

func _uses_clip() -> bool:
	return clips.has(_active_clip_name()) and not (character_id == "elf" and anim_state == "walk" and not airborne)

func _active_clip_name() -> String:
	if anim_state == "walk":
		if airborne:
			if clips.has("air_walk"): return "air_walk"
			if clips.has("air_idle"): return "air_idle"
		var walk := _variant_clip("walk")
		if clips.has(walk): return walk
	return clip_name

func _clip_frame_index(clip: Dictionary) -> int:
	# 事件与可见姿势用同一采样，稳定处理刚好跨到下一图集帧的时刻。
	return mini(floori(snappedf(clip_time * clip.fps, 0.000001)), clip.frames.size() - 1)

func _apply_clip_frame() -> void:
	var clip: Dictionary = clips[_active_clip_name()]
	var index := _clip_frame_index(clip) if clip_playing or clip_hold else 0
	if not clip_hold and (anim_state == "walk" or (anim_state in ["idle", "emerging"] and (clip.get("loop",false) or character_id == "eirvanna"))):
		index = int(elapsed*clip.fps)%clip.frames.size()
	if ghost_mode: index = 0
	sprite.texture = clip.views[view_mode].resource
	sprite.hframes = clip.cols
	sprite.vframes = clip.rows
	sprite.frame = index
	sprite.position = -_foot_px().floor()
	sprite.material = clip_material
	clip_material.set_shader_parameter("sheet_grid",Vector2(clip.cols,clip.rows))
	clip_material.set_shader_parameter("frame_pixels",Vector2(80,80))
	clip_material.set_shader_parameter("water_foot_y",_foot_px().y)
	clip_material.set_shader_parameter("water_immersion",water_immersion)
	clip_material.set_shader_parameter("water_field",water_mask_tex)
	clip_material.set_shader_parameter("water_field_enabled",water_mask_tex != null)
	clip_material.set_shader_parameter("outline_opacity",outline_opacity)
	var staff_glow := staff_attack_pending and clip_name.ends_with("staff") and fx_enabled and not ghost_mode
	back_fx.visible = staff_glow
	front_fx.visible = staff_glow

func play_attack(weapon: String, target: Vector2i, origin: Vector2i, on_impact: Callable, on_finish: Callable) -> void:
	_sound_weapon = weapon.trim_prefix("weapon_")
	impact_callback = on_impact
	finish_callback = on_finish
	impact_sent = false
	staff_released = false
	set_facing_dir(target-origin)
	var key := weapon.trim_prefix("weapon_")
	key = _variant_clip(key)
	if character_id == "elf" and key == "staff":
		clip_name = ""
		staff_attack_pending = true
		play_cast_toward(target,origin)
	elif clips.has(key):
		_start_clip(key)
		if weapon == "weapon_staff":
			staff_attack_pending = true
			spell_target_world = Board.to_world(Vector2(target))
	else:
		# 没有运行图集的武器在规则结算当帧触发受击。
		impact_sent = true
		_play_impact_sound()
		on_impact.call()
		on_finish.call_deferred()

func _release_spell() -> void:
	super._release_spell()
	if staff_attack_pending and not ghost_mode:
		Sfx.play(self, &"staff_release")

func _play_impact_sound() -> void:
	if ghost_mode: return
	match _sound_weapon:
		"staff":
			Sfx.play(self, &"staff_impact")
			Sfx.play(self, &"spell_contact")
		"bow": Sfx.play(self, &"arrow")
		"sword", "hammer": Sfx.play(self, &"weapon_hit")

func _start_clip(key: String) -> void:
	snap_to_cell()
	# 逻辑格已提交，但受推身体要从旧位置开始；snap 不能使命中帧先闪到终点。
	visual_world_pos = get_displaced_world_position()
	visual_root.position = visual_world_pos-position
	spell_active = false
	clip_name = key
	clip_time = 0.0
	clip_playing = true
	clip_hold = key.ends_with("defeat")
	anim_state = "combat"
	_refresh_textures()

func play_cast_toward(target_cell: Vector2i, from_cell: Vector2i) -> void:
	clip_name = ""
	clip_playing = false
	clip_hold = false
	super.play_cast_toward(target_cell,from_cell)

func play_reaction(defeated: bool, hit_part: String = "") -> void:
	var key := "defeat" if defeated else "hit"
	if not defeated:
		# 两段已有受击轮换只改变表演，不增加头部伤害判定或伤害倍率。
		var head := _variant_clip("hit_head")
		if clips.has(head) and (hit_part == "head" or (hit_part.is_empty() and reaction_count % 2 == 1)): key = "hit_head"
		reaction_count += 1
	var selected_clip := _variant_clip(key)
	if not clips.has(selected_clip): return
	if impact_sent and (staff_attack_pending or (clip_playing and clips[clip_name].impact >= 0)):
		# 出手者也被这次碰撞打中，受击动作接管身体。待本次结算装好全部反馈，再等收招。
		staff_attack_pending = false
		finish_callback.call_deferred()
	_start_clip(selected_clip)

func start_hit_feedback(flash_body: bool) -> void:
	if _flash_receiver: _set_hit_flash(false)
	_flash_receiver = flash_body
	_feedback_time = 0.0
	_feedback_frame = Engine.get_process_frames()
	if not flash_body:
		if staff_attack_pending and spell_active:
			# 法杖停住已经抵达的弹体。长帧也要显示落点爆发的第一帧。
			spell_t = SPELL_IMPACT_PHASE
		elif impact_sent and clip_playing and clips[clip_name].impact >= 0:
			# 直击、松弦与咆哮共用各自图集的命中采样，跨帧也显示这一拍。
			var attack: Dictionary = clips[clip_name]
			clip_time = float(attack.impact) / attack.fps
			_apply_clip_frame()
		return
	if clip_playing and clips[clip_name].has("recoil_frame"):
		var clip: Dictionary = clips[clip_name]
		clip_time = float(clip.recoil_frame) / clip.fps
		_apply_clip_frame()

func _set_hit_flash(enabled: bool) -> void:
	for material in [clip_material, mat_atk, mat_walk]:
		material.set_shader_parameter("hit_flash", enabled)

func reaction_remaining() -> float:
	# 受伤者在停帧期间已走完到接触处的位移，恢复时只剩下后半段。
	var push_phase := maxf(displacement_time, REBOUND_CONTACT) if _flash_receiver else displacement_time
	var remaining := (1.0 - push_phase) * PUSH_SECONDS
	if clip_playing and clip_name.trim_prefix("air_").trim_prefix("ground_") in ["hit","hit_head","defeat"]:
		var clip_left := maxf(0.0, clips[clip_name].frames.size() / float(clips[clip_name].fps) - clip_time)
		remaining = maxf(remaining, clip_left)
	return remaining + (FEEDBACK_END - _feedback_time if _feedback_time >= 0.0 else 0.0)

func begin_emergence() -> void:
	_set_idle_clip()
	if not ghost_mode: Sfx.play(self, &"emergence")
	anim_state = "emerging"
	emergence_time = 0.0
	shadow_node.hide()
	_apply_emergence_frame()

func _apply_emergence_frame() -> void:
	var frame := mini(floori(emergence_time / EMERGE_FRAME_TIME), EMERGE_FRAMES - 1)
	# 参考原作十帧出土时序，地面近战/射手从第 3 帧露头，飞行单位从第 5 帧起飞。
	var first_body_frame := 4 if character_id == "dragon" else 2
	var progress := clampf(float(frame - first_body_frame + 1) / (EMERGE_FRAMES - first_body_frame), 0.0, 1.0)
	var depth := roundf(head_height * (1.0 - progress))
	sprite.offset.y = depth
	sprite.visible = progress > 0.0
	clip_material.set_shader_parameter("emerge_depth", depth)

func slide_from(old_position: Vector2) -> void:
	_on_rebound_contact = Callable()
	_draw_rebound_contact = false
	displacement_start = old_position
	displacement_time = 0.0
	rebound_offset = Vector2.ZERO
	visual_world_pos = old_position
	visual_root.position = visual_world_pos-position

func rebound_from_contact(contact: Vector2, on_contact := Callable()) -> void:
	slide_from(get_displaced_world_position())
	rebound_offset = contact - position
	_on_rebound_contact = on_contact

func get_displaced_world_position() -> Vector2:
	if _draw_rebound_contact: return position + rebound_offset
	if displacement_time >= 1.0: return position
	if not rebound_offset.is_zero_approx():
		if displacement_time < REBOUND_CONTACT:
			return displacement_start.lerp(position + rebound_offset, displacement_time / REBOUND_CONTACT)
		var remaining := (1.0 - displacement_time) / (1.0 - REBOUND_CONTACT)
		return position + rebound_offset * remaining * remaining
	return displacement_start.lerp(position, smoothstep(0.0,1.0,displacement_time))

func _process(delta: float) -> void:
	var push_step := delta / PUSH_SECONDS
	if _feedback_time >= 0.0:
		# 同帧排在出手者之后的单位收到的 delta 仍属于命中之前。
		if is_processing() and Engine.get_process_frames() == _feedback_frame: return
		var previous := _feedback_time
		_feedback_time += delta
		delta = maxf(_feedback_time - FEEDBACK_END, 0.0)
		push_step = delta / PUSH_SECONDS
		if _flash_receiver and displacement_time < REBOUND_CONTACT:
			var travel := minf(_feedback_time, PUSH_TO_CONTACT_SECONDS) - minf(previous, PUSH_TO_CONTACT_SECONDS)
			push_step += minf(REBOUND_CONTACT - displacement_time, REBOUND_CONTACT * travel / PUSH_TO_CONTACT_SECONDS)
		# 2/60 + 3/60 与五个逐次累加的 delta 可能相差一个浮点尾数。
		var phase_time := _feedback_time + 0.0000001
		if phase_time >= FEEDBACK_END:
			if _flash_receiver: _set_hit_flash(false)
			_flash_receiver = false
			_feedback_time = -1.0
		elif _flash_receiver and previous < POSE_HOLD_SECONDS and phase_time >= POSE_HOLD_SECONDS:
			_set_hit_flash(true)
		if delta <= 0.0 and push_step <= 0.0: return
	var advancing_clip := clip_name
	displacement_time = minf(1.0,displacement_time+push_step)
	# 一帧跨过转折点时也画出真实接触位置。回弹和收招仍按完整 delta 走时。
	_draw_rebound_contact = displacement_time >= REBOUND_CONTACT and _on_rebound_contact.is_valid()
	if _draw_rebound_contact:
		_on_rebound_contact.call(position + rebound_offset)
		_on_rebound_contact = Callable()
	super._process(delta)
	if airborne and clips.has("air_idle"):
		water_immersion = 0.0
		flip_root.position.y = 0.0
	# 弹体到达会在父类回调中切换到自身的受击姿势，本帧的 delta 属于原攻击。
	if clip_playing and clip_name == advancing_clip:
		clip_time += delta
		var clip: Dictionary = clips[clip_name]
		if clip.impact >= 0 and _clip_frame_index(clip) >= clip.impact:
			if staff_attack_pending:
				if not staff_released:
					staff_released = true
					_release_spell()
			elif not impact_sent:
				impact_sent = true
				_play_impact_sound()
				impact_callback.call()
		if clip_name == advancing_clip and clip_time + 0.0000001 >= clip.finish_time:
			var was_attack: bool = clip.impact >= 0
			clip_playing = false
			if not clip_hold: _set_idle_clip()
			if was_attack and not staff_attack_pending: finish_callback.call()
	if staff_attack_pending and impact_sent and not spell_active and anim_state == "idle":
		staff_attack_pending = false
		_set_idle_clip()
		finish_callback.call()
	if _uses_clip(): _apply_clip_frame()
	if anim_state == "emerging":
		emergence_time += delta
		_apply_emergence_frame()
		if emergence_time >= EMERGE_FRAME_TIME * EMERGE_FRAMES:
			shadow_node.show()
			_set_idle_clip()
			emergence_finished.emit()
	if staff_attack_pending and clip_name.ends_with("staff"): _sync_staff_fx()

func _gem_local_pos(idx: int) -> Vector2:
	if not clip_name.ends_with("staff") or not clips.has(clip_name): return super._gem_local_pos(idx)
	var clip: Dictionary = clips[clip_name]
	var anchors: Array = staff_anchors[clip.views[view_mode].texture].gem_px
	var frame := clampi(int(clip_time*clip.fps),0,anchors.size()-1)
	return Vector2(anchors[frame][0],anchors[frame][1])-_foot_px().floor()

func _sync_staff_fx() -> void:
	if not staff_attack_pending or not clip_name.ends_with("staff"):
		super._sync_staff_fx()
		return
	# 原特效及蓄力曲线不变，仅映射到各角色已有释放帧和实际宝石位置。
	var clip: Dictionary = clips[clip_name]
	var release_time: float = clip.impact/float(clip.fps)
	var fx_frame := clampi(int(clip_time/maxf(.001,release_time)*cast_start),0,atk_count-1)
	var fmeta: Dictionary = meta.views[view_mode].frames[fx_frame]
	var gem := _gem_local_pos(0)
	var trail: Array[Vector2] = [gem,gem,gem]
	for layer in [back_fx,front_fx]:
		layer.update_state(gem,float(fmeta.get("charge",0.0)),float(fmeta.get("flash",0.0)),str(fmeta.get("phase","charge")),elapsed,fx_enabled and not ghost_mode,trail)
