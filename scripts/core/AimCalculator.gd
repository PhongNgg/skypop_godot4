class_name AimCalculator
extends RefCounted

const STEP_SIZE: float = 12.0
const HIT_RADIUS: float = 78.0
const BOSS_HIT_RADIUS: float = 104.0

static func compute_trajectory(
	origin: Vector2,
	dir: Vector2,
	grid: HexGrid,
	board_pivot: Node2D,
	left_wall: float,
	right_wall: float,
	top_wall: float,
	max_bounces: int = 1,
	ignore_bubbles: bool = false
) -> PackedVector2Array:
	var pts := PackedVector2Array()
	pts.append(origin)
	var pos: Vector2 = origin
	var vel: Vector2 = dir.normalized()
	var bounces: int = 0

	var cell_positions: Array[Vector2] = []
	var cell_radii_sq: PackedFloat32Array = PackedFloat32Array()
	if not ignore_bubbles:
		var scale_x: float = board_pivot.scale.x
		var eff_r: float = HIT_RADIUS * scale_x
		var eff_r2: float = eff_r * eff_r
		var boss_r: float = BOSS_HIT_RADIUS * scale_x
		var boss_r2: float = boss_r * boss_r
		var is_boss_core_grid: bool = grid.core_anchor_radius > 1
		for cell: Vector2i in grid.cells.keys():
			var b_ref = grid.cells[cell]
			cell_positions.append(board_pivot.to_global(grid.cell_to_local(cell)))
			cell_radii_sq.append(boss_r2 if (b_ref.obstacle_type == "CORE" and is_boss_core_grid) else eff_r2)

	var cell_count: int = cell_positions.size()
	for _step: int in range(280):
		pos += vel * STEP_SIZE
		if pos.x <= left_wall:
			pos.x = left_wall
			vel.x = absf(vel.x)
			bounces += 1
			pts.append(pos)
			if bounces > max_bounces:
				break
		elif pos.x >= right_wall:
			pos.x = right_wall
			vel.x = -absf(vel.x)
			bounces += 1
			pts.append(pos)
			if bounces > max_bounces:
				break
		if pos.y <= top_wall:
			pts.append(pos)
			break
		if not ignore_bubbles:
			var hit: bool = false
			for ci: int in range(cell_count):
				if pos.distance_squared_to(cell_positions[ci]) <= cell_radii_sq[ci]:
					hit = true
					break
			if hit:
				pts.append(pos)
				break
		if _step % 3 == 0:
			pts.append(pos)
	return pts
