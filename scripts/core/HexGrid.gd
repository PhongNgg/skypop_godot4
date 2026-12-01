class_name HexGrid
extends RefCounted

## Lưới lục giác odd-r (11 cột hàng chẵn, 10 cột hàng lẻ).
## Hỗ trợ 2 chế độ neo: "TOP" (dính trần hàng 0) và "CORE" (dính tâm hình khối).

const EVEN_COLS: int = 11
const ODD_COLS: int = 10
const BUBBLE_DIAMETER: float = 88.0
const ROW_STEP_Y: float = 76.21
const ORIGIN_X: float = 56.0
const ORIGIN_Y: float = 210.0

var anchor_mode: String = "TOP" # "TOP" | "CORE"
var core_cell: Vector2i = Vector2i(5, 4)
var local_origin: Vector2 = Vector2(ORIGIN_X, ORIGIN_Y)
var cells: Dictionary = {} # Vector2i(col, row) -> Bubble node

static func max_cols(row: int) -> int:
	return EVEN_COLS if (row % 2 == 0) else ODD_COLS

static func is_valid_cell(cell: Vector2i) -> bool:
	return cell.y >= 0 and cell.y < 14 and cell.x >= 0 and cell.x < max_cols(cell.y)

func cell_to_local(cell: Vector2i) -> Vector2:
	var x_offset: float = (BUBBLE_DIAMETER * 0.5) if (cell.y % 2 == 1) else 0.0
	return Vector2(
		local_origin.x + float(cell.x) * BUBBLE_DIAMETER + x_offset + BUBBLE_DIAMETER * 0.5,
		local_origin.y + float(cell.y) * ROW_STEP_Y + BUBBLE_DIAMETER * 0.5
	)

func local_to_nearest_cell(local_pos: Vector2) -> Vector2i:
	var row: int = clampi(int(roundf((local_pos.y - local_origin.y - BUBBLE_DIAMETER * 0.5) / ROW_STEP_Y)), 0, 13)
	var x_offset: float = (BUBBLE_DIAMETER * 0.5) if (row % 2 == 1) else 0.0
	var col: int = clampi(
		int(roundf((local_pos.x - local_origin.x - x_offset - BUBBLE_DIAMETER * 0.5) / BUBBLE_DIAMETER)),
		0, max_cols(row) - 1
	)
	return Vector2i(col, row)

static func get_neighbors(cell: Vector2i) -> Array[Vector2i]:
	var dirs: Array[Vector2i]
	if cell.y % 2 == 0:
		dirs = [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(-1, 1), Vector2i(0, 1)]
	else:
		dirs = [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(1, -1), Vector2i(0, 1), Vector2i(1, 1)]
	var out: Array[Vector2i] = []
	for d in dirs:
		var n := cell + d
		if is_valid_cell(n):
			out.append(n)
	return out

static func oddr_to_cube(cell: Vector2i) -> Vector3i:
	var q: int = cell.x - ((cell.y - (cell.y & 1)) >> 1)
	var r: int = cell.y
	return Vector3i(q, r, -q - r)

static func hex_distance(a: Vector2i, b: Vector2i) -> int:
	var ca := oddr_to_cube(a)
	var cb := oddr_to_cube(b)
	return maxi(absi(ca.x - cb.x), maxi(absi(ca.y - cb.y), absi(ca.z - cb.z)))

func find_nearest_empty_cell(local_pos: Vector2) -> Vector2i:
	var base := local_to_nearest_cell(local_pos)
	if not cells.has(base):
		return base
	var best_cell := base
	var best_dist: float = INF
	for r in range(maxi(0, base.y - 2), mini(14, base.y + 3)):
		for c in range(max_cols(r)):
			var candidate := Vector2i(c, r)
			if not cells.has(candidate):
				var d := local_pos.distance_squared_to(cell_to_local(candidate))
				if d < best_dist:
					best_dist = d
					best_cell = candidate
	return best_cell

func get_color_cluster(start_cell: Vector2i, target_color: String) -> Array[Vector2i]:
	var visited: Dictionary = {}
	var queue: Array[Vector2i] = [start_cell]
	var cluster: Array[Vector2i] = []
	visited[start_cell] = true
	while not queue.is_empty():
		var cur: Vector2i = queue.pop_front()
		cluster.append(cur)
		for n in get_neighbors(cur):
			if visited.has(n) or not cells.has(n):
				continue
			var b = cells[n]
			if b.color_id == target_color and b.obstacle_type != "STONE" and b.obstacle_type != "ICE" and b.obstacle_type != "CORE":
				visited[n] = true
				queue.append(n)
	return cluster

func get_floating_cells() -> Array[Vector2i]:
	var anchored: Dictionary = {}
	var queue: Array[Vector2i] = []
	if anchor_mode == "CORE":
		if cells.has(core_cell):
			anchored[core_cell] = true
			queue.append(core_cell)
	else:
		for cell in cells.keys():
			if cell.y == 0:
				anchored[cell] = true
				queue.append(cell)
	while not queue.is_empty():
		var cur: Vector2i = queue.pop_front()
		for n in get_neighbors(cur):
			if cells.has(n) and not anchored.has(n):
				anchored[n] = true
				queue.append(n)
	var floating: Array[Vector2i] = []
	for cell in cells.keys():
		if not anchored.has(cell):
			floating.append(cell)
	return floating

func get_cells_in_radius(center: Vector2i, radius: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for cell in cells.keys():
		if hex_distance(center, cell) <= radius and cells[cell].obstacle_type != "CORE":
			out.append(cell)
	return out

func get_cells_in_row(target_row: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for cell in cells.keys():
		if cell.y == target_row and cells[cell].obstacle_type != "CORE":
			out.append(cell)
	return out

func get_remaining_colors() -> Array[String]:
	var set_colors: Dictionary = {}
	for b in cells.values():
		if b.obstacle_type != "STONE" and b.obstacle_type != "CORE" and not b.color_id.is_empty():
			set_colors[b.color_id] = true
	var out: Array[String] = []
	for k in set_colors.keys():
		out.append(str(k))
	return out

func non_core_count() -> int:
	var cnt: int = 0
	for b in cells.values():
		if b.obstacle_type != "CORE":
			cnt += 1
	return cnt
