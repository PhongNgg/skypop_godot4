class_name LightningStrategy
extends PowerUpStrategy

func resolve_cells(grid: HexGrid, impact_cell: Vector2i) -> Array[Vector2i]:
	return grid.get_cells_in_row(impact_cell.y)

func get_sfx_name() -> String:
	return "lightning"

func get_points_per_bubble() -> int:
	return 120

func get_vibrate_ms() -> int:
	return 45
