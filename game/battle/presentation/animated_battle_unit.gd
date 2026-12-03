extends "res://battle/presentation/elf_staff_unit.gd"
## 已有 Blender 动作的战场播放适配；复用原四朝向、水域、阴影与选择逻辑。
const CLIP_DIR := "res://battle/art/units/combat/"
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
var staff_anchors := {}
var reaction_count := 0
var displacement_start := Vector2.ZERO
var displacement_time := 1.0
const PUSH_SECONDS := 0.24

func _ready() -> void:
	var manifest = JSON.parse_string(FileAccess.get_file_as_string(CLIP_DIR+"clips.json"))
	clips = manifest.characters.get(character_id,{})
	staff_anchors = JSON.parse_string(FileAccess.get_file_as_string(CLIP_DIR+"staff_fx_anchors.json"))
	for clip in clips.values():
		for view in clip.views.values(): view.resource = load(CLIP_DIR+view.texture)
	super._ready()
	spell_impact.connect(func():
		if staff_attack_pending and not impact_sent:
			impact_sent = true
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

func _apply_clip_frame() -> void:
	var clip: Dictionary = clips[_active_clip_name()]
	var index := mini(int(clip_time*clip.fps),clip.frames.size()-1) if clip_playing or clip_hold else 0
	if not clip_hold and (anim_state == "walk" or (anim_state == "idle" and (clip.get("loop",false) or character_id == "eirvanna"))):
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
		# 尚无已确认战锤动作；执行规则，不用法杖动画冒充另一种武器。
		on_impact.call()
		on_finish.call_deferred()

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
	# 龙目前只有作者提供的飞行和咆哮；缺少反应时保留飞行，不冒用人形动作。
	if not clips.has(selected_clip): return
	_start_clip(selected_clip)

func reaction_remaining() -> float:
	if not clip_playing or clip_name.trim_prefix("air_").trim_prefix("ground_") not in ["hit","hit_head","defeat"]: return 0.0
	return maxf(0.0,clips[clip_name].frames.size()/float(clips[clip_name].fps)-clip_time)

func slide_from(old_position: Vector2) -> void:
	displacement_start = old_position
	displacement_time = 0.0
	visual_world_pos = old_position
	visual_root.position = visual_world_pos-position

func get_displaced_world_position() -> Vector2:
	return displacement_start.lerp(position,smoothstep(0.0,1.0,displacement_time)) if displacement_time < 1.0 else position

func _process(delta: float) -> void:
	displacement_time = minf(1.0,displacement_time+delta/PUSH_SECONDS)
	super._process(delta)
	if airborne and clips.has("air_idle"):
		water_immersion = 0.0
		flip_root.position.y = 0.0
	if staff_attack_pending:
		if impact_sent and not spell_active and (anim_state == "idle" or clip_name in ["hit","defeat"]):
			staff_attack_pending = false
			if anim_state == "idle": _set_idle_clip()
			finish_callback.call()
	if clip_playing:
		clip_time += delta
		var clip: Dictionary = clips[clip_name]
		if clip.impact >= 0 and int(clip_time*clip.fps) >= clip.impact:
			if staff_attack_pending:
				if not staff_released:
					staff_released = true
					_release_spell()
			elif not impact_sent:
				impact_sent = true
				impact_callback.call()
		if clip_time >= clip.frames.size()/float(clip.fps):
			var was_attack: bool = clip.impact >= 0
			clip_playing = false
			if not clip_hold: _set_idle_clip()
			if was_attack and not staff_attack_pending: finish_callback.call()
	if _uses_clip(): _apply_clip_frame()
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
