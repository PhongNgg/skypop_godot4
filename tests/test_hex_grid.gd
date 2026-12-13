class_name TestHexGrid
extends TestSuiteBase

func run_all() -> void:
	_test_neighbors_and_cube_distance()
	_test_bfs_match_3()
	_test_orphan_drop_top_and_core()
	_test_time_stage6_cross_edge_snap_and_ice_pop()
	_test_skyfall_row_parity_shift()
	_test_find_nearest_empty_cell_full_board()
	_test_boss_core_anchor_radius_blocks_ring1()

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

	# 1. Shooting outside row 0 cell (3, 0) with matching color must snap to an immediate neighbor (row -1), NOT jump away
	var top_target := Vector2i(3, 0)
	var top_col: String = g.cells[top_target].color_id
	var approach_top: Vector2 = g.cell_to_local(top_target) + Vector2(0.0, -72.0)
	var snapped_top: Vector2i = g.find_nearest_empty_cell(approach_top, top_target, top_col)
	assert_eq(HexGrid.hex_distance(snapped_top, top_target), 1, "Stage 6 row-0 snap must stay directly adjacent (row -1)")
	assert_true(snapped_top.y < 0, "CORE mode must allow negative row snapping outside top arm")
	g.cells[snapped_top] = MockBubble.new(top_col)
	var cl_top: Array[Vector2i] = g.get_color_cluster(snapped_top, top_col)
	assert_true(cl_top.has(top_target) and cl_top.size() >= 3, "Snapped matching bubble at negative row must connect to (3,0) cluster and pop >= 3")
	g.cells.erase(snapped_top)

	# 2. Shooting outside col 0 cell (0, 3) must snap to col -1 neighbor
	var left_target := Vector2i(0, 3)
	var left_col: String = g.cells[left_target].color_id
	var approach_left: Vector2 = g.cell_to_local(left_target) + Vector2(-72.0, 0.0)
	var snapped_left: Vector2i = g.find_nearest_empty_cell(approach_left, left_target, left_col)
	assert_eq(HexGrid.hex_distance(snapped_left, left_target), 1, "Stage 6 col-0 snap must stay directly adjacent")

	# 3. Shooting matching color onto an edge pair containing an ICE bubble must form >= 3 cluster and pop
	var right_target := Vector2i(9, 5)
	var right_col: String = g.cells[right_target].color_id
	g.cells[Vector2i(9, 4)] = MockBubble.new(right_col, "ICE")
	var approach_right: Vector2 = g.cell_to_local(right_target) + Vector2(72.0, 0.0)
	var snapped_right: Vector2i = g.find_nearest_empty_cell(approach_right, right_target, right_col)
	assert_eq(HexGrid.hex_distance(snapped_right, right_target), 1, "Stage 6 right-edge snap must stay directly adjacent")
	g.cells[snapped_right] = MockBubble.new(right_col)
	var cl_right: Array[Vector2i] = g.get_color_cluster(snapped_right, right_col)
	assert_true(cl_right.size() >= 3, "Stage 6 matching shot next to same-color+ICE must form >= 3 cluster and pop")

	# 4. Negative-row neighbor symmetry check
	var neg_cell := Vector2i(3, -1)
	for n: Vector2i in g.get_cell_neighbors(neg_cell):
		assert_eq(HexGrid.hex_distance(neg_cell, n), 1, "Negative-row neighbor must have hex distance 1")
		assert_true(g.get_cell_neighbors(n).has(neg_cell), "Neighbor relation must be symmetric at negative rows")

	# 5. Match-assist magnetic snap on rotating seam graze (BOSS / TIME)
	var gm := HexGrid.new()
	gm.anchor_mode = "CORE"
	gm.core_cell = Vector2i(5, 4)
	gm.local_origin = -gm.cell_to_local(gm.core_cell)
	gm.cells[Vector2i(5, 4)] = MockBubble.new("CORE", "CORE")
	gm.cells[Vector2i(4, 4)] = MockBubble.new("RED")
	gm.cells[Vector2i(4, 5)] = MockBubble.new("RED")
	gm.cells[Vector2i(5, 5)] = MockBubble.new("BLUE")
	# Shot RED grazes slightly closer to BLUE (5,5) than RED (4,5) right at the seam
	var seam_pos: Vector2 = gm.cell_to_local(Vector2i(4, 6)).lerp(gm.cell_to_local(Vector2i(5, 6)), 0.56)
	var snapped_seam: Vector2i = gm.find_nearest_empty_cell(seam_pos, Vector2i(5, 5), "RED")
	gm.cells[snapped_seam] = MockBubble.new("RED")
	var cl_seam: Array[Vector2i] = gm.get_color_cluster(snapped_seam, "RED")
	assert_true(cl_seam.size() >= 3, "Match-assist snap at seam graze must attach to matching RED cluster and pop >= 3")

