class_name HexGrid
extends RefCounted

## Lưới lục giác odd-r (11 cột hàng chẵn, 10 cột hàng lẻ cho chế độ TOP;
## mở rộng 360° không giới hạn biên cứng quanh core_cell cho chế độ xoay CORE).

const EVEN_COLS: int = 11
const ODD_COLS: int = 10
const CORE_MAX_RADIUS: int = 9
const BUBBLE_DIAMETER: float = 98.0
const ROW_STEP_Y: float = 84.87
const ORIGIN_X: float = 1.0
const ORIGIN_Y: float = 292.0

var anchor_mode: String = "TOP" # "TOP" | "CORE"
var core_cell: Vector2i = Vector2i(5, 4)
var core_anchor_radius: int = 1 # 1 for TIMED, 2 for double-size BOSS core
var row_parity_offset: int = 0
var local_origin: Vector2 = Vector2(ORIGIN_X, ORIGIN_Y)
var cells: Dictionary = {} # Vector2i(col, row) -> Bubble node

const MAX_TOP_ROWS: int = 22

static func max_cols(row: int, parity_offset: int = 0) -> int:
	return EVEN_COLS if (((row + parity_offset) & 1) == 0) else ODD_COLS

static func is_valid_cell(cell: Vector2i, parity_offset: int = 0) -> bool:
	return cell.y >= 0 and cell.y < MAX_TOP_ROWS and cell.x >= 0 and cell.x < max_cols(cell.y, parity_offset)

func is_cell_allowed(cell: Vector2i) -> bool:
	if anchor_mode == "CORE":
		var d: int = hex_distance(cell, core_cell, 0)
		if core_anchor_radius > 1 and d > 0 and d < core_anchor_radius:
			return false
		return d <= CORE_MAX_RADIUS
	return is_valid_cell(cell, row_parity_offset)

func cell_to_local(cell: Vector2i) -> Vector2:
	var parity: int = 0 if anchor_mode == "CORE" else row_parity_offset
	var x_offset: float = (BUBBLE_DIAMETER * 0.5) if (((cell.y + parity) & 1) == 1) else 0.0
	return Vector2(
		local_origin.x + float(cell.x) * BUBBLE_DIAMETER + x_offset + BUBBLE_DIAMETER * 0.5,
		local_origin.y + float(cell.y) * ROW_STEP_Y + BUBBLE_DIAMETER * 0.5
	)

func local_to_cell(local_pos: Vector2) -> Vector2i:
	return local_to_nearest_cell(local_pos)

func local_to_nearest_cell(local_pos: Vector2) -> Vector2i:
	var parity: int = 0 if anchor_mode == "CORE" else row_parity_offset
	var raw_row: int = int(roundf((local_pos.y - local_origin.y - BUBBLE_DIAMETER * 0.5) / ROW_STEP_Y))
	var row: int = raw_row if anchor_mode == "CORE" else clampi(raw_row, 0, MAX_TOP_ROWS - 1)
	var x_offset: float = (BUBBLE_DIAMETER * 0.5) if (((row + parity) & 1) == 1) else 0.0
	var raw_col: int = int(roundf((local_pos.x - local_origin.x - x_offset - BUBBLE_DIAMETER * 0.5) / BUBBLE_DIAMETER))
	var col: int = raw_col if anchor_mode == "CORE" else clampi(raw_col, 0, max_cols(row, parity) - 1)
	return Vector2i(col, row)

static func _raw_neighbor_dirs(row: int, parity_offset: int = 0) -> Array[Vector2i]:
	if ((row + parity_offset) & 1) == 0:
		return [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(-1, 1), Vector2i(0, 1)]
	return [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(1, -1), Vector2i(0, 1), Vector2i(1, 1)]

static func get_neighbors(cell: Vector2i, parity_offset: int = 0) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for d: Vector2i in _raw_neighbor_dirs(cell.y, parity_offset):
		var n: Vector2i = cell + d
		if is_valid_cell(n, parity_offset):
			out.append(n)
	return out

func get_cell_neighbors(cell: Vector2i) -> Array[Vector2i]:
	var parity: int = 0 if anchor_mode == "CORE" else row_parity_offset
	var out: Array[Vector2i] = []
	for d: Vector2i in _raw_neighbor_dirs(cell.y, parity):
		var n: Vector2i = cell + d
		if is_cell_allowed(n):
			out.append(n)
	return out

static func oddr_to_cube(cell: Vector2i, parity_offset: int = 0) -> Vector3i:
	var eff_y: int = cell.y + parity_offset
	var q: int = cell.x - ((eff_y - (eff_y & 1)) >> 1)
	var r: int = eff_y
	return Vector3i(q, r, -q - r)

static func hex_distance(a: Vector2i, b: Vector2i, parity_offset: int = 0) -> int:
	var ca := oddr_to_cube(a, parity_offset)
	var cb := oddr_to_cube(b, parity_offset)
	return maxi(absi(ca.x - cb.x), maxi(absi(ca.y - cb.y), absi(ca.z - cb.z)))

func _has_occupied_neighbor(cell: Vector2i) -> bool:
	for n: Vector2i in get_cell_neighbors(cell):
		if cells.has(n):
			return true
	return false

