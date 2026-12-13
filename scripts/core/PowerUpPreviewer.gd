class_name PowerUpPreviewer
extends RefCounted

## Pure blast/drop prediction & best-target auto-hint solver with zero scene-tree coupling.

const FIRE_PIERCE_RADIUS: float = 85.0

static func compute_preview(
	special_type: String,
	aim_points: PackedVector2Array,
	impact_cell: Vector2i,
	has_impact: bool,
	grid: HexGrid,
	board_pivot: Node2D,
	registry: PowerUpRegistry
) -> Dictionary:
	var direct: Array[Vector2i] = []
	var drops: Array[Vector2i] = []
	var removed_set: Dictionary = {}

	if special_type == "FIRE":
		if aim_points.size() >= 2:
			var eff_fire_r: float = FIRE_PIERCE_RADIUS * board_pivot.scale.x
			var r2: float = eff_fire_r * eff_fire_r
			for cell: Vector2i in grid.cells.keys():
				var b_ref: Object = grid.cells[cell]
				if b_ref.obstacle_type == "CORE":
					continue
				var cw: Vector2 = board_pivot.to_global(grid.cell_to_local(cell))
				for i: int in range(aim_points.size() - 1):
					var closest: Vector2 = Geometry2D.get_closest_point_to_segment(cw, aim_points[i], aim_points[i + 1])
					if cw.distance_squared_to(closest) <= r2:
						direct.append(cell)
						removed_set[cell] = true
						break
	elif has_impact and registry != null:
		var strategy: PowerUpStrategy = registry.get_strategy(special_type)
		if strategy != null:
			var raw_cells: Array[Vector2i] = strategy.resolve_cells(grid, impact_cell)
			for c: Vector2i in raw_cells:
				if not grid.cells.has(c) or removed_set.has(c):
					continue
				var b_obj: Object = grid.cells[c]
				if b_obj.obstacle_type == "CORE":
					continue
				if special_type == "RAINBOW" and b_obj.obstacle_type == "STONE":
					continue
				direct.append(c)
				removed_set[c] = true

	if not direct.is_empty():
		var anchored: Dictionary = {}
		var queue: Array[Vector2i] = []
		if grid.anchor_mode == "CORE":
			if grid.cells.has(grid.core_cell) and not removed_set.has(grid.core_cell):
				anchored[grid.core_cell] = true
				queue.append(grid.core_cell)
			if grid.core_anchor_radius > 1:
				for cell: Vector2i in grid.cells.keys():
					if not removed_set.has(cell) and not anchored.has(cell):
						if HexGrid.hex_distance(cell, grid.core_cell, 0) <= grid.core_anchor_radius:
							anchored[cell] = true
							queue.append(cell)
		else:
			for cell: Vector2i in grid.cells.keys():
				if cell.y == 0 and not removed_set.has(cell):
					anchored[cell] = true
					queue.append(cell)

		while not queue.is_empty():
			var cur: Vector2i = queue.pop_front()
			for n: Vector2i in grid.get_cell_neighbors(cur):
				if grid.cells.has(n) and not removed_set.has(n) and not anchored.has(n):
					anchored[n] = true
					queue.append(n)

		for cell: Vector2i in grid.cells.keys():
			if not removed_set.has(cell) and not anchored.has(cell):
				var b_chk: Object = grid.cells[cell]
				if b_chk.obstacle_type != "CORE":
					drops.append(cell)

	return {
		"direct": direct,
		"drops": drops,
		"total": direct.size() + drops.size(),
	}

