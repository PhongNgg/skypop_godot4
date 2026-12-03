class_name AimCalculator
extends RefCounted

const STEP_SIZE: float = 12.0
const HIT_RADIUS: float = 78.0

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
			var eff_r: float = HIT_RADIUS * board_pivot.scale.x
			var eff_r2: float = eff_r * eff_r
			for cell: Vector2i in grid.cells.keys():
				var b_ref = grid.cells[cell]
				var cw: Vector2 = board_pivot.to_global(grid.cell_to_local(cell))
				var check_r2: float = (104.0 * 104.0) if (b_ref.obstacle_type == "CORE" and grid.core_anchor_radius > 1) else eff_r2
				if pos.distance_squared_to(cw) <= check_r2:
					hit = true
					break
			if hit:
				pts.append(pos)
				break
		if _step % 3 == 0:
			pts.append(pos)
	return pts
