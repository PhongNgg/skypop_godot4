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
