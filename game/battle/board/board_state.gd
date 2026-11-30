extends Resource
## 展示状态，不计算移动、伤害、回合或部署是否合法。
## cells: Vector2i -> {surface: plain/water/sand/grass/stone, burning: bool,
## deployable: bool, threatened: bool, stone_coverage: 0..1, collector: bool,
## collector_state: working/damaged/destroyed}。
## collector 是独立单位占位，不改变地表种类；未指定格默认为普通地面。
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
		if key not in ["surface", "burning", "deployable", "threatened", "sand_dust", "stone_coverage", "obstacle", "pit_ground", "collector", "collector_state"]:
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
