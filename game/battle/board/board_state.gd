extends Resource
## 展示状态，不计算移动、伤害、回合或部署是否合法。
## cells: Vector2i -> {surface: plain/water/sand/grass/stone, burning: bool,
## deployable: bool, threatened: bool, stone_coverage: 0..1, collector: bool,
## collector_state: working/damaged/destroyed}。
## 每格只有一种地形。rock / collector 沿用旧字段编码，surface=plain 仅为其渲染底面。
## 替换地形会清除旧类型与专属状态；未指定格默认为普通地面。
signal cell_changed(cell: Vector2i)
signal deployment_changed
const SURFACES := ["plain", "water", "sand", "grass", "stone", "pit"]
const COLLECTOR_STATES := ["working", "damaged", "destroyed"]
@export var cells: Dictionary = {}
@export var deploying := true:
	set(value):
		if deploying != value:
			deploying = value
			deployment_changed.emit()

static func inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < 8 and cell.y < 8

static func to_world(cell: Vector2) -> Vector2:
	return Vector2(320,80)+Vector2((cell.x-cell.y)*24,(cell.x+cell.y)*12)

static func from_world(point: Vector2) -> Vector2i:
	var delta := point-Vector2(320,80)
	return Vector2i(floor(Vector2(delta.x/24.+delta.y/12.,-delta.x/24.+delta.y/12.)*.5+Vector2(.5,.5)))

func get_cell(cell: Vector2i) -> Dictionary:
	return cells.get(cell, {}).duplicate(true)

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
		if key == "surface" and patch[key] not in SURFACES:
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
	var kind: String = "rock" if next.get("obstacle","") == "rock" else ("collector" if next.get("collector",false) else "")
	if not kind.is_empty():
		next.surface = "plain"
		next.burning = false
		next.sand_dust = false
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
	return "rock" if data.get("obstacle","") == "rock" else ("collector" if data.get("collector",false) else "")

func terrain_max_health(cell: Vector2i) -> int:
	return {"rock":2,"collector":1}.get(terrain_kind(cell),0)

func terrain_health(cell: Vector2i) -> int:
	return clampi(int(get_cell(cell).get("terrain_health",terrain_max_health(cell))),0,terrain_max_health(cell))
