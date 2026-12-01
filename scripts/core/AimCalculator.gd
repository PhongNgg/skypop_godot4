class_name AimCalculator
extends RefCounted

const STEP_SIZE: float = 12.0
const HIT_RADIUS: float = 70.0

static func compute_trajectory(
	origin: Vector2,
	dir: Vector2,
	grid: HexGrid,
	board_pivot: Node2D,
	left_wall: float,
	right_wall: float,
	top_wall: float,
	max_bounces: int = 1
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
		var hit: bool = false
		for cell: Vector2i in grid.cells.keys():
			var cell_world: Vector2 = board_pivot.to_global(grid.cell_to_local(cell))
			if pos.distance_squared_to(cell_world) <= HIT_RADIUS * HIT_RADIUS:
				hit = true
				break
		if hit:
			pts.append(pos)
			break
		if _step % 3 == 0:
			pts.append(pos)
	return pts
