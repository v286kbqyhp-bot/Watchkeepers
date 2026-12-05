extends RefCounted
## 复用当前单位的同一呈现组件与图集，不另造占位外观。
const Elf = preload("res://battle/presentation/elf_staff_unit.gd")
const Placeholder = preload("res://battle/presentation/attack_placeholder.gd")
const YELLOW := Color(1.0, 0.78, 0.12)
const MOVE_ALPHA := 0.35

static func create(source: Node2D, parent: Node2D, yellow: bool = false) -> Node2D:
	var ghost: Node2D = source.get_script().new()
	if "character_id" in source:
		ghost.character_id = source.character_id
		ghost.equipped_weapon = source.equipped_weapon
		ghost.airborne = source.airborne
	ghost.ghost_mode = true
	# 落点虚影只展示站姿，不运行行走、施法、涉水下沉或子节点动画。
	# 真正入水的过程仍由原单位在确认移动后播放。
	ghost.process_mode = Node.PROCESS_MODE_DISABLED
	ghost.modulate.a = 0.40 if yellow else MOVE_ALPHA
	ghost.position = source.position
	ghost.hide()
	parent.add_child(ghost)
	if ghost is Elf:
		ghost.fx_enabled = false
		for material in [ghost.mat_atk, ghost.mat_walk]:
			material.set_shader_parameter("preview_tint", Color(YELLOW, 0.85) if yellow else Color(1,1,1,0))
		if "clip_material" in ghost:
			ghost.clip_material.set_shader_parameter("preview_tint", Color(YELLOW,0.85) if yellow else Color(1,1,1,0))
	else:
		ghost.tint = YELLOW if yellow else source.tint
	return ghost

static func place(ghost: Node2D, source: Node2D, cell: Vector2i, facing := Vector2i.ZERO) -> void:
	place_at(ghost, source, Elf.Board.to_world(Vector2(cell)), facing)

static func place_at(ghost: Node2D, source: Node2D, world_point: Vector2, facing := Vector2i.ZERO) -> void:
	ghost.position = world_point
	if "airborne" in source: ghost.set_unit_type_visual("空中" if source.airborne else "陆地")
	if ghost.has_method("set_weapon_visual"): ghost.set_weapon_visual(source.equipped_weapon)
	if ghost is Elf:
		ghost.snap_to_cell()
		ghost.set_facing_dir(source.facing_dir if facing == Vector2i.ZERO else facing)
	ghost.show()
