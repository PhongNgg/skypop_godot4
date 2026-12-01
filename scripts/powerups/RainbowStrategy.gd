class_name RainbowStrategy
extends PowerUpStrategy

func resolve_cells(grid: HexGrid, impact_cell: Vector2i) -> Array[Vector2i]:
	var to_pop: Dictionary = {impact_cell: true}
	for n: Vector2i in grid.get_cell_neighbors(impact_cell):
		if grid.cells.has(n):
			var nb: Object = grid.cells[n]
			if nb.obstacle_type != "STONE" and nb.obstacle_type != "CORE":
				var cl: Array[Vector2i] = grid.get_color_cluster(n, nb.color_id)
				if cl.size() >= 2:
					for cc: Vector2i in cl:
						to_pop[cc] = true
	var out: Array[Vector2i] = []
	for k: Vector2i in to_pop.keys():
		out.append(k)
	return out

func get_sfx_name() -> String:
	return "rainbow"

func get_points_per_bubble() -> int:
	return 110
