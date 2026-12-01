class_name TestHexGrid
extends TestSuiteBase

func run_all() -> void:
	_test_neighbors_and_cube_distance()
	_test_bfs_match_3()
	_test_orphan_drop_top_and_core()
	_test_time_stage6_cross_edge_snap_and_ice_pop()

func _test_neighbors_and_cube_distance() -> void:
	var n_even: Array[Vector2i] = HexGrid.get_neighbors(Vector2i(5, 4))
	assert_eq(n_even.size(), 6, "Interior hex cell must have 6 neighbors")
	assert_eq(HexGrid.hex_distance(Vector2i(5, 4), Vector2i(5, 4)), 0, "Zero self distance")
	for n: Vector2i in n_even:
		assert_eq(HexGrid.hex_distance(Vector2i(5, 4), n), 1, "Neighbor hex distance must be 1")

func _test_bfs_match_3() -> void:
	var g := HexGrid.new()
	g.cells[Vector2i(2, 0)] = MockBubble.new("RED")
	g.cells[Vector2i(3, 0)] = MockBubble.new("RED")
	g.cells[Vector2i(4, 0)] = MockBubble.new("RED")
	g.cells[Vector2i(5, 0)] = MockBubble.new("BLUE")
	var cl: Array[Vector2i] = g.get_color_cluster(Vector2i(2, 0), "RED")
	assert_eq(cl.size(), 3, "BFS must find exact cluster of 3 RED bubbles")

func _test_orphan_drop_top_and_core() -> void:
	var g := HexGrid.new()
	g.anchor_mode = "TOP"
	g.cells[Vector2i(0, 0)] = MockBubble.new("BLUE")
	g.cells[Vector2i(0, 3)] = MockBubble.new("GREEN") # disconnected
	var orphans: Array[Vector2i] = g.get_floating_cells()
	assert_eq(orphans.size(), 1, "TOP mode must detect 1 floating bubble")

	var g2 := HexGrid.new()
	g2.anchor_mode = "CORE"
	g2.core_cell = Vector2i(5, 4)
	g2.cells[Vector2i(5, 4)] = MockBubble.new("CORE", "CORE")
	g2.cells[Vector2i(6, 4)] = MockBubble.new("RED")
	g2.cells[Vector2i(0, 0)] = MockBubble.new("YELLOW") # disconnected from CORE
	var core_orphans: Array[Vector2i] = g2.get_floating_cells()
	assert_eq(core_orphans.size(), 1, "CORE mode must detect 1 bubble disconnected from center core")

func _test_time_stage6_cross_edge_snap_and_ice_pop() -> void:
	var colors: Array[String] = ["RED", "BLUE", "GREEN", "YELLOW", "PURPLE"]
	var items: Array[Dictionary] = ShapeGenerator.generate_shape_cells("CROSS", colors, 6)
	var g := HexGrid.new()
	g.anchor_mode = "CORE"
	g.core_cell = ShapeGenerator.CENTER_CELL
	g.local_origin = -g.cell_to_local(ShapeGenerator.CENTER_CELL)
	for it: Dictionary in items:
		g.cells[it["cell"]] = MockBubble.new(str(it["color"]), str(it["obstacle"]))

	# 1. Shooting outside row 0 cell (3, 0) BLUE must snap to an immediate neighbor (row -1), NOT jump away
	var top_target := Vector2i(3, 0)
	var approach_top: Vector2 = g.cell_to_local(top_target) + Vector2(0.0, -72.0)
	var snapped_top: Vector2i = g.find_nearest_empty_cell(approach_top, top_target)
	assert_eq(HexGrid.hex_distance(snapped_top, top_target), 1, "Stage 6 row-0 snap must stay directly adjacent (row -1)")
	assert_true(snapped_top.y < 0, "CORE mode must allow negative row snapping outside top arm")
	g.cells[snapped_top] = MockBubble.new("BLUE")
	var cl_blue: Array[Vector2i] = g.get_color_cluster(snapped_top, "BLUE")
	assert_true(cl_blue.has(top_target) and cl_blue.size() >= 2, "Snapped BLUE at negative row must connect to (3,0) BLUE cluster")
	g.cells.erase(snapped_top)

	# 2. Shooting outside col 0 cell (0, 3) YELLOW must snap to col -1 neighbor
	var left_target := Vector2i(0, 3)
	var approach_left: Vector2 = g.cell_to_local(left_target) + Vector2(-72.0, 0.0)
	var snapped_left: Vector2i = g.find_nearest_empty_cell(approach_left, left_target)
	assert_eq(HexGrid.hex_distance(snapped_left, left_target), 1, "Stage 6 col-0 snap must stay directly adjacent")

	# 3. Shooting matching YELLOW onto (9, 5) + (9, 4)[ICE] must match & pop >= 3 including the ICE bubble
	var right_target := Vector2i(9, 5)
	var approach_right: Vector2 = g.cell_to_local(right_target) + Vector2(72.0, 0.0)
	var snapped_right: Vector2i = g.find_nearest_empty_cell(approach_right, right_target)
	assert_eq(HexGrid.hex_distance(snapped_right, right_target), 1, "Stage 6 right-edge snap must stay directly adjacent")
	g.cells[snapped_right] = MockBubble.new("YELLOW")
	var cl_yellow: Array[Vector2i] = g.get_color_cluster(snapped_right, "YELLOW")
	assert_true(cl_yellow.size() >= 3, "Stage 6 matching YELLOW shot next to YELLOW+ICE must form >= 3 cluster and pop")

	# 4. Negative-row neighbor symmetry check
	var neg_cell := Vector2i(3, -1)
	for n: Vector2i in g.get_cell_neighbors(neg_cell):
		assert_eq(HexGrid.hex_distance(neg_cell, n), 1, "Negative-row neighbor must have hex distance 1")
		assert_true(g.get_cell_neighbors(n).has(neg_cell), "Neighbor relation must be symmetric at negative rows")
