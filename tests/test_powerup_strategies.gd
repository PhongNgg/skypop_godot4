class_name TestPowerUpStrategies
extends TestSuiteBase

func run_all() -> void:
	var reg := PowerUpRegistry.new()
	var g := HexGrid.new()
	g.cells[Vector2i(5, 4)] = MockBubble.new("CORE", "CORE")
	g.cells[Vector2i(6, 4)] = MockBubble.new("RED")
	g.cells[Vector2i(4, 4)] = MockBubble.new("RED")
	g.cells[Vector2i(5, 3)] = MockBubble.new("BLUE")
	g.cells[Vector2i(5, 5)] = MockBubble.new("BLUE")

	var bomb: PowerUpStrategy = reg.get_strategy("BOMB")
	var blast: Array[Vector2i] = bomb.resolve_cells(g, Vector2i(5, 4))
	assert_eq(blast.size(), 4, "Bomb radius-2 must destroy 4 bubbles and protect CORE")

	var bolt: PowerUpStrategy = reg.get_strategy("LIGHTNING")
	var row_hits: Array[Vector2i] = bolt.resolve_cells(g, Vector2i(6, 4))
	assert_eq(row_hits.size(), 2, "Lightning must clear row 4 while protecting CORE")

	var rainbow: PowerUpStrategy = reg.get_strategy("RAINBOW")
	var g2 := HexGrid.new()
	g2.cells[Vector2i(3, 2)] = MockBubble.new("BLUE")
	g2.cells[Vector2i(4, 2)] = MockBubble.new("RED")
	g2.cells[Vector2i(5, 2)] = MockBubble.new("RED")
	var r_hits: Array[Vector2i] = rainbow.resolve_cells(g2, Vector2i(3, 2))
	assert_eq(r_hits.size(), 3, "Rainbow must pop self + adjacent RED cluster of >= 2")

	# Verify PowerUpPreviewer non-mutating direct + cascading drop prediction & best-shot hint
	var gp := HexGrid.new()
	gp.anchor_mode = "TOP"
	var pivot := Node2D.new()
	gp.local_origin = Vector2(1.0, 340.0)
	gp.cells[Vector2i(5, 0)] = MockBubble.new("RED")
	gp.cells[Vector2i(5, 1)] = MockBubble.new("BLUE")
	gp.cells[Vector2i(5, 2)] = MockBubble.new("GREEN")
	gp.cells[Vector2i(5, 3)] = MockBubble.new("YELLOW")
	gp.cells[Vector2i(5, 4)] = MockBubble.new("PINK") # dist 3 from (5,1), hangs below severed chain!
	var prev_bomb: Dictionary = PowerUpPreviewer.compute_preview("BOMB", PackedVector2Array(), Vector2i(5, 1), true, gp, pivot, reg)
	assert_eq((prev_bomb["direct"] as Array).size(), 4, "Bomb radius-2 at (5,1) hits rows 0..3 directly")
	assert_eq((prev_bomb["drops"] as Array).size(), 1, "Bomb severing anchor chain must predict 1 cascading drop at (5,4)")
	assert_eq(int(prev_bomb["total"]), 5, "Total predicted clear count must equal direct + drops (5)")
	assert_eq(gp.cells.size(), 5, "PowerUpPreviewer must never mutate grid.cells")

	var lay := ViewportAdapter.compute(Vector2(1080, 1920), Rect2i(0, 48, 1080, 1840), Vector2i(1080, 1920), 0)
	var hint: Dictionary = PowerUpPreviewer.find_best_hint_shot("BOMB", Vector2(540.0, 1500.0), gp, pivot, lay, 1, reg)
	assert_true(bool(hint["valid"]) and int(hint["total"]) >= 3, "Auto-hint solver must find optimal multi-bubble shot")
	pivot.free()
