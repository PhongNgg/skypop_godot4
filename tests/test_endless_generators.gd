class_name TestEndlessGenerators
extends TestSuiteBase

func run_all() -> void:
	var colors: Array[String] = ["RED", "BLUE", "GREEN", "YELLOW"]
	for s: int in range(1, 17):
		var shape: String = ShapeGenerator.get_shape_for_stage(s)
		var cells: Array[Dictionary] = ShapeGenerator.generate_shape_cells(shape, colors, s)
		assert_true(cells.size() >= 10, "Shape %s at stage %d must spawn >= 10 bubbles" % [shape, s])
		var has_core: bool = false
		for item: Dictionary in cells:
			if str(item["obstacle"]) == "CORE":
				has_core = true
		assert_true(has_core, "Shape %s must include anchor CORE" % shape)
		# Verify every generated shape is 100% connected to CORE and has zero singleton colored bubbles
		var g_chk := HexGrid.new()
		g_chk.anchor_mode = "CORE"
		g_chk.core_cell = ShapeGenerator.CENTER_CELL
		for item: Dictionary in cells:
			g_chk.cells[item["cell"]] = MockBubble.new(str(item["color"]), str(item["obstacle"]))
		assert_eq(g_chk.get_floating_cells().size(), 0, "Shape %s stage %d must have zero floating bubbles" % [shape, s])
		var singleton_cnt: int = 0
		for c_key: Vector2i in g_chk.cells.keys():
			var mb = g_chk.cells[c_key]
			if mb.obstacle_type != "CORE" and mb.obstacle_type != "STONE":
				if g_chk.get_color_cluster(c_key, mb.color_id).size() < 2:
					singleton_cnt += 1
		assert_eq(singleton_cnt, 0, "Shape %s stage %d must have zero isolated singleton bubbles" % [shape, s])

	# Verify Sky Fall top-anchored stages (0 floating bubbles, scaling colors & rows)
	var gm_sf_script := load("res://autoload/GameManager.gd")
	var gm_sf = gm_sf_script.new()
	for st: int in range(1, 9):
		var sf_cfg: LevelConfig = gm_sf.build_skyfall_stage(st)
		assert_eq(sf_cfg.mode, "SKY_FALL", "Sky Fall stage %d mode must be SKY_FALL" % st)
		var gsf := HexGrid.new()
		gsf.anchor_mode = "TOP"
		for r: int in range(sf_cfg.grid_rows.size()):
			var row_arr: Array = sf_cfg.grid_rows[r]
			for c: int in range(mini(row_arr.size(), HexGrid.max_cols(r, 0))):
				var tok: String = str(row_arr[c])
				if tok != ".":
					gsf.cells[Vector2i(c, r)] = MockBubble.new(tok)
		assert_eq(gsf.get_floating_cells().size(), 0, "Sky Fall stage %d must spawn 0 floating bubbles" % st)
	gm_sf.free()

	# Verify Boss giant-core armor shells (dist==1 empty for 2x core, anchored via core_anchor_radius==2, 0 floating)
	for bs: int in range(1, 9):
		var boss_shape: String = ShapeGenerator.get_shape_for_stage(bs + 1)
		var boss_cells: Array[Dictionary] = ShapeGenerator.generate_boss_shape_cells(boss_shape, colors, bs)
		var gboss := HexGrid.new()
		gboss.anchor_mode = "CORE"
		gboss.core_cell = ShapeGenerator.CENTER_CELL
		gboss.core_anchor_radius = 2
		var has_dist1 := false
		for it: Dictionary in boss_cells:
			var c: Vector2i = it["cell"]
			if c != ShapeGenerator.CENTER_CELL and HexGrid.hex_distance(c, ShapeGenerator.CENTER_CELL) == 1:
				has_dist1 = true
			gboss.cells[c] = MockBubble.new(str(it["color"]), str(it["obstacle"]))
		assert_true(not has_dist1, "Boss stage %d must leave dist==1 ring open for 2x-size Boss Core" % bs)
		assert_eq(gboss.get_floating_cells().size(), 0, "Boss stage %d armor shell must anchor cleanly to core_anchor_radius=2" % bs)

	# Verify classic shot-based star tiers (Level 1: 25/35/50, scaling for higher levels)
	var gm_script := load("res://autoload/GameManager.gd")
	var gm_inst = gm_script.new()
	var lv1: LevelConfig = gm_inst.build_classic_level(1)
	assert_eq(lv1.star_shot_limits[0], 25, "Level 1 3-star limit must be 25 shots")
	assert_eq(lv1.star_shot_limits[1], 35, "Level 1 2-star limit must be 35 shots")
	assert_eq(lv1.star_shot_limits[2], 50, "Level 1 1-star limit must be 50 shots")
	assert_eq(lv1.shots_limit, 50, "Level 1 total shots before ads must be 50")
	assert_eq(gm_script.compute_classic_stars(25, lv1.star_shot_limits), 3, "25 shots -> 3 stars")
	assert_eq(gm_script.compute_classic_stars(26, lv1.star_shot_limits), 2, "26 shots -> 2 stars")
	assert_eq(gm_script.compute_classic_stars(35, lv1.star_shot_limits), 2, "35 shots -> 2 stars")
	assert_eq(gm_script.compute_classic_stars(36, lv1.star_shot_limits), 1, "36 shots -> 1 star")
	assert_eq(gm_script.compute_classic_stars(50, lv1.star_shot_limits), 1, "50 shots -> 1 star")
	assert_eq(gm_script.compute_classic_stars(55, lv1.star_shot_limits), 1, "55 shots after ad -> 1 star")
	for lv: int in range(1, 26):
		var cfg: LevelConfig = gm_inst.build_classic_level(lv)
		assert_true(cfg.star_shot_limits[0] < cfg.star_shot_limits[1] and cfg.star_shot_limits[1] < cfg.star_shot_limits[2], "Level %d star shot limits must strictly increase" % lv)
		assert_eq(cfg.shots_limit, cfg.star_shot_limits[2], "Level %d total shots must equal 1-star limit" % lv)
	gm_inst.free()
