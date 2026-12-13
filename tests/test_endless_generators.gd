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

	# Verify Boss giant-core armor shells (dist==1 empty for 2x core, sealed 12-cell dist==2 ring, anchored via core_anchor_radius==2, 0 floating)
	for bs: int in range(1, 9):
		var boss_shape: String = ShapeGenerator.get_shape_for_stage(bs + 1)
		var boss_cells: Array[Dictionary] = ShapeGenerator.generate_boss_shape_cells(boss_shape, colors, bs)
		var gboss := HexGrid.new()
		gboss.anchor_mode = "CORE"
		gboss.core_cell = ShapeGenerator.CENTER_CELL
		gboss.core_anchor_radius = 2
		var has_dist1 := false
		var ring2_cnt: int = 0
		for it: Dictionary in boss_cells:
			var c: Vector2i = it["cell"]
			var hd: int = HexGrid.hex_distance(c, ShapeGenerator.CENTER_CELL)
			if c != ShapeGenerator.CENTER_CELL and hd == 1:
				has_dist1 = true
			elif hd == 2:
				ring2_cnt += 1
			gboss.cells[c] = MockBubble.new(str(it["color"]), str(it["obstacle"]))
		assert_true(not has_dist1, "Boss stage %d must leave dist==1 ring open for 2x-size Boss Core" % bs)
		assert_eq(ring2_cnt, 12, "Boss stage %d (%s) must have a sealed 12-cell dist==2 armor ring" % [bs, boss_shape])
		assert_eq(gboss.get_floating_cells().size(), 0, "Boss stage %d armor shell must anchor cleanly to core_anchor_radius=2" % bs)

	# Verify shot-based star tiers across Classic, Sky Fall, Timed, and Boss modes
	var gm_script := load("res://autoload/GameManager.gd")
	var gm_inst = gm_script.new()
	var lv1: LevelConfig = gm_inst.build_classic_level(1)
	assert_eq(lv1.star_shot_limits[0], 18, "Level 1 3-star limit must be 18 shots")
	assert_eq(lv1.star_shot_limits[1], 24, "Level 1 2-star limit must be 24 shots")
	assert_eq(lv1.star_shot_limits[2], 30, "Level 1 1-star limit must be 30 shots")
	assert_eq(lv1.shots_limit, 30, "Level 1 total shots before ads must be 30")
	assert_eq(gm_script.compute_classic_stars(18, lv1.star_shot_limits), 3, "18 shots -> 3 stars")
	assert_eq(gm_script.compute_classic_stars(19, lv1.star_shot_limits), 2, "19 shots -> 2 stars")
	assert_eq(gm_script.compute_classic_stars(24, lv1.star_shot_limits), 2, "24 shots -> 2 stars")
	assert_eq(gm_script.compute_classic_stars(25, lv1.star_shot_limits), 1, "25 shots -> 1 star")
	assert_eq(gm_script.compute_classic_stars(30, lv1.star_shot_limits), 1, "30 shots -> 1 star")
	assert_eq(gm_script.compute_classic_stars(35, lv1.star_shot_limits), 1, "35 shots after ad -> 1 star")
	for lv: int in range(1, 26):
		var cfg: LevelConfig = gm_inst.build_classic_level(lv)
		assert_true(cfg.star_shot_limits[0] < cfg.star_shot_limits[1] and cfg.star_shot_limits[1] < cfg.star_shot_limits[2], "Classic level %d star shot limits must strictly increase" % lv)
		assert_eq(cfg.shots_limit, cfg.star_shot_limits[2], "Classic level %d total shots must equal 1-star limit" % lv)
		var gcl := HexGrid.new()
		gcl.anchor_mode = "TOP"
		var ice_cnt: int = 0
		var lock_cnt: int = 0
		for r: int in range(cfg.grid_rows.size()):
			var row_arr: Array = cfg.grid_rows[r]
			for c: int in range(mini(row_arr.size(), HexGrid.max_cols(r, 0))):
				var tok: String = str(row_arr[c])
				if tok == "." or tok.is_empty():
					continue
				if tok == "STONE":
					gcl.cells[Vector2i(c, r)] = MockBubble.new("STONE", "STONE")
				elif tok.begins_with("ICE_"):
					gcl.cells[Vector2i(c, r)] = MockBubble.new(tok.substr(4), "ICE")
					ice_cnt += 1
				elif tok.begins_with("LOCK_"):
					gcl.cells[Vector2i(c, r)] = MockBubble.new(tok.substr(5), "LOCKED")
					lock_cnt += 1
				else:
					gcl.cells[Vector2i(c, r)] = MockBubble.new(tok)
		assert_eq(gcl.get_floating_cells().size(), 0, "Classic level %d must have 0 floating bubbles" % lv)
		if lv >= 6:
			assert_true(ice_cnt >= 3, "Classic level %d must guarantee >= 3 ICE bubbles (got %d)" % [lv, ice_cnt])
		if lv >= 9:
			assert_true(lock_cnt >= 2, "Classic level %d must guarantee >= 2 LOCKED bubbles (got %d)" % [lv, lock_cnt])
		var max_allowed_cl: int = 3 if (lv <= 4 or (cfg.wave_role == "RELIEF" and lv <= 16)) else 2
		for ck: Vector2i in gcl.cells.keys():
			var mb = gcl.cells[ck]
			if mb.obstacle_type != "STONE":
				var cl_sz: int = gcl.get_color_cluster(ck, mb.color_id).size()
				assert_true(cl_sz <= max_allowed_cl, "Classic level %d must cap same-color cluster <= %d (got %d)" % [lv, max_allowed_cl, cl_sz])

	# Verify Playliner Sawtooth invariants for Classic (Relief valleys strictly easier & looser SH/BUB than preceding Hard/Super Hard)
	for peak_lv: int in [5, 10, 15, 20]:
		var peak_cfg: LevelConfig = gm_inst.build_classic_level(peak_lv)
		var relief_cfg: LevelConfig = gm_inst.build_classic_level(peak_lv + 1)
		assert_true(peak_cfg.is_hard, "Classic level %d must be a Hard/Super Hard peak" % peak_lv)
		assert_eq(relief_cfg.wave_role, "RELIEF", "Classic level %d must be a Relief valley" % (peak_lv + 1))
		assert_true(relief_cfg.available_colors.size() < peak_cfg.available_colors.size(), "Classic Relief lv %d must drop color count vs peak lv %d" % [peak_lv + 1, peak_lv])
		assert_true(relief_cfg.grid_rows.size() < peak_cfg.grid_rows.size(), "Classic Relief lv %d must drop row count vs peak lv %d" % [peak_lv + 1, peak_lv])
		var peak_ratio: float = float(peak_cfg.shots_limit) / float(maxi(1, peak_cfg.grid_rows.size()))
		var relief_ratio: float = float(relief_cfg.shots_limit) / float(maxi(1, relief_cfg.grid_rows.size()))
		assert_true(relief_ratio > peak_ratio, "Classic Relief lv %d must give looser shots/row than peak lv %d" % [peak_lv + 1, peak_lv])

	# Verify Timed scaling (harder colors, time limit drops below 55s, shot-based star limits)
	var td1: LevelConfig = gm_inst.build_timed_stage(1)
	var td15: LevelConfig = gm_inst.build_timed_stage(15)
	assert_true(td1.available_colors.size() >= 4, "Timed stage 1 must start with at least 4 colors")
	assert_true(td15.time_limit < 50.0, "Timed stage 15 time limit must drop below 50s")
	assert_true(td15.spin_speed > td1.spin_speed, "Timed spin speed must scale up with stage")
	for ts: int in range(1, 21):
		var tcfg: LevelConfig = gm_inst.build_timed_stage(ts)
		assert_true(tcfg.star_shot_limits[0] < tcfg.star_shot_limits[1] and tcfg.star_shot_limits[1] < tcfg.star_shot_limits[2], "Timed stage %d star shot limits must strictly increase" % ts)

	# Verify Boss scaling (harder time/spin/shift, HP cap, shot-based star limits)
	var bs1: LevelConfig = gm_inst.build_boss_stage(1)
	var bs12: LevelConfig = gm_inst.build_boss_stage(12)
	assert_true(bs1.time_limit <= 85.0, "Boss stage 1 time limit must be <= 85s")
	assert_true(bs12.time_limit < bs1.time_limit, "Boss time limit must tighten at higher stages")
	assert_true(bs12.spin_speed > bs1.spin_speed, "Boss spin speed must increase at higher stages")
	assert_true(bs12.boss_max_hp <= 26, "Boss max HP must cap at 26 to prevent bullet-sponge late stages")
	assert_eq(bs12.available_colors.size(), 6, "Boss stage 4+ must use 6 colors")
	for bs_i: int in range(1, 16):
		var bcfg: LevelConfig = gm_inst.build_boss_stage(bs_i)
		assert_true(bcfg.star_shot_limits[0] < bcfg.star_shot_limits[1] and bcfg.star_shot_limits[1] < bcfg.star_shot_limits[2], "Boss stage %d star shot limits must strictly increase" % bs_i)

	# Verify Sky Fall shot-based star limits & Playliner Sawtooth wave across stages
	for sf_i: int in range(1, 21):
		var scfg: LevelConfig = gm_inst.build_skyfall_stage(sf_i)
		assert_true(scfg.star_shot_limits[0] < scfg.star_shot_limits[1] and scfg.star_shot_limits[1] < scfg.star_shot_limits[2], "Sky Fall stage %d star shot limits must strictly increase" % sf_i)
	for sf_peak: int in [5, 10, 15]:
		var sp: LevelConfig = gm_inst.build_skyfall_stage(sf_peak)
		var sr: LevelConfig = gm_inst.build_skyfall_stage(sf_peak + 1)
		assert_true(sp.is_hard, "Sky Fall stage %d must be a Hard/Super Hard peak" % sf_peak)
		assert_eq(sr.wave_role, "RELIEF", "Sky Fall stage %d must be a Relief valley" % (sf_peak + 1))
		assert_true(sr.skyfall_interval > sp.skyfall_interval, "Sky Fall Relief stage %d must drop slower than peak stage %d" % [sf_peak + 1, sf_peak])
		assert_true(sr.available_colors.size() < sp.available_colors.size(), "Sky Fall Relief stage %d must drop color count vs peak stage %d" % [sf_peak + 1, sf_peak])

	gm_inst.free()
