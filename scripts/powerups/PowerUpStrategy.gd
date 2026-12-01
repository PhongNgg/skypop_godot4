class_name PowerUpStrategy
extends RefCounted

## Base Strategy interface for special bubbles. Subclass to add new power-ups without editing GameScene.

func resolve_cells(_grid: HexGrid, _impact_cell: Vector2i) -> Array[Vector2i]:
	return []

func get_sfx_name() -> String:
	return "pop"

func get_points_per_bubble() -> int:
	return 110

func get_vibrate_ms() -> int:
	return 0
