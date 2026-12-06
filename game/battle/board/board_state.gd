extends Resource
## 展示状态，不计算移动、伤害、回合或部署是否合法。
## cells: Vector2i -> {surface: plain/water/sand/grass/stone, burning: bool,
## deployable: bool, threatened: bool, stone_coverage: 0..1, collector: bool,
## collector_state: working/damaged/destroyed}。
## 每格只有一种地形。rock / collector 沿用旧字段编码，surface=plain 仅为其渲染底面。
## 替换地形会清除旧类型与专属状态；未指定格默认为普通地面。
signal cell_changed(cell: Vector2i)
signal chest_changed(cell: Vector2i)
signal deployment_changed
## 编辑器的常规地形笔刷。断层由关卡的地震时序产生。
const SURFACES := ["plain", "water", "sand", "grass", "stone", "pit"]
const COLLECTOR_STATES := ["working", "damaged", "destroyed"]
const SIDE := 8
const ORIGIN := Vector2(320,80)
const HALF_TILE := Vector2(24,18)
const SLOPE := HALF_TILE.y / HALF_TILE.x
const CENTER := ORIGIN + Vector2.DOWN * HALF_TILE.y * (SIDE - 1)
const BOUNDS := Rect2(CENTER - HALF_TILE * SIDE, HALF_TILE * (2 * SIDE))
@export var cells: Dictionary = {}
@export var chests: Dictionary[Vector2i, Dictionary] = {}
@export var deploying := true:
	set(value):
		if deploying != value:
			deploying = value
			deployment_changed.emit()

static func inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < SIDE and cell.y < SIDE

static func to_world(cell: Vector2) -> Vector2:
	return ORIGIN + project_offset(cell)

static func project_offset(cell: Vector2) -> Vector2:
	return Vector2(cell.x - cell.y, cell.x + cell.y) * HALF_TILE

static func cell_coordinates(point: Vector2) -> Vector2:
	var local := (point - ORIGIN) / HALF_TILE
	return Vector2(local.x + local.y, local.y - local.x) * 0.5

static func from_world(point: Vector2) -> Vector2i:
	return Vector2i((cell_coordinates(point) + Vector2(0.5,0.5)).floor())

## 从顶点起顺时针排列，部署、笔刷、预告及边界共用同一菱形。
static func diamond(center: Vector2, size_in_tiles: float = 1.0) -> PackedVector2Array:
	var half_size := HALF_TILE * size_in_tiles
	return PackedVector2Array([center + Vector2.UP * half_size.y, center + Vector2.RIGHT * half_size.x,
		center + Vector2.DOWN * half_size.y, center + Vector2.LEFT * half_size.x])

func get_cell(cell: Vector2i) -> Dictionary:
	return cells.get(cell, {}).duplicate(true)

func can_set_chest(cell: Vector2i) -> bool:
	return (chests.is_empty() or chests.has(cell)) and terrain_allows_entry(cell, false)

func set_chest(cell: Vector2i, rewards: Dictionary) -> bool:
	if not can_set_chest(cell): return false
	chests[cell] = rewards.duplicate(true)
	chest_changed.emit(cell)
	return true

func remove_chest(cell: Vector2i) -> void:
	if chests.erase(cell):
		chest_changed.emit(cell)

func restore_cells(saved: Dictionary) -> void:
	var changed_cells: Array[Vector2i] = []
	for cell: Vector2i in cells:
		if not saved.has(cell) or cells[cell] != saved[cell]: changed_cells.append(cell)
	for cell: Vector2i in saved:
		if not cells.has(cell): changed_cells.append(cell)
	if changed_cells.is_empty(): return
	cells = saved
	for cell in changed_cells: cell_changed.emit(cell)
	emit_changed()

## 玩家可以穿过或停在地洞。地面怪物寻路、初始部署会显式排除地洞。
func terrain_allows_entry(cell: Vector2i, allow_pits := true, airborne := false) -> bool:
	if not inside(cell): return false
	var ground: Dictionary = cells.get(cell, {})
	var surface: String = ground.get("surface", "plain")
	if surface == "chasm": return airborne
	if ground.get("collector", false) or ground.get("obstacle", "") == "rock" or surface == "stone":
		return false
	return allow_pits or surface != "pit"