func _test_skyfall_row_parity_shift() -> void:
	var g := HexGrid.new()
	g.anchor_mode = "TOP"
	g.row_parity_offset = 0
	g.cells[Vector2i(10, 0)] = MockBubble.new("RED")
	g.cells[Vector2i(9, 1)] = MockBubble.new("RED")
	var old_x_10: float = g.cell_to_local(Vector2i(10, 0)).x
	var old_x_9: float = g.cell_to_local(Vector2i(9, 1)).x

	# Shift down 1 row and toggle row_parity_offset
	g.row_parity_offset = (g.row_parity_offset + 1) % 2
	var shifted: Dictionary = {}
	for cell: Vector2i in g.cells.keys():
		shifted[Vector2i(cell.x, cell.y + 1)] = g.cells[cell]
	g.cells = shifted
	for c: int in range(HexGrid.max_cols(0, g.row_parity_offset)):
		g.cells[Vector2i(c, 0)] = MockBubble.new("BLUE")

	assert_eq(HexGrid.max_cols(0, g.row_parity_offset), 10, "Shifted parity=1 row 0 must have 10 staggered cols")
	assert_eq(HexGrid.max_cols(1, g.row_parity_offset), 11, "Shifted parity=1 row 1 must preserve 11 cols")
	assert_true(absf(g.cell_to_local(Vector2i(10, 1)).x - old_x_10) < 0.01, "Shifted bubble (10,0)->(10,1) must keep exact X")
	assert_true(absf(g.cell_to_local(Vector2i(9, 2)).x - old_x_9) < 0.01, "Shifted bubble (9,1)->(9,2) must keep exact X")
	assert_eq(g.local_to_cell(g.cell_to_local(Vector2i(10, 1))), Vector2i(10, 1), "local_to_cell must round-trip with parity=1")
	assert_eq(g.get_color_cluster(Vector2i(10, 1), "RED").size(), 2, "Adjacent RED cluster must remain connected after parity shift")
	assert_eq(g.get_floating_cells().size(), 0, "Shifted rows anchored to new row 0 must have 0 floating orphans")

func _test_find_nearest_empty_cell_full_board() -> void:
	var g := HexGrid.new()
	g.anchor_mode = "TOP"
	g.row_parity_offset = 0
	for r: int in range(HexGrid.MAX_TOP_ROWS):
		for c: int in range(HexGrid.max_cols(r, 0)):
			g.cells[Vector2i(c, r)] = MockBubble.new("RED")

	# Completely full board must never return an occupied cell; must return (-999, -999)
	var center_pos: Vector2 = g.cell_to_local(Vector2i(5, 5))
	var res_full: Vector2i = g.find_nearest_empty_cell(center_pos, Vector2i(5, 5), "RED")
	assert_eq(res_full, Vector2i(-999, -999), "Full board find_nearest_empty_cell must return (-999, -999)")
	assert_true(not g.cells.has(res_full), "Full board fallback must never return an occupied cell")

	# Freeing a single distant cell must be found by expanded fallback and not collide with occupied cells
	var distant_empty := Vector2i(9, HexGrid.MAX_TOP_ROWS - 1)
	g.cells.erase(distant_empty)
	var res_one: Vector2i = g.find_nearest_empty_cell(g.cell_to_local(Vector2i(0, 0)), Vector2i(0, 0), "BLUE")
	assert_eq(res_one, distant_empty, "Expanded fallback must locate the only remaining empty cell")
	assert_true(not g.cells.has(res_one), "Returned fallback cell must be unoccupied")

func _test_boss_core_anchor_radius_blocks_ring1() -> void:
	var g := HexGrid.new()
	g.anchor_mode = "CORE"
	g.core_cell = Vector2i(5, 4)
	g.core_anchor_radius = 2
	g.row_parity_offset = 1 # Verify CORE mode uses parity=0 regardless of row_parity_offset
	g.local_origin = -g.cell_to_local(g.core_cell)
	g.cells[g.core_cell] = MockBubble.new("RED", "CORE")

	# All dist==1 cells around core_cell must be disallowed
	var ring1: Array[Vector2i] = HexGrid.get_neighbors(g.core_cell, 0)
	for n1: Vector2i in ring1:
		assert_eq(HexGrid.hex_distance(n1, g.core_cell, 0), 1, "Ring 1 cell must have hex_distance == 1")
		assert_true(not g.is_cell_allowed(n1), "BOSS CORE with core_anchor_radius=2 must disallow dist==1 cell %s" % str(n1))

	# Place armor bubbles on ring dist==2
	var armor_cells: Array[Vector2i] = []
	for r: int in range(g.core_cell.y - 3, g.core_cell.y + 4):
		for c: int in range(g.core_cell.x - 3, g.core_cell.x + 4):
			var cand := Vector2i(c, r)
			if HexGrid.hex_distance(cand, g.core_cell, 0) == 2:
				g.cells[cand] = MockBubble.new("BLUE")
				armor_cells.append(cand)
	assert_true(armor_cells.size() > 0, "Ring 2 armor cells must exist around core")

	# Approach every ring-1 position directly and via adjacent ring-2 hit_cell: must never snap to dist==1
	for n1: Vector2i in ring1:
		var pos_ring1: Vector2 = g.cell_to_local(n1)
		var snapped_direct: Vector2i = g.find_nearest_empty_cell(pos_ring1, Vector2i(-999, -999), "BLUE")
		assert_true(snapped_direct.x != -999, "BOSS board with free outer cells must find a valid snap cell")
		assert_true(HexGrid.hex_distance(snapped_direct, g.core_cell, 0) != 1, "BOSS snap must never land on dist==1 cell %s" % str(snapped_direct))
		assert_true(HexGrid.hex_distance(snapped_direct, g.core_cell, 0) >= 2, "BOSS snap must be at dist>=2, got %d" % HexGrid.hex_distance(snapped_direct, g.core_cell, 0))

	var sample_armor: Vector2i = armor_cells[0]
	var towards_core: Vector2 = g.cell_to_local(sample_armor).lerp(g.cell_to_local(g.core_cell), 0.55)
	var snapped_from_armor: Vector2i = g.find_nearest_empty_cell(towards_core, sample_armor, "BLUE")
	assert_true(snapped_from_armor.x != -999, "BOSS snap from ring-2 hit must find a valid outer cell")
	assert_true(HexGrid.hex_distance(snapped_from_armor, g.core_cell, 0) != 1, "BOSS snap from ring-2 hit must never return dist==1")
