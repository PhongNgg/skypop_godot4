class_name ShapeGenerator
extends RefCounted

## Bộ sinh màn chơi vô tận (Endless Procedural) cho chế độ Tính Thời Gian:
## 8 hình khối đối xứng + hạt giống ngẫu nhiên theo số màn + chướng ngại tăng dần.

const SHAPES: Array[String] = ["HEXAGON", "DIAMOND", "STAR", "RING", "HEART", "CROSS", "SPIRAL", "BUTTERFLY"]
const SPIN_MODES: Array[String] = ["STEADY", "REVERSE_ON_POP", "PENDULUM"]
const CENTER_CELL: Vector2i = Vector2i(5, 4)

static func get_shape_for_stage(stage_idx: int) -> String:
	return SHAPES[(stage_idx - 1) % SHAPES.size()]

static func get_spin_mode_for_stage(stage_idx: int) -> String:
	if stage_idx <= 2:
		return "STEADY"
	return SPIN_MODES[(stage_idx - 1) % SPIN_MODES.size()]

static func generate_shape_cells(shape_name: String, colors: Array[String], stage_idx: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = stage_idx * 7919 + 1337
	var pattern_style: int = rng.randi_range(0, 2)
	var c_cube := HexGrid.oddr_to_cube(CENTER_CELL)

	for r in range(0, 10):
		for c in range(HexGrid.max_cols(r)):
			var cell := Vector2i(c, r)
			if cell == CENTER_CELL:
				out.append({"cell": cell, "color": "CORE", "obstacle": "CORE"})
				continue
			var p := HexGrid.oddr_to_cube(cell) - c_cube
			var dist := maxi(absi(p.x), maxi(absi(p.y), absi(p.z)))
			var include := false
			match shape_name:
				"HEXAGON":
					include = dist <= 4
				"DIAMOND":
					include = (absi(p.x) + absi(p.z) <= 5) and dist <= 4
				"STAR":
					var on_axis := (p.x == 0 or p.y == 0 or p.z == 0)
					include = (dist <= 2) or (dist <= 4 and on_axis) or (dist == 3 and (absi(p.x) == 1 or absi(p.y) == 1 or absi(p.z) == 1))
				"RING":
					include = (dist == 1 and (p.x == 0 or p.z == 0)) or (dist >= 2 and dist <= 4)
				"HEART":
					include = (dist <= 3) or (p.y == -3 and (p.x == 1 or p.x == 2 or p.z == 1)) or (p.y == 4 and p.x == -2)
				"CROSS":
					include = (dist <= 1) or (absi(p.x) <= 1 and absi(p.y) <= 4) or (absi(p.y) <= 1 and absi(p.x) <= 4)
				"SPIRAL":
					include = (dist <= 1) or (dist <= 4 and ((p.x + p.y * 2 + dist) % 2 == 0))
				"BUTTERFLY":
					include = (dist <= 2) or (dist <= 4 and absi(p.x) >= 1 and absi(p.y) <= 3)

			if include:
				var col: String = colors[0]
				if pattern_style == 0:
					var sector: int = 0 if (p.x >= 0 and p.y < 0) else (1 if (p.z <= 0 and p.y >= 0) else 2)
					col = colors[(sector + (dist / 3) + stage_idx) % colors.size()]
				elif pattern_style == 1:
					col = colors[(dist + stage_idx) % colors.size()]
				else:
					var sym_hash: int = absi(p.x) * 3 + absi(p.y) * 5 + stage_idx
					col = colors[sym_hash % colors.size()]

				var obs: String = ""
				if stage_idx >= 10 and dist == 2 and (absi(p.x) == 2 and p.y == 0):
					obs = "STONE"
				elif stage_idx >= 7 and dist == 3 and (p.x == 0 and absi(p.y) == 3):
					obs = "LOCKED"
				elif stage_idx >= 4 and dist == 4 and (rng.randf() < 0.16):
					obs = "ICE"

				out.append({"cell": cell, "color": col, "obstacle": obs})
	return out