func set_cell(cell: Vector2i, patch: Dictionary) -> bool:
	if not inside(cell):
		return false
	var next := get_cell(cell)
	for key in patch:
		if key not in ["surface", "burning", "deployable", "threatened", "sand_dust", "stone_coverage", "obstacle", "pit_ground", "collector", "collector_state", "terrain_health"]:
			return false
		if key == "terrain_health" and (not patch[key] is int or patch[key] < 0 or patch[key] > 2):
			return false
		if key == "collector_state" and patch[key] not in COLLECTOR_STATES:
			return false
		if key == "pit_ground" and patch[key] not in ["plain", "grass"]:
			return false
		if key == "obstacle" and patch[key] not in ["", "rock"]:
			return false
		if key == "surface" and patch[key] not in SURFACES and patch[key] != "chasm":
			return false
		if key in ["burning", "deployable", "threatened", "sand_dust", "collector"] and not patch[key] is bool:
			return false
		if key == "stone_coverage" and (not (patch[key] is float or patch[key] is int) or patch[key] < 0 or patch[key] > 1):
			return false
		next[key] = patch[key]
	# 显式指定一种地形即替换整格。旧关卡的 surface + 对象字段按对象地形迁移。
	var wants_rock: bool = patch.get("obstacle","") == "rock"
	var wants_collector: bool = patch.get("collector",false)
	if wants_rock and wants_collector: return false
	if wants_rock or wants_collector:
		next.obstacle = "rock" if wants_rock else ""
		next.collector = wants_collector
	elif patch.has("surface"):
		next.obstacle = ""
		next.collector = false
	# 旧关卡的 stone 是石头地形，不是只有阻挡、没有实体和耐久的平面砖。
	# 保留旧 surface 编码兼容关卡，显示、受击与替换统一按 rock 处理。
	var legacy_stone: bool = next.get("surface","plain") == "stone" and not wants_rock and not wants_collector
	var kind: String = "rock" if next.get("obstacle","") == "rock" or legacy_stone else ("collector" if next.get("collector",false) else "")
	if not kind.is_empty():
		next.surface = "stone" if legacy_stone else "plain"
		next.burning = false
		next.sand_dust = false
		# 旧石地仍用此数值绘制石头脚下的铺砖。换地形时清掉前一格面的权重。
		if not legacy_stone or (not patch.has("stone_coverage") and get_cell(cell).get("surface","plain") != "stone"):
			next.erase("stone_coverage")
		next.erase("pit_ground")
		var maximum := 2 if kind == "rock" else 1
		if not patch.has("terrain_health") and (kind != terrain_kind(cell) or not next.has("terrain_health")):
			next.terrain_health = maximum
		if next.terrain_health > maximum: return false
		if kind == "collector":
			if not patch.has("collector_state") and kind != terrain_kind(cell): next.collector_state = "working"
		else:
			next.erase("collector_state")
			# 战斗、编辑器和旧关卡读入时，耗尽耐久的岩石都恢复为可通行地面。
			if next.terrain_health == 0:
				next.surface = "plain"
				next.obstacle = ""
				next.erase("terrain_health")
				next.erase("stone_coverage")
	else:
		next.erase("terrain_health")
		next.erase("collector_state")
		if patch.has("surface") and patch.surface != get_cell(cell).get("surface","plain"):
			if not patch.has("burning"): next.burning = false
			if not patch.has("sand_dust"): next.sand_dust = false
			if not patch.has("stone_coverage"): next.erase("stone_coverage")
			if not patch.has("pit_ground"): next.erase("pit_ground")
	if next == get_cell(cell):
		return true
	cells[cell] = next
	if next.get("surface") == "chasm":
		remove_chest(cell)
	cell_changed.emit(cell)
	emit_changed()
	return true

func surface_cells(surface: String) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for y in range(8):
		for x in range(8):
			var cell := Vector2i(x,y)
			if cells.get(cell, {}).get("surface", "plain") == surface:
				result.append(cell)
	return result

func flag_cells(flag: String) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for cell in cells:
		if cell is Vector2i and inside(cell) and cells[cell].get(flag, false):
			result.append(cell)
	return result

# 可破坏地形的血量；石头两点不显示头顶血条，采集器一点。
func terrain_kind(cell: Vector2i) -> String:
	var data := get_cell(cell)
	return "rock" if data.get("obstacle","") == "rock" or data.get("surface","plain") == "stone" else ("collector" if data.get("collector",false) else "")

func terrain_max_health(cell: Vector2i) -> int:
	return {"rock":2,"collector":1}.get(terrain_kind(cell),0)

func terrain_health(cell: Vector2i) -> int:
	return clampi(int(get_cell(cell).get("terrain_health",terrain_max_health(cell))),0,terrain_max_health(cell))