func _would_form_match(candidate: Vector2i, incoming_color: String) -> bool:
	if incoming_color.is_empty():
		return false
	# Count connected same-color bubbles reachable from candidate (excluding candidate itself: >= 2 means >= 3 total!)
	var visited: Dictionary = {candidate: true}
	var queue: Array[Vector2i] = []
	for n: Vector2i in get_cell_neighbors(candidate):
		if cells.has(n):
			var b = cells[n]
			if b.color_id == incoming_color and b.obstacle_type != "STONE" and b.obstacle_type != "CORE":
				visited[n] = true
				queue.append(n)
	var count: int = 1
	while not queue.is_empty():
		var cur: Vector2i = queue.pop_front()
		count += 1
		if count >= 3:
			return true
		for n: Vector2i in get_cell_neighbors(cur):
			if visited.has(n) or not cells.has(n):
				continue
			var b = cells[n]
			if b.color_id == incoming_color and b.obstacle_type != "STONE" and b.obstacle_type != "CORE":
				visited[n] = true
				queue.append(n)
	return false

func find_nearest_empty_cell(local_pos: Vector2, hit_cell: Vector2i = Vector2i(-999, -999), incoming_color: String = "") -> Vector2i:
	# Gather valid connected empty candidates near impact (neighbors of hit_cell + close occupied-adjacent cells)
	var base: Vector2i = local_to_nearest_cell(local_pos)
	var candidates: Dictionary = {}
	if cells.has(hit_cell):
		for n: Vector2i in get_cell_neighbors(hit_cell):
			if not cells.has(n):
				candidates[n] = true
	for r: int in range(base.y - 2, base.y + 3):
		for c: int in range(base.x - 2, base.x + 3):
			var cand := Vector2i(c, r)
			if not is_cell_allowed(cand) or cells.has(cand):
				continue
			if _has_occupied_neighbor(cand) or (anchor_mode == "TOP" and cand.y == 0):
				candidates[cand] = true

	if not candidates.is_empty():
		var best_cell := Vector2i(-999, -999)
		var best_dist: float = INF
		var best_match_cell := Vector2i(-999, -999)
		var best_match_dist: float = INF
		var has_hit: bool = cells.has(hit_cell)

		for cand: Vector2i in candidates.keys():
			var d: float = local_pos.distance_to(cell_to_local(cand))
			# Prefer direct neighbors of hit_cell slightly over farther secondary cells
			var adj_bonus: float = -10.0 if (has_hit and hex_distance(cand, hit_cell, 0 if anchor_mode == "CORE" else row_parity_offset) == 1) else 0.0
			var score_d: float = d + adj_bonus
			if score_d < best_dist:
				best_dist = score_d
				best_cell = cand
			if not incoming_color.is_empty() and _would_form_match(cand, incoming_color):
				if score_d < best_match_dist:
					best_match_dist = score_d
					best_match_cell = cand

		# Match-assist snap: if a matching pop slot is within 34px of the closest geometric slot (seam graze on rotating shapes), snap to it!
		if best_match_cell.x != -999 and best_match_dist <= best_dist + 34.0:
			return best_match_cell
		if best_cell.x != -999:
			return best_cell

	# Fallback search: never return an already-occupied cell
	var fallback := Vector2i(-999, -999)
	var fallback_d2: float = INF
	for radius: int in [3, 8, MAX_TOP_ROWS]:
		for r: int in range(base.y - radius, base.y + radius + 1):
			for c: int in range(base.x - radius, base.x + radius + 1):
				var cand := Vector2i(c, r)
				if is_cell_allowed(cand) and not cells.has(cand):
					var d2: float = local_pos.distance_squared_to(cell_to_local(cand))
					if d2 < fallback_d2:
						fallback_d2 = d2
						fallback = cand
		if fallback.x != -999:
			return fallback
	return Vector2i(-999, -999)

func get_color_cluster(start_cell: Vector2i, target_color: String) -> Array[Vector2i]:
	var visited: Dictionary = {}
	var queue: Array[Vector2i] = [start_cell]
	var cluster: Array[Vector2i] = []
	visited[start_cell] = true
	while not queue.is_empty():
		var cur: Vector2i = queue.pop_front()
		cluster.append(cur)
		for n: Vector2i in get_cell_neighbors(cur):
			if visited.has(n) or not cells.has(n):
				continue
			var b = cells[n]
			if b.color_id == target_color and b.obstacle_type != "STONE" and b.obstacle_type != "CORE":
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
		# For double-sized Boss Core (core_anchor_radius == 2), inner armor ring anchors directly to the Boss Core
		if core_anchor_radius > 1:
			for cell: Vector2i in cells.keys():
				if not anchored.has(cell) and hex_distance(cell, core_cell) <= core_anchor_radius:
					anchored[cell] = true
					queue.append(cell)
	else:
		for cell: Vector2i in cells.keys():
			if cell.y == 0:
				anchored[cell] = true
				queue.append(cell)
	while not queue.is_empty():
		var cur: Vector2i = queue.pop_front()
		for n: Vector2i in get_cell_neighbors(cur):
			if cells.has(n) and not anchored.has(n):
				anchored[n] = true
				queue.append(n)
	var floating: Array[Vector2i] = []
	for cell: Vector2i in cells.keys():
		if not anchored.has(cell):
			floating.append(cell)
	return floating

func get_cells_in_radius(center: Vector2i, radius: int) -> Array[Vector2i]:
	var parity: int = 0 if anchor_mode == "CORE" else row_parity_offset
	var out: Array[Vector2i] = []
	for cell: Vector2i in cells.keys():
		if hex_distance(center, cell, parity) <= radius and cells[cell].obstacle_type != "CORE":
			out.append(cell)
	return out

func get_cells_in_row(target_row: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for cell: Vector2i in cells.keys():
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
