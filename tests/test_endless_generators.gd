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