static func _find_closest_hit_cell(world_pos: Vector2, grid: HexGrid, board_pivot: Node2D, hit_radius: float) -> Vector2i:
	var eff_r: float = hit_radius * board_pivot.scale.x
	var best_cell := Vector2i(-999, -999)
	var best_d2: float = eff_r * eff_r
	var boss_r: float = AimCalculator.BOSS_HIT_RADIUS * board_pivot.scale.x
	var boss_r2: float = boss_r * boss_r
	var hit_boss_core: bool = false
	for cell: Vector2i in grid.cells.keys():
		var b_ref: Object = grid.cells[cell]
		var cw: Vector2 = board_pivot.to_global(grid.cell_to_local(cell))
		var d2: float = world_pos.distance_squared_to(cw)
		if b_ref.obstacle_type == "CORE":
			if grid.core_anchor_radius > 1 and d2 <= boss_r2:
				hit_boss_core = true
			continue
		if d2 <= best_d2:
			best_d2 = d2
			best_cell = cell
	if best_cell.x != -999:
		return best_cell
	if hit_boss_core:
		return grid.core_cell
	return Vector2i(-999, -999)

static func find_best_hint_shot(
	special_type: String,
	shooter_pos: Vector2,
	grid: HexGrid,
	board_pivot: Node2D,
	layout: ViewportAdapter,
	bounces: int,
	registry: PowerUpRegistry
) -> Dictionary:
	var best_total: int = -1
	var best_direct_cnt: int = -1
	var best_abs_ang: float = 999.0
	var best_dir: Vector2 = Vector2.UP
	var best_pts := PackedVector2Array()
	var best_target_world: Vector2 = Vector2.ZERO
	var best_direct: Array[Vector2i] = []
	var best_drops: Array[Vector2i] = []
	var is_fire: bool = (special_type == "FIRE")

	for step_i: int in range(25):
		var angle_deg: float = -72.0 + float(step_i) * 6.0
		var dir: Vector2 = Vector2.UP.rotated(deg_to_rad(angle_deg))
		var pts: PackedVector2Array = AimCalculator.compute_trajectory(
			shooter_pos,
			dir,
			grid,
			board_pivot,
			layout.left_wall,
			layout.right_wall,
			layout.top_wall,
			bounces,
			is_fire
		)
		if pts.size() < 2:
			continue

		var end_world: Vector2 = pts[pts.size() - 1]
		var impact_cell := Vector2i(-999, -999)
		var has_impact: bool = false
		var target_world: Vector2 = end_world

		if is_fire:
			has_impact = true
		else:
			var hit_cell: Vector2i = _find_closest_hit_cell(end_world, grid, board_pivot, 91.0)
			if hit_cell.x != -999 or (grid.anchor_mode == "TOP" and end_world.y <= layout.top_wall + 8.0):
				impact_cell = grid.find_nearest_empty_cell(board_pivot.to_local(end_world), hit_cell, "")
				if impact_cell.x != -999:
					target_world = board_pivot.to_global(grid.cell_to_local(impact_cell))
					has_impact = true

		if not has_impact:
			continue

		var prev: Dictionary = compute_preview(special_type, pts, impact_cell, has_impact, grid, board_pivot, registry)
		var tot: int = int(prev["total"])
		var d_arr: Array[Vector2i] = prev["direct"]
		var dr_arr: Array[Vector2i] = prev["drops"]
		var d_cnt: int = d_arr.size()
		var abs_ang: float = absf(angle_deg)

		var better: bool = false
		if tot > best_total:
			better = true
		elif tot == best_total:
			if d_cnt > best_direct_cnt:
				better = true
			elif d_cnt == best_direct_cnt and abs_ang < best_abs_ang - 0.01:
				better = true

		if better:
			best_total = tot
			best_direct_cnt = d_cnt
			best_abs_ang = abs_ang
			best_dir = dir
			best_pts = pts
			best_direct = d_arr
			best_drops = dr_arr
			if is_fire and not d_arr.is_empty():
				best_target_world = board_pivot.to_global(grid.cell_to_local(d_arr[d_arr.size() / 2]))
			else:
				best_target_world = target_world

	return {
		"valid": best_total > 0,
		"dir": best_dir,
		"aim_points": best_pts,
		"target_world": best_target_world,
		"direct": best_direct,
		"drops": best_drops,
		"total": maxi(0, best_total),
	}
