class_name ShapeGenerator
extends RefCounted

## Bộ sinh màn chơi vô tận (Endless Procedural) cho các chế độ hình xoay (TIMED / BOSS):
## 8 hình khối đối xứng + phân bố màu theo cụm liền kề (không còn bóng đơn lẻ khó nổ).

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
					include = (dist <= 2) or (dist <= 4 and ((p.x + p.y * 2 + dist) % 2 == 0))
				"BUTTERFLY":
					include = (dist <= 2) or (dist <= 4 and absi(p.x) >= 1 and absi(p.y) <= 3)

			if include:
				var col: String = colors[0]
				if pattern_style == 0:
					# 3 broad wedge sectors + radial bands
					var sector: int = 0 if (p.x >= 0 and p.y < 0) else (1 if (p.z <= 0 and p.y >= 0) else 2)
					col = colors[(sector + (dist / 3) + stage_idx) % colors.size()]
				elif pattern_style == 1:
					# Concentric color rings
					col = colors[((dist - 1) / 2 + stage_idx) % colors.size()] if dist <= 2 else colors[(dist + stage_idx) % colors.size()]
				else:
					# 6 symmetric petal wedges (guarantees connected multi-bubble clusters instead of checkerboard singletons)
					var ang: float = atan2(float(p.y) * 0.866, float(p.x) + float(p.y) * 0.5)
					var wedge: int = int(floorf((ang + PI) / (TAU / 6.0))) % 6
					col = colors[(wedge + (dist / 3) + stage_idx) % colors.size()]

				var obs: String = ""
				if stage_idx >= 10 and dist == 4 and (absi(p.x) == 4 and p.y == 0):
					# Place STONE only on outer rim so players can always drop it by popping inner clusters
					obs = "STONE"
				elif stage_idx >= 6 and dist == 3 and ((p.x == 0 and absi(p.y) == 3) or (p.y == 0 and absi(p.x) == 3)):
					obs = "LOCKED"
				elif stage_idx >= 3 and dist == 4 and (rng.randf() < 0.16):
					obs = "ICE"

				out.append({"cell": cell, "color": col, "obstacle": obs})

	# Post-pass 1: keep only cells connected to CENTER_CELL so no shape spawns floating/isolated bubbles (e.g. SPIRAL tips)
	var by_cell: Dictionary = {}
	for it: Dictionary in out:
		by_cell[it["cell"]] = it
	var connected: Dictionary = {}
	if by_cell.has(CENTER_CELL):
		connected[CENTER_CELL] = true
		var q: Array[Vector2i] = [CENTER_CELL]
		while not q.is_empty():
			var cur: Vector2i = q.pop_front()
			for n: Vector2i in HexGrid.get_neighbors(cur):
				if by_cell.has(n) and not connected.has(n):
					connected[n] = true
					q.append(n)
	var filtered: Array[Dictionary] = []
	for it: Dictionary in out:
		if connected.has(it["cell"]):
			filtered.append(it)
	out = filtered

	return _eliminate_singletons(out)

## Double-sized Boss Core armor shell (empty dist==1 ring around the giant core, sealed armor shell at dist 2..4)
static func generate_boss_shape_cells(shape_name: String, colors: Array[String], stage_idx: int) -> Array[Dictionary]:
	var base_items: Array[Dictionary] = generate_shape_cells(shape_name, colors, stage_idx)
	var c_cube := HexGrid.oddr_to_cube(CENTER_CELL)
	var out: Array[Dictionary] = []
	var occupied: Dictionary = {}
	for it: Dictionary in base_items:
		var cell: Vector2i = it["cell"] as Vector2i
		if cell == CENTER_CELL:
			out.append(it)
			occupied[cell] = true
			continue
		var p := HexGrid.oddr_to_cube(cell) - c_cube
		var dist := maxi(absi(p.x), maxi(absi(p.y), absi(p.z)))
		# Keep dist >= 2 as armor shell around the 2x-size Boss Core (leave dist==1 open so Boss Core shines clearly!)
		if dist >= 2:
			# Ensure armor is always breakable by matching colors (no blocking STONE)
			if str(it["obstacle"]) == "STONE":
				it["obstacle"] = ""
			out.append(it)
			occupied[cell] = true
	# Guarantee a sealed 12-cell inner armor shell on dist==2 so no shape (e.g. CROSS) exposes the Boss Core at second 0
	for r: int in range(0, 10):
		for c: int in range(HexGrid.max_cols(r)):
			var cell := Vector2i(c, r)
			if occupied.has(cell):
				continue
			if HexGrid.hex_distance(cell, CENTER_CELL) == 2:
				var fill_col: String = colors[(c + r + stage_idx) % colors.size()]
				out.append({"cell": cell, "color": fill_col, "obstacle": ""})
				occupied[cell] = true
	out = _keep_connected_to_core(out, 2)
	return _eliminate_singletons(out)

static func count_shape_metrics(shape_name: String, colors: Array[String], stage_idx: int, is_boss: bool = false) -> Dictionary:
	var items: Array[Dictionary] = generate_boss_shape_cells(shape_name, colors, stage_idx) if is_boss else generate_shape_cells(shape_name, colors, stage_idx)
	var total: int = 0
	var shields: int = 0
	for it: Dictionary in items:
		var obs: String = str(it["obstacle"])
		if obs == "CORE":
			continue
		total += 1
		if obs == "ICE" or obs == "LOCKED":
			shields += 1
	return {"total": total, "shields": shields}

static func _keep_connected_to_core(items: Array[Dictionary], anchor_radius: int) -> Array[Dictionary]:
	var by_cell: Dictionary = {}
	for it: Dictionary in items:
		by_cell[it["cell"]] = it
	var connected: Dictionary = {}
	var q: Array[Vector2i] = []
	if by_cell.has(CENTER_CELL):
		connected[CENTER_CELL] = true
		q.append(CENTER_CELL)
	for it: Dictionary in items:
		var cell: Vector2i = it["cell"] as Vector2i
		if not connected.has(cell) and HexGrid.hex_distance(cell, CENTER_CELL) <= anchor_radius:
			connected[cell] = true
			q.append(cell)
	while not q.is_empty():
		var cur: Vector2i = q.pop_front()
		for n: Vector2i in HexGrid.get_neighbors(cur):
			if by_cell.has(n) and not connected.has(n):
				connected[n] = true
				q.append(n)
	var filtered: Array[Dictionary] = []
	for it: Dictionary in items:
		if connected.has(it["cell"]):
			filtered.append(it)
	return filtered

static func _eliminate_singletons(items: Array[Dictionary]) -> Array[Dictionary]:
	var by_cell: Dictionary = {}
	for it: Dictionary in items:
		by_cell[it["cell"]] = it
	for it: Dictionary in items:
		var obs: String = str(it["obstacle"])
		if obs == "CORE" or obs == "STONE":
			continue
		var cell: Vector2i = it["cell"] as Vector2i
		var col: String = str(it["color"])
		var has_same: bool = false
		var fallback_col: String = ""
		for n: Vector2i in HexGrid.get_neighbors(cell):
			if not by_cell.has(n):
				continue
			var nb: Dictionary = by_cell[n]
			var n_obs: String = str(nb["obstacle"])
			if n_obs == "CORE" or n_obs == "STONE":
				continue
			if str(nb["color"]) == col:
				has_same = true
				break
			if fallback_col.is_empty():
				fallback_col = str(nb["color"])
		if not has_same and not fallback_col.is_empty():
			it["color"] = fallback_col
	return items
