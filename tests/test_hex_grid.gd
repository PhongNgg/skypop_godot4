class_name TestHexGrid
extends TestSuiteBase

func run_all() -> void:
	_test_neighbors_and_cube_distance()
	_test_bfs_match_3()
	_test_orphan_drop_top_and_core()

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
