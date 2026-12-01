class_name BombStrategy
extends PowerUpStrategy

@export var blast_radius: int = 2

func resolve_cells(grid: HexGrid, impact_cell: Vector2i) -> Array[Vector2i]:
	return grid.get_cells_in_radius(impact_cell, blast_radius)

func get_sfx_name() -> String:
	return "bomb"

func get_points_per_bubble() -> int:
	return 120

func get_vibrate_ms() -> int:
	return 55
